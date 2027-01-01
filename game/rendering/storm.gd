class_name Storm
extends Node3D
## Rain and lightning over a night level (after the artist's `storm.gd`): clouds and wind come up in some seconds, the
## rain falls round the camera of this peer and not under a roof, lightning comes by itself now and then, and `strike`
## draws a bolt to a place. The clouds of a `SkyRig` darken with it and light up from inside. Only looks and sounds: every peer runs its own, nothing here decides anything.

const DROP_SHADER: Shader = preload("res://assets/shaders/rain_drop.gdshader")
const FOLDER: String = "res://assets/audio/map_v15/%s.wav"
const DROPS: int = 1100
const FALL_SECONDS: float = 0.75
## The drops start in a ring round the camera, this high over it. Its hole is wider inside a car.
const RING: float = 12.0
const HOLE: float = 1.3
const HOLE_IN_CAR: float = 2.7
const RING_HEIGHT: float = 3.0
const ABOVE: float = 7.0
const FALL: Vector3 = Vector3(0.12, -1.0, 0.05)
const SPEED: Vector2 = Vector2(15.0, 19.0)
const DROP: Vector2 = Vector2(0.014, 0.62)
## No drop is drawn nearer to the eye than this.
const DROP_NEAREST: float = 1.1
const DROP_COLOUR: Color = Color(0.62, 0.69, 0.78, 0.3)
## How much of a drop the smooth picture (FSR 2) is given: it mixes what is thin and fast into the frames before.
const DROP_SMOOTH: float = 0.62
const SPLASHES: int = 180
const SPLASH_REACH: float = 9.0
## The camera leads the rain by this much of its speed (seconds), or a car would drive out of it.
const LEAD: float = 0.4
const ROOF_REACH: float = 14.0
const LOOK_UP_EVERY: float = 0.1
const FOG: Color = Color(0.036, 0.043, 0.056)
const FLASH_SKY: Color = Color(0.55, 0.62, 0.75)
const FLASH_LIGHT: Color = Color(0.72, 0.8, 1.0)
## Between two flashes (seconds).
const EVERY: Vector2 = Vector2(5.0, 12.0)
const RAIN_DB: float = -7.0
const ROOF_DB: float = -9.0
const BOLT_HEIGHT: float = 60.0
const BOLT_REACH: float = 45.0
const BOLT_SECONDS: float = 0.24

## The light of the strongest flash.
const PEAK: float = 2.6
## Rain weaker than this has no lightning.
const LIGHTNING_FROM: float = 0.3

enum Cover { OPEN, CAR, ROOF }

var is_on: bool = false
## 0 to 1: how bad the weather is.
var power: float = 0.0

## How bad it gets: 1 a thunderstorm, less a calmer rain with rarer and paler flashes.
var strength: float = 1.0
## Added to the sound of the rain: a scene that wants it quiet turns it down (dB, 0 or less). Quiet, the drops hang in the air.
var hush_db: float = 0.0

var _environment: Environment
var _clouds: SkyRig
var _fog: Color
var _ambient: float = 0.0
var _rain: GPUParticles3D
var _falling: ParticleProcessMaterial
var _splash: GPUParticles3D
var _sound: AudioStreamPlayer
var _sun: DirectionalLight3D
var _next: float = 0.0
var _look_in: float = 0.0
var _cover: Cover = Cover.OPEN
var _camera_was: Vector3 = Vector3.INF
var _camera_speed: Vector3 = Vector3.ZERO
var _rising: Tween
var _flicker: Tween


static func create(level: Node3D) -> Storm:
	var storm: Storm = Storm.new()
	storm.name = "Storm"
	level.add_child(storm)
	return storm


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	set_process(false)
	# Now, behind the loading picture, and not with the first drop: on a machine that never ran the game the graphics card learns here how
	# rain falls, and the truck would stand still for it in the gate.
	_build_rain()
	_build_splash()


## The weather turns in `seconds`; `how_bad` is its `strength`.
func begin(seconds: float, how_bad: float = 1.0) -> void:
	if is_on:
		return
	is_on = true
	strength = how_bad
	_build()
	set_process(true)
	_next = 1.2
	_turn(seconds)
	if strength > LIGHTNING_FROM:
		_play("thunder_far", linear_to_db(strength) - 2.0)


