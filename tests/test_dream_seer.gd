extends GutTest
## Whether the dreams can be passed by whoever knows the rule but not the way (the owner, 2026-12-31: "I did not understand how
## to pass the dreams"). The Seer here is told nothing: it looks about, sees marks that are lit, before its eyes and not behind
## a wall, reads each from six metres, goes to one that looks elsewhere than at it, and from there where the answer points.

const STEP: float = 1.0 / 60.0
## Longer than this nobody walks (seconds of the dream).
const PATIENCE: float = 200.0

var _ticks_before: int = Engine.physics_ticks_per_second


func after_each() -> void:
	Input.action_release(&"move_forward")
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = _ticks_before
	Engine.max_physics_steps_per_frame = 8


class Seer:
	extends "res://tests/test_dream_way.gd".Reader
	const READS_FROM: float = 6.5
	const STOPS_AT: float = 5.6
	const SEES_FROM: float = 24.0
	## The cosine of half of what the eyes of the game take in.
	const VIEW: float = 0.78
	const TURNS: float = 2.4
	## So bright it must be to be read.
	const BRIGHT: float = 0.5
	## Further than this from the sleeper's side it looks elsewhere than at them (radians).
	const ELSEWHERE: float = 0.45

	## Mark or door -> whether it was read as right.
	var judged: Dictionary[Node3D, bool] = {}
	var known: Array[Node3D] = []
	## Where the last answer pointed, as a place to walk to.
	var onward: Vector3 = Vector3.INF
	var _goal_now: Vector3 = Vector3.INF
	var _turned: float = 0.0
	var _is_in_a_room: bool = false
	var _stood_for: float = 0.0

	func tick() -> void:
		if dream.theme == &"house":
			_tick_house()
		else:
			_tick_open()

	func _feet() -> Vector3:
		return DreamWay.flat(dream.walker.position)

	func _sees(at: Vector3, high: float) -> bool:
		var to: Vector3 = DreamWay.flat(at) - _feet()
		return to.length() < SEES_FROM and (to.length() < 0.5 or dream.walker.forward().dot(to.normalized()) > VIEW) \
			and dream.world.is_clear(dream.walker.position + Vector3.UP * DreamWalker.EYE, at + Vector3.UP * high)

	func _stand_and_look(at: Vector3) -> void:
		Input.action_release(&"move_forward")
		var to: Vector3 = DreamWay.flat(at) - _feet()
		dream.walker.rotation.y = rotate_toward(dream.walker.rotation.y, atan2(-to.x, -to.z), TURNS * 2.0 * STEP)

	func _look_about() -> void:
		Input.action_release(&"move_forward")
		dream.walker.rotation.y += TURNS * STEP
		_turned += TURNS * STEP

	## A place nobody can walk to (in the midst of a pillar) is given up, as anybody would do who stands before it; to a fire that was too far off
	## to find the whole way they look again from there.
	func walk() -> void:
		_stood_for = _stood_for + STEP if Input.is_action_pressed(&"move_forward") and dream.walker.velocity.length() < 0.1 else 0.0
		if dream.theme != &"house" and _stood_for > 2.0:
			# Up against a wall: nobody goes on pushing at it.
			_stood_for = 0.0
			onward = Vector3.INF
			_goal_now = Vector3.INF
			_goals.clear()
			_points.clear()
			_turned = 0.0
			dream.walker.rotation.y += PI
			return
		if dream.theme != &"house" and not _points.is_empty() and not _goals.is_empty() and _feet().distance_to(_points[-1]) < 0.5 \
				and _points[-1].distance_to(_goals[0]) > 0.5:
			if onward.is_finite() and _goals[0].distance_to(onward) < 0.5:
				onward = Vector3.INF
			_goals.clear()
			_points.clear()
			return
		super()

	func _go_to(at: Vector3) -> void:
		if not _goal_now.is_finite() or _goal_now.distance_to(at) > 0.5 or _goals.is_empty():
			_goal_now = at
			_goals.assign([at])
			_points.clear()
			_path = null
		walk()

	# ---- fires, scarecrows, cameras

	func _tick_open() -> void:
		known.assign(known.filter(func(one: Variant) -> bool: return is_instance_valid(one) and not (one as DreamMark).is_spent))
		var answering: DreamMark = null
		for node: Node in dream.way.get_children():
			var mark: DreamMark = node as DreamMark
			if mark == null:
				continue
			if mark.is_answering() and mark.is_spent and mark.position.distance_to(_feet()) < 4.0:
				answering = mark
			if mark.is_spent or not _sees(mark.position, 1.3) or mark.light_now() < BRIGHT:
				continue
			if not known.has(mark):
				known.append(mark)
			if not judged.has(mark) and mark.position.distance_to(_feet()) < READS_FROM:
				judged[mark] = _looks_elsewhere(mark)
		if answering != null:
			_stand_and_look(answering.position)
			onward = answering.position + answering.looks_to().normalized() * 9.0
			_turned = 0.0
			return
		var right: Array[Node3D] = known.filter(func(one: Node3D) -> bool: return bool(judged.get(one, false)))
		if not right.is_empty():
			_go_to((right[0] as DreamMark).position)
			return
		var unread: Array[Node3D] = known.filter(func(one: Node3D) -> bool: return not judged.has(one))
		if not unread.is_empty():
			unread.sort_custom(func(a: DreamMark, b: DreamMark) -> bool: return a.position.distance_to(_feet()) < b.position.distance_to(_feet()))
			var next: DreamMark = unread[0]
			_turned = 0.0
			if next.position.distance_to(_feet()) < STOPS_AT and _is_clear(next):
				_stand_and_look(next.position)
			else:
				_go_to(next.position)
			return
		if onward.is_finite():
			if onward.distance_to(_feet()) < 1.0:
				onward = Vector3.INF
			else:
				_go_to(onward)
			return
		_look_about()
		if _turned > TAU * 2.0 and not _is_false_one_ahead():
			# Nothing to be seen from here.
			_turned = 0.0
			onward = _feet() + dream.walker.forward() * 6.0

	## Nobody walks on through a fire they have just read as false.
	func _is_false_one_ahead() -> bool:
		return known.any(func(one: DreamMark) -> bool:
			var there: Vector3 = _feet() + dream.walker.forward() * 7.0
			return Geometry3D.get_closest_point_to_segment(one.position, _feet(), there).distance_to(one.position) < DreamWayOpen.REACHED + 0.5)

	func _is_clear(mark: DreamMark) -> bool:
		return dream.world.is_clear(dream.walker.position + Vector3.UP * DreamWalker.EYE, mark.position + Vector3.UP * 1.3)

	## The rule, and nothing else: a flame that leans, a face or a lens that is turned away from the one who looks.
	func _looks_elsewhere(mark: DreamMark) -> bool:
		var way: Vector3 = DreamWay.flat(mark.looks_to())
		if way.length() < 0.2:
			return false
		return mark.crow == null and mark._top == null or way.angle_to(_feet() - mark.position) > ELSEWHERE

	# ---- doors

	func _tick_house() -> void:
		var house: DreamHouse = dream.world.scenery as DreamHouse
		if not house.is_in_corridor(_feet()) or not _goals.is_empty():
			if _goals.is_empty() and _for == Vector3.INF:
				_goals = [Vector3(0.0, 0.0, -22.0), Vector3(-14.0, 0.0, -22.0), Vector3(-14.05, 0.0, -16.0), Vector3(-19.0, 0.0, -16.0)]
				_for = Vector3.ZERO
			walk()
			return
		for key: Vector3i in house.standing():
			var door: DreamDoor = house.doors[key]
			var at: Vector3 = dream.world.to_local(door.global_position)
			if door._strip == null or not door._strip.visible or door.lit < BRIGHT or not _sees(at - Vector3(0.0, 0.0, key.z * 0.5), 0.1):
				continue
			if _feet().distance_to(at) < SEES_FROM / 2.0:
				# Clean light, warm, and no legs in it.
				judged[door] = door._strip_look.uv1_offset.x < 0.5 and door.kind != DreamDoor.Kind.TRAP
				if judged[door]:
					var beyond: Vector3i = Vector3i(key.x, key.y + key.z, -key.z)
					var way: DreamWayHouse = dream.way as DreamWayHouse
					_goals = [way._place_of(key, -0.6), way._place_of(key, 0.8), way._place_of(beyond, 0.8), way._place_of(beyond, -0.7)]
					_points.clear()
					_path = null
					_turned = 0.0
					walk()
					return
		_look_about()
		if _turned > TAU * 4.0:
			_turned = 0.0
			_goals = [_feet() + Vector3(8.0 if dream.walker.forward().x > 0.0 else -8.0, 0.0, 0.0)]


