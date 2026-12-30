class_name DenLurk
extends Node3D
## The farmer waits in his den. He has left the key where they will come for it, has put out the lamp, and sits on a chair in the corner, in the dark,
## behind an old blanket. What tells of him: the lamp is still warm and ticks as it cools, there is tobacco smoke in the light of a
## torch, and a chair where none has any business to be. The host sends him there by his own ways and never puts him there; while he sits he
## lets them come (`FarmsteadFarmer.is_lurking`). Every peer shows him so.

enum Step { OFF, SITS, MATCH, UP }

## The corner; the way he faces there; the blanket before it.
const SEAT: Vector3 = Vector3(29.35, -3.0, -55.8)
const FACES: Vector3 = Vector3(-0.85, 0.0, -0.52)
const BLANKET: Array[Vector3] = [Vector3(28.52, -0.75, -55.05), Vector3(28.52, -0.75, -56.1)]
const BLANKET_LONG: float = 1.75
const LAMP: String = "light_d_den_lantern_flicker"
const LAMP_AT: Vector3 = Vector3(26.8, -1.35, -58.4)
## An errand of his ends 0.7 m before its goal; from there he lets himself down onto the chair.
const SITS_AT: float = 0.95
## Bent over his knees, his face under the brim; the flame before it.
const BOWS: float = 0.42
const BOWS_TO_THEM: float = 1.0
## Getting up he comes on so far, but no nearer to them than this; his lantern is turned low.
const COMES_ON: float = 1.5
const KEEPS_OFF: float = 1.15
## So long he hangs over them before he straightens up.
const HANGS_FOR: float = 0.95
const HANGS_AT: float = 0.52
const LANTERN_LOW: float = 0.72
const FLAME_BEFORE: float = 0.34
const FLAME_UNDER: float = 0.2
const FLAME_COLOUR: Color = Color(1.0, 0.62, 0.24)
## The lamp ticks as it cools: how long, how often (seconds), how far it is heard.
const COOLS_FOR: float = 70.0
const TICKS: Vector2 = Vector2(0.9, 3.4)
const TICK_REACH: float = 7.0
## Host: a torch on him from so near, so well aimed (cosine), for so long; or somebody who all but stumbles over him.
const SEEN_WITHIN: float = 6.5
const SEEN_AHEAD: float = 0.9
const SEEN_FOR: float = 0.45
const TOUCHES: float = 1.25

var farmer: FarmsteadFarmer
var step: Step = Step.OFF

var _lamp: Node3D
var _smoke: CPUParticles3D
var _flame: MeshInstance3D
var _flame_light: OmniLight3D
var _wanted: bool = false
var _waited: float = 0.0
var _seen_for: float = 0.0
var _warm_for: float = 0.0
var _tick_in: float = 0.0
## Since the last step.
var _burns_for: float = 0.0
var _looks_at: Vector3 = Vector3.INF


static func create(level: Node3D, farm: Node3D, who: FarmsteadFarmer) -> DenLurk:
	var made: DenLurk = DenLurk.new()
	made.name = "DenLurk"
	made.farmer = who
	made._lamp = farm.find_child(LAMP, true, false) as Node3D
	level.add_child(made)
	return made


func _ready() -> void:
	multiplayer.peer_connected.connect(_send_state)
	_build_corner()
	_smoke = Vfx.smoke(self, Color(0.6, 0.58, 0.54, 0.22), 9, 0.035)
	# Seen only where a light falls on it.
	var puff: QuadMesh = _smoke.mesh as QuadMesh
	var lit: BaseMaterial3D = (puff.material as BaseMaterial3D).duplicate()
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	puff.material = lit
	_smoke.position = SEAT + Vector3(-0.3, 1.0, -0.25)
	_smoke.lifetime = 5.0
	_smoke.initial_velocity_min = 0.05
	_smoke.initial_velocity_max = 0.16
	_smoke.gravity = Vector3(-0.05, 0.03, -0.03)
	_flame = FarmThings.box(self, Vector3(0.014, 0.045, 0.014), Vector3.ZERO, FLAME_COLOUR)
	var burns: StandardMaterial3D = StandardMaterial3D.new()
	burns.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	burns.albedo_color = Color(1.0, 0.86, 0.5)
	_flame.material_override = burns
	_flame.visible = false
	_flame_light = OmniLight3D.new()
	_flame_light.light_color = FLAME_COLOUR
	_flame_light.omni_range = 1.7
	_flame_light.visible = false
	add_child(_flame_light)


