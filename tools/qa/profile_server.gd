extends SceneTree
## QA helper (not shipped): a tiny Godot debugger that switches the script profiler of a running game on and adds up
## the time of every function. Start it first, then the game with --remote-debug tcp://127.0.0.1:6107
##   godot --headless --path . -s tools/qa/profile_server.gd -- seconds=60

const PORT: int = 6107
const SKIP_FRAMES: int = 60

var _server: TCPServer = TCPServer.new()
var _peer: StreamPeerTCP
var _names: Dictionary = {}
var _self: Dictionary = {}
var _total: Dictionary = {}
var _calls: Dictionary = {}
var _frames: int = 0
var _sums: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _seen: int = 0
var _asked: bool = false
var _worst: Array = []
var _seconds: float = 60.0
var _began: int = 0


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("seconds="):
			_seconds = float(arg.trim_prefix("seconds="))
	print("listen ", _server.listen(PORT, "127.0.0.1"))


func _process(_delta: float) -> bool:
	if _peer == null:
		if _server.is_connection_available():
			_peer = _server.take_connection()
			print("game connected")
		return false
	_peer.poll()
	if _peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		_report()
		return true
	while _peer.get_available_bytes() >= 4:
		var size: int = _peer.get_32()
		var waited: int = 0
		while _peer.get_available_bytes() < size and waited < 5000:
			OS.delay_msec(1)
			waited += 1
			_peer.poll()
		var packet: Array = _peer.get_data(size)
		var message: Variant = bytes_to_var(packet[1] as PackedByteArray)
		if message is Array:
			_on_message(message as Array)
		if not _asked:
			_asked = true
			_send("profiler:servers", [true, [64, false]])
			_began = Time.get_ticks_msec()
	if _asked and Time.get_ticks_msec() - _began > _seconds * 1000.0:
		_report()
		return true
	return false


func _send(command: String, data: Array) -> void:
	var bytes: PackedByteArray = var_to_bytes([command, 1, data])
	_peer.put_32(bytes.size())
	_peer.put_data(bytes)


func _on_message(message: Array) -> void:
	var what: String = str(message[0])
	var data: Array = message[message.size() - 1] as Array
	if what == "servers:function_signature":
		_names[data[1]] = str(data[0])
	elif what == "servers:profile_frame":
		_seen += 1
		if _seen < SKIP_FRAMES:
			return
		_frames += 1
		for i: int in 4:
			_sums[i] += float(data[[2, 3, 4, 5][i]])
		var at: int = 7
		for s: int in int(data[6]):
			at += 2 + int(data[at + 1])
		var count: int = int(data[at]) / 5
		at += 1
		for f: int in count:
			var id: Variant = data[at]
			_calls[id] = int(_calls.get(id, 0)) + int(data[at + 1])
			_self[id] = float(_self.get(id, 0.0)) + float(data[at + 2])
			_total[id] = float(_total.get(id, 0.0)) + float(data[at + 3])
			if float(data[at + 3]) > 0.004:
				_worst.append([float(data[at + 3]) * 1000.0, str(_names.get(id, id)), int(data[0])])
			at += 5


func _report() -> void:
	print("frames %d; avg ms: process %.3f physics(tick) %.3f physics-frame %.3f script %.3f" % [
		_frames, _sums[0] / _frames * 1000.0, _sums[1] / _frames * 1000.0, _sums[2] / _frames * 1000.0, _sums[3] / _frames * 1000.0])
	for kind: Array in [["SELF", _self], ["TOTAL", _total]]:
		print("--- by %s time (us per frame, calls per frame)" % kind[0])
		var ids: Array = (kind[1] as Dictionary).keys()
		ids.sort_custom(func(a: Variant, b: Variant) -> bool: return float(kind[1][a]) > float(kind[1][b]))
		for id: Variant in ids.slice(0, 28):
			print("%8.1f  %7.1f  %s" % [float(kind[1][id]) / _frames * 1e6, float(_calls[id]) / _frames, _names.get(id, id)])
	_worst.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("--- single slow calls (ms, total)")
	for w: Array in _worst.slice(0, 20):
		print("%.1f  %s  frame %d" % w)
