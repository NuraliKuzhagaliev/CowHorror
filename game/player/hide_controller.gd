class_name HideController
extends Node
## One player hiding in a spot (docs/MOVEMENT_CONTROLS.md section 9). The host decides who may enter;
## the owner then moves into the spot, looks around within a limited arc and may hold their breath.

signal state_changed

const ENTER_SECONDS: float = 0.8
const LEAVE_SECONDS: float = 0.35
## Stepping in one turns round: from this share of the way on.
const TURNS_FROM: float = 0.3
const LOOK_ARC: float = deg_to_rad(60.0)
const PITCH_ARC: float = deg_to_rad(40.0)
const BREATH_COST_PER_SECOND: float = 12.0
## What another peer says of its breath counts no oftener than this (seconds), the last word always.
const BREATH_EVERY: float = 0.1
const GASP_RADIUS: float = 6.0
const REPEAT_CUE: int = 3
## A noise cue with no new noise for this long is forgotten: nobody was near enough to use it.
const CUE_QUIET_SECONDS: float = 8.0

@export var player: Player
@export var stamina: Stamina
@export var flashlight: Flashlight

## The spot this player is in, or null.
var spot: HideSpot
## 0 outside, 1 with the view at the spot's window; the camera moves between.
var blend: float = 0.0
## Which place of the spot this player has.
var slot: int = 0
var holding_breath: bool = false
## What the owner said last, and how long until another change is taken from them.
var _told_breath: bool = false
var _breath_in: float = 0.0
## Host only: some cue makes the spot unsafe (docs/GDD.md section 9.7). Reading is "any cue".
## Assigning true is a noise cue (it fades after a quiet period); assigning false clears every cue.
var has_cue: bool:
	get:
		return cue_noise or cue_habit or not cue_seen_by.is_empty()
	set(value):
		cue_noise = value
		_cue_age = 0.0
		if value:
			weak_cue = false
		else:
			cue_habit = false
			cue_seen_by.clear()
## A noise was made inside and heard (a stale one becomes a weak cue after the quiet period).
var cue_noise: bool = false
## The same spot three times in a row.
var cue_habit: bool = false
## Instance ids of the monsters that saw this player go in.
var cue_seen_by: Dictionary[int, bool] = {}
## A noise cue that faded: the farmer may still check it once his escalation allows (GDD 9.3).
var weak_cue: bool = false
## The own player's (`FarmerNerves`): somebody stands before the place and listens, how sure he is that one breathes in
## here (0 to 1), and how dark it gets at the edges of the view, in a hiding place or out of one.
var is_listened_to: bool = false
var doubt: float = 0.0
var strain: float = 0.0

var _tween: Tween
var _enter_left: float = 0.0
var _cue_age: float = 0.0
var _last_spot: HideSpot
var _repeats: int = 0
var _is_leaving: bool = false


## Protected from the monsters: in the spot and past the way in. While going in (0.8 s) the
## player is `is_entering()` and still catchable and visible.
func is_hidden() -> bool:
	return spot != null and _enter_left <= 0.0


func is_entering() -> bool:
	return spot != null and _enter_left > 0.0


## In a spot at all, going in or hidden (movement, interaction and the HUD care about this).
func is_in_spot() -> bool:
	return spot != null


## Host: this monster saw the player go in.
func mark_seen_by(monster_id: int) -> void:
	cue_seen_by[monster_id] = true
	weak_cue = false


func was_seen_by(monster_id: int) -> bool:
	return cue_seen_by.has(monster_id)


## The owner can leave once the way in has finished.
func can_leave() -> bool:
	return spot != null and blend >= 1.0 and not _is_leaving


func _ready() -> void:
	stamina.exhausted.connect(_on_exhausted)


func _exit_tree() -> void:
	if spot != null:
		spot.occupants.erase(player.get_multiplayer_authority())


func _physics_process(delta: float) -> void:
	_enter_left = maxf(_enter_left - delta, 0.0)
	_age_cue(delta)
	if not player.is_multiplayer_authority():
		_take_told_breath(delta)
	if not player.is_multiplayer_authority() or spot == null:
		return
	var wants: bool = Input.is_action_pressed(&"hold_breath") and not stamina.is_exhausted and blend >= 1.0
	if wants:
		stamina.spend(BREATH_COST_PER_SECOND * delta)
	if wants != holding_breath and not stamina.is_exhausted:
		_set_breath.rpc(wants)
	elif holding_breath and stamina.is_exhausted:
		_set_breath.rpc(false)
	if Input.is_action_just_pressed(&"interact") and can_leave():
		spot.ask_leave()


