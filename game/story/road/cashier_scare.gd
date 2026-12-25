class_name CashierScare
extends Node
## The cashier catches them (after the artist's `cashier_scare.gd` of map set v15): nobody at the till, somebody makes for
## the door with the tape, and the door of the toilet flies open. He is at the exit in half a second, black as a clot of
## the dark; the lamps sag, the door slams. Then his real look comes through. After the talk he goes behind the counter.
## The host says when (RiversideStory); every peer plays the same scene by the seconds since then, and whoever joins later
## is told both. The doors and the players are moved by the host only.

## Host: he stands in the way (the scream), his look is back, he is behind the counter.
signal blocked
signal revealed
signal at_counter

enum State { AWAY, CAUGHT, WALKING, AT_COUNTER }

const BLACK: Shader = preload("res://game/story/road/cashier_black.gdshader")
const PUFF: Texture2D = preload("res://assets/weather/textures/tex_fog_puff.png")
const SLAM_SOUND: String = "res://assets/audio/map_v15/door_slam.wav"
## His way out of the toilet and round the end of the counter (model coordinates, the artist's markers).
const RUN: PackedVector3Array = [
	Vector3(1572.63, 9.19, -105.55), Vector3(1572.4, 9.19, -104.01), Vector3(1577.05, 9.19, -103.32),
	Vector3(1576.45, 9.19, -99.32), Vector3(1576.8, 9.19, -98.61),
]
const WALK: PackedVector3Array = [
	Vector3(1576.8, 9.19, -98.61), Vector3(1576.45, 9.19, -99.32), Vector3(1577.05, 9.19, -103.0), Vector3(1579.5, 9.19, -103.05),
	Vector3(1581.6, 9.19, -102.95), Vector3(1582.83, 9.19, -102.76), Vector3(1582.95, 9.19, -101.18),
]
## The STAFF ONLY gate at the end of the counter gives way to him alone: it swings to the staff's side while he is this
## near its line (metres along his way before and after it), so far (radians). What holds the players back stays shut.
const GATE: String = "azs_gate_staff"
const GATE_BEFORE: float = 1.1
const GATE_AFTER: float = 1.3
const GATE_SWING: float = 0.45
const GATE_ANGLE: float = deg_to_rad(-95.0)
## He stands in the door with his face to this point; whoever stood where he comes is put there.
const INSIDE: Vector3 = Vector3(1577.0, 9.19, -99.94)
const RUN_SPEED: float = 15.0
const WALK_SPEED: float = 1.7
const HOLD_BLACK: float = 1.3
const REVEAL_SECONDS: float = 2.6
## The lamps of the station: how much is left of them, and how long they take to come back.
const DIM: float = 0.12
const DIM_BACK: float = 1.4
const LAMPS: String = "light_u_azs_*"
const PERSONAL: float = 0.95
const SHAKE_REACH: float = 25.0

var state: State = State.AWAY
## Seconds in the state.
var clock: float = 0.0

var _cashier: CashierNpc
var _station: Node3D
var _shop_door: Door
var _wc_door: Door
var _narrator: StoryNarrator
var _gate: Node3D
var _gate_from: Basis
## The metres of his way to the counter at which he goes through the gate.
var _gate_along: float = 0.0
var _run: PackedVector3Array
var _walk: PackedVector3Array
var _mist: CPUParticles3D
## Each surface of his model: [mesh, surface, its own look, the black one].
var _skins: Array[Array] = []
var _lamps: Dictionary[Light3D, float] = {}
var _is_black: bool = false
## Host: who made for the door with unpaid things: they are brought back in, however far they have got.
var _caught: Array[Player] = []
## What has been done once in this state (the slam, the end of it).
var _done: int = 0


static func create(level: Node, station: Node3D, cashier: CashierNpc, narrator: StoryNarrator, shop_door: Door, wc_door: Door) -> CashierScare:
	var scare: CashierScare = CashierScare.new()
	scare.name = "CashierScare"
	scare._station = station
	scare._cashier = cashier
	scare._narrator = narrator
	scare._shop_door = shop_door
	scare._wc_door = wc_door
	level.add_child(scare)
	return scare


func _ready() -> void:
	for point: Vector3 in RUN:
		_run.append(_station.to_global(point))
	for point: Vector3 in WALK:
		_walk.append(_station.to_global(point))
	_walk.append(_cashier.counter_floor())
	_take_gate()
	for node: Node in _station.find_children(LAMPS, "", true, false):
		for lamp: Node in node.find_children("*", "Light3D", true, false):
			_lamps[lamp as Light3D] = (lamp as Light3D).light_energy
	_prepare_black()
	_mist = _make_mist()
	_cashier.figure.add_child(_mist)
	_cashier.leave_counter(false)
	multiplayer.peer_connected.connect(_on_peer)


