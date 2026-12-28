class_name VisitShow
extends Node
## Every peer: what is seen and heard of the farmer at a hiding place (`HideVisit`, which only the host has), and what the
## one in there feels: the own breath that he may hear, the heart that grows loud over a held one, the dark at the edges.

## How often the others are told how sure he is (seconds).
const DOUBT_EVERY: float = 0.2
const FEEL_WITHIN: float = 6.0
const BEFORE_IT: float = 1.4
## The lantern on the way there, before the gap, and at the face in there. Nearly sure he lets it hang: his face comes to
## the gap with the light under it.
const LIGHT_NEAR: float = 0.3
const LIGHT_AT_GAP: float = 0.5
const LIGHT_UNDER: float = 0.12
const LIGHT_AT_FACE: float = 0.8
## His face is this far outside the place, when he listens and when he looks for the eyes in there; listening it is so much
## higher than they are.
const FACE_OUT: Vector2 = Vector2(0.5, 0.22)
## Upright before the doors he and his lantern keep this far off them.
const STANDS_OUT: float = 1.0
const LISTENS_ABOVE: float = 0.38
## The way he bends to listen; his ear is so far beside where his face was.
const BEND_LISTENS: float = 0.75
const EAR_ASIDE: float = 1.6
const BEND_LEAVES: float = 0.15
## His hand on the door, off the middle of the gap.
const HAND_UNDER_EYES: float = 0.3
const HAND_OUT: float = 0.14
const HAND_ASIDE: float = -0.02
## His eyes are so far under the top of him.
const EYES_UNDER: float = 0.3
## A finger's width: so much further the door gives under his hand (a share of its way).
const DOOR_GIVES: float = 0.05
## The dark at the edges of the own view (`HideController.strain`): he is there, he is nearly sure, the breath is held.
const STRAIN_THERE: float = 0.1
const STRAIN_SURE: float = 0.1
const STRAIN_HELD: float = 0.15
const STRAIN_RATE: float = 0.35
## Beats a minute and loudness (dB) of the own heart: he is there; the breath held for as long as it goes.
const HEART: AudioStream = preload("res://assets/audio/sfx/heart_close.wav")
const BEAT: Vector2 = Vector2(82.0, 148.0)
const HEART_DB: Vector2 = Vector2(-20.0, -3.0)
const HELD_FULL: float = 4.0

var farmer: FarmsteadFarmer
var step: HideVisit.Step = HideVisit.Step.NONE
var spot: HideSpot
var doubt: float = 0.0
## Seconds since he began with this step.
var clock: float = 0.0

var _seconds: float = 0.0
var _send_in: float = 0.0
var _heart: AudioStreamPlayer
var _beat_in: float = 0.0
var _held_for: float = 0.0
var _feels: Player


func _ready() -> void:
	_heart = AudioStreamPlayer.new()
	_heart.name = "Heart"
	_heart.stream = HEART
	_heart.bus = Settings.BUS_SFX
	add_child(_heart)
	multiplayer.peer_connected.connect(_send_state)


func _exit_tree() -> void:
	_stop_feeling()


func is_on() -> bool:
	return step != HideVisit.Step.NONE and is_instance_valid(spot)


## He is before the place already: what he looks into is no ceiling that he would have to stoop under.
func is_before_it() -> bool:
	return is_on() and (step != HideVisit.Step.COME or farmer.global_position.distance_to(spot.exit_position()) <= BEFORE_IT)


## He stands before it and hears every breath: he makes no sound of his own but the one that is part of it.
func is_hushed() -> bool:
	return is_on() and step != HideVisit.Step.COME and step != HideVisit.Step.LEAVE


# ---- the host tells --------------------------------------------------------------------------------------------------

func tell(next: HideVisit.Step, seconds: float, place: HideSpot) -> void:
	var path: NodePath = farmer.get_parent().get_path_to(place) if is_instance_valid(place) else NodePath()
	_apply_step.rpc(int(next), seconds, path)


