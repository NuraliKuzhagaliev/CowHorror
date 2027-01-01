class_name DenLurk
extends Node3D
## The farmer waits in his den. He has left the key where they will come for it, has put out the lamp, and sits on a chair in the corner, in the dark,
## behind an old blanket. What tells of him: the lamp is still warm and ticks as it cools, there is tobacco smoke in the light of a
## torch, and a chair where none has any business to be. The host sends him there by his own ways and never puts him there; while he sits he
## lets them come (`FarmsteadFarmer.is_lurking`). Every peer shows him so.
##
## When he has got up he does not go after them at once. He holds his lantern up, watches whoever runs, and knocks on the ceiling, as slowly as one
## counts before hide and seek: ten times, a silence, and once more, for his count is always one too many. Then he comes, and the light with him. All of the
## ways out are crawls of 35 to 45 metres, and he is twice as fast in them: these seconds are what a runner lives on (measured: tools/qa, `den_run`).

enum Step { OFF, SITS, MATCH, UP, COUNTS }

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
const SOFT_BOWS: float = 0.1
const COMES_UP: float = 0.9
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
## He counts: the first knock (seconds after he has begun), one from the next, how many, the silence before the last one, and so long after that he comes.
const FIRST_KNOCK: float = 1.0
const KNOCK_EVERY: float = 1.4
const KNOCKS: int = 10
const ONE_MORE_AFTER: float = 2.4
const COMES_AFTER: float = 0.7
## His knuckles come up to the ceiling within so long, and hang so far under it in between (metres).
const KNOCK_LIFT: float = 0.22
const KNOCK_DROP: float = 0.3
const KNOCK_AT: Vector2 = Vector2(0.42, 0.5)
## The room, on the flat round its middle: whoever is in it has stayed.
const ROOM: AABB = AABB(Vector3(24.0, -3.6, -61.0), Vector3(6.9, 3.0, 10.5))
## What he sees of them while he counts, no further than this.
const WATCHES_WITHIN: float = 14.0
## Refused a scare he only lights a match, without a blow, and holds it so long before he gets up and counts: as long as the scare takes (DenMatch), so that
## a runner has the same start.
const HOLDS_FLAME: float = 3.4
const QUIET_MATCH_DB: float = -4.0
const DUST: Color = Color(0.25, 0.2, 0.15)
## Come for them he keeps his lantern lit for so long at least, and as long as he hunts.
const LIGHT_AT_LEAST: float = 2.0
## He knows which hole they went into, and follows them through it for so long.
const FOLLOWS_FOR: float = 22.0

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
## Whom he watches while he counts (a peer), and where he stands then.
var _watched: int = 0
var _stands_at: Vector3 = SEAT
var _knocked: int = 0
## Every peer: he has counted and comes with his lantern; it stays lit in the holes until the hunt is over.
var _brings_light: float = 0.0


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
		FarmThings.box(chair, Vector3(0.05, 0.16, 0.04), Vector3(x, 0.73, 0.38), wood)
		for z: float in [-0.13, 0.34]:
			FarmThings.box(chair, Vector3(0.06, 0.66, 0.06), Vector3(x, 0.33, z), wood)
	FarmThings.drum(chair, 0.05, 0.08, Vector3(-0.52, 0.0, -0.1), Color(0.32, 0.3, 0.28))
	var blanket: HideCover = HideCover.hang_cloth(BLANKET[0], BLANKET[1], BLANKET_LONG)
	add_child(blanket)


func is_on() -> bool:
	return step != Step.OFF


## Where he is to be: on his chair, or a step and a half on from it, towards whom he looks at.
func seat() -> Vector3:
	if step == Step.COUNTS:
		return _stands_at
	return SEAT + faces() * clampf(_gap() - KEEPS_OFF, 0.0, COMES_ON) if step == Step.UP else SEAT