## The gate's picture swings; its collision is left where it stands.
func _take_gate() -> void:
	_gate = _station.find_child(GATE, true, false) as Node3D
	if _gate == null:
		push_error("CashierScare: no '%s' in the map" % GATE)
		return
	_gate_from = _gate.basis
	_gate_along = PathWalker.project(_walk, _gate.global_position)
	for body: Node in _gate.find_children("*", "StaticBody3D", true, false):
		var at: Transform3D = (body as Node3D).global_transform
		body.get_parent().remove_child(body)
		body.name = GATE + "_holds"
		_gate.get_parent().add_child(body, true)
		(body as Node3D).global_transform = at


## How far the gate is open (0 to 1) when he has come so many metres.
func gate_share(metres: float) -> float:
	var opens: float = smoothstep(_gate_along - GATE_BEFORE, _gate_along - GATE_BEFORE + GATE_SWING, metres)
	return opens * (1.0 - smoothstep(_gate_along + GATE_AFTER - GATE_SWING, _gate_along + GATE_AFTER, metres))


func _swing_gate(share: float) -> void:
	if _gate != null:
		_gate.basis = Basis(Vector3.UP, GATE_ANGLE * share) * _gate_from


# ---- the host ---------------------------------------------------------------------------------------------

## Host: out he comes, for these players.
func catch_them(runners: Array[Player] = []) -> void:
	if not multiplayer.is_server() or state != State.AWAY:
		return
	_caught = runners
	_shop_door.lock(true)
	_wc_door.lock(false)
	_wc_door.swing(true, _run[0], Door.SLAM_SECONDS)
	_narrator.cue(SLAM_SOUND, _run[1], 5.0, 1.0, 60.0)
	_apply_state.rpc(int(State.CAUGHT), 0.0)


## Host: he goes to the till.
func walk_to_counter() -> void:
	if multiplayer.is_server() and state == State.CAUGHT:
		_apply_state.rpc(int(State.WALKING), 0.0)


## Host: all this is over (a saved game): he stands behind the counter and both doors are free.
func skip() -> void:
	if not multiplayer.is_server():
		return
	_shop_door.lock(false)
	_wc_door.lock(false)
	_apply_state.rpc(int(State.AT_COUNTER), 0.0)


func _on_peer(peer_id: int) -> void:
	if multiplayer.is_server() and state != State.AWAY:
		_apply_state.rpc_id(peer_id, int(state), clock)


# ---- every peer -------------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_state(next: int, seconds: float) -> void:
	state = next as State
	clock = seconds
	_done = 0
	if state == State.AT_COUNTER:
		_paint(false)
		_cashier.return_to_counter()
		_swing_gate(0.0)
		return
	_cashier.leave_counter(true)
	if state == State.CAUGHT:
		_shake(0.35, _run[0])
	_show()


static func run_seconds() -> float:
	return PathWalker.length(RUN) / RUN_SPEED


func _physics_process(delta: float) -> void:
	if state == State.AWAY or state == State.AT_COUNTER:
		return
	clock += delta
	_show()


func _show() -> void:
	match state:
		State.CAUGHT:
			_show_caught()
		State.WALKING:
			_show_walking()


func _show_caught() -> void:
	var arrives: float = run_seconds()
	var is_running: bool = clock < arrives
	var at: Vector3 = PathWalker.point_at(_run, minf(clock, arrives) * RUN_SPEED)
	var facing: Vector3 = PathWalker.heading_at(_run, clock * RUN_SPEED) if is_running else _station.to_global(INSIDE) - at
	_cashier.place_figure(at, facing, CashierNpc.CLIP_WALK if is_running else CashierNpc.CLIP_IDLE, 3.0 if is_running else 1.0)
	# The lamps: down at once, back after he has stopped.
	var light: float = lerpf(DIM, 1.0, clampf((clock - arrives) / DIM_BACK, 0.0, 1.0))
	for lamp: Light3D in _lamps:
		lamp.light_energy = _lamps[lamp] * light
	var reveal: float = clampf((clock - arrives - HOLD_BLACK) / REVEAL_SECONDS, 0.0, 1.0)
	_paint(reveal < 1.0)
	for skin: Array in _skins:
		(skin[3] as ShaderMaterial).set_shader_parameter(&"reveal", reveal)
	_mist.emitting = reveal < 0.45
	if _done == 0 and not is_running:
		_done = 1
		_shake(0.45, at)
		if multiplayer.is_server():
			_stop_them(at)
			blocked.emit()
	if _done == 1 and reveal >= 1.0:
		_done = 2
		if multiplayer.is_server():
			revealed.emit()