func test_who_only_looks_gets_out_of_the_bridge() -> void:
	# Between the pillars most is hidden: more worlds than elsewhere.
	await _see_out(0, [3, 8, 17, 42])


func test_who_only_looks_gets_out_of_the_house() -> void:
	await _see_out(1, [3, 42])


func test_who_only_looks_gets_out_of_the_corn() -> void:
	await _see_out(2, [3, 42])


func test_who_only_looks_gets_out_from_the_trees() -> void:
	await _see_out(3, [3, 42])


func _see_out(theme: int, seeds: Array[int]) -> void:
	Engine.time_scale = 8.0
	Engine.physics_ticks_per_second = _ticks_before * 8
	Engine.max_physics_steps_per_frame = 40
	for number: int in seeds:
		var dream: Dream = Dream.create(theme, number, [-1, 0] as Array[int])
		add_child(dream)
		await wait_physics_frames(2)
		var seer: Seer = Seer.new()
		seer.dream = dream
		var ticks: int = 0
		var knew: int = 0
		var struck: Array[int] = [0]
		dream.frights.struck.connect(func() -> void: struck[0] += 1)
		Input.action_press(&"move_forward")
		while not dream.is_over and ticks * STEP < PATIENCE:
			if dream.is_realized:
				knew = knew if knew > 0 else ticks
				seer.tick()
			await get_tree().physics_frame
			ticks += 1
		Input.action_release(&"move_forward")
		var place: String = "%s, seed %d" % [dream.theme, number]
		assert_true(dream.is_over and dream.scale_of_it.is_out(), "%s: out" % place)
		assert_lt(dream.way.false_marks, 3, "%s: hardly ever wrong" % place)
		gut.p("%s: %s after %.0f s, %d right, %d false, scale %.0f, %d great frights" % [place, "out" if dream.is_over else "at " + str(dream.walker.position),
			(ticks - knew) * STEP, dream.way.right_marks, dream.way.false_marks, dream.scale_of_it.value, struck[0]])
		dream.free()
		await wait_physics_frames(2)