## Worse or calmer weather, in `seconds`; 0 is no rain at all.
func ease_to(how_bad: float, seconds: float) -> void:
	if not is_on:
		if how_bad > 0.0:
			begin(seconds, how_bad)
		return
	if is_equal_approx(how_bad, strength):
		return
	strength = how_bad
	_turn(seconds)


func _turn(seconds: float) -> void:
	if _rising != null:
		_rising.kill()
	_rising = create_tween()
	_rising.tween_property(self, ^"power", strength, seconds).set_trans(Tween.TRANS_SINE)


## As if it had never been (a checkpoint).
func calm() -> void:
	if not is_on:
		return
	is_on = false
	hush_db = 0.0
	set_process(false)
	for tween: Tween in [_rising, _flicker] as Array[Tween]:
		if tween != null:
			tween.kill()
	power = 0.0
	_sun.light_energy = 0.0
	_apply_weather()
	_rain.emitting = false
	_splash.emitting = false
	_sound.stop()


func _build() -> void:
	if _sound != null:
		_sound.play()
		return
	var sky: WorldEnvironment = get_parent().get_node_or_null(^"Sky") as WorldEnvironment
	if sky != null:
		_environment = sky.environment
		_fog = _environment.fog_light_color
		_ambient = _environment.ambient_light_energy
	_clouds = get_parent().get_node_or_null(^"SkyRig") as SkyRig
	_sun = DirectionalLight3D.new()
	_sun.name = "Lightning"
	_sun.light_color = FLASH_LIGHT
	_sun.light_energy = 0.0
	add_child(_sun)
	_sound = AudioStreamPlayer.new()
	_sound.name = "RainSound"
	var loop: AudioStreamWAV = (load(FOLDER % "rain_loop") as AudioStreamWAV).duplicate() as AudioStreamWAV
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = int(loop.get_length() * loop.mix_rate)
	_sound.stream = loop
	_sound.bus = Settings.BUS_SFX
	_sound.volume_db = -60.0
	add_child(_sound)
	_sound.play()


func _build_rain() -> void:
	_falling = ParticleProcessMaterial.new()
	_falling.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	_falling.emission_ring_axis = Vector3.UP
	_falling.emission_ring_height = RING_HEIGHT
	_falling.emission_ring_radius = RING
	_falling.emission_ring_inner_radius = HOLE
	_falling.direction = FALL
	_falling.spread = 2.5
	_falling.initial_velocity_min = SPEED.x
	_falling.initial_velocity_max = SPEED.y
	_falling.gravity = Vector3(0.0, -6.0, 0.0)
	_falling.scale_min = 0.7
	_falling.scale_max = 1.25
	_rain = _emitter("Rain", DROPS, FALL_SECONDS, _falling, DROP)
	# Thin however near it falls, and nothing right before the eyes.
	var thin: ShaderMaterial = ShaderMaterial.new()
	thin.shader = DROP_SHADER
	thin.set_shader_parameter(&"near_cut", DROP_NEAREST)
	(_rain.draw_pass_1 as QuadMesh).material = thin
	_tint_drops()
	Settings.applied.connect(_tint_drops)
	_rain.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY


func _tint_drops() -> void:
	var drop: ShaderMaterial = (_rain.draw_pass_1 as QuadMesh).material as ShaderMaterial
	drop.set_shader_parameter(&"tint", Color(DROP_COLOUR, DROP_SMOOTH) if Settings.is_smooth() else DROP_COLOUR)


func _build_splash() -> void:
	var up: ParticleProcessMaterial = ParticleProcessMaterial.new()
	up.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	up.emission_box_extents = Vector3(SPLASH_REACH, 0.03, SPLASH_REACH)
	up.direction = Vector3.UP
	up.spread = 35.0
	up.initial_velocity_max = 0.9
	up.gravity = Vector3(0.0, -4.0, 0.0)
	_splash = _emitter("Splash", SPLASHES, 0.22, up, Vector2(0.03, 0.02))
	_splash.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD


func _emitter(called: String, amount: int, life: float, how: ParticleProcessMaterial, size: Vector2) -> GPUParticles3D:
	var look: StandardMaterial3D = StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.albedo_color = DROP_COLOUR
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	var quad: QuadMesh = QuadMesh.new()
	quad.size = size
	quad.material = look
	var made: GPUParticles3D = GPUParticles3D.new()
	made.name = called
	made.amount = amount
	made.lifetime = life
	made.fixed_fps = 60
	made.local_coords = false
	made.process_material = how
	made.draw_pass_1 = quad
	made.visibility_aabb = AABB(Vector3(-20.0, -20.0, -20.0), Vector3(40.0, 40.0, 40.0))
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	made.emitting = false
	add_child(made)
	return made


