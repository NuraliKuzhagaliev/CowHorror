extends Node
## How long the first screen takes and what it costs: milliseconds from the start of the engine to the first drawn picture of
## the menu, how even its pictures come, its memory, and how long "Play solo" loads chapter 1 from there. Being under
## `tools/qa/` it counts as a test run: no settings or saves of a player are touched.
## godot --path . --resolution 1280x720 res://tools/qa/menu_bench.tscn -- [play]

const MAIN: String = "res://core/main.tscn"
const FRAMES: int = 300
const LOADS_WITHIN: int = 90000


func _ready() -> void:
	Settings.brightness_seen = true
	var began: int = Time.get_ticks_msec()
	var scene: PackedScene = load(MAIN) as PackedScene
	var read: int = Time.get_ticks_msec()
	var main: Node = scene.instantiate()
	add_child(main)
	var built: int = Time.get_ticks_msec()
	await RenderingServer.frame_post_draw
	print("MENU began %d, main read +%d, built +%d, first picture %d ms after the start" % [began, read - began, built - read, Time.get_ticks_msec()])
	var longest: float = 0.0
	var last: int = Time.get_ticks_usec()
	for frame: int in FRAMES:
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		if frame > 5:
			longest = maxf(longest, (now - last) / 1000.0)
		last = now
	print("MENU longest frame %.1f ms, cpu %.2f ms, texture memory %.0f MB, video memory %.0f MB, static memory %.0f MB, draw calls %d" % [
		longest, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
	if OS.get_cmdline_user_args().has("play"):
		await _play(main)
	get_tree().quit()


func _play(main: Node) -> void:
	var from: int = Time.get_ticks_msec()
	for menu: Node in main.find_children("*", "MainMenu", true, false):
		menu.call(&"_on_solo")
	await get_tree().process_frame
	var loading: CanvasItem = main.get(&"_loading") as CanvasItem
	while loading.visible and Time.get_ticks_msec() - from < LOADS_WITHIN:
		await get_tree().process_frame
	print("MENU chapter 1 is open %d ms after the button" % (Time.get_ticks_msec() - from))
