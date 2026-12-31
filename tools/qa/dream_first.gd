extends Node
## The first dream of a session in the real game (Main, the farm): how long its longest frames are and when they come, while the
## sleeper falls asleep, the friends walk ahead, Arman shows the rule, and each great fright and small scare comes once.
## With APPDATA set to an empty folder the graphics card has never seen any of it.
## godot --path . --resolution 1280x720 res://tools/qa/dream_first.tscn -- THEME(0-3) [short: only falling asleep]

const MAIN: PackedScene = preload("res://core/main.tscn")
const LONG: float = 16.0
const DICE: Array[float] = [0.1, 0.3, 0.45, 0.57, 0.7, 0.8]

var _doing: String = ""
var _last: int = 0
var _worst: Dictionary[String, float] = {}
var _over_40: int = 0
var _frames: int = 0


func _ready() -> void:
	var main: Node = MAIN.instantiate()
	add_child(main)
	await _seconds(0.5)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for menu: Node in main.find_children("*", "MainMenu", true, false):
		(menu as MainMenu).dismiss()
	CutscenePlayer.enabled = false
	main.call(&"_start_chapter", 2)
	var cages: FarmCages = null
	while cages == null:
		await get_tree().process_frame
		for node: Node in main.find_children("*", "Node", true, false):
			if node.get(&"cages") is FarmCages:
				cages = node.get(&"cages") as FarmCages
				break
	await _seconds(9.0)
	# The farmer would come for whoever sleeps in the open.
	cages.get_parent().process_mode = Node.PROCESS_MODE_DISABLED
	cages.dreams.process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000
	_last = Time.get_ticks_usec()
	_doing = "awake"
	await _seconds(2.0)
	_doing = "falls asleep"
	var from: int = Time.get_ticks_usec()
	cages.dreams._apply_sleep(1, int(OS.get_cmdline_user_args()[0]), 11, [-1, 0] as Array[int])
	print("MADE in %.1f ms" % ((Time.get_ticks_usec() - from) / 1000.0))
	while cages.dreams.dream == null:
		await get_tree().process_frame
	var dream: Dream = cages.dreams.dream
	await _seconds(2.0)
	if OS.get_cmdline_user_args().has("short"):
		print("LONGEST falling asleep %.1f ms" % _worst["falls asleep"])
		get_tree().quit()
		return
	_doing = "the friends walk ahead"
	await _seconds(4.0)
	_doing = "the friends are gone"
	dream.friends.finish()
	await _seconds(0.6)
	_doing = "the lesson"
	await _seconds(12.0)
	dream.lesson.stop()
	dream.scares.is_quiet = true
	for fright: DreamFright in dream.frights._waiting.duplicate():
		_doing = (fright.get_script() as Script).get_global_name()
		await _meet(dream, fright)
	for dice: float in DICE:
		_doing = "small %.2f" % dice
		dream.scares.scare(dice)
		await _seconds(3.0)
	_doing = "leap"
	dream.scares.leap(Vector3.INF)
	await _seconds(1.5)
	_doing = "the end"
	dream.scale_of_it.value = DreamScale.DEAD
	var until: int = Time.get_ticks_msec() + 12000
	while is_instance_valid(dream) and not dream.is_over and Time.get_ticks_msec() < until:
		await get_tree().process_frame
	_doing = "awake again"
	await _seconds(2.0)
	for what: String in _worst:
		print("LONGEST %-24s %.1f ms" % [what, _worst[what]])
	print("LONGEST of all but awake %.1f ms, %d of %d frames over 40 ms" % [_all(), _over_40, _frames])
	get_tree().quit()


## Its face comes to them wherever they are: what matters is that it is drawn.
func _meet(dream: Dream, fright: DreamFright) -> void:
	for node: Node in fright.get_children():
		if node is DreamLunge:
			(node as DreamLunge).strike(Vector3.INF, 0.5, 0.6)
			fright.sound_the_blow(DreamFright.Hit.BEAST, dream.world.walker.position)
			await _seconds(0.8)
	if fright is DreamFrightFilm:
		dream.frights.stop(false)


func _all() -> float:
	var longest: float = 0.0
	for what: String in _worst:
		if not what.begins_with("awake"):
			longest = maxf(longest, _worst[what])
	return longest


func _process(_delta: float) -> void:
	if _doing == "":
		return
	var now: int = Time.get_ticks_usec()
	var took: float = (now - _last) / 1000.0
	_last = now
	_frames += 1
	_over_40 += int(took > 40.0 and not _doing.begins_with("awake"))
	if took > LONG:
		print("FRAME %s %.1f ms, %d pipelines made" % [_doing, took, _pipelines()])
	_worst[_doing] = maxf(_worst.get(_doing, 0.0), took)


## Made by the graphics card since the start, whatever for.
func _pipelines() -> int:
	return int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH) \
		+ Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION))


func _seconds(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
