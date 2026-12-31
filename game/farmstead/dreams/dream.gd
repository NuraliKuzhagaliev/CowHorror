class_name Dream
extends Node3D
## One dream, on the sleeper's own machine: the world far below the farm, the sleeper's second body, the sky that breaks,
## and the rules of what frightens and what kills. The host says how hard the sleeper is being woken (`set_pressure`) and
## when the dream ends; the dream says when the sleeper died in it (`died`) or walked the way out of it (`found`: DreamWay, DreamScale).

signal died(reason: StringName)
signal found

## Arman has shown the rule of the marks: whoever has seen it is shown it shorter in their next dream (DreamDirector).
signal taught

## Far below everything: the farm's lights and sounds do not reach here.
const PLACE: Vector3 = Vector3(0.0, -720.0, 0.0)
const SHELL_HEIGHT: float = 20.0
const MOON_WAY: Vector3 = Vector3(-0.42, 0.52, -0.74)
const DUSK_WAY: Vector3 = Vector3(0.25, 0.35, -1.0)
const MOON: Color = Color(0.62, 0.72, 1.0)
const RED_MOON: Color = Color(1.0, 0.16, 0.10)
const AMBIENT: Color = Color(0.24, 0.29, 0.42)
const PICTURES: String = "res://assets/sky/textures/%s.png"
const SKY_SHADER: Shader = preload("res://game/farmstead/dreams/dream_sky.gdshader")
const SCREEN_SHADER: Shader = preload("res://game/farmstead/dreams/dream_screen.gdshader")
## The sky one falls asleep under ("" : blackness) and the one of the nightmare.
const PLAIN_SKY: Dictionary[StringName, String] = {
	&"bridge": "", &"house": "sky_2_night_stars", &"field": "sky_2_night_stars", &"tree": "sky_3_night_clouds",
}
const DREAM_SKY: Dictionary[StringName, String] = {
	&"bridge": "sky_6_dream_eclipse", &"house": "sky_5_dream_red_moon", &"field": "sky_5_dream_red_moon", &"tree": "sky_6_dream_eclipse",
}
## Stars and clouds over the plain sky (the layers of sky_psx.gdshaderinc).
const STARS: Vector3 = Vector3(1.0, 0.0, 0.0)
const CLOUDS: Vector3 = Vector3(0.0, 1.0, 1.0)
const DUSK_YAW: float = 0.35
## The air and the light of the moon under the sky of the nightmare.
const DREAM_AIR: Dictionary[StringName, Color] = {
	&"bridge": Color(0.29, 0.10, 0.11), &"house": Color(0.35, 0.14, 0.16), &"field": Color(0.35, 0.14, 0.16), &"tree": Color(0.34, 0.17, 0.15),
}
const DREAM_AIR_ENERGY: Dictionary[StringName, float] = {&"bridge": 0.95, &"house": 1.15, &"field": 1.8, &"tree": 3.0}
const DREAM_MOON: Dictionary[StringName, Color] = {&"field": Color(1.0, 0.72, 0.52), &"tree": Color(1.0, 0.3, 0.18)}
const AMBIENT_ENERGY: Dictionary[StringName, float] = {&"bridge": 0.45, &"house": 0.5, &"field": 0.75, &"tree": 0.8}
const FLOORS: Dictionary[StringName, StringName] = {&"bridge": &"concrete", &"house": &"wood", &"field": &"grass", &"tree": &"grass"}
## Woken for real, the world leans this often, this far (radians) and this long (seconds).
const LEAN_FROM: float = 0.8
## Shaken harder than this nobody goes on dreaming of friends.
const WOKEN_FROM: float = 0.25
const LEAN_EVERY: float = 9.0
const LEAN: Vector2 = Vector2(0.32, 0.55)
const LEAN_HOLDS: float = 2.6
const LEAN_TEASE: float = 0.1
## With all lamps out (DreamWorld.is_black) so much of the light of the air is gone too.
const GLOOM: float = 0.93
## The living eyes open when so much of the place has rotted: in the third minute.
const EYES_FROM: float = 0.6
const EYES_OPEN: float = 1.4
const EYES_SHUT: float = 0.7

