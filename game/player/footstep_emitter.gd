class_name FootstepEmitter
extends Node
## Footsteps and landings of one player, on every peer, from where its body really is. So nobody
## sends their own steps over the network; the host also turns them into noise.

enum Gait { CROUCH, WALK, SPRINT }

## Metres walked between two steps, and how far a step is heard.
const STRIDE: Dictionary[Gait, float] = {Gait.CROUCH: 0.65, Gait.WALK: 0.9, Gait.SPRINT: 1.25}
const RADIUS: Dictionary[Gait, float] = {Gait.CROUCH: 1.0, Gait.WALK: 5.0, Gait.SPRINT: 14.0}
const SURFACE_FACTOR: Dictionary[StringName, float] = {
	&"concrete": 1.0, &"metal": 1.5, &"gravel": 1.3, &"wood": 1.1, &"grass": 0.7, &"hay": 0.6,
	&"water": 1.4,
}
const DEFAULT_SURFACE: StringName = &"concrete"
const LANDING_RADIUS: float = 6.0
const FALL_RADIUS: float = 8.0
const FALL_HEIGHT: float = 2.0
## Lower drops, such as a step of a stair, are only walking.
const LANDING_HEIGHT: float = 0.45
const GROUND_REACH: float = 0.2
## Moving further than this in one tick is a respawn, not a step.
const TELEPORT_METRES: float = 1.0
const OWN_VOLUME_DB: float = -12.0

@export var player: Player

var _last: Vector3 = Vector3.INF
var _walked: float = 0.0
var _peak: float = 0.0
var _was_grounded: bool = true
var _sounds: Dictionary[StringName, AudioStream] = {}
var _speaker: AudioStreamPlayer3D
var _breath: BreathNoise = BreathNoise.new()


static func step_radius(gait: Gait, surface: StringName) -> float:
	return RADIUS[gait] * SURFACE_FACTOR.get(surface, 1.0)


func _ready() -> void:
	for surface: StringName in SURFACE_FACTOR:
		_sounds[surface] = load("res://assets/audio/sfx/step_%s.wav" % surface) as AudioStream
	_speaker = AudioStreamPlayer3D.new()
	_speaker.unit_size = 3.0
	_speaker.max_distance = 25.0
	_speaker.bus = Settings.BUS_SFX
	player.add_child.call_deferred(_speaker)


func _physics_process(delta: float) -> void:
	var here: Vector3 = player.global_position
	if player.is_dead:
		_last = here
		_breath.tick(delta, false)
		return
	_breathe(delta)
	var moved: Vector3 = here - _last
	_last = here
	if not moved.is_finite() or moved.length() > TELEPORT_METRES or player.is_climbing:
		_walked = 0.0
		_peak = here.y
		_was_grounded = true
		return
	var ground: Dictionary = _ground()
	if ground.is_empty():
		_peak = here.y if _was_grounded else maxf(_peak, here.y)
		_was_grounded = false
		return
	var surface: StringName = _surface(ground["collider"] as Node)
	if not _was_grounded:
		_was_grounded = true
		var drop: float = _peak - here.y
		if drop >= LANDING_HEIGHT:
			var radius: float = FALL_RADIUS if drop > FALL_HEIGHT else LANDING_RADIUS
			_step(surface, radius, NoiseSystem.Kind.LANDING)
		return
	_walked += Vector2(moved.x, moved.z).length()
	var gait: Gait = _gait()
	if _walked >= STRIDE[gait]:
		_walked = 0.0
		_step(surface, step_radius(gait, surface), NoiseSystem.Kind.FOOTSTEP)


## Out of breath, a player pants: the host hears it from the owner's replicated state.
func _breathe(delta: float) -> void:
	if not _breath.tick(delta, _is_exhausted()):
		return
	NoiseSystem.report(player.global_position, BreathNoise.RADIUS, NoiseSystem.Kind.GASP, player.get_multiplayer_authority())


func _is_exhausted() -> bool:
	if player.is_multiplayer_authority():
		return (player.get_node(^"%Stamina") as Stamina).is_exhausted
	return (player.get_node(^"Sync") as PlayerSync).net_exhausted


func _gait() -> Gait:
	var sync: PlayerSync = player.get_node(^"Sync") as PlayerSync
	var is_own: bool = player.is_multiplayer_authority()
	if (player.get_node(^"%Stance") as Stance).is_crouched if is_own else sync.net_crouched:
		return Gait.CROUCH
	if player.is_sprinting if is_own else sync.net_sprinting:
		return Gait.SPRINT
	return Gait.WALK


## What is just under the feet, if anything.
func _ground() -> Dictionary:
	var feet: Vector3 = player.global_position
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		feet + Vector3.UP * GROUND_REACH, feet + Vector3.DOWN * GROUND_REACH, 1
	)
	return player.get_world_3d().direct_space_state.intersect_ray(ray)


## Floors say what they are made of with a "surface" metadata value.
func _surface(floor_node: Node) -> StringName:
	if floor_node == null or not floor_node.has_meta(&"surface"):
		return DEFAULT_SURFACE
	var surface: StringName = floor_node.get_meta(&"surface")
	return surface if SURFACE_FACTOR.has(surface) else DEFAULT_SURFACE


func _step(surface: StringName, radius: float, kind: NoiseSystem.Kind) -> void:
	_speaker.stream = _sounds[surface]
	_speaker.pitch_scale = randf_range(0.88, 1.12)
	# Louder noise, louder sound; your own steps stay in the background.
	_speaker.volume_db = linear_to_db(clampf(radius / RADIUS[Gait.WALK], 0.25, 2.0))
	if player.is_multiplayer_authority():
		_speaker.volume_db += OWN_VOLUME_DB
	_speaker.global_position = player.global_position
	_speaker.play()
	NoiseSystem.report(player.global_position, radius, kind, player.get_multiplayer_authority())
