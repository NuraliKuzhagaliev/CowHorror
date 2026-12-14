class_name TapeScreen
extends StaticBody3D
## A screen the team can connect the camera to: the police TV (chapter 3) or the forestry PC (chapter 4)
## (docs/story/NEW_MECHANICS.md M5 and M6). A level adds one, sets `mode`, connects the signals and (optionally)
## gives it a collision shape; the screen adds its own "Connect the camera" hold (2 s, host-measured).
##
## POLICE_TV: the best 4 clips play as the scene `tape_playback`; `shown(uids)` fires when it ends.
## UPLOAD_PC: the holder ticks up to 4 clips, "Send" starts an upload of 15 s per clip while `is_powered()`;
## `upload_done(uids, convinced)` fires with the verdict of `TapeVerdict.military_convinced`.

## POLICE_TV plays the best clips once; UPLOAD_PC lets the player tick up to 4 clips and send them.
enum Mode { POLICE_TV, UPLOAD_PC }

## The clips (uids) were played to the team on the TV.
signal shown(uids: Array[String])
## An upload finished; `convinced` is `TapeVerdict.military_convinced` over the sent clips.
signal upload_done(uids: Array[String], convinced: bool)
## Everybody: the upload progress changed (0..1 over the whole upload), `active` while it runs.
signal progress_changed(fraction: float, active: bool)

const CONNECT_SECONDS: float = 2.0
const UPLOAD_SECONDS_PER_CLIP: float = 15.0
const MAX_UPLOAD_CLIPS: int = 4
## A request counts only from a player this close to the screen.
const USE_DISTANCE: float = 4.5
const PROGRESS_EVERY: float = 1.0
const MSG_BUSY: String = "TAPE_MSG_BUSY"
const MSG_NEED_CAMERA: String = "TAPE_MSG_NEED_CAMERA"
const MSG_EMPTY_TAPE: String = "TAPE_MSG_EMPTY_TAPE"
const MSG_NO_POWER: String = "TAPE_MSG_NO_POWER"

@export var mode: Mode = Mode.POLICE_TV
## Seconds of upload per clip (tests shorten it).
@export var seconds_per_clip: float = UPLOAD_SECONDS_PER_CLIP

## The level says whether the screen has power (the tower of chapter 4). Empty = always.
var power_check: Callable = Callable()
## 0..1 over the whole upload, on every peer.
var fraction: float = 0.0
var uploading: bool = false

var _busy: bool = false
var _upload_uids: Array[String] = []
var _elapsed: float = 0.0
var _sent_at: float = 0.0
var _label: Label3D
var _panel: TapeUploadPanel


func _ready() -> void:
	if get_node_or_null(^"Interactable") == null:
		var use: Interactable = Interactable.new()
		use.name = "Interactable"
		use.kind = Interactable.Kind.HOLD
		use.hold_seconds = CONNECT_SECONDS
		use.prompt_key = "TAPE_PROMPT_CONNECT"
		add_child(use)
	(get_node(^"Interactable") as Interactable).interacted.connect(_on_interacted)
	if _first_shape() == null:
		var shape: CollisionShape3D = CollisionShape3D.new()
		var box: BoxShape3D = BoxShape3D.new()
		box.size = Vector3(1.0, 0.7, 0.3)
		shape.shape = box
		add_child(shape)
	_label = Label3D.new()
	_label.name = "Monitor"
	_label.pixel_size = 0.004
	_label.font_size = 48
	_label.modulate = Color(0.55, 1.0, 0.6)
	_label.outline_size = 8
	_label.position = Vector3(0.0, 0.0, 0.17)
	_label.visible = false
	add_child(_label)


## True while a playback or an upload runs (the screen refuses a second request).
func is_busy() -> bool:
	return _busy


## Whether the screen has power now.
func is_powered() -> bool:
	return not power_check.is_valid() or bool(power_check.call())


func _first_shape() -> CollisionShape3D:
	for child: Node in get_children():
		if child is CollisionShape3D:
			return child as CollisionShape3D
	return null


# ---- host: the hold ---------------------------------------------------------------------------------------

func _on_interacted(player: Player) -> void:
	if not multiplayer.is_server():
		return
	var refusal: String = connect_refusal(player)
	if refusal != "":
		player.show_message(refusal)
		return
	if mode == Mode.POLICE_TV:
		_start_playback()
	else:
		_open_panel.rpc_id(player.get_multiplayer_authority())


## Why this player cannot connect the camera now ("" = fine).
func connect_refusal(player: Player) -> String:
	var log: TapeLog = TapeLog.current
	if player == null or player.is_dead or log == null:
		return MSG_NEED_CAMERA
	if _busy:
		return MSG_BUSY
	var held: int = TapeLog.held_tool(player)
	if held != int(ItemData.Tool.CAMCORDER) and held != TapeLog.PHONE_TOOL:
		return MSG_NEED_CAMERA
	if log.clips().is_empty():
		return MSG_EMPTY_TAPE
	if mode == Mode.UPLOAD_PC and not is_powered():
		return MSG_NO_POWER
	return ""