var theme: StringName
var pressure: float = 0.0
## 0 the sky one fell asleep under, 1 that of the nightmare.
var sky_broken: float = 0.0
## 0 none, 1 red noise all over it.
var noise: float = 0.0
var is_realized: bool = false
var is_over: bool = false

var world: DreamWorld
var walker: DreamWalker
var friends: DreamFriends
var scares: DreamScares
var ears: DreamEars
var way: DreamWay
var follower: DreamFollower
var trap: DreamTrap
var lesson: DreamLesson
var frights: DreamFrights
## The sleeper's own character: a dream can show them themselves.
var own_character: int = 0
## The sleeper has seen the rule shown in a dream before this one.
var knows_the_rule: bool = false
var scale_of_it: DreamScale = DreamScale.new()

var _sky: ShaderMaterial
var _shell: MeshInstance3D
var _moon: DirectionalLight3D
var _environment: Environment
var _screen: ShaderMaterial
var _sky_in: float = -1.0
var _lean_in: float = LEAN_EVERY
var _leaning: Tween
var _flash: float = 0.0
var _known_for: float = 0.0
## The last shock: its strength now, how long it still holds, how long it ebbs.
var _shock: Vector3 = Vector3(0.0, 0.0, 1.0)
## Seconds until the eyes shut on the way out, and until the one comes that kills (below 0: not yet).
var _out_in: float = -1.0
var _horizon: DreamHorizon = DreamHorizon.new()
var _doom_in: float = -1.0
var _is_trapped: bool = false
## Made gently and not all there yet: the eyes stay shut.
var _is_unseen: bool = false


## `gently`: made over several frames while the eyes are still shut; else all of it at once.
static func create(theme_index: int, seed_value: int, characters: Array[int], knows: bool = false, gently: bool = false) -> Dream:
	var dream: Dream = Dream.new()
	dream.knows_the_rule = knows
	dream._is_unseen = gently
	dream.name = "Dream"
	dream.theme = DreamRules.THEMES[clampi(theme_index, 0, DreamRules.THEMES.size() - 1)]
	dream.position = PLACE
	dream._build(seed_value, characters)
	return dream


func _build(seed_value: int, characters: Array[int]) -> void:
	_environment = Environment.new()
	_environment.background_mode = Environment.BG_COLOR
	_environment.background_color = Color.BLACK
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world = DreamWorld.create(theme, seed_value)
	world.is_gentle = _is_unseen
	walker = DreamWalker.create(_environment)
	walker.position = DreamWorld.START_AT
	walker.surface = FLOORS[theme]
	world.walker = walker
	add_child(world)
	add_child(walker)
	_build_sky()
	ears = DreamEars.create(theme)
	add_child(ears)
	_build_screen()
	world.fell.connect(_on_fell)
	world.sound.connect(func(what: StringName, at: Vector3) -> void: ears.play(what, at))
	_people.call_deferred(characters)


## The friends need the ways the world has laid out in its `_ready`.
func _people(characters: Array[int]) -> void:
	friends = DreamFriends.create(world, characters)
	friends.realized.connect(_on_realized)
	friends.blink_wanted.connect(func() -> void: world.go_dark(0.35))
	add_child(friends)
	scares = DreamScares.create(world, characters)
	scares.caught.connect(func() -> void: die(&"shadow"))
	scares.happened.connect(_on_scare)
	add_child(scares)
	way = DreamWay.create(world)
	way.reached.connect(_on_mark)
	add_child(way)
	follower = DreamFollower.create(world)
	follower.caught.connect(func() -> void: die(&"behind"))
	add_child(follower)
	_lay_trap()
	lesson = DreamLesson.create(world, way, knows_the_rule)
	lesson.over.connect(_on_taught)
	add_child(lesson)
	frights = DreamFrights.create(world, ears, way, characters, own_character, _screen)
	frights.struck.connect(_on_struck)
	add_child(frights)
	# While the friends walk ahead all is as in reality. Only now that they are in the tree: `ready` switches it on.
	for asleep: Node in [scares, way, trap, lesson, frights]:
		asleep.set_physics_process(false)


