extends Node
## Not shipped. Pictures of the farm as a player sees it, in the real game (Main), from a list.
## godot --path . --resolution 1280x720 res://tools/farm/farm_look.tscn -- OUT_FOLDER LIST.json
## The list: [{"n": name, "f": [feet], "t": [looks at], "open": "all" | "none" | ["house_fridge_a", ...], "day": true, "torch": true, "hold": "soda", "bare": true}, ...]
## `"film": "ROW"` (a Poltergeist.Kind) lets that come and takes `frames` pictures, one `every` so many seconds, `turn` ones after the eyes went to `then`;
## `doors` stand open before.
## `open`, `day`, `torch` stay as they were until the next that says otherwise. `bare`: no hands, no HUD.

const MAIN: PackedScene = preload("res://core/main.tscn")
const SETTLES: int = 20

var _out: String
var _main: Node
var _level: Node3D
var _player: Player
var _sun: DirectionalLight3D
var _night: Environment
var _held: WorldItem


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	var shots: Array = JSON.parse_string(FileAccess.get_file_as_string(args[1])) as Array
	get_window().set_flag(Window.FLAG_NO_FOCUS, true)
	Settings.brightness_seen = true
	_main = MAIN.instantiate()
	add_child(_main)
	await _frames(20)
	Settings.show_fps = false
	Settings.apply()
	for menu: Node in _main.find_children("*", "MainMenu", true, false):
		(menu as MainMenu).dismiss()
	CutscenePlayer.enabled = false
	_main.call(&"_start_chapter", 2)
	while not _find_level():
		await get_tree().process_frame
	await get_tree().create_timer(7.0).timeout
	_player = Graybox.players(get_tree())[0]
	_player.set_physics_process(false)
	(_level.get(&"story") as Node).set_physics_process(false)
	(_level.get(&"scares") as Node).set_physics_process(false)
	_sun = DirectionalLight3D.new()
	_sun.rotation = Vector3(-0.9, 0.7, 0.0)
	_sun.light_energy = 0.55
	_sun.visible = false
	_level.add_child(_sun)
	for shot: Dictionary in shots:
		await _take(shot)
	get_tree().quit()


func _find_level() -> bool:
	for node: Node in _main.find_children("*", "FarmsteadStory", true, false):
		_level = node.get_parent() as Node3D
	return _level != null and not Graybox.players(get_tree()).is_empty()


func _frames(count: int) -> void:
	for _i: int in count:
		await get_tree().process_frame


static func _point(numbers: Variant) -> Vector3:
	var list: Array = numbers as Array
	return Vector3(float(list[0]), float(list[1]), float(list[2]))


func _take(shot: Dictionary) -> void:
	if shot.has("day"):
		_make_day(bool(shot["day"]))
	if shot.has("torch"):
		await _light(bool(shot["torch"]))
	if shot.has("open"):
		await _open(shot["open"])
	if shot.has("hold"):
		await _hold(StringName(str(shot["hold"])))
	var feet: Vector3 = _point(shot["f"])
	var to: Vector3 = _point(shot["t"]) - feet - Vector3.UP * 1.62
	_player.global_position = feet
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	_player.rotation.y = atan2(-to.x, -to.z)
	_player.set_pitch(atan2(to.y, Vector2(to.x, to.z).length()))
	for arms: Node in _player.find_children("*", "FirstPersonArms", true, false):
		(arms as Node3D).visible = not bool(shot.get("bare", false))
	if shot.has("say"):
		var who: Node3D = _level.find_child(str(shot["say"]), true, false) as Node3D
		print("SAY %s %s frozen %s" % [who.name, who.global_position, who.get("freeze")])
	await _frames(SETTLES)
	if shot.has("film"):
		await _film(shot)
	else:
		await _save(str(shot["n"]))


func _save(called: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, called])


func _film(shot: Dictionary) -> void:
	var ghost: Poltergeist = Poltergeist.of(_level)
	ghost.set_physics_process(false)
	for called: Variant in shot.get("doors", []) as Array:
		var door: Door = _level.find_child(str(called), true, false) as Door
		door.swing(true, door.middle() + door.global_basis.z * float(shot.get("side", 1.0)), 0.05)
	await get_tree().create_timer(1.0).timeout
	var kind: Poltergeist.Kind = Poltergeist.Kind[str(shot["film"])]
	var came: bool = ghost.play(kind, _player)
	print("FILM %s %s" % [shot["n"], "came" if came else "has nothing that fits"])
	var every: float = float(shot.get("every", 0.25))
	for frame: int in int(shot.get("frames", 9)):
		if frame == int(shot.get("turn", -1)):
			var to: Vector3 = _point(shot["then"]) - _player.global_position - Vector3.UP * 1.62
			_player.rotation.y = atan2(-to.x, -to.z)
			_player.set_pitch(atan2(to.y, Vector2(to.x, to.z).length()))
		var took: float = Time.get_ticks_msec()
		await _save("%s_%02d" % [shot["n"], frame])
		took = (Time.get_ticks_msec() - took) / 1000.0
		while took < every:
			var delta: float = get_physics_process_delta_time()
			await get_tree().physics_frame
			ghost._run_steps(delta)
			took += delta


## Even light everywhere: what the night hides is seen. Not a look of the game.
func _make_day(on: bool) -> void:
	var sky: WorldEnvironment = _level.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment
	if _night == null:
		_night = sky.environment
	_sun.visible = on
	if not on:
		sky.environment = _night
		return
	var day: Environment = _night.duplicate() as Environment
	day.background_mode = Environment.BG_COLOR
	day.background_color = Color(1.0, 0.0, 1.0)
	day.fog_enabled = false
	day.volumetric_fog_enabled = false
	day.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	day.ambient_light_color = Color.WHITE
	day.ambient_light_energy = 1.1
	sky.environment = day


func _light(on: bool) -> void:
	if on and ItemCatalog.carried(_player, ItemCatalog.FLASHLIGHT) == null:
		(_level.get_node(FarmSupplies.NODE_NAME) as FarmSupplies).items["TorchBarnTable"].take(_player)
		await _frames(60)
	if _player.flashlight.is_on != on:
		_player.flashlight.toggle()
		await _frames(10)


func _open(which: Variant) -> void:
	var furniture: Openables = _level.get(&"furniture") as Openables
	for part: Openables.Part in furniture.parts:
		furniture.set_open(part, which is String and str(which) == "all" or which is Array and (which as Array).has(part.id))
	await get_tree().create_timer(0.9).timeout


## Nothing else is carried then.
func _hold(id: StringName) -> void:
	if _held != null:
		_held.use_up()
		await _frames(40)
	var made: WorldItem = StartKit.WORLD_ITEM.instantiate() as WorldItem
	made.data = ItemCatalog.data(id)
	made.name = "Look%s%d" % [String(id).to_pascal_case(), Time.get_ticks_msec()]
	made.position = _player.global_position + Vector3.UP
	_level.add_child(made)
	made.take(_player)
	_held = made
	await get_tree().create_timer(1.0).timeout
	if _player.inspect.is_open():
		_player.inspect.close()
	await get_tree().create_timer(0.8).timeout