## Host, every tick of a visit.
func tell_doubt(now: float, delta: float) -> void:
	_send_in -= delta
	if _send_in <= 0.0:
		_send_in = DOUBT_EVERY
		_apply_doubt.rpc(now)


@rpc("authority", "call_local", "reliable")
func _apply_step(next: int, seconds: float, path: NodePath) -> void:
	var place: HideSpot = farmer.get_parent().get_node_or_null(path) as HideSpot if not path.is_empty() else null
	if place == null or next <= int(HideVisit.Step.NONE) or next > int(HideVisit.Step.LEAVE):
		_let_be()
		return
	if place != spot:
		_let_be()
		doubt = 0.0
	spot = place
	step = next as HideVisit.Step
	clock = 0.0
	_seconds = maxf(seconds, 0.01)
	if step != HideVisit.Step.HAND:
		_nudge(0.0)
	farmer.throat.visit(step, spot, _is_behind_doors())
	if step == HideVisit.Step.OPEN and _own() != null:
		_own().shake(0.55)


@rpc("authority", "call_local", "unreliable_ordered")
func _apply_doubt(now: float) -> void:
	doubt = clampf(now, 0.0, 1.0)


func _send_state(peer: int) -> void:
	if multiplayer.is_server() and is_on():
		_apply_step.rpc_id(peer, int(step), _seconds - clock, farmer.get_parent().get_path_to(spot))


func _let_be() -> void:
	_nudge(0.0)
	step = HideVisit.Step.NONE
	spot = null


# ---- what is seen of him ---------------------------------------------------------------------------------------------

## What his body does at the place, asked for every tick.
func wish(pose: FarmerPose) -> void:
	if not is_on():
		return
	var eyes: Vector3 = spot.view_position(0)
	pose.look_at = eyes
	match step:
		HideVisit.Step.COME:
			pose.wants_light = LIGHT_NEAR
		HideVisit.Step.STOP:
			pose.wants_light = LIGHT_AT_GAP
		HideVisit.Step.OUT, HideVisit.Step.LISTEN:
			_wish_to_listen(pose, eyes)
		HideVisit.Step.HAND:
			pose.wants_light = LIGHT_AT_GAP
			pose.wants_bend = BEND_LISTENS
			pose.wants_reach = 1.0
			pose.reach_to = hand_place()
			_nudge(DOOR_GIVES * sin(PI * clampf(clock / _seconds, 0.0, 1.0)))
		HideVisit.Step.OPEN:
			pose.wants_light = LIGHT_AT_FACE
			pose.wants_bend = _bend_to(eyes)
			pose.wants_reach = 1.0
			pose.reach_to = eyes
		HideVisit.Step.LEAVE:
			pose.wants_bend = BEND_LEAVES
			pose.look_at = Vector3.INF


## An ear to the gap; once he is nearly sure, the face.
func _wish_to_listen(pose: FarmerPose, eyes: Vector3) -> void:
	if doubt >= HideVisit.LEANS_FROM:
		pose.wants_light = LIGHT_UNDER
		pose.wants_bend = _bend_to(eyes)
		return
	pose.wants_light = LIGHT_AT_GAP
	pose.wants_bend = BEND_LISTENS
	if step == HideVisit.Step.LISTEN:
		pose.look_at = eyes + spot.global_basis.x * EAR_ASIDE - spot.global_basis.z * EAR_ASIDE * 0.5


## Where his face is to be (the world): outside, on the line from the eyes in there through the gap of the doors.
func face_place() -> Vector3:
	var eyes: Vector3 = spot.view_position(0)
	var gap: Vector3 = _gap()
	var through: Vector3 = ((gap - eyes) * Vector3(1.0, 0.0, 1.0)).normalized()
	# Whoever is looked for sees all of it; listening he keeps a little off.
	var is_sure: bool = doubt >= HideVisit.LEANS_FROM or step == HideVisit.Step.OPEN
	var off: float = STANDS_OUT if step == HideVisit.Step.STOP or step == HideVisit.Step.LEAVE else (FACE_OUT.y if is_sure else FACE_OUT.x)
	var at: Vector3 = gap + through * off
	return Vector3(at.x, eyes.y + (0.0 if is_sure else LISTENS_ABOVE), at.z)


