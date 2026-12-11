extends Label
## F3 in development builds (docs/TECH_ARCHITECTURE.md section 15).

const REFRESH_SECONDS: float = 0.25

var _refresh_left: float = 0.0


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key.pressed and not key.echo and key.keycode == KEY_F3 and OS.is_debug_build():
		visible = not visible
		_refresh_left = 0.0


func _process(delta: float) -> void:
	if not visible:
		return
	_refresh_left -= delta
	if _refresh_left <= 0.0:
		_refresh_left = REFRESH_SECONDS
		text = _describe()


func _describe() -> String:
	var lines: PackedStringArray = [
		"FPS %d" % Engine.get_frames_per_second(),
		"Frame %.1f ms" % (1000.0 / maxf(Engine.get_frames_per_second(), 1.0)),
		"Peer id %d" % multiplayer.get_unique_id(),
	]
	for peer_id: int in multiplayer.get_peers():
		var ping: int = Net.ping_ms(peer_id)
		if ping >= 0:
			lines.append("Ping to %d: %d ms" % [peer_id, ping])
	return "\n".join(lines)