func _lay_trap() -> void:
	trap = DreamTrap.create(world)
	if trap is DreamTrapRoom:
		(trap as DreamTrapRoom).watch(way as DreamWayHouse)
	trap.entered.connect(func() -> void:
		way.pause()
		lesson.stop()
		frights.stop(false)
		_is_trapped = true
		scares.is_quiet = true)
	trap.left.connect(func() -> void:
		way.resume()
		_is_trapped = false
		scares.is_quiet = way.is_over)
	trap.leapt.connect(func(from: Vector3) -> void: scares.leap(from))
	trap.blinked.connect(func() -> void: _blink(1.0, 0.0, 0.5))
	add_child(trap)


func _build_sky() -> void:
	_sky = ShaderMaterial.new()
	_sky.shader = SKY_SHADER
	_sky.set_shader_parameter(&"void_first", PLAIN_SKY[theme] == "")
	if not _is_unseen:
		_hang_pictures()
	_sky.set_shader_parameter(&"mix_a", CLOUDS if theme == &"tree" else STARS)
	_sky.set_shader_parameter(&"yaw", DUSK_YAW if theme == &"tree" else atan2(MOON_WAY.x, -MOON_WAY.z))
	_sky.set_shader_parameter(&"pixel", 2.0)
	_shell = MeshInstance3D.new()
	_shell.name = "Sky"
	_shell.mesh = DreamKit.shell()
	_shell.material_override = _sky
	_shell.layers = DreamBuilder.LAYER
	_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shell.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_shell)
	if theme == &"field" or theme == &"tree":
		_moon = DirectionalLight3D.new()
		_moon.name = "Moon"
		_moon.light_cull_mask = DreamBuilder.LAYER
		_moon.layers = DreamBuilder.LAYER
		_moon.shadow_enabled = false
		_moon.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
		var way: Vector3 = MOON_WAY if theme == &"field" else DUSK_WAY
		_moon.basis = Basis.looking_at(-way)
		add_child(_moon)
	_paint_sky()


## The pictures of the sky.
func _hang_pictures() -> void:
	if PLAIN_SKY[theme] != "":
		_sky.set_shader_parameter(&"sky_a", load(PICTURES % PLAIN_SKY[theme]))
	_sky.set_shader_parameter(&"sky_b", load(PICTURES % DREAM_SKY[theme]))
	_sky.set_shader_parameter(&"star_tex", load(PICTURES % "sky_stars"))
	_sky.set_shader_parameter(&"cloud_tex", load(PICTURES % "sky_clouds"))


func _build_screen() -> void:
	_screen = ShaderMaterial.new()
	_screen.shader = SCREEN_SHADER
	_screen.set_shader_parameter(&"shut", 1.0)
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "Screen"
	var rect: ColorRect = ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.material = _screen
	layer.add_child(rect)
	add_child(layer)


func _ready() -> void:
	walker.camera.fov = Settings.field_of_view
	walker.camera.make_current()
	if not _is_unseen:
		_blink(1.0, 0.0, EYES_OPEN)


## Behind the shut eyes a piece of the world is made each tick, then the sky; then they open.
func _open_when_it_stands() -> void:
	if world.stands():
		_is_unseen = false
		_hang_pictures()
		_blink(1.0, 0.0, EYES_OPEN)


func _blink(from: float, to: float, seconds: float) -> void:
	create_tween().tween_method(func(amount: float) -> void: _screen.set_shader_parameter(&"shut", amount), from, to, seconds)


func set_pressure(value: float) -> void:
	if value > pressure + 0.04:
		walker.shake((value - pressure) * 1.5)
	pressure = clampf(value, 0.0, 1.0)
	world.pressure = pressure
	# Shaken in earnest nobody goes on dreaming of a walk with friends.
	if pressure > WOKEN_FROM and friends != null:
		if not is_realized:
			friends.finish()
		lesson.stop()


