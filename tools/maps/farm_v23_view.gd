extends Node
## The farm of map set v23 at the places the chapter uses: the yard, the main gate before and after each hit, furniture
## shut and open, a hanging wire that sparks, the papers, the storm.
## godot --path . --resolution 960x540 res://tools/maps/farm_v23_view.tscn -- OUT_PREFIX [bright] [group ...]

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
## Group -> shot -> [from, to].
const VIEWS: Dictionary[String, Dictionary] = {
	"yard": {
		"yard_from_gap": [Vector3(76.0, 1.65, -3.0), Vector3(84.0, 2.0, -40.0)],
		"yard_house": [Vector3(84.0, 1.65, -44.0), Vector3(66.0, 3.0, -46.0)],
		"yard_washing": [Vector3(78.0, 1.65, -66.0), Vector3(50.0, 1.2, -64.0)],
		"yard_gate_far": [Vector3(112.0, 1.65, -66.0), Vector3(140.0, 2.0, -70.0)],
		"yard_living": [Vector3(58.0, 2.2, -41.5), Vector3(54.0, 2.1, -37.0)],
	},
	"loot": {
		"loot_fridge": [Vector3(63.8, 2.1, -46.4), Vector3(65.5, 1.3, -47.2)],
		"loot_buffet": [Vector3(54.4, 2.2, -54.4), Vector3(52.5, 1.4, -54.8)],
		"loot_nightstand": [Vector3(63.5, 4.9, -43.4), Vector3(62.8, 4.0, -43.6)],
		"loot_garage": [Vector3(95.8, 1.7, -68.8), Vector3(96.4, 1.3, -67.0)],
		"loot_hangar": [Vector3(114.4, 1.7, -8.4), Vector3(114.7, 1.3, -6.6)],
		"loot_cowshed": [Vector3(42.6, 1.6, -6.6), Vector3(43.0, 0.7, -5.2)],
	},
	"papers": {
		"paper_book": [Vector3(66.6, 5.1, -33.6), Vector3(66.75, 4.36, -32.87)],
		"paper_news_house": [Vector3(65.3, 2.3, -34.0), Vector3(65.62, 1.49, -34.55)],
		"paper_news_garage": [Vector3(92.4, 1.7, -66.4), Vector3(92.75, 0.92, -67.03)],
	},
	"gate": {"gate": [Vector3(131.0, 1.65, -68.5), Vector3(140.0, 2.0, -70.0)]},
}

var _prefix: String
var _level: Node3D
var _camera: Camera3D


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_prefix = args[0]
	add_child(NoiseSystem.new())
	_level = (load("res://levels/farmstead/farmstead.tscn") as PackedScene).instantiate() as Node3D
	add_child(_level)
	(_level.get(&"story") as Node).set_physics_process(false)
	if args.has("bright"):
		var environment: Environment = (_level.get_node(^"Sky") as WorldEnvironment).environment
		environment.fog_enabled = false
		environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		environment.ambient_light_color = Color.WHITE
		environment.ambient_light_energy = 0.8
	_camera = Camera3D.new()
	_camera.fov = 75.0
	add_child(_camera)
	_camera.make_current()
	var torch: SpotLight3D = SpotLight3D.new()
	torch.spot_range = 26.0
	torch.spot_angle = 34.0
	torch.light_energy = 3.0
	_camera.add_child(torch)
	await _wait(1.0)
	for group: String in args.slice(1):
		if VIEWS.has(group):
			await _views(VIEWS[group])
		if has_method(&"_also_%s" % group):
			await call(&"_also_%s" % group)
	get_tree().quit()


func _views(views: Dictionary) -> void:
	for shot: String in views:
		await _shot(shot, views[shot][0], views[shot][1])


func _also_gate() -> void:
	var gate: YardGate = _level.get(&"gate") as YardGate
	for hit: int in YardGate.HITS:
		gate._apply_hits(hit + 1, true)
		await _wait(0.8)
		await _shot("gate_hit_%d" % (hit + 1), VIEWS["gate"]["gate"][0], VIEWS["gate"]["gate"][1])