func _process(delta: float) -> void:
	_apply_weather()
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null:
		_follow(camera, delta)
	_sound.volume_db = lerpf(-60.0, RAIN_DB, sqrt(power)) + (0.0 if _cover == Cover.OPEN else ROOF_DB) + hush_db
	if power > LIGHTNING_FROM:
		_next -= delta
		if _next <= 0.0:
			_next = randf_range(EVERY.x, EVERY.y) / power
			flash(randf_range(0.5, 1.0) * power)


func _apply_weather() -> void:
	if _environment == null:
		return
	var lit: float = clampf(_sun.light_energy * 0.22, 0.0, 0.8)
	_environment.fog_light_color = _fog.lerp(FOG, power).lerp(FLASH_SKY, lit)
	_environment.ambient_light_energy = _ambient * lerpf(1.0, 0.85, power) + _sun.light_energy * 0.25
	if _clouds != null:
		_clouds.set_storm(power, clampf(_sun.light_energy / PEAK, 0.0, 1.0))


func _follow(camera: Camera3D, delta: float) -> void:
	var at: Vector3 = camera.global_position
	if _camera_was.is_finite() and delta > 0.0 and at.distance_to(_camera_was) < 5.0:
		_camera_speed = _camera_speed.lerp((at - _camera_was) / delta, 1.0 - exp(-6.0 * delta))
	else:
		_camera_speed = Vector3.ZERO
	_camera_was = at
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = LOOK_UP_EVERY
		_look_round(camera)
	_falling.emission_ring_inner_radius = HOLE_IN_CAR if _cover == Cover.CAR else HOLE
	_rain.global_position = at + Vector3.UP * ABOVE + _camera_speed * Vector3(1.0, 0.0, 1.0) * LEAD
	_rain.emitting = power > 0.05 and _cover != Cover.ROOF
	_rain.amount_ratio = clampf(power, 0.05, 1.0)
	_rain.speed_scale = clampf(1.0 + hush_db / 25.0, 0.02, 1.0)
	_splash.emitting = _rain.emitting and _splash.global_position.distance_to(at) < SPLASH_REACH


## What is over the head, and where the ground is for the splashes.
func _look_round(camera: Camera3D) -> void:
	var space: PhysicsDirectSpaceState3D = camera.get_world_3d().direct_space_state
	var at: Vector3 = camera.global_position
	_cover = Cover.OPEN
	var over: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3.UP * ROOF_REACH, 1))
	if not over.is_empty():
		_cover = Cover.CAR if over["collider"] is Vehicle else Cover.ROOF
	elif _is_in_a_cab(camera):
		_cover = Cover.CAR
	var under: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 8.0, 1)
	var ground: Dictionary = space.intersect_ray(under)
	if not ground.is_empty():
		_splash.global_position = (ground["position"] as Vector3) + Vector3.UP * 0.04 + _camera_speed * Vector3(1.0, 0.0, 1.0) * LEAD


## A ray that begins inside the body of the car does not meet it: whoever sits in the cab is asked by the seat.
static func _is_in_a_cab(camera: Camera3D) -> bool:
	for node: Node in camera.get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player.is_multiplayer_authority():
			return player.vehicle != null and player.vehicle.kind == Vehicle.Kind.CAR and player.seat < TruckLayout.CAB_SEATS
	return false


# ---- lightning ------------------------------------------------------------------------------------------------

## Everything is as bright as day at this moment.
func is_flashing() -> bool:
	return is_on and _sun.light_energy > PEAK * 0.12


## Somewhere in the clouds; the thunder comes after it.
func flash(bright: float = 1.0) -> void:
	if not is_on:
		return
	_sun.rotation_degrees = Vector3(randf_range(-65.0, -35.0), randf_range(0.0, 360.0), 0.0)
	var peaks: Array[float] = []
	for blink: int in randi_range(2, 4):
		peaks.append(PEAK * bright * randf_range(0.5, 1.0))
	_blink(peaks)
	var is_near: bool = bright > 0.8
	_thunder(0.35 if is_near else randf_range(1.0, 2.6), is_near, lerpf(-8.0, 3.0, bright), 0.12 * bright)


