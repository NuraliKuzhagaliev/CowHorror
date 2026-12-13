---
name: gd-multithreading
description: "Safe off-main-thread work in Godot 4.7 GDScript - WorkerThreadPool, Thread/Mutex/Semaphore, call_deferred hand-back, threaded level loading, navmesh baking, thread-safety rules and deadlocks. Use when a hitch comes from loading or heavy computation and profiling shows threading is justified."
---

# Multithreading (Godot 4.7, GDScript)

Profile first (gd-optimization). Most gameplay code stays on the main thread; thread only genuinely expensive, self-contained work: level/asset loading, navmesh baking, procedural data crunching, save serialization of large data. Cheap work distributed over threads is slower than a plain loop.

## 1. Safety rules (from the Godot thread-safe API docs)

- The active scene tree is **not** thread-safe. Mutate nodes only on the main thread; from a worker hand results back with `call_deferred` / `set_deferred`, or `add_child.call_deferred(node)`.
- You may build or instantiate a node hierarchy off-tree in one thread and add it on the main thread. Use only one such loading thread unless you are sure no resource is shared (multiple threads touching the same cached resource can crash).
- GDScript `Array`/`Dictionary`: reading and writing existing elements from several threads is fine; anything that changes size (append, erase, resize) needs a `Mutex`.
- A single `Resource` must not be modified from several threads; passing references around is fine. Loading resources on a thread is allowed.
- `AStar2D/3D/AStarGrid2D` are not thread-safe: one thread per object.
- `NavigationServer2D/3D` is thread-safe and thread-friendly (queries can run in parallel). `NavigationMesh` resources are thread-safe but use read-write locks, so concurrent edits to one big resource congest.
- `RenderingServer` and `PhysicsServer` calls from threads need the thread-safe option enabled in Project Settings (rendering driver thread model; Physics > 3D > Run on Separate Thread). The separate rendering thread model has known bugs: leave defaults. Never create textures or read images from the GPU off the main thread (sync stalls).
- Networking: use `multiplayer`, RPCs, `MultiplayerSynchronizer` and Steam callbacks from the main thread only. A worker produces data; the main thread sends it.
- Jolt physics queries (`direct_space_state`) belong in `_physics_process` on the main thread.

## 2. WorkerThreadPool (preferred)

```gdscript
# One task: heavy computation without scene access
var _task_id: int = -1
var _result: PackedVector3Array = PackedVector3Array()

func start_job(points: PackedVector3Array) -> void:
	_task_id = WorkerThreadPool.add_task(_compute.bind(points), false, "compute scatter")

func _compute(points: PackedVector3Array) -> void:     # runs on a worker; no node access
	var out: PackedVector3Array = PackedVector3Array()
	for p: Vector3 in points:
		out.append(p * 2.0)
	_finish.call_deferred(out)                          # hand back on the main thread

func _finish(out: PackedVector3Array) -> void:
	_result = out
	WorkerThreadPool.wait_for_task_completion(_task_id) # always wait to free the task
	_task_id = -1
```

- `add_task(action: Callable, high_priority := false, description := "") -> int`; `add_group_task(action: Callable, elements: int, tasks_needed := -1, high_priority := false, description := "") -> int` calls `action(index)` for `0 .. elements - 1` spread over the pool.
- **Every task must be waited on** (`wait_for_task_completion(id) -> Error`, `wait_for_group_task_completion(id)`), or resources leak. `is_task_completed(id)` / `is_group_task_completed(id)` poll without blocking (only valid between add and wait). Waiting on a finished-and-disposed id returns `ERR_INVALID_PARAMETER`.
- Never wait on a pool task from inside another pool task in a way that can deadlock (`ERR_BUSY`). Let the main thread issue and wait.
- Group task over independent items (e.g. per-element math writing into a pre-sized array at its own index) is safe; the element count must not change during the run.

## 3. Thread, Mutex, Semaphore (long-lived worker)

`Thread.start(callable, priority := Thread.PRIORITY_NORMAL)`, `wait_to_finish()` (join before the thread object or owner is freed), `is_started()`, `is_alive()`. `Mutex.lock()/unlock()/try_lock()` (reentrant). `Semaphore.wait()` / `post()`.