func _on_realized() -> void:
	is_realized = true
	walker.slow = false
	_sky_in = DreamRules.SKY_DELAY
	scares.set_physics_process(true)
	way.set_physics_process(true)
	way.begin()
	follower.come()
	trap.set_physics_process(true)
	lesson.set_physics_process(true)
	frights.prepare_all()
	frights.set_physics_process(true)
	if pressure > WOKEN_FROM:
		lesson.stop()


## Nothing else frightens while he shows it.
func _on_taught(was_seen: bool) -> void:
	scares.rest()
	if was_seen:
		taught.emit()


func _process(delta: float) -> void:
	_shell.position = Vector3(walker.position.x, SHELL_HEIGHT, walker.position.z)
	if is_realized:
		# A hitch of the machine must not eat the sky at once.
		_break_sky(minf(delta, 0.1))
		_drive_noise(minf(delta, 0.1))
	_flash = maxf(_flash - delta * 5.0, 0.0)
	_paint_sky()


func _break_sky(delta: float) -> void:
	if _sky_in > 0.0:
		_sky_in -= delta * (1.0 + DreamRules.SKY_DELAY_WOKEN * pressure)
	else:
		sky_broken = minf(sky_broken + delta * (1.0 + DreamRules.SKY_WOKEN * pressure) / DreamRules.SKY_SECONDS, 1.0)


## What happens tears at the sky: suddenly, and then it ebbs.
func shock(what: StringName) -> void:
	if not is_realized or not DreamRules.SHOCKS.has(what):
		return
	var blow: Vector3 = DreamRules.SHOCKS[what]
	if blow.x >= _shock.x:
		_shock = blow


func _drive_noise(delta: float) -> void:
	_known_for += delta
	if _shock.y > 0.0:
		_shock.y -= delta
	else:
		_shock.x = maxf(_shock.x - delta / _shock.z, 0.0)
	var wanted: float = DreamRules.noise(pressure, _shock.x, _known_for)
	noise = move_toward(noise, wanted, delta * (DreamRules.NOISE_RISE if wanted > noise else DreamRules.NOISE_EBB))


func _paint_sky() -> void:
	_sky.set_shader_parameter(&"dream", sky_broken)
	_sky.set_shader_parameter(&"noise", noise)
	_sky.set_shader_parameter(&"pressure", pressure)
	_sky.set_shader_parameter(&"red_amount", 0.9 + 0.1 * pressure)
	_sky.set_shader_parameter(&"flash", minf(_flash, 0.85))
	var changed: float = smoothstep(0.1, 0.9, sky_broken)
	_environment.ambient_light_color = AMBIENT.lerp(DREAM_AIR[theme], changed)
	_environment.ambient_light_energy = lerpf(AMBIENT_ENERGY[theme], DREAM_AIR_ENERGY[theme] * (1.0 + 0.7 * noise), changed) * (1.0 - GLOOM * world.gloom)
	if _screen != null:
		_screen.set_shader_parameter(&"pressure", pressure)
		_screen.set_shader_parameter(&"calm", 0.25 * minf(sky_broken * 4.0, 1.0))
	if _moon != null:
		_moon.light_color = MOON.lerp(DREAM_MOON[theme], sky_broken).lerp(RED_MOON, noise)
		_moon.light_energy = 0.3 + 0.15 * sky_broken
	if ears != null:
		ears.set_static(noise)


func _physics_process(delta: float) -> void:
	if _is_unseen and not is_over:
		_open_when_it_stands()
	if is_realized and not is_over:
		_weigh(delta)
	_horizon.advance(delta, world.scenery.is_long(walker.position), world.rot, Settings.camera_shake)
	walker.roll = _horizon.angle
	if pressure < LEAN_FROM or is_over or not is_realized:
		return
	_lean_in -= delta
	if _lean_in <= 0.0:
		_lean_in = LEAN_EVERY
		lean(randf_range(LEAN.x, LEAN.y), 2.0)