## A noise cue nobody used goes stale: the spot is safe again (GDD 9.7), but remembered as weak.
func _age_cue(delta: float) -> void:
	if not cue_noise:
		return
	_cue_age += delta
	if _cue_age >= CUE_QUIET_SECONDS:
		cue_noise = false
		weak_cue = spot != null


## Called on every peer when the host lets this player in.
func begin(new_spot: HideSpot, place: int) -> void:
	spot = new_spot
	slot = place
	_is_leaving = false
	_enter_left = ENTER_SECONDS
	has_cue = false
	weak_cue = false
	# The same spot three times in a row is a habit a monster can learn.
	_repeats = _repeats + 1 if new_spot == _last_spot else 1
	_last_spot = new_spot
	if _repeats >= REPEAT_CUE:
		cue_habit = true
	if player.is_multiplayer_authority():
		player.velocity = Vector3.ZERO
		player.ease_view(ENTER_SECONDS, TURNS_FROM)
		player.global_position = spot.slot_position(place)
		player.rotation.y = spot.global_rotation.y
		player.reset_physics_interpolation()
		flashlight.set_on(false)
		flashlight.locked_off = true
		_fade(1.0, ENTER_SECONDS)
	else:
		blend = 1.0
	state_changed.emit()


## Called on every peer when the host lets this player out.
func finish() -> void:
	if spot == null:
		return
	_is_leaving = true
	holding_breath = false
	_told_breath = false
	var leaving: HideSpot = spot
	if player.is_multiplayer_authority():
		_fade(0.0, LEAVE_SECONDS)
		_tween.tween_callback(_put_out.bind(leaving))
		return
	spot = null
	blend = 0.0
	state_changed.emit()


func _put_out(from: HideSpot) -> void:
	flashlight.locked_off = false
	player.global_position = from.exit_position()
	player.reset_physics_interpolation()
	spot = null
	blend = 0.0
	state_changed.emit()


## Back to normal at once, for a respawn.
func reset() -> void:
	if _tween != null:
		_tween.kill()
	if spot != null:
		spot.occupants.erase(player.get_multiplayer_authority())
	spot = null
	blend = 0.0
	_enter_left = 0.0
	holding_breath = false
	_told_breath = false
	has_cue = false
	weak_cue = false
	flashlight.locked_off = false
	state_changed.emit()


## Mouse look inside a spot is limited to an arc facing out of it.
func limit_look() -> void:
	if spot == null:
		return
	var centre: float = spot.global_rotation.y
	player.rotation.y = centre + clampf(angle_difference(centre, player.rotation.y), -LOOK_ARC, LOOK_ARC)
	player.set_pitch(clampf(player.get_pitch(), -PITCH_ARC, PITCH_ARC))


func _fade(target: float, seconds: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "blend", target, seconds)


@rpc("authority", "call_local", "reliable")
func _set_breath(is_on: bool) -> void:
	_told_breath = is_on
	if player.is_multiplayer_authority():
		holding_breath = is_on


## Every other peer (the farmer listens on the host's copy): only somebody hidden who has breath left can hold it, whatever
## their peer says and however often.
func _take_told_breath(delta: float) -> void:
	_breath_in = maxf(_breath_in - delta, 0.0)
	var holds: bool = _told_breath and is_hidden() and not (player.get_node(^"Sync") as PlayerSync).net_exhausted
	if holds != holding_breath and _breath_in <= 0.0:
		holding_breath = holds
		_breath_in = BREATH_EVERY


func _on_exhausted() -> void:
	if spot == null or not player.is_multiplayer_authority():
		return
	# Out of breath while holding it: a gasp.
	if holding_breath:
		_gasp.rpc_id(1)


@rpc("any_peer", "call_local", "reliable")
func _gasp() -> void:
	if not multiplayer.is_server() or multiplayer.get_remote_sender_id() != player.get_multiplayer_authority():
		return
	has_cue = true
	var heard: float = GASP_RADIUS * (player.get_node(^"%Stamina") as Stamina).breath_factor()
	NoiseSystem.report(player.global_position, heard, NoiseSystem.Kind.GASP, player.get_multiplayer_authority())
