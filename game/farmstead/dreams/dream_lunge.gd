class_name DreamLunge
extends Node3D
## A face that is suddenly before the sleeper's eyes: it comes from a place in a few pictures, stays there for half a second
## with its mouth torn open, whatever they do, and is gone. Nothing of the camera moves for it. One for each figure
## (DreamFright, DreamScares, the end of a dream: DreamFollower).

## Between the eyes and the face, by who it is: so that a face fills about half the height of the picture.
const PERSON: float = 0.31
const BLACK: float = 0.29
const CREATURE: float = 0.52
const COMES_IN: float = 0.09
## It creeps on by so much while it is there, and trembles.
const CREEPS: float = 0.05
const TREMBLES: float = 0.012
## With a wall nearer than this before the eyes there is no room for it.
const NEEDS: float = 0.75
## Looking further up or down than this it stays at this angle.
const STEEPEST: float = 0.6
const FROM_BELOW: Vector3 = Vector3(-0.22, -0.16, 0.1)

## The one whose face it is: a DreamFigure or DreamCreature, in the space of the dream.
var body: Node3D
## Whose eyes it comes to: the sleeper's, or a camera that films them (DreamFrightFilm).
var camera: Camera3D
## Head downwards.
var hangs: bool = false

var _world: DreamWorld
var _near: float = PERSON
var _light: OmniLight3D
var _from: Vector3 = Vector3.ZERO
var _holds: float = 0.0
var _clock: float = -1.0


static func create(world: DreamWorld, of: Node3D, distance: float) -> DreamLunge:
	var lunge: DreamLunge = DreamLunge.new()
	lunge.name = "Lunge"
	lunge._world = world
	lunge.body = of
	lunge._near = distance
	lunge.camera = world.walker.camera
	# After the eyes have moved in this picture (DreamWalker).
	lunge.process_priority = 20
	of.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	lunge._light = OmniLight3D.new()
	lunge._light.light_color = Color(0.86, 0.84, 0.74)
	lunge._light.light_energy = 0.0
	lunge._light.omni_range = 1.7
	lunge._light.light_cull_mask = DreamBuilder.LAYER | DreamFright.DOUBLES
	lunge._light.layers = DreamBuilder.LAYER | DreamFright.DOUBLES
	lunge._light.shadow_enabled = false
	lunge._light.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	lunge.add_child(lunge._light)
	return lunge


## Whether a face fits between the sleeper's eyes and whatever is before them.
static func has_room(world: DreamWorld) -> bool:
	var eyes: Vector3 = world.to_local(world.walker.camera.global_position)
	return world.is_clear(eyes, eyes + world.walker.forward() * NEEDS)


## Now: from `at` (in the dream's space; INF: from two steps ahead) to before their eyes, for so long. `light`: how strongly
## it is lit from below.
func strike(at: Vector3, holds: float, light: float) -> void:
	_from = at if at.is_finite() else _place(1.6)
	_holds = holds
	_clock = 0.0
	_light.light_energy = light
	body.visible = true
	body.process_mode = Node.PROCESS_MODE_INHERIT
	_hold()


func is_there() -> bool:
	return _clock >= 0.0


## How far it has come (0..1).
func arrived() -> float:
	return clampf(_clock / COMES_IN, 0.0, 1.0) if _clock >= 0.0 else 0.0


func stop() -> void:
	_clock = -1.0
	_light.light_energy = 0.0
	if is_instance_valid(body):
		body.visible = false
		body.process_mode = Node.PROCESS_MODE_DISABLED


func _process(delta: float) -> void:
	if _clock < 0.0:
		return
	_clock += delta
	if _clock >= _holds:
		stop()
		return
	_hold()


## The place before their eyes, `metres` away, in the dream's space.
func _place(metres: float) -> Vector3:
	return _world.to_local(camera.global_position) + _look() * metres


func _look() -> Vector3:
	var look: Vector3 = -camera.global_basis.z
	var level: Vector3 = Vector3(look.x, 0.0, look.z)
	level = level.normalized() if level.length() > 0.1 else _world.walker.forward()
	var steep: float = clampf(asin(clampf(look.y, -1.0, 1.0)), -STEEPEST, STEEPEST)
	return level * cos(steep) + Vector3.UP * sin(steep)


func _hold() -> void:
	var look: Vector3 = _look()
	var share: float = _clock / maxf(_holds, 0.01)
	var near: Vector3 = _place(_near - CREEPS * share)
	# Twelve pictures a second, as everything here.
	var beat: float = floorf(_clock * 24.0)
	near += Vector3(sin(beat * 2.4), sin(beat * 3.7), sin(beat * 1.9)) * TREMBLES
	body.rotation = Vector3(0.0, atan2(look.x, look.z), PI if hangs else 0.0)
	if body is DreamFigure:
		(body as DreamFigure).gape(lerpf(0.35, 1.0, arrived()), 0.32)
		(body as DreamFigure).open_eyes(1.0)
	elif body is DreamCreature:
		(body as DreamCreature).jaw = arrived() * (0.88 + 0.12 * sin(beat))
	body.position += _from.lerp(near, ease(arrived(), 0.5)) - _world.to_local(face_of(body))
	_light.position = _world.to_local(camera.global_position) + camera.global_basis * FROM_BELOW


## Where the face of any of them is, in the world.
static func face_of(one: Node3D) -> Vector3:
	if one is DreamFigure:
		return (one as DreamFigure).eyes_at()
	if one is DreamCreature:
		return (one as DreamCreature).face()
	return one.global_position + Vector3.UP * 1.6