## The scale one tick later, and what comes of it.
func _weigh(delta: float) -> void:
	scale_of_it.advance(delta)
	var dread: float = scale_of_it.dread()
	ears.dread = dread
	follower.dread = dread
	follower.hush = ears.hushed()
	scares.open_eyes = smoothstep(EYES_FROM, 1.0, world.rot)
	scares.pressure = pressure
	var is_shown: bool = not lesson.is_over()
	frights.is_held = is_shown or _is_trapped or way.is_over or pressure > WOKEN_FROM
	scares.is_waiting = lesson.arman != null or frights.is_busy()
	scares.dread = dread
	scares.lethal = is_deadly()
	world.rot = scale_of_it.rot()
	if _out_in > 0.0:
		_out_in -= delta
		if _out_in <= 0.0:
			fade_out()
			found.emit()
	elif scale_of_it.is_doomed():
		_come_to_an_end(delta)


## Down at -100: nothing any more for a moment, then the one who was behind them all the time comes round.
func _come_to_an_end(delta: float) -> void:
	if _doom_in < 0.0:
		_doom_in = randf_range(DreamRules.DOOM_AFTER.x, DreamRules.DOOM_AFTER.y)
		way.is_over = true
		scares.is_quiet = true
		frights.stop()
	_doom_in -= delta
	if _doom_in <= 0.0:
		_doom_in = DreamRules.DOOM_AFTER.y
		ears.silence(DreamFollower.ROUND_IN)
		follower.come_round()


func _on_mark(is_right: bool, from: Vector3) -> void:
	if not is_right:
		scale_of_it.fall_for_it()
		scares.leap(from)
		return
	scale_of_it.reach(way.gain())
	ears.hush(walker.position)
	if scale_of_it.is_out():
		# The last mark is the way out.
		way.is_over = true
		scares.is_quiet = true
		frights.stop()
		_out_in = DreamRules.OUT_AFTER


## The world leans over about the sleeper and comes back.
func lean(angle: float, seconds: float) -> void:
	if _leaning != null:
		_leaning.kill()
	walker.tilt_axis = Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
	_leaning = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_SINE)
	_leaning.tween_property(walker, "tilt", angle, seconds)
	_leaning.tween_interval(LEAN_HOLDS)
	_leaning.tween_property(walker, "tilt", 0.0, seconds)


func _on_scare(what: StringName, at: Vector3) -> void:
	ears.play(what, at)
	shock(what)
	match what:
		&"flash":
			_flash = 1.0
		&"lean":
			lean(LEAN_TEASE, 1.0)
		&"jump":
			scale_of_it.be_scared()
			walker.shake(1.0)
			_flash = 0.6


## A great fright: the sky tears and the picture shakes, but it costs nothing.
func _on_struck() -> void:
	shock(&"friend")
	walker.shake(0.7)
	scares.rest()


## It kills now: they are being woken hard, or the scale is down at its end.
func is_deadly() -> bool:
	return DreamRules.is_lethal(pressure) or scale_of_it.is_doomed()


func _on_fell() -> void:
	if is_deadly():
		die(&"fall")
		return
	world.return_to_safe()
	_on_scare(&"jump", walker.position)


## The sleeper dies in the dream: the picture goes black and the host is told. Believed only while the dream may kill.
func die(reason: StringName) -> void:
	if is_over or not is_deadly():
		return
	fade_out()
	ears.play(&"death", walker.position + walker.forward())
	died.emit(reason)


func fade_out() -> void:
	if is_over:
		return
	is_over = true
	walker.frozen = true
	if frights != null:
		frights.stop()
	if scares != null:
		scares.set_physics_process(false)
	if ears != null:
		ears.dread = -1.0
	_blink(0.0, 1.0, EYES_SHUT)


## The host did not believe the death (the pressure had fallen again) or the way out: the dream goes on.
func go_on() -> void:
	is_over = false
	walker.frozen = false
	world.return_to_safe()
	follower.go_back()
	if scale_of_it.is_out():
		_out_in = DreamRules.DOOM_AFTER.y
	if scares != null and is_realized:
		scares.set_physics_process(true)
	_blink(1.0, 0.0, EYES_SHUT)