## The same furniture with everything open.
func _also_loot() -> void:
	var furniture: Openables = _level.get(&"furniture") as Openables
	for part: Openables.Part in furniture.parts:
		furniture.set_open(part, true)
	await _wait(0.8)
	for shot: String in VIEWS["loot"]:
		await _shot(shot + "_open", VIEWS["loot"][shot][0], VIEWS["loot"][shot][1])


## The reader: a newspaper on both sides, a loose half, the diary with some halves and in print.
func _also_papers() -> void:
	var notebook: Notebook = Notebook.new()
	add_child(notebook)
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	var reader: PaperReader = PaperReader.new()
	layer.add_child(reader)
	var player: Player = PLAYER.instantiate() as Player
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector3(66.4, 3.4, -32.0)
	_camera.make_current()
	PaperReader.open(player, "news_05")
	await _shoot("read_news_a")
	reader.turn(1)
	await _shoot("read_news_b")
	for number: int in [2, 5, 8, 10]:
		Diary.find_sheet(number)
	PaperReader.open(player, "diary_05")
	await _shoot("read_half")
	Diary.find_book()
	PaperReader.open(player, "diary_book")
	await _shoot("read_cover")
	PaperReader.open(player, "diary_05")
	await _wait(0.45)
	await _save_picture("read_fly")
	await _shoot("read_diary")
	reader.turn(-1)
	reader.is_text_shown = true
	reader._write()
	await _shoot("read_print")
	TranslationServer.set_locale("ru")
	reader.turn(3)
	await _shoot("read_late")
	reader.close()


## Every paper of the farm from half a step away, out of the surface it lies on.
func _also_sheets() -> void:
	var papers: Papers = _level.get(&"papers") as Papers
	papers.is_below_open = true
	FarmsteadKit.reveal_underground(_level.get(&"farm") as Node3D, true)
	for id: String in papers.sheets:
		var at: Transform3D = papers.sheets[id].global_transform
		_camera.look_at_from_position(at * Vector3(0.0, 0.8, 0.55), at.origin, Vector3.UP if absf(at.basis.y.y) < 0.9 else -at.basis.z)
		_camera.reset_physics_interpolation()
		await _wait(0.3)
		await _save_picture("sheet_" + id)


func _shoot(shot: String) -> void:
	await _wait(1.3)
	await _save_picture(shot)


func _save_picture(shot: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s%s.png" % [_prefix, shot])


## A fall under the map, moment by moment.
func _also_under() -> void:
	var player: Player = PLAYER.instantiate() as Player
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector3(84.0, 0.1, -40.0)
	_camera.look_at_from_position(Vector3(84.0, 1.65, -40.0), Vector3(66.0, 6.0, -46.0))
	_camera.reset_physics_interpolation()
	_camera.make_current()
	await _wait(0.5)
	await _save_picture("under_0")
	UnderMap.play(_level, player)
	for moment: int in 8:
		await _wait([0.3, 0.6, 0.65, 0.25, 0.35, 0.4, 0.8, 3.0][moment])
		await _save_picture("under_%d" % (moment + 1))


## Before the storm, in it, and at a flash.
func _also_storm() -> void:
	_camera.look_at_from_position(Vector3(84.0, 1.65, -30.0), Vector3(66.0, 9.0, -46.0))
	_camera.reset_physics_interpolation()
	await _wait(0.5)
	await _save_picture("storm_a_before")
	var storm: Storm = (_level.get(&"finale") as FarmFinale).storm
	storm.begin(1.0)
	await _wait(1.6)
	await _save_picture("storm_b_rain")
	storm._next = 99.0
	storm.flash(1.0)
	await _wait(0.03)
	await _save_picture("storm_c_flash")


func _also_sparks() -> void:
	var sparks: WireSparks = _level.get_node(^"WireSparks") as WireSparks
	for index: int in [2, 3, 6, 7]:
		var at: Vector3 = sparks.ends[index + 4].global_position
		_camera.look_at_from_position(at + Vector3(3.5, 1.65 - at.y, 3.5), at)
		_camera.reset_physics_interpolation()
		await _wait(0.2)
		sparks.crack(index + 4)
		await _wait(0.08)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%sspark_%d.png" % [_prefix, index])


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(called: String, from: Vector3, to: Vector3) -> void:
	_camera.look_at_from_position(from, to)
	_camera.reset_physics_interpolation()
	await _wait(0.25)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s%s.png" % [_prefix, called])