func faces() -> Vector3:
	if step == Step.COUNTS:
		var to: Vector3 = (_looks_at - _stands_at) * Vector3(1.0, 0.0, 1.0)
		return to.normalized() if _looks_at.is_finite() and to.length() > 0.3 else FACES.normalized()
	return ((_looks_at - SEAT) * Vector3(1.0, 0.0, 1.0)).normalized() if _gap() > 0.3 and step != Step.SITS else FACES.normalized()


func _gap() -> float:
	return ((_looks_at - SEAT) * Vector3(1.0, 0.0, 1.0)).length() if _looks_at.is_finite() else 0.0


# ---- the host --------------------------------------------------------------------------------------------------------

## He is on his way there, or sits there.
func is_wanted() -> bool:
	return _wanted


func go_there() -> void:
	_wanted = true
	farmer.stand.is_awaited = true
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
			_apply_step.rpc(Step.SITS, 0, 0.0)
		else:
			farmer.check_cage(SEAT, 2.0)
	# Nobody hears him get up beside them in the dark: with somebody in the room he sits on.
	return _waited < FarmScareRules.NUMBERS[&"match_waits"] or step == Step.SITS and nearest_in_room() != null


func stop() -> void:
	_wanted = false
	farmer.stand.is_awaited = false
	if is_inside_tree() and multiplayer.is_server() and step != Step.OFF:
		_apply_step.rpc(Step.OFF, 0, 0.0)


## Host: whoever has him in the light of a torch, or before his knees.
func who_sees_him(team: Array[Player], delta: float) -> Player:
	if step != Step.SITS:
		return null
	var at: Vector3 = SEAT + Vector3.UP * 1.3
	for player: Player in team:
		var gap: float = player.global_position.distance_to(SEAT)
		if gap < TOUCHES:
			return player
		if (player.get_node(^"%Flashlight") as Flashlight).is_on and InSight.sees(player, at, SEEN_WITHIN, SEEN_AHEAD):
			_seen_for += delta
			return player if _seen_for >= SEEN_FOR else null
	_seen_for = 0.0
	return null


## Host: he lights a match for himself and nothing strikes; what comes after it is the same.
func light_up(player: Player) -> void:
	_apply_step.rpc(Step.MATCH, player.get_multiplayer_authority(), 0.0)


## Host: from now on he counts. `peer`: whom he watches.
func count(peer: int) -> void:
	if not is_inside_tree() or not farmer.is_inside_tree():
		return
	_apply_step.rpc(Step.COUNTS, peer, 0.0)


## He is up, or about to be, and no scare of the director's any more.
func is_counting() -> bool:
	return step == Step.COUNTS


## Host, while he counts (or holds his match, refused). False: he is done, or something has put an end to it.
func count_on() -> bool:
	if farmer.state != Zorka.State.PATROL:
		return false
	if step == Step.MATCH and _burns_for >= HOLDS_FLAME:
		count(_watched)
	if step != Step.COUNTS or _burns_for < count_seconds():
		return true
	_come_for_them()
	return false


## Seconds after he has begun: each knock, the last of them the one too many.
static func knock_at(index: int) -> float:
	return FIRST_KNOCK + index * KNOCK_EVERY + (ONE_MORE_AFTER - KNOCK_EVERY if index >= KNOCKS else 0.0)


static func count_seconds() -> float:
	return knock_at(KNOCKS) + COMES_AFTER


static func is_in_room(at: Vector3) -> bool:
	return ROOM.has_point(at)


func nearest_in_room() -> Player:
	var best: Player = null
	for player: Player in Graybox.players(get_tree()):
		if is_in_room(player.global_position) and (best == null or player.global_position.distance_to(SEAT) < best.global_position.distance_to(SEAT)):
			best = player
	return best