## The gap one looks out through: between the doors, or the open front of the place.
func _gap() -> Vector3:
	var gap: Vector3 = farmer.furniture().gap_of(spot) if _is_behind_doors() else Vector3.INF
	return gap if gap.is_finite() else spot.global_position - spot.global_basis.z * spot.size.z / 2.0


## How far he folds for his eyes to be as high as those in there.
func _bend_to(eyes: Vector3) -> float:
	var top: float = eyes.y - farmer.global_position.y + EYES_UNDER
	return clampf(inverse_lerp(GiantRig.TALL, GiantRig.FOLDED, top), 0.0, 1.0)


## Where his fingers lie: round the edge of the door, on the gap; without doors on whatever is in front.
func hand_place() -> Vector3:
	var out: Vector3 = -spot.global_basis.z
	var high: float = spot.global_position.y + minf(spot.eye_height - HAND_UNDER_EYES, 1.3)
	var at: Vector3 = _gap() + out * HAND_OUT - spot.global_basis.x * HAND_ASIDE
	return Vector3(at.x, high, at.z)


func _is_behind_doors() -> bool:
	var furniture: Openables = farmer.furniture()
	return furniture != null and furniture.is_shelter(spot)


func _nudge(share: float) -> void:
	var furniture: Openables = farmer.furniture()
	if furniture != null and is_instance_valid(spot):
		furniture.nudge(spot, share)


# ---- what the one in there feels -------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	clock += delta


func _process(delta: float) -> void:
	var player: Player = _own()
	if player == null or player.is_dead or (step == HideVisit.Step.COME and not _is_close(player)):
		_stop_feeling()
		return
	_feels = player
	_shade(true)
	var held: bool = player.hiding.holding_breath
	_held_for = _held_for + delta if held else maxf(_held_for - delta * 2.0, 0.0)
	player.hiding.is_listened_to = true
	player.hiding.doubt = doubt
	var wanted: float = STRAIN_THERE + STRAIN_SURE * doubt + (STRAIN_HELD if held else 0.0)
	player.hiding.strain = move_toward(player.hiding.strain, wanted, STRAIN_RATE * delta)
	_beat(delta, clampf(maxf(_held_for / HELD_FULL, doubt * 0.8), 0.0, 1.0))


func _beat(delta: float, fear: float) -> void:
	_beat_in -= delta
	if _beat_in > 0.0:
		return
	_beat_in = 60.0 / lerpf(BEAT.x, BEAT.y, fear)
	_heart.volume_db = lerpf(HEART_DB.x, HEART_DB.y, fear)
	_heart.pitch_scale = lerpf(0.94, 1.12, fear)
	_heart.play()


func _stop_feeling() -> void:
	if is_instance_valid(_feels):
		_shade(false)
		_feels.hiding.strain = 0.0
		_feels.hiding.is_listened_to = false
		_feels.hiding.doubt = 0.0
	_feels = null
	_held_for = 0.0
	_beat_in = 0.0


func _is_close(player: Player) -> bool:
	return farmer.global_position.distance_to(player.global_position) <= FEEL_WITHIN


## The one in there sees his lantern only through the gap: for them alone it throws shadows.
func _shade(on: bool) -> void:
	var light: Light3D = farmer.rig().lantern.get_node_or_null(^"Light") as Light3D if farmer.rig().lantern != null else null
	if light != null and light.shadow_enabled != on:
		light.shadow_enabled = on


## This peer's own player, if it is they who sit in there.
func _own() -> Player:
	if not is_on():
		return null
	for peer: int in spot.occupants:
		if peer == multiplayer.get_unique_id():
			for node: Node in get_tree().get_nodes_in_group(&"players"):
				if node.get_multiplayer_authority() == peer:
					return node as Player
	return null
