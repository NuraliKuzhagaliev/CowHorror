extends Label
## F3 in development builds (docs/TECH_ARCHITECTURE.md section 15).

const REFRESH_SECONDS: float = 0.25

var _refresh_left: float = 0.0
## The longest frame since the overlay was opened and in the last refresh (milliseconds): hitches, not the average.
var _worst_ms: float = 0.0
var _recent_ms: float = 0.0


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key.pressed and not key.echo and key.keycode == KEY_F3 and DevMode.is_enabled():
		visible = not visible
		_refresh_left = 0.0
		_worst_ms = 0.0


func _process(delta: float) -> void:
	if not visible:
		return
	_recent_ms = maxf(_recent_ms, delta * 1000.0)
	_worst_ms = maxf(_worst_ms, delta * 1000.0)
	_refresh_left -= delta
	if _refresh_left <= 0.0:
		_refresh_left = REFRESH_SECONDS
		text = _describe()
		_recent_ms = 0.0


func _describe() -> String:
	var lines: PackedStringArray = [
		"FPS %d" % Engine.get_frames_per_second(),
		"Frame %.1f ms" % (1000.0 / maxf(Engine.get_frames_per_second(), 1.0)),
		"Longest frame now %.1f ms, since F3 %.1f ms" % [_recent_ms, _worst_ms],
		"Draw calls %d, shaders compiled while drawing %d" % [
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)),
		],
		"Peer id %d" % multiplayer.get_unique_id(),
	]
	for peer_id: int in multiplayer.get_peers():
		var ping: int = Net.ping_ms(peer_id)
		if ping >= 0:
			lines.append("Ping to %d: %d ms" % [peer_id, ping])
	return "\n".join(lines)
