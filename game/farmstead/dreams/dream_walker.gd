class_name DreamWalker
extends CharacterBody3D
## The sleeper in their dream: a body of its own on the sleeper's machine only, while the real one lies in the cage. Looks
## and walks as a player does; at first only slowly. The dream may tilt: then the view leans and the feet slide down.

const EYE: float = 1.62
const SLOW: float = 1.7
const WALK: float = 3.4
const RUN: float = 4.9
const ACCELERATION: float = 11.0
const STRIDE: float = 1.5
const SLIDE: float = 4.5
const BOB: float = 0.03
## What is left of the lean of the view for whoever has switched the shaking of the camera off (Settings.camera_shake 0): a
## hint of why the feet slide, two degrees instead of thirty.
const LEAN_WHEN_STILL: float = 0.07

## Set while the friends walk ahead: one follows slowly and cannot run.
var slow: bool = true
var frozen: bool = false
var surface: StringName = &"concrete"
var camera: Camera3D

## The lean of the world: about this level axis by this angle (radians). The feet slide by it, the view leans as far as the
## setting of the camera shake lets it.
var tilt_axis: Vector3 = Vector3.RIGHT
var tilt: float = 0.0
## The slow lean of the horizon (DreamHorizon): the view only, no foot slides.
var roll: float = 0.0
## How fast they can fall (m/s): slowly where a trap wants it so.
var falls_at_most: float = INF

var _pitch: float = 0.0
var _walked: float = 0.0
var _last_step: int = 0
var _trauma: float = 0.0


static func create(environment: Environment) -> DreamWalker:
	var walker: DreamWalker = DreamWalker.new()
	walker.name = "Walker"
	walker.collision_layer = 0
	walker.collision_mask = DreamWorld.SOLID
	var shape: CollisionShape3D = CollisionShape3D.new()
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = Stance.STAND_HEIGHT
	shape.shape = capsule
	shape.position.y = Stance.STAND_HEIGHT / 2.0
	walker.add_child(shape)
	walker.camera = Camera3D.new()
	walker.camera.name = "Eyes"
	walker.camera.top_level = true
	walker.camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	walker.camera.cull_mask = DreamBuilder.LAYER
	walker.camera.environment = environment
	walker.camera.far = 220.0
	walker.add_child(walker.camera)
	return walker


func place(at: Vector3) -> void:
	position = at
	velocity = Vector3.ZERO
	reset_physics_interpolation()


## Where the sleeper looks, level with the ground.
func forward() -> Vector3:
	return -basis.z


func shake(amount: float) -> void:
	_trauma = minf(_trauma + amount, 1.0)


func _unhandled_input(event: InputEvent) -> void:
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look(motion.screen_relative)


func look(pixels: Vector2) -> void:
	var share: float = Settings.mouse_sensitivity * Player.MOUSE_RADIANS_PER_PIXEL
	rotate_y(-pixels.x * share)
	var down: float = -pixels.y if Settings.invert_y else pixels.y
	_pitch = clampf(_pitch - down * share, -Player.PITCH_LIMIT, Player.PITCH_LIMIT)


func _process(delta: float) -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var stick: Vector2 = Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down")
		if stick != Vector2.ZERO:
			look(stick * Player.GAMEPAD_LOOK_PIXELS_PER_SECOND * delta)
	_trauma = maxf(_trauma - delta * 1.3, 0.0)
	var strength: float = _trauma * _trauma * Settings.camera_shake
	var lean: Basis = Basis(tilt_axis, tilt * lerpf(LEAN_WHEN_STILL, 1.0, clampf(Settings.camera_shake, 0.0, 1.0)))
	var feet: Vector3 = get_global_transform_interpolated().origin
	var bob: float = absf(sin(_walked / STRIDE * PI)) * BOB
	var look_at: Basis = Basis.from_euler(Vector3(_pitch, global_rotation.y, 0.0))
	look_at = look_at * Basis.from_euler(Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * strength * 0.05 + Vector3(0.0, 0.0, roll))
	camera.global_transform = Transform3D(lean * look_at, feet + Vector3.UP * (EYE + bob))


func _physics_process(delta: float) -> void:
	var input: Vector2 = Vector2.ZERO
	if not frozen:
		input = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	var speed: float = SLOW if slow else (RUN if Input.is_action_pressed(&"sprint") and input.y < 0.0 else WALK)
	var wish: Vector3 = basis * Vector3(input.x, 0.0, input.y).limit_length() * speed + _slide()
	if is_on_floor():
		var flat: Vector3 = Vector3(velocity.x, 0.0, velocity.z).move_toward(wish, ACCELERATION * delta)
		velocity = Vector3(flat.x, velocity.y, flat.z)
	else:
		velocity += get_gravity() * delta
		velocity.y = maxf(velocity.y, -falls_at_most)
	move_and_slide()
	if is_on_floor():
		_step(delta)


## Leaning, the ground pulls the feet down its slope.
func _slide() -> Vector3:
	if absf(tilt) < deg_to_rad(8.0):
		return Vector3.ZERO
	# The view leans by `tilt`, which is the world leaning the other way: down is where the leaning "up" points least.
	var up: Vector3 = Basis(tilt_axis, tilt).inverse() * Vector3.UP
	return Vector3(up.x, 0.0, up.z).normalized() * SLIDE * absf(sin(tilt)) * 1.6


func _step(delta: float) -> void:
	_walked += Vector2(velocity.x, velocity.z).length() * delta
	var step: int = floori(_walked / STRIDE)
	if step == _last_step:
		return
	_last_step = step
	var speaker: AudioStreamPlayer = AudioStreamPlayer.new()
	speaker.stream = FootstepBank.stream(surface, FootstepBank.pick(FootstepBank.VARIANTS, 0, randf()))
	speaker.volume_db = FootstepBank.volume_db(FootstepEmitter.Gait.WALK, true, randf_range(-1.0, 1.0))
	speaker.pitch_scale = FootstepBank.pitch(randf_range(-1.0, 1.0)) * 0.94
	speaker.bus = Settings.BUS_SFX
	speaker.finished.connect(speaker.queue_free)
	add_child(speaker)
	speaker.play()
