class_name WireSparks
extends Node3D
## The torn power line of the farm: at every mark `fx_spark_*` of the map a wire end flashes and throws sparks all
## the time, and cracks now and then (after the artist's `wire_sparks.gd`). Each peer has its own flashes and only those near its camera cost
## anything. Whoever touches a live end is startled (the host decides): a jolt, a push away, a little fear; no harm.

const PATTERN: String = "fx_spark_*"
## The flashes go on all the time: they make the yard alive.
const GAP_MIN: float = 1.6
const GAP_MAX: float = 7.0
## The crack does not: only a flash after so many seconds without one is heard, each end by itself.
const CRACK_MIN: float = 45.0
const CRACK_MAX: float = 220.0
## Further away nothing flashes; the crack is not heard as far.
const SEEN: float = 110.0
const HEARD: float = 26.0
const COLOUR: Color = Color(0.72, 0.86, 1.0)
const EMBERS: Color = Color(1.0, 0.62, 0.2)
## From the wire end to the body, from the feet to the head.
const TOUCH: float = 0.6
const BODY: float = 1.7
const AGAIN_AFTER: float = 3.0
const PUSH: float = 3.2
const FEAR: float = 6.0
const JOLT: float = 0.5
const CHECK_EVERY: float = 0.1

var ends: Array[Node3D] = []

var _next: PackedFloat32Array = []
## Until the next flash of this end that is heard.
var _next_crack: PackedFloat32Array = []
## Host, by peer: when a wire may startle them again (seconds of `_clock`).
var _again: Dictionary[int, float] = {}
var _clock: float = 0.0
var _check_in: float = 0.0


static func create(level: Node3D, model: Node3D) -> WireSparks:
	var sparks: WireSparks = WireSparks.new()
	sparks.name = "WireSparks"
	for node: Node in model.find_children(PATTERN, "Node3D", true, false):
		sparks.ends.append(node as Node3D)
		sparks._next.append(randf_range(0.5, GAP_MAX))
		sparks._next_crack.append(randf_range(2.0, CRACK_MAX))
	level.add_child(sparks)
	return sparks


func _process(delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	for index: int in ends.size():
		_next[index] -= delta
		_next_crack[index] -= delta
		if _next[index] > 0.0:
			continue
		_next[index] = randf_range(GAP_MIN, GAP_MAX)
		if camera != null and camera.global_position.distance_to(ends[index].global_position) < SEEN:
			if _next_crack[index] > 0.0:
				flash(index)
				continue
			_next_crack[index] = randf_range(CRACK_MIN, CRACK_MAX)
			crack(index)


## The flash, the sparks and the sound of one end.
func crack(index: int) -> void:
	flash(index)
	AiSfx.play_at(self, "wire_spark", ends[index].global_position, -3.0, HEARD)


## The flash and the sparks alone.
func flash(index: int) -> void:
	var at: Vector3 = ends[index].global_position
	Vfx.burst(self, at, COLOUR, 16, 3.6, 0.028, 9.0, 0.8)
	Vfx.burst(self, at, EMBERS, 10, 2.2, 0.024, 9.0, 1.1)
	Vfx.flash(self, at + Vector3.UP * 0.2, COLOUR, randf_range(1.8, 3.2), 10.0, randf_range(0.12, 0.3))


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	_clock += delta
	_check_in -= delta
	if _check_in > 0.0:
		return
	_check_in = CHECK_EVERY
	for player: Player in Graybox.players(get_tree()):
		var peer: int = player.get_multiplayer_authority()
		if player.is_dead or player.vehicle != null or _clock < _again.get(peer, 0.0):
			continue
		var touched: int = end_at(player.global_position)
		if touched >= 0:
			_again[peer] = _clock + AGAIN_AFTER
			_startle(player, peer, touched)


## The wire end that touches a body standing there, -1 when none does.
func end_at(feet: Vector3) -> int:
	for index: int in ends.size():
		var at: Vector3 = ends[index].global_position
		if at.distance_to(Geometry3D.get_closest_point_to_segment(at, feet, feet + Vector3.UP * BODY)) < TOUCH:
			return index
	return -1


func _startle(player: Player, peer: int, index: int) -> void:
	var away: Vector3 = (player.global_position - ends[index].global_position) * Vector3(1.0, 0.0, 1.0)
	away = away.normalized() if away.length() > 0.05 else player.global_basis.z
	player.knock.rpc_id(peer, away * PUSH, 0.0)
	if StressDirector.current != null:
		StressDirector.current.add_stress(peer, FEAR)
	_apply_startled.rpc(peer, index)


@rpc("authority", "call_local", "reliable")
func _apply_startled(peer: int, index: int) -> void:
	if index < 0 or index >= ends.size():
		return
	crack(index)
	for player: Player in Graybox.players(get_tree()):
		if player.get_multiplayer_authority() == peer and player.is_multiplayer_authority():
			player.shake(JOLT)