## His chair, low and heavy, a tin for the ends of his cigarettes, and the blanket.
func _build_corner() -> void:
	var chair: Node3D = Node3D.new()
	chair.name = "Chair"
	chair.position = SEAT
	chair.rotation.y = atan2(-FACES.x, -FACES.z)
	add_child(chair)
	var wood: Color = Color(0.2, 0.14, 0.09)
	FarmThings.box(chair, Vector3(0.62, 0.05, 0.56), Vector3(0.0, 0.66, 0.1), wood)
	FarmThings.box(chair, Vector3(0.62, 0.62, 0.05), Vector3(0.0, 1.08, 0.38), wood)
	for x: float in [-0.27, 0.27]:
		for z: float in [-0.13, 0.34]:
			FarmThings.box(chair, Vector3(0.06, 0.66, 0.06), Vector3(x, 0.33, z), wood)
	FarmThings.drum(chair, 0.05, 0.08, Vector3(-0.52, 0.0, -0.1), Color(0.32, 0.3, 0.28))
	var blanket: HideCover = HideCover.hang_cloth(BLANKET[0], BLANKET[1], BLANKET_LONG)
	add_child(blanket)


func is_on() -> bool:
	return step != Step.OFF


## Where he is to be: on his chair, or a step and a half on from it, towards whom he looks at.
func seat() -> Vector3:
	return SEAT + faces() * clampf(_gap() - KEEPS_OFF, 0.0, COMES_ON) if step == Step.UP else SEAT


func faces() -> Vector3:
	return ((_looks_at - SEAT) * Vector3(1.0, 0.0, 1.0)).normalized() if _gap() > 0.3 and step != Step.SITS else FACES.normalized()


func _gap() -> float:
	return ((_looks_at - SEAT) * Vector3(1.0, 0.0, 1.0)).length() if _looks_at.is_finite() else 0.0


# ---- the host --------------------------------------------------------------------------------------------------------

## He is on his way there, or sits there.
func is_wanted() -> bool:
	return _wanted


func go_there() -> void:
	_wanted = true
	_waited = 0.0
	_seen_for = 0.0


## False: he has had enough of it.
func tick(delta: float) -> bool:
	_waited += delta
	if step == Step.SITS and farmer.state != Zorka.State.PATROL:
		# A flare, or somebody with a stone: it is no secret any more.
		return false
	if step == Step.OFF:
		if ((SEAT - farmer.global_position) * Vector3(1.0, 0.0, 1.0)).length() <= SITS_AT and farmer.state == Zorka.State.PATROL:
			farmer.drop_errand()
			_apply_step.rpc(Step.SITS)
		else:
			farmer.check_cage(SEAT, 2.0)
	return _waited < FarmScareRules.NUMBERS[&"match_waits"]


func stop() -> void:
	_wanted = false
	if is_inside_tree() and multiplayer.is_server() and step != Step.OFF:
		_apply_step.rpc(Step.OFF)


## Host: whoever has him in the light of a torch, or before his knees.
func who_sees_him(team: Array[Player], delta: float) -> Player:
	if step != Step.SITS:
		return null
	var at: Vector3 = SEAT + Vector3.UP * 1.3
	for player: Player in team:
		var gap: float = player.global_position.distance_to(SEAT)
		if gap < TOUCHES:
			return player
		if (player.get_node(^"%Flashlight") as Flashlight).is_on and HouseSigns.sees(player, at, SEEN_WITHIN, SEEN_AHEAD):
			_seen_for += delta
			return player if _seen_for >= SEEN_FOR else null
	_seen_for = 0.0
	return null