## Host: whoever has stayed is his at once, also in a hiding place he saw them go into; else he goes after the one he watched, else after the nearest of those
## down here. With nobody left he goes on with his round.
func _come_for_them() -> void:
	var saw_them_last: Vector3 = _looks_at
	var hider: Player = null
	var prey: Player = null
	for player: Player in Graybox.players(get_tree()):
		if not farmer.may_take(player):
			continue
		var is_here: bool = is_in_room(player.global_position)
		if player.hiding.is_hidden():
			if is_here and player.hiding.was_seen_by(farmer.get_instance_id()):
				hider = player
			continue
		if prey == null or _rank(player) < _rank(prey):
			prey = player
	stop()
	if hider != null and (prey == null or not is_in_room(prey.global_position)):
		farmer.go_to_spot(hider.hiding.spot)
	elif prey != null and _rank(prey) < 3000.0:
		farmer.go_for(prey, FOLLOWS_FOR)
	elif saw_them_last.is_finite() and prey == null:
		# Hidden, all of them: he looks where he has seen the last one go.
		farmer.investigate(Vector3(saw_them_last.x, SEAT.y, saw_them_last.z))


## The smaller, the sooner he goes for them: here, then the watched one, then those underground, then nobody.
func _rank(player: Player) -> float:
	var gap: float = player.global_position.distance_to(farmer.global_position)
	if is_in_room(player.global_position):
		return gap
	if player.get_multiplayer_authority() == _watched:
		return 1000.0 + gap
	return (2000.0 if player.global_position.y < UndergroundRules.BELOW else 3000.0) + gap


# ---- every peer --------------------------------------------------------------------------------------------------------

## `peer`: whom he watches; `since`: he has been at it for so long (for whoever comes late).
@rpc("authority", "call_local", "reliable")
func _apply_step(to: Step, peer: int, since: float) -> void:
	if peer != 0:
		_watched = peer
	show_step(to)
	if to == Step.MATCH:
		FarmScareSounds.hit(ScareKit.of(get_parent()), "match", SEAT + Vector3.UP * 1.4, QUIET_MATCH_DB, 18.0)
	if is_finite(since) and since > 0.0:
		_burns_for = since
		_knocked = _knocks_until(since)


## The card moves him on by its own clock, on every peer.
func show_step(to: Step) -> void:
	if to < Step.OFF or to > Step.COUNTS:
		return
	if to == Step.SITS and step == Step.OFF:
		_warm_for = COOLS_FOR
		_tick_in = 1.0
		WorldSfx.play_at(self, "lamp_out", LAMP_AT, -8.0, 1.0, 12.0)
	if to == Step.COUNTS:
		_stands_at = seat() if step == Step.UP else SEAT + faces() * clampf(_gap() - KEEPS_OFF, 0.0, COMES_ON * 0.6)
		_knocked = 0
	_brings_light = LIGHT_AT_LEAST if to == Step.OFF and step == Step.COUNTS else 0.0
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
	if step < Step.UP:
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
	if step == Step.COUNTS:
		_wish_to_count(pose)
		return
	pose.wants_sit = 1.0 if step != Step.UP else 0.0
	pose.wants_dark = 1.0 if step != Step.UP else LANTERN_LOW
	pose.wants_bow = BOWS if step == Step.SITS else (BOWS_TO_THEM if step == Step.MATCH else (HANGS_AT if _burns_for < HANGS_FOR else 0.25))
	if ScareKit.is_soft() and step != Step.SITS:
		# He does not come down to their eyes.
		pose.wants_bow = SOFT_BOWS
	pose.wants_light = 0.35 if step == Step.UP else 0.0
	if _looks_at.is_finite():
		pose.look_at = _looks_at
	if step == Step.MATCH:
		pose.wants_reach = 1.0
		pose.one_hand = true
		pose.reach_to = flame_at()


## Upright as far as the ceiling lets him, his lantern up, his left hand over his head; only his face goes after them.
func _wish_to_count(pose: FarmerPose) -> void:
	pose.wants_light = 1.0
	pose.wants_bow = 0.1
	pose.look_at = _looks_at
	pose.wants_reach = 1.0
	pose.one_hand = true
	pose.reach_to = knuckles_at() + Vector3.DOWN * KNOCK_DROP * (1.0 - _lifted(_burns_for))