```gdscript
var _thread: Thread = Thread.new()
var _mutex: Mutex = Mutex.new()
var _sem: Semaphore = Semaphore.new()
var _queue: Array[Dictionary] = []
var _quit: bool = false

func _ready() -> void:
	_thread.start(_run)

func submit(job: Dictionary) -> void:
	_mutex.lock()
	_queue.append(job)
	_mutex.unlock()
	_sem.post()

func _run() -> void:
	while true:
		_sem.wait()
		_mutex.lock()
		var quit: bool = _quit
		var job: Dictionary = {} if _queue.is_empty() else _queue.pop_front()
		_mutex.unlock()
		if quit:
			return
		if not job.is_empty():
			_work(job)                    # pure data; hand results back with call_deferred

func _exit_tree() -> void:
	_mutex.lock()
	_quit = true
	_mutex.unlock()
	_sem.post()                           # wake the worker so it sees _quit
	_thread.wait_to_finish()
```

Creating threads is slow (especially on Windows): create the worker once at startup, not per job. Over-locking serialises the work; keep critical sections tiny. Acquire multiple mutexes in one fixed order to avoid deadlock.

## 4. Threaded level loading (the main use here)

```gdscript
var _path: String = ""

func request_level(path: String) -> void:
	_path = path
	if ResourceLoader.load_threaded_request(path) != OK:
		push_error("cannot start load: %s" % path)
		return
	set_process(true)

func _process(_delta: float) -> void:
	var progress: Array = []
	match ResourceLoader.load_threaded_get_status(_path, progress):
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_bar.value = float(progress[0]) * 100.0
		ResourceLoader.THREAD_LOAD_LOADED:
			set_process(false)
			var scene: PackedScene = ResourceLoader.load_threaded_get(_path) as PackedScene
			_start_level(scene)           # instantiate + add_child on the main thread
		ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			set_process(false)
			push_error("threaded load failed: %s" % _path)
```

- Poll the status; `load_threaded_get()` blocks like `load()` if the resource is not ready.
- `instantiate()` of a big scene is itself main-thread work and can hitch: show the loading screen, spread heavy `_ready` work, warm up shaders (gd-optimization), then reveal.
- Co-op: each peer loads its own copy and reports ready to the host; the host starts the level when everyone is ready.
- `load_threaded_request(path, type_hint := "", use_sub_threads := false, cache_mode := ...)`; `use_sub_threads = true` loads dependencies in parallel at the cost of more CPU contention.

## 5. Navigation bake without a hitch

Baking a navigation mesh on the main thread freezes the frame. `NavigationRegion3D.bake_navigation_mesh(on_thread: bool = true)` bakes in the background and emits `bake_finished`; connect to it before using the mesh. Parse geometry on the main thread (it reads the scene tree), bake off-thread. Do not bake every frame; bake at level load behind the loading screen.

## 6. Pitfalls

| Symptom | Cause | Fix |
|---|---|---|
| Random crash, corrupted array | Container resized from two threads | Mutex around add/erase, or per-thread arrays merged on the main thread |
| Error about adding child from a thread | Direct `add_child` off the main thread | `add_child.call_deferred(n)` |
| Hang on quit | Thread not joined, or waiting on a semaphore forever | Set quit flag, `post()`, `wait_to_finish()` in `_exit_tree` |
| `ERR_BUSY` from wait | Waiting on a task inside a task | Main thread waits; or poll with `is_task_completed` |
| Worker reads stale data | Node properties read while main thread changes them | Copy the needed values before starting the task |
| Hitch persists after threading | The expensive part is `instantiate()`/`_ready`/shader compile on the main thread | Measure again (gd-optimization) |
| Task leak warnings | Task never waited | Always `wait_for_*_completion` |
| Await in a worker | Coroutines/signals from a thread body | Do pure compute only; defer back first |

## Checklist

- [ ] Profiled; the work is genuinely heavy and independent of the scene tree.
- [ ] Worker code touches no nodes, networking or physics queries; results go back via `call_deferred`.
- [ ] Every pool task is waited on; threads joined before free.
- [ ] Shared containers are mutex-guarded (or avoided by copying).
- [ ] Threaded loads poll status before `load_threaded_get`.
