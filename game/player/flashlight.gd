class_name Flashlight
extends SpotLight3D
## Battery flashlight (docs/MOVEMENT_CONTROLS.md section 5).

## Seconds of light from a full battery.
const BATTERY_SECONDS: float = 480.0
const LOW_CHARGE: float = 0.15
const FULL_ENERGY: float = 4.0
const LOW_ENERGY: float = 2.2
const EMPTY_ENERGY: float = 1.2
const FULL_RANGE: float = 18.0
const EMPTY_RANGE: float = 4.0
const MONSTER_WARNING_DISTANCE: float = 10.0
const FLICKERS_PER_SECOND: float = 14.0
## Anything in this group makes the beam flicker when close.
const MONSTER_GROUP: StringName = &"monsters"
## The owner tells the other peers the battery level this often, when it changed (MC section 13).
const SYNC_EVERY: float = 1.0
const SYNC_STEP: float = 0.004
## The light on the owner's hands: where it stands from the beam's start (near the eyes: no finger they see is black), how bright and how far.
const SPILL_AT: Vector3 = Vector3(-0.2, 0.3, -0.3)
const SPILL_ENERGY: float = 0.55
const SPILL_RANGE: float = 1.6

var is_on: bool = false
## True while hiding: the light cannot be switched on.
var locked_off: bool = false
## 1.0 is a full battery.
var charge: float = 1.0

var _flicker_time: float = 0.0
## The little light that comes back from what the beam hits: the only light of this torch on its owner's hands.
var _spill: OmniLight3D
var _sync_clock: float = 0.0
var _synced_charge: float = 1.0


func _ready() -> void:
	visible = false
	_follow_quality()
	Settings.applied.connect(_follow_quality)
	# A teammate's flashlight never runs _process(), so it needs its brightness now.
	light_energy = FULL_ENERGY


## The beam starts behind the owner's own hands, where it would burn them white. It leaves out everything on `layer` (the
## viewer's own body); a weak light near the eyes (SPILL_AT) shows the hands instead.
func spare_own_body(layer: int) -> void:
	light_cull_mask &= ~layer
	shadow_caster_mask &= ~layer
	_spill = OmniLight3D.new()
	_spill.name = "Spill"
	_spill.position = SPILL_AT
	_spill.light_color = light_color
	_spill.light_energy = SPILL_ENERGY
	_spill.light_cull_mask = layer
	_spill.omni_range = SPILL_RANGE
	_spill.shadow_enabled = false
	add_child(_spill)


func _follow_quality() -> void:
	shadow_enabled = Settings.flashlight_shadows()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"flashlight"):
		set_on(not is_on)
		if not locked_off:
			Sfx.play_flat(self, "switch", -8.0)


func _process(delta: float) -> void:
	_publish_charge(delta)
	if not is_on:
		return
	drain(delta)
	_flicker_time += delta
	var is_empty: bool = is_zero_approx(charge)
	spot_range = EMPTY_RANGE if is_empty else FULL_RANGE
	var energy: float = FULL_ENERGY
	if is_empty:
		energy = EMPTY_ENERGY
	elif charge < LOW_CHARGE:
		energy = LOW_ENERGY
	if charge < LOW_CHARGE or is_monster_near():
		energy *= _flicker()
	light_energy = energy
	if _spill != null:
		_spill.light_energy = SPILL_ENERGY * energy / FULL_ENERGY


## The owner's battery level is the true one: it goes to the host (which saves it at a checkpoint) and the teammates.
func _publish_charge(delta: float) -> void:
	if not is_multiplayer_authority():
		return
	_sync_clock -= delta
	if _sync_clock > 0.0 or absf(charge - _synced_charge) < SYNC_STEP:
		return
	_sync_clock = SYNC_EVERY
	_synced_charge = charge
	_net_charge.rpc(charge)


@rpc("authority", "call_remote", "unreliable")
func _net_charge(value: float) -> void:
	if is_finite(value):
		charge = clampf(value, 0.0, 1.0)
		_synced_charge = charge


## Host only (a checkpoint reload): puts the battery at a saved level, on the owner's peer and everywhere else.
func restore_charge(value: float) -> void:
	if not is_finite(value):
		return
	var level: float = clampf(value, 0.0, 1.0)
	_apply_charge.rpc(level)


@rpc("any_peer", "call_local", "reliable")
func _apply_charge(value: float) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if (sender != 0 and sender != 1) or not is_finite(value):
		return
	charge = clampf(value, 0.0, 1.0)
	_synced_charge = charge


func set_on(on: bool) -> void:
	is_on = on and not locked_off
	visible = is_on


func drain(seconds: float) -> void:
	charge = maxf(charge - seconds / BATTERY_SECONDS, 0.0)


func is_monster_near() -> bool:
	for node: Node in get_tree().get_nodes_in_group(MONSTER_GROUP):
		var monster: Node3D = node as Node3D
		if monster == null or not _is_on_stage(monster):
			continue
		if global_position.distance_to(monster.global_position) <= MONSTER_WARNING_DISTANCE:
			return true
	return false


## A monster waiting backstage is hidden and out of play: it must not make the beam flicker.
func _is_on_stage(monster: Node3D) -> bool:
	if not monster.is_visible_in_tree():
		return false
	var cow: Zorka = monster as Zorka
	return cow == null or cow.state != Zorka.State.BACKSTAGE


## An uneven on/off pattern that changes several times a second.
func _flicker() -> float:
	var step: int = int(_flicker_time * FLICKERS_PER_SECOND)
	return 0.25 if hash(step) % 3 == 0 else 1.0
