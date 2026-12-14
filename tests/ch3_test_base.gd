class_name Ch3TestBase
extends GutTest
## Shared set-up of the chapter 3 tests: the directors a level needs, players, a fast clock, helpers.
## The clock runs `SPEED_UP` times faster than real time with the same 1/60 s step per tick.

const LEVEL: PackedScene = preload("res://levels/ch3_hunt/ch3_hunt.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const SPEED_UP: int = 8
const TICKS: int = 60

var _level: Node3D
var _player: Player
var _players: Array[Player] = []
var _noise: NoiseSystem
var _deaths: DeathDirector
var _checkpoints: CheckpointService
var _chapters: ChapterDirector
var _messages: Array[String] = []
var _noises: Array[Dictionary] = []
var _toggle_before: bool = true
var _toggle_saved: bool = false


## Builds the world: `count` players (the first is the local one), then the level.
func _start(count: int = 1) -> void:
	TranslationServer.set_locale("en")
	if not _toggle_saved:
		_toggle_before = Settings.crouch_toggle
		_toggle_saved = true
	Settings.crouch_toggle = false
	Engine.physics_ticks_per_second = TICKS * SPEED_UP
	Engine.time_scale = float(SPEED_UP)
	SeedService.seed_value = 4242
	_messages.clear()
	_noises.clear()
	_noise = add_child_autofree(NoiseSystem.new())
	_noise.noise_made.connect(func(at: Vector3, radius: float, kind: int, _peer: int) -> void: _noises.append({"at": at, "radius": radius, "kind": kind}))
	_deaths = add_child_autofree(DeathDirector.new())
	add_child_autofree(Notebook.new())
	add_child_autofree(DialogueDirector.new())
	var director: MonsterDirector = add_child_autofree(MonsterDirector.new())
	director.scripted = true
	_checkpoints = add_child_autofree(CheckpointService.new())
	_chapters = add_child_autofree(ChapterDirector.new())
	_chapters.chapter = 3
	for index: int in count:
		var player: Player = PLAYER.instantiate()
		player.name = str(index + 1)
		player.position = Vector3(1.0 + float(index), 0.05, 0.0)
		add_child_autofree(player)
		player.message_requested.connect(func(key: String) -> void: _messages.append(key))
		_players.append(player)
	_player = _players[0]
	_level = add_child_autofree(LEVEL.instantiate())
	await _sim_seconds(0.3)


func after_each() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = TICKS
	Input.action_release(&"crouch")
	Settings.crouch_toggle = _toggle_before
	_toggle_saved = false
	_players.clear()


## Runs the clock for this many seconds of game time.
func _sim_seconds(seconds: float) -> void:
	var ticks: int = int(seconds * float(TICKS))
	for tick: int in ticks:
		await get_tree().physics_frame


## Runs until the test is true; returns false on a timeout (game seconds).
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


func _bike() -> Vehicle:
	return _level.chase.bikes[0]


## Moves the bike along a path at a speed, as if ridden, with a callback every tick.
func _ride(path: PackedVector3Array, from: float, to: float, speed: float, each_tick: Callable = Callable()) -> void:
	var bike: Vehicle = _bike()
	var distance: float = from
	var step: float = speed / float(TICKS)
	while distance < to and bike.driver() != 0 and not bike.is_wrecked:
		distance += step
		var at: Vector3 = Ch3Layout.point_at(path, distance)
		var ahead: Vector3 = Ch3Layout.point_at(path, distance + 1.0) - at
		bike.global_position = at + Vector3.UP * 0.05
		bike.rotation.y = atan2(-ahead.x, -ahead.z)
		bike.speed = speed
		if each_tick.is_valid():
			each_tick.call()
		await get_tree().physics_frame


func _ride_path() -> PackedVector3Array:
	var path: PackedVector3Array = PackedVector3Array([Vector3(0.0, 0.0, -440.0)])
	path.append_array(Ch3Layout.track())
	return path


func _give_phone() -> void:
	_player.inventory.pick_up(_level.phone)
	await _sim_seconds(0.2)


## No bikes at the start: for tests that put the players somewhere else at once.
func _no_bikes() -> void:
	_level.chase._boarded = true


## Builds a fresh copy of the level in place of the old one (a checkpoint reload).
func _reload_level() -> void:
	remove_child(_level)
	_level.free()
	await get_tree().physics_frame
	_level = add_child_autofree(LEVEL.instantiate())
	await _sim_seconds(0.3)
