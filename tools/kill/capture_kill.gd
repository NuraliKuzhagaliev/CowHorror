extends Node
## Development tool, not shipped: plays one kill scene in a bare yard so it can be recorded with Movie Maker and looked at.
## The 3D world is drawn into a low-resolution SubViewport with the game's PS1 post shader, like `core/main.gd` does.
##   Godot_console.exe --path . res://tools/kill/capture_kill.tscn --write-movie <dir>/f.png --fixed-fps 20 --quit-after 260 -- [victim|observer] [character 0-3]
## Prints "KILL_STAGE <stage> FRAME <n>" and "KILL_MOMENT <name> FRAME <n>" so key frames can be picked.

const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const START_FRAME: int = 12

var _frame: int = 0
var _view: SubViewport
var _cow: Zorka
var _player: Player
var _observer: Camera3D
var _watch_from_side: bool = false
var _started: bool = false


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_watch_from_side = args.size() > 0 and args[0] == "observer"
	var character: int = int(args[1]) if args.size() > 1 and args[1].is_valid_int() else 1
	var screen: SubViewportContainer = SubViewportContainer.new()
	screen.stretch = true
	screen.stretch_shrink = 2
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	var post: ShaderMaterial = ShaderMaterial.new()
	post.shader = preload("res://assets/shaders/psx_post.gdshader")
	screen.material = post
	add_child(screen)
	_view = SubViewport.new()
	_view.audio_listener_enable_3d = true
	screen.add_child(_view)
	_build_yard()
	_view.add_child(NoiseSystem.new())
	var deaths: DeathDirector = DeathDirector.new()
	_view.add_child(deaths)
	var director: KillDirector = KillDirector.new()
	director.deaths = deaths
	_view.add_child(director)
	_cow = Zorka.new()
	_cow.name = "Zorka"
	_view.add_child(_cow)
	_cow.global_position = Vector3(0.0, 0.05, 0.0)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.name = "1"
	_player.character = character
	_view.add_child(_player)
	_player.global_position = Vector3(0.0, 0.05, -1.5)
	# Sideways to her: the scene turns the body round first.
	_player.rotation.y = PI * 0.5
	_observer = Camera3D.new()
	_view.add_child(_observer)
	_observer.global_position = Vector3(4.3, 2.0, -1.4)
	_observer.look_at(Vector3(0.0, 1.2, -1.3))
	_observer.fov = 60.0
	if _watch_from_side:
		_observer.make_current()


func _build_yard() -> void:
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.03, 0.035, 0.05)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.35, 0.38, 0.45)
	environment.ambient_light_energy = 0.6
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.05, 0.06, 0.08)
	environment.fog_density = 0.03
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = environment
	_view.add_child(world)
	var moon: DirectionalLight3D = DirectionalLight3D.new()
	moon.light_energy = 0.5
	moon.light_color = Color(0.7, 0.75, 0.9)
	moon.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	moon.shadow_enabled = true
	_view.add_child(moon)
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.light_energy = 2.2
	lamp.omni_range = 9.0
	lamp.light_color = Color(1.0, 0.82, 0.6)
	lamp.shadow_enabled = true
	_view.add_child(lamp)
	lamp.global_position = Vector3(2.5, 3.2, -2.5)
	var ground: StaticBody3D = StaticBody3D.new()
	ground.name = "Ground"
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(60.0, 1.0, 60.0)
	shape.shape = box
	shape.position.y = -0.5
	ground.add_child(shape)
	var look: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(60.0, 60.0)
	var dirt: StandardMaterial3D = StandardMaterial3D.new()
	dirt.albedo_color = Color(0.32, 0.28, 0.22)
	plane.material = dirt
	look.mesh = plane
	ground.add_child(look)
	_view.add_child(ground)


func _process(_delta: float) -> void:
	_frame += 1
	if _frame == 3:
		_cow.set_combat(true, false)
		# Her debug label (debug builds) is not part of the picture.
		for label: Node in _cow.find_children("*", "Label3D", true, false):
			(label as Label3D).visible = false
	if _frame == START_FRAME and not _started:
		_started = true
		_cow._catch(_player)
		var director: KillDirector = _view.get_node(^"KillDirector") as KillDirector
		for scene: KillScene in director.scenes.values():
			scene.stage_changed.connect(func(stage: KillTimeline.Stage) -> void: print("KILL_STAGE %s FRAME %d" % [KillTimeline.Stage.keys()[stage], _frame]))
			scene.moment_reached.connect(func(moment: StringName) -> void: print("KILL_MOMENT %s FRAME %d" % [moment, _frame]))
			print("KILL_START FRAME %d total %.2f" % [_frame, scene.timeline.total()])
	if _watch_from_side and _started:
		_observer.make_current()