# ---- host: the police TV ----------------------------------------------------------------------------------

func _start_playback() -> void:
	var log: TapeLog = TapeLog.current
	var uids: Array[String] = log.top_uids(TapePlayback.MAX_CLIPS)
	if not CutscenePlayer.enabled:
		_finish_playback(&"", false, uids)
		return
	var player: CutscenePlayer = CutscenePlayer.play_story_scene(_level_root(), TapePlayback.SCENE, {"uids": uids})
	if player == null:
		for peer: Player in _local_players():
			peer.show_message(MSG_BUSY)
		return
	_busy = true
	player.finished.connect(_finish_playback.bind(uids), CONNECT_ONE_SHOT)
	player.cancelled.connect(_cancel_playback, CONNECT_ONE_SHOT)


func _finish_playback(_id: StringName, _skipped: bool, uids: Array[String]) -> void:
	_busy = false
	shown.emit(uids)


func _cancel_playback(_id: StringName) -> void:
	_busy = false


func _local_players() -> Array[Player]:
	var found: Array[Player] = []
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node is Player and (node as Player).is_multiplayer_authority():
			found.append(node as Player)
	return found


## The level node (the one that owns the CutscenePlayer): the ancestor named "Level", else the highest below a viewport.
func _level_root() -> Node:
	var node: Node = self
	while node.get_parent() != null and not node.get_parent() is Viewport and node.name != &"Level":
		node = node.get_parent()
	return node


# ---- the PC: selection, upload ----------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _open_panel() -> void:
	var remote: int = multiplayer.get_remote_sender_id()
	if remote != 0 and remote != 1:
		return
	var log: TapeLog = TapeLog.current
	if log == null:
		return
	if _panel == null or not is_instance_valid(_panel):
		_panel = TapeUploadPanel.new()
		log.add_child(_panel)
		_panel.send_requested.connect(_ask_upload)
	_panel.open(log, self)


func _ask_upload(uids: Array[String]) -> void:
	_request_upload.rpc_id(1, uids)


@rpc("any_peer", "call_local", "reliable")
func _request_upload(uids: Array) -> void:
	if multiplayer.is_server():
		var remote: int = multiplayer.get_remote_sender_id()
		start_upload(remote if remote != 0 else multiplayer.get_unique_id(), uids)


## Host: a player asks to upload `uids`. Returns "" when the upload started, else the refusal key. Checks that the
## player lives, stands at the screen with the camera in the hands, that every clip exists, 1-4 distinct clips.
func start_upload(peer: int, raw_uids: Array) -> String:
	var log: TapeLog = TapeLog.current
	var player: Player = log.player_of(peer) if log != null else null
	if mode != Mode.UPLOAD_PC or player == null:
		return MSG_NEED_CAMERA
	var refusal: String = connect_refusal(player)
	if refusal != "":
		player.show_message(refusal)
		return refusal
	if player.global_position.distance_to(global_position) > USE_DISTANCE:
		return MSG_NEED_CAMERA
	var uids: Array[String] = TapePlayback.clean_uids(raw_uids)
	if uids.is_empty() or uids.size() != raw_uids.size():
		return MSG_EMPTY_TAPE
	for uid: String in uids:
		if log.clip_of(uid).is_empty():
			return MSG_EMPTY_TAPE
	_upload_uids = uids
	_elapsed = 0.0
	_sent_at = -PROGRESS_EVERY
	_busy = true
	_apply_progress.rpc(0.0, true)
	return ""


## Seconds an upload of this many clips takes.
func upload_length(clip_count: int) -> float:
	return seconds_per_clip * clip_count


func _process(delta: float) -> void:
	if not multiplayer.is_server() or not _busy or mode != Mode.UPLOAD_PC or _upload_uids.is_empty():
		return
	if not is_powered():
		return
	_elapsed += delta
	var total: float = upload_length(_upload_uids.size())
	if _elapsed >= total:
		_finish_upload()
	elif _elapsed - _sent_at >= PROGRESS_EVERY:
		_sent_at = _elapsed
		_apply_progress.rpc(_elapsed / total, true)


func _finish_upload() -> void:
	var log: TapeLog = TapeLog.current
	var sent: Array[Dictionary] = []
	for uid: String in _upload_uids:
		var clip: Dictionary = log.clip_of(uid) if log != null else {}
		if not clip.is_empty():
			sent.append(clip)
	var uids: Array[String] = _upload_uids.duplicate()
	_upload_uids.clear()
	_busy = false
	_apply_progress.rpc(1.0, false)
	upload_done.emit(uids, TapeVerdict.military_convinced(sent))


@rpc("authority", "call_local", "reliable")
func _apply_progress(value: float, active: bool) -> void:
	if not is_finite(value):
		return
	fraction = clampf(value, 0.0, 1.0)
	uploading = active
	if _label != null:
		_label.visible = active
		_label.text = "%s\n%d%%" % [tr("TAPE_UI_UPLOADING"), int(fraction * 100.0)]
	progress_changed.emit(fraction, active)
