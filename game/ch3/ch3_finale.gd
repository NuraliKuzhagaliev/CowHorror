class_name Ch3Finale
extends Node
## The run to the barn and the push on the doors (P6, docs/chapters/ch3_mechanics.md 4.3, 4.4).
## Host only. The first player over the run line wakes Zorka in the dark; after her first charge (or
## 10 s) she walks to the doors and slams them every 6.5 s. Both leaves latched ends the chapter.

signal started
signal slammed(count: int)
signal breached
signal completed

enum Phase { WAITING, HUNT, SLAM_WALK, SLAMMING, SHUT, DONE }

const HUNT_MAX_SECONDS: float = 10.0
const FIRST_SLAM_DELAY: float = 1.5
const PLACE_PATIENCE: float = 4.0
const CLOSING_SLAMS: int = 2
const CLOSING_EVERY: float = 1.5
const END_DELAY: float = 2.0

var phase: Phase = Phase.WAITING
var zorka: Ch3Zorka
var chase: Ch3Chase
var leaves: Array[BarnDoorLeaf] = []
## How many slams have hit the doors while a leaf was still open.
var slams: int = 0

var _clock: float = 0.0
var _charged: bool = false
var _slam_clock: float = 0.0
var _waited: float = 0.0
var _closing_left: int = CLOSING_SLAMS
var _end_clock: float = 0.0


func setup(zorka_node: Ch3Zorka, chase_node: Ch3Chase, door_leaves: Array[BarnDoorLeaf]) -> void:
	zorka = zorka_node
	chase = chase_node
	leaves = door_leaves
	zorka.charge_finished.connect(func() -> void: _charged = true)
	zorka.slam_point_reached.connect(_on_slam_point)


func latched_count() -> int:
	var count: int = 0
	for leaf: BarnDoorLeaf in leaves:
		if leaf.is_latched:
			count += 1
	return count


func has_phone() -> bool:
	return ChapterDirector.current != null and ChapterDirector.current.has_evidence(&"E3")


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	match phase:
		Phase.WAITING:
			_watch_run_line()
		Phase.HUNT:
			_clock += delta
			if _charged or _clock >= HUNT_MAX_SECONDS:
				phase = Phase.SLAM_WALK
				zorka.start_slam_walk(Ch3Layout.SLAM_POINT)
		Phase.SLAMMING:
			_slam_clock += delta
			if _slam_clock >= Ch3Rules.SLAM_EVERY:
				_slam_clock = 0.0
				_slam()
		Phase.SHUT:
			_close_out(delta)
	if phase in [Phase.HUNT, Phase.SLAM_WALK, Phase.SLAMMING] and latched_count() >= 2:
		phase = Phase.SHUT
		_end_clock = 0.0
		_closing_left = CLOSING_SLAMS
		_slam_clock = 0.0
		_bark_whisper()


func _watch_run_line() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if not player.is_dead and player.global_position.z <= Ch3Layout.RUN_Z and player.global_position.y > -1.0:
			begin(player)
			return


## Host: wake her. Called by the run line; public for the playthrough test.
func begin(runner: Player) -> void:
	if phase != Phase.WAITING:
		return
	phase = Phase.HUNT
	_clock = 0.0
	_charged = false
	slams = 0
	chase.advance_to(Ch3Rules.Stage.FINALE)
	if Notebook.current != null:
		Notebook.current.set_objective("C3_OBJ_BARN")
	var point: Vector3 = _pick_dark_point(runner)
	zorka.place(point, 0.0)
	zorka.hunt(runner.get_multiplayer_authority())
	started.emit()


## A point from the list where nobody could see her appear; the farthest if none is free.
func _pick_dark_point(runner: Player) -> Vector3:
	var best: Vector3 = Ch3Layout.FINALE_POINTS[0]
	var best_gap: float = -1.0
	for point: Vector3 in Ch3Layout.FINALE_POINTS:
		if zorka.is_unseen_from(point):
			return point
		var gap: float = point.distance_to(runner.global_position)
		if gap > best_gap:
			best_gap = gap
			best = point
	return best


func _on_slam_point() -> void:
	if phase == Phase.SLAM_WALK:
		phase = Phase.SLAMMING
		_slam_clock = Ch3Rules.SLAM_EVERY - FIRST_SLAM_DELAY
		zorka.rotation.y = 0.0


## A slam: every open leaf loses progress; the fifth with a leaf still open breaks the doors.
func _slam() -> void:
	for leaf: BarnDoorLeaf in leaves:
		leaf.slam()
	slams += 1
	slammed.emit(slams)
	if slams >= Ch3Rules.BREACH_SLAM and latched_count() < 2:
		breach()


## The doors give: she tramples everybody inside, and the team restarts at the checkpoint.
func breach() -> void:
	breached.emit()
	slams = 0
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if not player.is_dead and player.global_position.z < Ch3Layout.BARN_FRONT_Z and DeathDirector.current != null:
			DeathDirector.current.kill(player.get_multiplayer_authority())


## Both leaves are shut: two last slams from outside, then the end.
func _close_out(delta: float) -> void:
	_end_clock += delta
	if _closing_left > 0 and _end_clock >= CLOSING_EVERY * float(CLOSING_SLAMS - _closing_left + 1):
		_closing_left -= 1
		for leaf: BarnDoorLeaf in leaves:
			leaf._apply_slam.rpc()
	if _closing_left == 0 and _end_clock >= CLOSING_EVERY * float(CLOSING_SLAMS) + END_DELAY:
		_finish()


func _finish() -> void:
	if not has_phone():
		# The phone is the key of the story: without it the chapter does not end. Ask again later.
		_tell_everyone("C3_MSG_NEED_PHONE")
		_end_clock = CLOSING_EVERY * float(CLOSING_SLAMS)
		return
	phase = Phase.DONE
	completed.emit()
	if ChapterDirector.current != null:
		ChapterDirector.current.complete_chapter(3)


func _tell_everyone(key: String) -> void:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		(node as Player).show_message(key)


func _bark_whisper() -> void:
	var inside: Player
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if not (node as Player).is_dead:
			inside = node as Player
	if inside != null and DialogueDirector.current != null:
		DialogueDirector.current.bark("C3_BARN_WHISPER", inside)
