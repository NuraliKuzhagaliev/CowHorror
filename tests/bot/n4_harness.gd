class_name N4Harness
extends Node
## Test world of chapter 4: the directors a level needs, 1-4 players, the real level `n4_forest`, a fast clock and the
## helpers of a scripted walk-through (teleports, story steps, the stand-in for WP-D's panels). A test adds it with
## `add_child_autofree(N4Harness.new())` and awaits `start(count)`. Everything runs on the real code of the chapter;
## the only fakes are the contract bodies that are not built yet in this work package:
##   - the panels, the 2.0 s window, the tower power, the light zone, the walkie broadcast and the cow's edge patrol are the
##     real systems of WP-D (`FusePanel.throw_on` is what the host runs when a hold on a switch finishes);
##   - the military upload runs on the real `TapeScreen`: `upload(clips)` puts scripted clips on the tape and starts it.

const LEVEL: PackedScene = preload("res://levels/n4_forest/n4_forest.tscn")
const ITEM: PackedScene = preload("res://game/items/world_item.tscn")
const CAMCORDER: ItemData = preload("res://game/items/data/camcorder.tres")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const SPEED_UP: int = 8
const TICKS: int = 60

var level: Node3D
var story: N4Story
var station: N4Station
var players: Array[Player] = []
var noise: NoiseSystem
var deaths: DeathDirector
var checkpoints: CheckpointService
var chapters: ChapterDirector
var monsters: MonsterDirector
var book: Notebook
var messages: Array[String] = []
var panels: Array[FusePanel] = []
var tape_log: TapeLog
var trips: int = 0
var successes: int = 0
var _toggle_before: bool = true


## One player throws the switch of panel `index` (what the host does when the hold finishes).
func throw(index: int) -> void:
	panels[index].throw_on()


## The player at the forestry PC puts clips `[[category, quality], ...]` on the tape with the camcorder in the hands and
## sends them to the military. Returns the refusal key ("" = the upload started). The verdict is the real `TapeVerdict`.
func upload(clips: Array[Array]) -> String:
	var uids: Array = []
	for clip: Array in clips:
		uids.append(tape_log.add_scripted_clip(int(clip[0]), int(clip[1]), [] as Array[Image]))
	var camcorder: WorldItem = ITEM.instantiate() as WorldItem
	camcorder.name = "UploadCamcorder"
	camcorder.data = CAMCORDER
	level.add_child(camcorder)
	players[0].inventory.pick_up(camcorder)
	# Picked up into the backpack; the screen wants it in the hand.
	players[0].inventory.ask_take_out(camcorder)
	await teleport(station.pc.global_position + Vector3(0.0, -0.5, 1.5))
	await seconds(0.3)
	return station.pc.start_upload(players[0].get_multiplayer_authority(), uids)


## Runs until the PC has sent everything (15 s per clip of game time).
func finish_upload() -> bool:
	return await until(func() -> bool: return not station.pc.is_busy(), 70.0)


## Builds the world: `count` players (the first is the local one), then the level. Awaitable.
func start(count: int = 1, chapter_flags: Dictionary = {}) -> void:
	TranslationServer.set_locale("en")
	_toggle_before = Settings.crouch_toggle
	Settings.crouch_toggle = false
	Engine.physics_ticks_per_second = TICKS * SPEED_UP
	Engine.time_scale = float(SPEED_UP)
	SeedService.seed_value = 4242
	noise = NoiseSystem.new()
	add_child(noise)
	deaths = DeathDirector.new()
	add_child(deaths)
	book = Notebook.new()
	add_child(book)
	add_child(DialogueDirector.new())
	monsters = MonsterDirector.new()
	add_child(monsters)
	checkpoints = CheckpointService.new()
	checkpoints.name = "CheckpointService"
	add_child(checkpoints)
	chapters = ChapterDirector.new()
	chapters.profile_path = "user://test_n4_profile.cfg"
	chapters.save_path = "user://test_n4_save.json"
	add_child(chapters)
	chapters.chapter = 4
	chapters.flags = chapter_flags.duplicate()
	deaths.permanent = true
	for index: int in count:
		var player: Player = PLAYER.instantiate()
		player.name = str(index + 1)
		player.character = index
		player.position = Vector3(1.0 + float(index), 0.05, 0.0)
		add_child(player)
		player.message_requested.connect(func(key: String) -> void: messages.append(key))
		players.append(player)
	tape_log = TapeLog.new()
	add_child(tape_log)
	level = LEVEL.instantiate()
	add_child(level)
	story = level.get_node(^"Story") as N4Story
	station = level.get_node(^"Station") as N4Station
	panels.assign(level.forest.panels)
	level.line_sync.tripped.connect(func() -> void: trips += 1)
	level.line_sync.success.connect(func() -> void: successes += 1)
	await seconds(0.3)


func finish() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = TICKS
	Input.action_release(&"crouch")
	Settings.crouch_toggle = _toggle_before
	if not is_instance_valid(chapters):
		return
	for path: String in [chapters.profile_path, chapters.save_path]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


## Runs the clock for this many seconds of game time.
func seconds(amount: float) -> void:
	for tick: int in int(amount * float(TICKS)):
		await get_tree().physics_frame


## Runs until `done` is true; returns false on a timeout (game seconds).
func until(done: Callable, limit: float) -> bool:
	for tick: int in int(limit * float(TICKS)):
		if done.call():
			return true
		await get_tree().physics_frame
	return bool(done.call())


func teleport(at: Vector3, index: int = 0) -> void:
	players[index].global_position = at
	players[index].velocity = Vector3.ZERO
	await get_tree().physics_frame


## Moves every player to a spot (side by side).
func teleport_all(at: Vector3) -> void:
	for index: int in players.size():
		players[index].global_position = at + Vector3(float(index), 0.0, 0.0)
		players[index].velocity = Vector3.ZERO
	await get_tree().physics_frame


## Plays the story from the trail head to the phase `target` the way the players would (teleports, the radio, the panels).
func play_to(target: N4Story.Phase) -> void:
	await teleport_all(Vector3(0.0, 0.5, -255.0))
	await until(func() -> bool: return story.phase >= N4Story.Phase.ARRIVE, 5.0)
	await teleport_all(Vector3(-1.0, 0.5, -262.0))
	await until(func() -> bool: return story.phase >= N4Story.Phase.WORKER, 40.0)
	if target <= N4Story.Phase.WORKER:
		return
	station.radio_used.emit(players[0])
	await until(func() -> bool: return story.phase >= N4Story.Phase.PANELS, 120.0)
	# The cow is not the subject of the walk-through: she stands still unless a test wants her.
	level.zorka.set_physics_process(false)
	if target <= N4Story.Phase.PANELS:
		return
	for index: int in 3:
		throw(index)
	await until(func() -> bool: return story.phase >= N4Story.Phase.POWER_ON, 5.0)
	if target <= N4Story.Phase.POWER_ON:
		return
	station.radio_used.emit(players[0])
	await until(func() -> bool: return story.phase >= N4Story.Phase.MILITARY, 5.0)