## Host: he is in the way: the door falls shut behind him and nobody is left standing inside him or behind his back.
func _stop_them(at: Vector3) -> void:
	_shop_door.swing(false, at, Door.SLAM_SECONDS)
	_narrator.cue(SLAM_SOUND, at, 4.0, 1.0, 60.0)
	var number: int = 0
	for player: Player in Graybox.players(get_tree()):
		var local: Vector3 = _station.to_local(player.global_position)
		var near: bool = Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length() < PERSONAL
		var in_the_door: bool = Vector2(local.x - RUN[4].x, local.z - RUN[4].z).length() < 1.3 and local.z > RUN[4].z
		var ran_out: bool = _caught.has(player) and local.z > RUN[4].z
		if near or in_the_door or ran_out:
			TeamPatience.bring(player, _station.to_global(INSIDE + Vector3(0.5 * number, 0.1, -0.3)), PathWalker.yaw_of(player.global_position - at))
			number += 1


func _show_walking() -> void:
	_paint(false)
	_mist.emitting = false
	var length: float = PathWalker.length(_walk)
	var metres: float = clock * WALK_SPEED
	if metres >= length:
		if multiplayer.is_server():
			_apply_state.rpc(int(State.AT_COUNTER), 0.0)
			at_counter.emit()
		return
	_swing_gate(gate_share(metres))
	_cashier.place_figure(PathWalker.point_at(_walk, metres), PathWalker.heading_at(_walk, metres), CashierNpc.CLIP_WALK, 1.0)


func _prepare_black() -> void:
	for node: Node in _cashier.figure.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		for surface: int in mesh.mesh.get_surface_count():
			var own: Material = mesh.get_surface_override_material(surface)
			var black: ShaderMaterial = ShaderMaterial.new()
			black.shader = BLACK
			var plain: StandardMaterial3D = mesh.get_active_material(surface) as StandardMaterial3D
			if plain != null:
				black.set_shader_parameter(&"albedo_tex", plain.albedo_texture)
				black.set_shader_parameter(&"tint", plain.albedo_color)
			var skin: ShaderMaterial = mesh.get_active_material(surface) as ShaderMaterial
			if skin != null:
				black.set_shader_parameter(&"albedo_tex", skin.get_shader_parameter(&"albedo_tex"))
				black.set_shader_parameter(&"tint", skin.get_shader_parameter(&"albedo"))
			_skins.append([mesh, surface, own, black])


func _paint(on: bool) -> void:
	if on == _is_black:
		return
	_is_black = on
	for skin: Array in _skins:
		(skin[0] as MeshInstance3D).set_surface_override_material(int(skin[1]), (skin[3] if on else skin[2]) as Material)


func _make_mist() -> CPUParticles3D:
	var mist: CPUParticles3D = CPUParticles3D.new()
	mist.name = "Mist"
	mist.emitting = false
	mist.amount = 46
	mist.lifetime = 0.9
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	mist.emission_box_extents = Vector3(0.3, 0.85, 0.25)
	mist.gravity = Vector3(0.0, 0.8, 0.0)
	mist.initial_velocity_max = 0.5
	mist.spread = 180.0
	mist.scale_amount_min = 0.5
	mist.scale_amount_max = 1.2
	var fade: Gradient = Gradient.new()
	fade.set_color(0, Color(0.0, 0.0, 0.0, 0.75))
	fade.set_color(1, Color(0.0, 0.0, 0.0, 0.0))
	mist.color_ramp = fade
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.55, 0.55)
	var look: StandardMaterial3D = StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.vertex_color_use_as_albedo = true
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	look.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	look.albedo_texture = PUFF
	quad.material = look
	mist.mesh = quad
	mist.position.y = 0.95
	return mist


func _shake(amount: float, at: Vector3) -> void:
	for player: Player in Graybox.players(get_tree()):
		if player.is_multiplayer_authority():
			player.shake(amount * clampf(1.0 - player.global_position.distance_to(at) / SHAKE_REACH, 0.0, 1.0))
