class_name N3TestBase
extends GutTest
## Shared set-up of the chapter 3 tests: the directors a level needs, players, the real village level, helpers.

const LEVEL: PackedScene = preload("res://levels/n3_village/n3_village.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const TICKS: int = 60

var _level: Node3D
var _player: Player
var _players: Array[Player] = []
var _noise: NoiseSystem
var _deaths: DeathDirector
var _checkpoints: CheckpointService
var _chapters: ChapterDirector
var _director: MonsterDirector
var _tape: TapeLog
var _messages: Array[String] = []
var _noises: Array[Dictionary] = []
var _toggle_before: bool = true
var _toggle_saved: bool = false
var _profile_before: String = ""


## Builds the world: `count` players (the first is the local one), then the level.
func _start(count: int = 1, seed_value: int = 4242, flags: Dictionary = {}) -> void:
	TranslationServer.set_locale("en")
	if not _toggle_saved:
		_toggle_before = Settings.crouch_toggle
		_toggle_saved = true
	Settings.crouch_toggle = false
	SeedService.seed_value = seed_value
	_messages.clear()
	_noises.clear()
	_noise = add_child_autofree(NoiseSystem.new())
	_noise.noise_made.connect(func(at: Vector3, radius: float, kind: int, _peer: int) -> void: _noises.append({"at": at, "radius": radius, "kind": kind}))
	_deaths = add_child_autofree(DeathDirector.new())
	add_child_autofree(Notebook.new())
	add_child_autofree(DialogueDirector.new())
	_director = add_child_autofree(MonsterDirector.new())
	_checkpoints = add_child_autofree(CheckpointService.new())
	_chapters = add_child_autofree(ChapterDirector.new())
	_chapters.chapter = 3
	_chapters.profile_path = "user://saves/test_profile_n3.json"
	for flag_name: String in flags:
		_chapters.flags[flag_name] = flags[flag_name]
	_tape = add_child_autofree(TapeLog.new())
	for index: int in count:
		var player: Player = PLAYER.instantiate()
		player.name = str(index + 1)
		player.position = N3Rules.SPAWN_PLAYERS + Vector3(float(index), -0.4, 0.0)
		add_child_autofree(player)
		player.message_requested.connect(func(key: String) -> void: _messages.append(key))
		_players.append(player)
	_player = _players[0]
	_level = add_child_autofree(LEVEL.instantiate())
	# The story clock and the cow are driven by the tests (tick, scripted moves): no real-time AI behind their back.
	_level.story.set_physics_process(false)
	_level.zorka.set_physics_process(false)
	await _sim_seconds(0.3)


func after_each() -> void:
	Input.action_release(&"crouch")
	Settings.crouch_toggle = _toggle_before
	_toggle_saved = false
	_players.clear()
	DirAccess.remove_absolute("user://saves/test_profile_n3.json")


## Runs the clock for this many seconds of game time (physics frames).
func _sim_seconds(seconds: float) -> void:
	var ticks: int = int(seconds * float(TICKS))
	for tick: int in ticks:
		await get_tree().physics_frame


func _until(done: Callable, seconds: float) -> bool:
	var ticks: int = int(seconds * float(TICKS))
	for tick: int in ticks:
		if done.call():
			return true
		await get_tree().physics_frame
	return bool(done.call())


func _teleport(at: Vector3) -> void:
	_player.global_position = at
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	await get_tree().physics_frame


## Advances the story clock by `seconds` in steps of a tenth, as the host's physics ticks would.
func _tick_story(seconds: float) -> void:
	var steps: int = int(seconds * 10.0)
	for step: int in steps:
		_level.story.tick(0.1)


## Gives a player the item (the host's pick-up), as E would.
func _give(item_name: String, player: Player = null) -> WorldItem:
	var item: WorldItem = _item(item_name)
	(player if player != null else _player).inventory.pick_up(item)
	return item


func _story() -> N3Story:
	return _level.story


func _uaz() -> Vehicle:
	return _level.uaz


func _item(item_name: String) -> WorldItem:
	return _level.get_node(NodePath(item_name)) as WorldItem