## 1 while his knuckles are at the ceiling, 0 between two knocks.
static func _lifted(clock: float) -> float:
	var nearest: float = INF
	for index: int in KNOCKS + 1:
		nearest = minf(nearest, absf(clock - knock_at(index)))
	return 1.0 - smoothstep(0.0, KNOCK_LIFT, nearest)


static func _knocks_until(clock: float) -> int:
	var heard: int = 0
	while heard <= KNOCKS and knock_at(heard) <= clock:
		heard += 1
	return heard


## Where his left hand meets the ceiling.
func knuckles_at() -> Vector3:
	var ahead: Vector3 = -farmer.global_basis.z
	var at: Vector3 = farmer.global_position + ahead * KNOCK_AT.x + ahead.cross(Vector3.UP) * -KNOCK_AT.y
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.2, at + Vector3.UP * 3.0, 1, [farmer.get_rid()])
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(ray)
	at.y = (hit["position"] as Vector3).y if not hit.is_empty() else farmer.global_position.y + 2.0
	return at


## Every peer: his eyes stay on the one who runs; where he saw the last of them he goes on looking: at the hole they are in.
func _watch_them() -> void:
	var from: Vector3 = farmer.to_global(farmer.rig().face())
	var best: Player = null
	for player: Player in Graybox.players(get_tree()):
		if player.hiding.is_hidden() or player.global_position.distance_to(from) > WATCHES_WITHIN or not _sees(from, player):
			continue
		var is_him: bool = player.get_multiplayer_authority() == _watched
		if best == null or is_him or best.get_multiplayer_authority() != _watched and player.global_position.distance_to(from) < best.global_position.distance_to(from):
			best = player
	if best != null:
		look_at_them(best.view_transform().origin)


func _sees(from: Vector3, player: Player) -> bool:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, player.view_transform().origin, 1, [farmer.get_rid(), player.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## Every peer: knuckles on the ceiling. Dust comes down, and it is heard through the holes as far as anybody can have got.
func _knock(is_last: bool) -> void:
	var at: Vector3 = knuckles_at()
	if ScareKit.of(get_parent()).own() != null:
		ScareKit.of(get_parent()).hush(0.6, KNOCK_EVERY + ONE_MORE_AFTER, 5.0)
	farmer.throat.knock(at, is_last)
	Vfx.burst(self, at + Vector3.DOWN * 0.04, DUST, 12, 0.5, 0.014, 3.0, 1.1)


## In the soft mode this machine sees him no nearer than any other face of a scare: still by his chair, and only while he counts he is where he stands.
func _keep_off(delta: float) -> void:
	var rig: GiantRig = farmer.rig()
	if step == Step.UP and ScareKit.is_soft():
		var came: float = (seat() - SEAT).length()
		rig.stands_back = clampf(ScareKit.stand_off(KEEPS_OFF) - (_gap() - came), 0.0, came)
	elif rig.stands_back > 0.0:
		rig.stands_back = move_toward(rig.stands_back, 0.0, COMES_UP * delta)


func _process_count(delta: float) -> void:
	_keep_off(delta)
	if step == Step.COUNTS:
		_watch_them()
		if _knocked <= KNOCKS and _burns_for >= knock_at(_knocked):
			_knocked += 1
			_knock(_knocked > KNOCKS)
	if _brings_light > 0.0:
		_brings_light = LIGHT_AT_LEAST if farmer.is_hunting() else _brings_light - delta
	farmer.rig().keeps_light = _brings_light > 0.0


## Before his face and under it.
func flame_at() -> Vector3:
	var face: Vector3 = farmer.to_global(farmer.rig().face())
	return face + faces() * FLAME_BEFORE + Vector3.DOWN * FLAME_UNDER


func _process(delta: float) -> void:
	_burns_for += delta
	_process_count(delta)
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
	if multiplayer.is_server() and step in [Step.SITS, Step.COUNTS]:
		_apply_step.rpc_id(peer, step, _watched, _burns_for)
