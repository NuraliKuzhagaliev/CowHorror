class_name ShotgunTool
extends ItemTools.Handler
## The double-barrel shotgun (docs/story/NEW_MECHANICS.md M12): left button fires, R reloads. Registered by
## `ItemTools.register_defaults()`. This is the owner's input glue: it asks the host through the gun's `ShotgunState`;
## it never decides a hit.

const PELLETS: int = 9
const SPREAD_DEG: float = 3.5
const RANGE: float = 25.0
## A shot hurts a monster when at least this many pellets hit it.
const HITS_NEEDED: int = 3
## How far a shot is heard, in metres.
const NOISE: float = 60.0
const MOVING_SPEED: float = 0.5

var _recoil: Tween


func _init() -> void:
	VehItems.ensure_hook(Engine.get_main_loop() as SceneTree)


func tool_kind() -> int:
	return ItemData.Tool.SHOTGUN


func use_pressed(player: Player, item: WorldItem) -> void:
	var state: ShotgunState = ShotgunState.of(item)
	if state == null:
		push_error("ShotgunTool: %s has no GunState (place it with ShotgunState.place)" % item.name)
		return
	if player.is_dead or player.is_sprinting or player.is_climbing or player.hiding.is_in_spot():
		return
	var direction: Vector3 = -player.view_transform().basis.z
	var flat: Vector3 = Vector3(player.velocity.x, 0.0, player.velocity.z)
	state.ask_fire(direction, flat.length() > MOVING_SPEED and player.vehicle == null)
	if state.loaded > 0:
		_kick(player)


func secondary(player: Player, item: WorldItem, action: StringName) -> void:
	if action != ItemTools.RELOAD or player.is_dead or player.vehicle != null:
		return
	var state: ShotgunState = ShotgunState.of(item)
	if state != null:
		state.ask_reload()


## The view kicks up 5 degrees and settles back in 0.3 s (never past the pitch limit).
func _kick(player: Player) -> void:
	if _recoil != null and _recoil.is_valid():
		_recoil.kill()
	var start: float = player.get_pitch()
	var kicked: float = minf(start + deg_to_rad(ShotgunRules.RECOIL_DEGREES), Player.PITCH_LIMIT)
	player.set_pitch(kicked)
	_recoil = player.create_tween()
	_recoil.tween_method(func(value: float) -> void: player.set_pitch(lerpf(kicked, start, value)), 0.0, 1.0, ShotgunRules.RECOVER_SECONDS)
