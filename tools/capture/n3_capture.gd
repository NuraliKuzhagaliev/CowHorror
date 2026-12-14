extends Node
## Capture scene for chapter 3 (not shipped): builds the village level with the directors it needs, then puts the one
## player at fixed viewpoints, sets the scene up (cow, phase, wrecks) and saves a PNG at each. Real window:
## N3_CAPTURE_DIR=<dir> N3_SHOTS=a,b godot --path . res://tools/capture/n3_capture.tscn

const LEVEL: PackedScene = preload("res://levels/n3_village/n3_village.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const SETTLE_FRAMES: int = 50

var _out_dir: String = ""
var _level: Node3D
var _player: Player
var _shots: Array[Dictionary] = []
var _index: int = 0
var _wait: int = 0


func _ready() -> void:
	_out_dir = OS.get_environment("N3_CAPTURE_DIR")
	TranslationServer.set_locale("en")
	SeedService.seed_value = 4242
	add_child(NoiseSystem.new())
	add_child(DeathDirector.new())
	add_child(Notebook.new())
	add_child(DialogueDirector.new())
	add_child(MonsterDirector.new())
	add_child(CheckpointService.new())
	var chapters: ChapterDirector = ChapterDirector.new()
	chapters.chapter = 3
	add_child(chapters)
	add_child(TapeLog.new())
	_player = PLAYER.instantiate()
	_player.name = "1"
	_player.position = N3Rules.SPAWN_PLAYERS
	add_child(_player)
	_level = LEVEL.instantiate()
	add_child(_level)
	if MonsterDirector.current != null:
		MonsterDirector.current.scripted = true
	_shots = _all_shots()
	var wanted: String = OS.get_environment("N3_SHOTS")
	if wanted != "":
		var names: PackedStringArray = wanted.split(",")
		_shots = _shots.filter(func(shot: Dictionary) -> bool: return names.has(String(shot["name"])))


func _all_shots() -> Array[Dictionary]:
	var niva: Vector3 = N3Rules.NIVA_AT
	var fuel: Vector3 = N3Rules.CANISTER_SHEDS[N3Rules.canister_shed(4242)]
	return [
		{"name": "01_spawn", "at": N3Rules.SPAWN_PLAYERS, "look": N3Rules.SPAWN_CAR},
		{"name": "02_street", "at": Vector3(0.0, 0.05, -4.0), "look": Vector3(0.0, 1.5, -80.0), "cow": Vector3(2.0, 0.0, -42.0)},
		{"name": "03_street_mid", "at": Vector3(0.0, 0.05, -96.0), "look": Vector3(-30.0, 1.5, -110.0)},
		{"name": "04_house_inside", "at": Vector3(-24.5, 0.05, -102.0), "look": Vector3(-32.0, 1.2, -102.0)},
		{"name": "05_shed_canister", "at": Vector3(fuel.x - signf(fuel.x) * 5.5, 0.05, fuel.z), "look": Vector3(fuel.x, 0.5, fuel.z - 1.0)},
		{"name": "06_garage", "at": Vector3(33.5, 0.05, -97.0), "look": Vector3(41.2, 0.9, -101.5)},
		{"name": "07_moskvich", "at": Vector3(-14.0, 0.05, -181.0), "look": Vector3(-19.0, 0.8, -185.0)},
		{"name": "08_shop", "at": Vector3(6.0, 0.05, -140.0), "look": Vector3(14.0, 1.2, -146.0)},
		{"name": "09_post_road", "at": Vector3(0.0, 0.05, -330.0), "look": Vector3(60.0, 1.0, -440.0)},
		{"name": "10_post_outside", "at": Vector3(112.0, 0.05, -520.0), "look": Vector3(120.0, 2.0, -555.0)},
		{"name": "11_post_inside", "at": Vector3(121.0, 0.05, -559.5), "look": Vector3(116.0, 1.0, -557.0)},
		{"name": "12_post_tv", "at": Vector3(114.0, 0.05, -558.0), "look": Vector3(110.7, 1.2, -558.9)},
		{"name": "13_attack_start", "at": Vector3(104.0, 0.05, -530.0), "look": Vector3(112.0, 1.5, -541.0), "attack": 3.4},
		{"name": "14_attack_wrecks", "at": Vector3(106.0, 0.05, -532.0), "look": Vector3(112.0, 1.5, -541.0), "attack": 7.0},
		{"name": "15_attack_gore", "at": Vector3(107.0, 0.05, -533.0), "look": Vector3(113.0, 1.2, -541.0), "attack": 13.5},
		{"name": "16_attack_feeding", "at": Vector3(107.0, 0.05, -533.0), "look": Vector3(113.0, 1.2, -541.0), "attack": 20.0},
		{"name": "17_trailhead", "at": Vector3(120.0, 0.05, -600.0), "look": Vector3(120.0, 2.0, -650.0)},
	]


func _physics_process(_delta: float) -> void:
	if _index >= _shots.size():
		get_tree().quit()
		return
	var shot: Dictionary = _shots[_index]
	if _wait == 0:
		_set_up(shot)
	_wait += 1
	if _wait == SETTLE_FRAMES:
		var image: Image = get_viewport().get_texture().get_image()
		image.save_png(_out_dir.path_join(String(shot["name"]) + ".png"))
		_index += 1
		_wait = 0


func _set_up(shot: Dictionary) -> void:
	_player.global_position = shot["at"]
	_player.velocity = Vector3.ZERO
	var to: Vector3 = (shot["look"] as Vector3) - (shot["at"] as Vector3) - Vector3.UP * 1.6
	_player.rotation.y = atan2(-to.x, -to.z)
	_player.set_pitch(atan2(to.y, Vector2(to.x, to.z).length()))
	(_player.get_node(^"%Flashlight") as Flashlight).set_on(true)
	var zorka: Zorka = _level.zorka
	if shot.has("cow"):
		zorka.global_position = shot["cow"]
		zorka.visible = true
		zorka.collision_layer = 1 << 3
		zorka.set_physics_process(false)
	if shot.has("attack"):
		_stage_attack(float(shot["attack"]))


## The attack up to second `at`: steps the real timeline in 0.1 s steps.
func _stage_attack(at: float) -> void:
	var story: N3Story = _level.story
	story.phase = N3Rules.Phase.WALK_OUT
	story._enter(N3Rules.Phase.ATTACK)
	var time: float = 0.0
	while time < at:
		_level.attack.tick(0.1)
		time += 0.1
