class_name Dream
extends Node3D
## One dream, on the sleeper's own machine: the world far below the farm, the sleeper's second body, the sky that breaks,
## and the rules of what frightens and what kills. The host says how hard the sleeper is being woken (`set_pressure`) and
## when the dream ends; the dream says when the sleeper died in it (`died`) or found the way out of it (`found`: DreamGoal).

signal died(reason: StringName)
signal found

## Far below everything: the farm's lights and sounds do not reach here.
const PLACE: Vector3 = Vector3(0.0, -720.0, 0.0)
const SHELL_HEIGHT: float = 20.0
const MOON_WAY: Vector3 = Vector3(-0.42, 0.52, -0.74)
const DUSK_WAY: Vector3 = Vector3(0.25, 0.35, -1.0)
const MOON: Color = Color(0.62, 0.72, 1.0)
const RED_MOON: Color = Color(1.0, 0.16, 0.10)
const AMBIENT: Color = Color(0.24, 0.29, 0.42)
const PICTURES: String = "res://assets/sky/textures/%s.png"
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
	&"bridge": Color(0.29, 0.10, 0.11), &"house": Color(0.35, 0.14, 0.16), &"field": Color(0.35, 0.14, 0.16), &"tree": Color(0.29, 0.10, 0.11),
}
const DREAM_AIR_ENERGY: Dictionary[StringName, float] = {&"bridge": 0.95, &"house": 1.15, &"field": 1.15, &"tree": 1.05}
const DREAM_MOON: Dictionary[StringName, Color] = {&"field": Color(1.0, 0.72, 0.52), &"tree": Color(1.0, 0.3, 0.18)}
const AMBIENT_ENERGY: Dictionary[StringName, float] = {&"bridge": 0.45, &"house": 0.5, &"field": 0.75, &"tree": 0.8}
const FLOORS: Dictionary[StringName, StringName] = {&"bridge": &"concrete", &"house": &"wood", &"field": &"grass", &"tree": &"grass"}
## Woken for real, the world leans this often, this far (radians) and this long (seconds).
const LEAN_FROM: float = 0.8
const LEAN_EVERY: float = 9.0
const LEAN: Vector2 = Vector2(0.32, 0.55)
const LEAN_HOLDS: float = 2.6
const LEAN_TEASE: float = 0.1
const EYES_OPEN: float = 1.4
const EYES_SHUT: float = 0.7
const HINT_SECONDS: float = 7.0
## Of the height of the picture, which is drawn small and enlarged.
const HINT_SIZE: float = 0.036
const HINT_FOOT: float = 0.1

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
var goal: DreamGoal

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
var _goal_in: float = DreamRules.GOAL_AFTER
var _hint: Label
var _saying: Tween


static func create(theme_index: int, seed_value: int, characters: Array[int]) -> Dream:
	var dream: Dream = Dream.new()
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
	_people.call_deferred(characters)


## The friends need the ways the world has laid out in its `_ready`.
func _people(characters: Array[int]) -> void:
	friends = DreamFriends.create(world, characters)
	friends.realized.connect(_on_realized)
	friends.blink_wanted.connect(func() -> void: world.go_dark(0.35))
	add_child(friends)
	scares = DreamScares.create(world, characters)
	scares.set_physics_process(false)
	scares.caught.connect(func() -> void: die(&"shadow"))
	scares.happened.connect(_on_scare)
	add_child(scares)
	goal = DreamGoal.create(world, theme)
	goal.set_physics_process(false)
	goal.happened.connect(_on_scare)
	goal.hint_wanted.connect(say)
	goal.reached_end.connect(_on_way_out)
	add_child(goal)


func _build_sky() -> void:
	_sky = ShaderMaterial.new()
	_sky.shader = preload("res://game/farmstead/dreams/dream_sky.gdshader")
	_sky.set_shader_parameter(&"void_first", PLAIN_SKY[theme] == "")
	if PLAIN_SKY[theme] != "":
		_sky.set_shader_parameter(&"sky_a", load(PICTURES % PLAIN_SKY[theme]))
	_sky.set_shader_parameter(&"sky_b", load(PICTURES % DREAM_SKY[theme]))
	_sky.set_shader_parameter(&"star_tex", load(PICTURES % "sky_stars"))
	_sky.set_shader_parameter(&"cloud_tex", load(PICTURES % "sky_clouds"))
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


func _build_screen() -> void:
	_screen = ShaderMaterial.new()
	_screen.shader = preload("res://game/farmstead/dreams/dream_screen.gdshader")
	_screen.set_shader_parameter(&"shut", 1.0)
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "Screen"
	var rect: ColorRect = ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.material = _screen
	layer.add_child(rect)
	# The HUD is hidden in a dream: what has to be said is said here.
	_hint = Label.new()
	_hint.name = "Hint"
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_hint.add_theme_constant_override(&"outline_size", 4)
	_hint.modulate.a = 0.0
	layer.add_child(_hint)
	add_child(layer)