# ---- every peer --------------------------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_step(to: Step) -> void:
	show_step(to)


## The card moves him on by its own clock, on every peer.
func show_step(to: Step) -> void:
	if to < Step.OFF or to > Step.UP:
		return
	if to == Step.SITS and step == Step.OFF:
		_warm_for = COOLS_FOR
		_tick_in = 1.0
		WorldSfx.play_at(self, "lamp_out", LAMP_AT, -8.0, 1.0, 12.0)
	step = to
	if step == Step.OFF:
		farmer.stand.give_back(self)
	else:
		farmer.stand.take(self, wish)
		_place_him()
	_burns_for = 0.0
	_smoke.emitting = step == Step.SITS
	_smoke.visible = step == Step.SITS
	if _lamp != null:
		_lamp.visible = step == Step.OFF
	_flame.visible = step == Step.MATCH
	_flame_light.visible = step == Step.MATCH
	if step != Step.UP:
		_looks_at = Vector3.INF


## On every peer, in one frame, under the torn picture: from the chair he is before them, bent down to their eyes, the lantern lit.
func leap(at: Vector3) -> void:
	show_step(Step.UP)
	_looks_at = at
	_place_him()
	farmer.pose.sit = 0.0
	# His neck is slower than his back: he starts nearly upright, or there is only the hat to be seen.
	farmer.pose.bow = 0.1
	farmer.pose.dark = LANTERN_LOW
	if multiplayer.is_server():
		farmer.global_position = Vector3(seat().x, farmer.global_position.y, seat().z)
		farmer.rotation.y = atan2(-faces().x, -faces().z)
		farmer.reset_physics_interpolation()


func look_at_them(at: Vector3) -> void:
	_looks_at = at
	_place_him()


func _place_him() -> void:
	farmer.stand.seat = seat()
	farmer.stand.faces = faces()


## `FarmsteadFarmer._pose_body`.
func wish(pose: FarmerPose) -> void:
	pose.wants_sit = 1.0 if step != Step.UP else 0.0
	pose.wants_dark = 1.0 if step != Step.UP else LANTERN_LOW
	pose.wants_bow = BOWS if step == Step.SITS else (BOWS_TO_THEM if step == Step.MATCH else (HANGS_AT if _burns_for < HANGS_FOR else 0.25))
	pose.wants_light = 0.35 if step == Step.UP else 0.0
	if _looks_at.is_finite():
		pose.look_at = _looks_at
	if step == Step.MATCH:
		pose.wants_reach = 1.0
		pose.one_hand = true
		pose.reach_to = flame_at()


## Before his face and under it.
func flame_at() -> Vector3:
	var face: Vector3 = farmer.to_global(farmer.rig().face())
	return face + faces() * FLAME_BEFORE + Vector3.DOWN * FLAME_UNDER


func _process(delta: float) -> void:
	_burns_for += delta
	if step == Step.MATCH:
		_flame.global_position = flame_at()
		_flame_light.global_position = _flame.global_position + faces() * 0.05
		# It flares, then burns small.
		_flame_light.light_energy = (0.9 + 1.6 * exp(-_burns_for * 9.0)) * (0.92 + 0.08 * sin(_burns_for * 31.0))
	if step != Step.SITS or _warm_for <= 0.0:
		return
	_warm_for -= delta
	_tick_in -= delta
	if _tick_in <= 0.0:
		_tick_in = lerpf(TICKS.y, TICKS.x, _warm_for / COOLS_FOR) * randf_range(0.7, 1.3)
		WorldSfx.play_at(self, "tag_tick", LAMP_AT, -13.0, randf_range(1.5, 1.9), TICK_REACH)


func _send_state(peer: int) -> void:
	if multiplayer.is_server() and step == Step.SITS:
		_apply_step.rpc_id(peer, step)