## A bolt into the ground at `at`, seen and heard at once.
func strike(at: Vector3) -> void:
	if not is_on:
		return
	var bolt: MeshInstance3D = _bolt(at)
	add_child(bolt)
	Vfx.flash(self, at + Vector3.UP * 3.0, FLASH_LIGHT, 9.0, BOLT_REACH, 0.6)
	_sun.look_at_from_position(at + Vector3(12.0, 40.0, 6.0), at)
	_blink([3.2, 2.6, 2.2])
	_thunder(0.0, true, 6.0, 0.6)
	await get_tree().create_timer(BOLT_SECONDS).timeout
	if is_instance_valid(bolt):
		bolt.queue_free()


func _blink(peaks: Array[float]) -> void:
	if _flicker != null:
		_flicker.kill()
	_flicker = create_tween()
	for peak: float in peaks:
		_flicker.tween_property(_sun, ^"light_energy", peak, 0.03)
		_flicker.tween_property(_sun, ^"light_energy", peak * 0.15, randf_range(0.05, 0.12))
	_flicker.tween_property(_sun, ^"light_energy", 0.0, 0.35)


func _thunder(after: float, is_near: bool, level: float, trauma: float) -> void:
	if after > 0.0:
		await get_tree().create_timer(after).timeout
	if not is_on:
		return
	_play("thunder_near" if is_near else "thunder_far", level)
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node.is_multiplayer_authority():
			(node as Player).shake(trauma)


func _play(sound: String, level: float) -> void:
	var speaker: AudioStreamPlayer = AudioStreamPlayer.new()
	speaker.stream = load(FOLDER % sound) as AudioStream
	speaker.volume_db = level
	speaker.bus = Settings.BUS_SFX
	speaker.finished.connect(speaker.queue_free)
	add_child(speaker)
	speaker.play()


## A crooked trunk from the clouds with some branches, as flat strips turned to the camera.
func _bolt(at: Vector3) -> MeshInstance3D:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var side: Vector3 = (camera.global_position - at).cross(Vector3.UP).normalized() if camera != null else Vector3.RIGHT
	var look: StandardMaterial3D = StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.albedo_color = Color(0.86, 0.92, 1.0)
	look.disable_fog = true
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	var strips: ImmediateMesh = ImmediateMesh.new()
	strips.surface_begin(Mesh.PRIMITIVE_TRIANGLES, look)
	var trunk: PackedVector3Array = [at + Vector3(randf_range(-9.0, 9.0), BOLT_HEIGHT, randf_range(-9.0, 9.0))]
	for joint: int in range(1, 14):
		var share: float = joint / 13.0
		var off: float = 3.2 * (1.0 - share)
		trunk.append(trunk[0].lerp(at, share) + Vector3(randf_range(-off, off), 0.0, randf_range(-off, off)))
	_strip(strips, trunk, side, 0.26)
	for branch: int in 4:
		var line: PackedVector3Array = [trunk[randi_range(2, 9)]]
		var way: Vector3 = Vector3(randf_range(-1.0, 1.0), -0.9, randf_range(-1.0, 1.0)).normalized()
		for joint: int in randi_range(3, 5):
			line.append(line[line.size() - 1] + (way + Vector3(randf_range(-0.5, 0.5), 0.0, randf_range(-0.5, 0.5))) * 3.0)
		_strip(strips, line, side, 0.1)
	strips.surface_end()
	var bolt: MeshInstance3D = MeshInstance3D.new()
	bolt.name = "Bolt"
	bolt.top_level = true
	bolt.mesh = strips
	bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return bolt


static func _strip(into: ImmediateMesh, line: PackedVector3Array, side: Vector3, width: float) -> void:
	for index: int in line.size() - 1:
		var from: Vector3 = side * width * (1.0 - 0.6 * index / line.size())
		var to: Vector3 = side * width * (1.0 - 0.6 * (index + 1) / line.size())
		var a: Vector3 = line[index]
		var b: Vector3 = line[index + 1]
		for corner: Vector3 in [a - from, a + from, b + to, a - from, b + to, b - to] as Array[Vector3]:
			into.surface_add_vertex(corner)