func _ready() -> void:
	walker.camera.fov = Settings.field_of_view
	walker.camera.make_current()
	_blink(1.0, 0.0, EYES_OPEN)


func _blink(from: float, to: float, seconds: float) -> void:
	create_tween().tween_method(func(amount: float) -> void: _screen.set_shader_parameter(&"shut", amount), from, to, seconds)


## A line of help at the foot of the picture, for a while.
func say(key: String) -> void:
	var height: float = get_viewport().get_visible_rect().size.y
	_hint.add_theme_font_size_override(&"font_size", maxi(roundi(height * HINT_SIZE), 11))
	_hint.offset_bottom = -height * HINT_FOOT
	_hint.text = tr(key)
	if _saying != null:
		_saying.kill()
	_saying = create_tween()
	_saying.tween_property(_hint, "modulate:a", 1.0, 0.6)
	_saying.tween_interval(HINT_SECONDS)
	_saying.tween_property(_hint, "modulate:a", 0.0, 1.2)


func set_pressure(value: float) -> void:
	if value > pressure + 0.04:
		walker.shake((value - pressure) * 1.5)
	pressure = clampf(value, 0.0, 1.0)
	world.pressure = pressure
	if scares != null:
		scares.pressure = pressure
		scares.lethal = DreamRules.is_lethal(pressure)
	# Shaken in earnest nobody goes on dreaming of a walk with friends.
	if pressure > 0.25 and friends != null and not is_realized:
		friends.finish()


func _on_realized() -> void:
	is_realized = true
	walker.slow = false
	_sky_in = DreamRules.SKY_DELAY
	scares.set_physics_process(true)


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
		_sky_in -= delta * (1.0 + 3.0 * pressure)
	else:
		sky_broken = minf(sky_broken + delta * (1.0 + 4.0 * pressure) / DreamRules.SKY_SECONDS, 1.0)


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
	_environment.ambient_light_energy = lerpf(AMBIENT_ENERGY[theme], DREAM_AIR_ENERGY[theme] * (1.0 + 0.7 * noise), changed)
	if _screen != null:
		_screen.set_shader_parameter(&"pressure", pressure)
		_screen.set_shader_parameter(&"calm", 0.25 * minf(sky_broken * 4.0, 1.0))
	if _moon != null:
		_moon.light_color = MOON.lerp(DREAM_MOON[theme], sky_broken).lerp(RED_MOON, noise)
		_moon.light_energy = 0.3 + 0.15 * sky_broken
	if ears != null:
		ears.set_static(noise)


func _physics_process(delta: float) -> void:
	if goal != null and not is_over:
		_call_on(delta)
	if pressure < LEAN_FROM or is_over or not is_realized:
		return
	_lean_in -= delta
	if _lean_in <= 0.0:
		_lean_in = LEAN_EVERY
		lean(randf_range(LEAN.x, LEAN.y), 2.0)


## The way out calls from the first moments on; its rules count once one knows that it is a dream.
func _call_on(delta: float) -> void:
	if _goal_in > 0.0:
		_goal_in -= delta
		if _goal_in <= 0.0:
			goal.set_physics_process(true)
			goal.begin()
	goal.is_armed = is_realized
	# Who is already on the way needs no friends to follow.
	if goal.index > 0 and not is_realized:
		friends.finish()
	scares.tension = DreamRules.GOAL_TENSION * goal.index / (DreamRules.GOAL_MARKS - 1)


## Out: the eyes shut, and the host is told.
func _on_way_out() -> void:
	if is_over:
		return
	fade_out()
	found.emit()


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
			walker.shake(1.0)
			_flash = 0.6


func _on_fell() -> void:
	if DreamRules.is_lethal(pressure):
		die(&"fall")
		return
	world.return_to_safe()
	_on_scare(&"jump", walker.position)


## The sleeper dies in the dream: the picture goes black and the host is told. Believed only while the dream may kill.
func die(reason: StringName) -> void:
	if is_over or not DreamRules.is_lethal(pressure):
		return
	fade_out()
	ears.play(&"death", walker.position + walker.forward())
	died.emit(reason)


func fade_out() -> void:
	if is_over:
		return
	is_over = true
	walker.frozen = true
	if scares != null:
		scares.set_physics_process(false)
	_blink(0.0, 1.0, EYES_SHUT)


## The host did not believe the death (the pressure had fallen again) or the way out: the dream goes on.
func go_on() -> void:
	is_over = false
	walker.frozen = false
	world.return_to_safe()
	if goal != null and goal.is_over:
		goal.go_on()
	if scares != null and is_realized:
		scares.set_physics_process(true)
	_blink(1.0, 0.0, EYES_SHUT)
