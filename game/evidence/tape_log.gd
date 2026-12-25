class_name TapeLog
extends Node
## The team's tape: every clip filmed so far, and the recording of new ones (docs/story/NEW_MECHANICS.md M2-M4).
## A child of Main named "TapeLog" on every peer (so the rpcs match). The clips live in the story flag `tape` of
## `ChapterDirector`, so they are saved with every checkpoint and every peer can read them.
##
## Clip dictionary (validated on load by `SaveData.clean_clip`):
##   uid: String (8 hex digits)        chapter: int (1..4)           by: String (character key or "arman")
##   device: "cam" | "phone"           at: int (play seconds)         duration: float (seconds)
##   scores: {category name: int 0..100}   best: String (the headline category: best quality x weight)
##   quality: int 0..100 (the headline score)   stills: int 0..4 (PNG files under user://saves/tape/)
##
## Authority. The owner of a camcorder only ASKS (`ask_*`): record, viewfinder up, zoom, NightShot, delete. The host
## decides (`host_*`), samples the recording at 5 Hz from the holder's replicated view (it is the only peer that knows
## where the monsters are), and writes the clip into the flag. The owner's stills travel to the host as PNGs.

signal clip_added(uid: String)
## Everybody: the camcorder's shared state changed (battery, zoom, NightShot, who records).
signal camera_changed
## The local player's recording ended (the clip may still be on its way: see `clip_added`).
signal recording_ended(uid: String)

const FLAG: StringName = &"tape"
## At most this many clips are kept (M2.1: the camcorder's cap).
const MAX_CLIPS: int = 24
const PHONE_TOOL: int = 9  # ItemData.Tool.PHONE once the shared enum has it (see tape_mechanics.md)
const PHONE_MAX_SECONDS: float = 15.0
const PHONE_MAX_CLIPS: int = 4
const SAMPLE_STEP: float = 1.0 / ClipScorer.SAMPLE_RATE
const BROADCAST_EVERY: float = 1.0
const STILLS_WAIT: float = 3.0
const STILL_GAP_MSEC: int = 1000
const MAX_CAPTURES: int = 8
const MSG_NO_BATTERY: String = "TAPE_MSG_NO_BATTERY"
const MSG_FULL: String = "TAPE_MSG_FULL"
const MSG_PHONE_FULL: String = "TAPE_MSG_PHONE_FULL"
const MSG_DRIVING: String = "TAPE_MSG_DRIVING"
const MSG_EMPTY: String = "TAPE_MSG_EMPTY"
const MSG_HINT_CLOSER: String = "TAPE_HINT_CLOSER"
const MSG_NOT_HELD: String = "TAPE_MSG_NOT_HELD"
const MSG_NIGHT_RESTS: String = "CAM_MSG_NIGHT_RESTS"
## There is no button for recording: raised, the camcorder films by itself while something worth it is in the picture or
## the level says that the moment matters (PlaceRules `is_big_moment`), and this long after.
const FILMS_ON: float = 2.5
const MONSTER_REACH: float = 45.0

static var current: TapeLog

## The camcorder's shared state, on every peer (the host's copy is the truth).
var camera: CamState = CamState.new()
## The peer that records on the camcorder right now, 0 = nobody.
var recording_peer: int = 0
## Local clock (msec) when the camcorder's recording began, for the viewfinder's timecode.
var rec_started_msec: int = 0
var stills: TapeStills = TapeStills.new()

# ---- host state
var _recordings: Dictionary[int, TapeRecording] = {}
var _views: Dictionary[int, bool] = {}
## Who looks at the files of the camcorder now (`CameraMenu`): no heart gives out meanwhile.
var _watching: Dictionary[int, bool] = {}
var _pending: Dictionary[String, Dictionary] = {}
var _accum: float = 0.0
var _broadcast_clock: float = 0.0
var _last_sent: Array = []
var _hinted: bool = false
var _known_uids: Array[String] = []
var _wired: ChapterDirector

## Host: false only in tests of single recordings.
var films_by_itself: bool = true
var _by_itself: bool = false
var _worth_clock: float = 0.0

# ---- owner state
var _captured: Dictionary[int, Image] = {}
var _local_wants_up: bool = false
var _local_item: WorldItem
## Peers whose phones record, on every peer.
var _phone_peers: Dictionary[int, bool] = {}


func _init() -> void:
	name = "TapeLog"


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null
	if get_tree() != null and get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.disconnect(_on_node_added)
	_release_view()


func _ready() -> void:
	_wire_director()
	multiplayer.peer_disconnected.connect(_on_peer_left)
	multiplayer.peer_connected.connect(_on_peer_joined)
	TapePlayback.register()
	get_tree().node_added.connect(_on_node_added)
	for node: Node in get_tree().root.find_children("*", "CutscenePlayer", true, false):
		TapePlayback.attach(node as CutscenePlayer, self)
	add_child(TapeViewfinder.new())


func _on_node_added(node: Node) -> void:
	if node is CutscenePlayer:
		TapePlayback.attach(node as CutscenePlayer, self)


func _process(delta: float) -> void:
	_wire_director()
	_follow_local_view()
	if camera.tick_night(delta) and multiplayer.is_server():
		_send_camera()
	if multiplayer.is_server():
		_host_tick(delta)


# ---- the list of clips (every peer) ----------------------------------------------------------------------

## Every clip of the team, oldest first (copies; changing them changes nothing).
func clips() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var director: ChapterDirector = ChapterDirector.current
	if director == null:
		return found
	var stored: Variant = director.flag(FLAG, [])
	if stored is Array:
		for clip: Variant in stored as Array:
			if clip is Dictionary:
				found.append((clip as Dictionary).duplicate(true))
	return found


func clip_of(uid: String) -> Dictionary:
	for clip: Dictionary in clips():
		if str(clip["uid"]) == uid:
			return clip
	return {}


## Host only: adds a clip made by a script (Arman's last recording: category ARMAN_TAPE, quality 35). Up to 4 `stills`
## (any size) are shrunk and kept. Returns the new uid, or "" when it was refused (not the host, unknown category, full).
func add_scripted_clip(category: int, quality: int, stills_in: Array[Image]) -> String:
	_wire_director()
	var director: ChapterDirector = ChapterDirector.current
	if director == null or not multiplayer.is_server():
		return ""
	var category_name: String = Filmable.category_name(category)
	if category_name == "":
		push_error("TapeLog.add_scripted_clip: unknown category %d" % category)
		return ""
	var list: Array[Dictionary] = clips()
	if list.size() >= MAX_CLIPS:
		return ""
	var q: int = clampi(quality, 0, 100)
	var uid: String = _new_uid(list)
	var kept: int = 0
	for slot: int in mini(stills_in.size(), TapeStills.SLOTS):
		if stills.put(uid, slot, TapeStills.encode(stills_in[slot])):
			kept += 1
	_publish_stills(uid)
	var play: int = int(CheckpointService.current.play_seconds) if CheckpointService.current != null else 0
	_append_clip({
		"uid": uid, "chapter": director.chapter, "by": "arman", "device": "cam", "at": play,
		"duration": 0.0, "scores": {category_name: q}, "best": category_name, "quality": q, "stills": kept,
	})
	return uid


## The team evidence score of these clips (all clips when `uids` is empty): the sum over categories of the best
## quality in that category times the category's weight, rounded (docs M3: at most 760).
func score(uids: Array[String] = []) -> int:
	return TapeLog.score_of(_chosen(uids))


## The uids of the `count` best clips: by weighted quality of the headline category, ties by time (older first).
func top_uids(count: int) -> Array[String]:
	var list: Array[Dictionary] = clips()
	var order: Array[int] = []
	for index: int in list.size():
		order.append(index)
	order.sort_custom(func(a: int, b: int) -> bool:
		var wa: float = TapeLog.weighted_quality(list[a])
		var wb: float = TapeLog.weighted_quality(list[b])
		return wa > wb if not is_equal_approx(wa, wb) else a < b)
	var uids: Array[String] = []
	for index: int in order.slice(0, maxi(count, 0)):
		uids.append(str(list[index]["uid"]))
	return uids


## The best quality (0..100) any clip reached in a category, 0 when none.
func best_quality(category: int) -> int:
	var key: String = Filmable.category_name(category)
	var best: int = 0
	for clip: Dictionary in clips():
		best = maxi(best, int((clip.get("scores", {}) as Dictionary).get(key, 0)))
	return best


## Weighted score of clips (pure, so tests and `TapeVerdict` share it).
static func score_of(list: Array[Dictionary]) -> int:
	var best: Dictionary[int, int] = {}
	for clip: Dictionary in list:
		var scores: Dictionary = clip.get("scores", {}) as Dictionary
		for key: Variant in scores:
			var category: int = Filmable.category_from_name(str(key))
			if category >= 0:
				best[category] = maxi(best.get(category, 0), int(scores[key]))
	var sum: float = 0.0
	for category: int in best:
		sum += best[category] * Filmable.weight(category)
	return roundi(sum)


## Quality of a clip's headline category times that category's weight (the ranking key of `top_uids`).
static func weighted_quality(clip: Dictionary) -> float:
	var category: int = Filmable.category_from_name(str(clip.get("best", "")))
	return int(clip.get("quality", 0)) * Filmable.weight(category)


func _chosen(uids: Array[String]) -> Array[Dictionary]:
	var list: Array[Dictionary] = clips()
	if uids.is_empty():
		return list
	return list.filter(func(clip: Dictionary) -> bool: return uids.has(str(clip["uid"])))


func _new_uid(existing: Array[Dictionary]) -> String:
	var taken: Array[String] = []
	for clip: Dictionary in existing:
		taken.append(str(clip["uid"]))
	for uid: String in _pending:
		taken.append(uid)
	var uid: String = "%08x" % (randi() & 0x7FFFFFFF)
	while taken.has(uid):
		uid = "%08x" % (randi() & 0x7FFFFFFF)
	return uid


func _append_clip(clip: Dictionary) -> void:
	var director: ChapterDirector = ChapterDirector.current
	var list: Array[Dictionary] = clips()
	list.append(clip)
	director.set_flag(FLAG, list)


## Follows the flag on every peer: announces new clips, forgets the stills of removed ones.
func _wire_director() -> void:
	var director: ChapterDirector = ChapterDirector.current
	if director == _wired:
		return
	if _wired != null and is_instance_valid(_wired) and _wired.flags_changed.is_connected(_on_flags_changed):
		_wired.flags_changed.disconnect(_on_flags_changed)
	_wired = director
	if director != null:
		director.flags_changed.connect(_on_flags_changed)
		_known_uids.clear()
		for clip: Dictionary in clips():
			_known_uids.append(str(clip["uid"]))


func _on_flags_changed() -> void:
	var now_uids: Array[String] = []
	for clip: Dictionary in clips():
		now_uids.append(str(clip["uid"]))
	var old: Array[String] = _known_uids
	_known_uids = now_uids
	for uid: String in old:
		if not now_uids.has(uid):
			stills.delete(uid)
	for uid: String in now_uids:
		if old.has(uid):
			continue
		if multiplayer.is_server() and not stills.has_clip(uid) and int(clip_of(uid).get("stills", 0)) > 0:
			stills.read_files(uid)
			_publish_stills(uid)
		clip_added.emit(uid)


# ---- the stills (every peer) -----------------------------------------------------------------------------

## The still of a clip as a texture, or null (the viewers then draw "no signal").
func still_texture(uid: String, slot: int) -> Texture2D:
	return stills.texture(uid, slot)


## Host: writes the files of a clip and tells the other peers its stills.
func _publish_stills(uid: String) -> void:
	if not stills.has_clip(uid):
		return
	stills.write_files(uid)
	if multiplayer.get_peers().is_empty():
		return
	var slots: Array = []
	for slot: int in TapeStills.SLOTS:
		slots.append(stills.get_bytes(uid, slot))
	_apply_stills.rpc(uid, slots)


@rpc("authority", "call_remote", "reliable")
func _apply_stills(uid: String, slots: Array) -> void:
	if multiplayer.get_remote_sender_id() != 1 or slots.size() > TapeStills.SLOTS:
		return
	for slot: int in slots.size():
		if slots[slot] is PackedByteArray:
			stills.put(uid, slot, slots[slot] as PackedByteArray)


func _on_peer_joined(peer: int) -> void:
	if not multiplayer.is_server():
		return
	_send_camera(peer)
	for uid: String in stills.uids():
		var slots: Array = []
		for slot: int in TapeStills.SLOTS:
			slots.append(stills.get_bytes(uid, slot))
		_apply_stills.rpc_id(peer, uid, slots)


# ---- the camcorder's shared state (every peer reads, the host writes) ------------------------------------

func is_recording() -> bool:
	return recording_peer != 0


## Whether this peer's phone records now (every peer knows: the host tells them).
func is_phone_recording(peer: int) -> bool:
	return _phone_peers.has(peer)


func battery() -> float:
	return camera.battery


@rpc("authority", "call_local", "reliable")
func _apply_camera(battery_level: float, zoom_index: int, night: bool, recorder: int, view_up: bool, night_left: float, night_rest: float) -> void:
	if not is_finite(battery_level) or not is_finite(night_left) or not is_finite(night_rest):
		return
	var was: int = recording_peer
	camera.battery = clampf(battery_level, 0.0, 1.0)
	camera.set_zoom_index(zoom_index)
	if camera.night_shot != night:
		TapeSounds.play_flat(self, "click", -14.0)
	camera.night_shot = night
	camera.night_charge = clampf(night_left, 0.0, 1.0)
	camera.night_rest = clampf(night_rest, 0.0, CamState.NIGHT_REST)
	camera.viewfinder_up = view_up
	camera.recording = recorder != 0
	recording_peer = recorder
	if was != recorder:
		if recorder != 0:
			rec_started_msec = Time.get_ticks_msec()
		_show_tally()
		if recorder != 0:
			TapeSounds.play_flat(self, "beep_start", -10.0)
		elif was != 0:
			TapeSounds.play_flat(self, "beep_stop", -10.0)
	camera_changed.emit()


@rpc("authority", "call_local", "reliable")
func _apply_phone(peer: int, on: bool) -> void:
	if on:
		rec_started_msec = Time.get_ticks_msec()
		_phone_peers[peer] = true
	else:
		_phone_peers.erase(peer)
	camera_changed.emit()


func _send_camera(only_peer: int = 0) -> void:
	var packet: Array = [camera.battery, camera.zoom_index, camera.night_shot, recording_peer, camera.viewfinder_up,
		camera.night_charge, camera.night_rest]
	_last_sent = packet
	if only_peer != 0:
		_apply_camera.rpc_id(only_peer, packet[0], packet[1], packet[2], packet[3], packet[4], packet[5], packet[6])
	else:
		_apply_camera.rpc(packet[0], packet[1], packet[2], packet[3], packet[4], packet[5], packet[6])


## The red tally light on the camcorder of whoever records, on every peer.
func _show_tally() -> void:
	for node: Node in get_tree().get_nodes_in_group(WorldItem.GROUP):
		var item: WorldItem = node as WorldItem
		if item == null or item.data == null or item.data.tool != ItemData.Tool.CAMCORDER:
			continue
		var look: CamcorderLook = CamcorderLook.inside(item)
		if look != null:
			look.set_recording(recording_peer != 0 and item.holder_id == recording_peer)


# ---- the owner asks --------------------------------------------------------------------------------------

func ask_record(on: bool, phone: bool = false) -> void:
	_request_record.rpc_id(1, on, phone)


func ask_view(up: bool) -> void:
	_request_view.rpc_id(1, up)


func ask_zoom(direction: int) -> void:
	_request_zoom.rpc_id(1, direction)


func ask_night() -> void:
	_request_night.rpc_id(1)


## The files on the flip screen were opened or closed.
func ask_watching(on: bool) -> void:
	if multiplayer.multiplayer_peer != null:
		_request_watching.rpc_id(1, on)


## Host: this player looks at the files, with the camcorder in the hands.
func is_watching(peer: int) -> bool:
	return _watching.has(peer) and held_tool(player_of(peer)) == int(ItemData.Tool.CAMCORDER)


@rpc("any_peer", "call_local", "reliable")
func _request_watching(on: bool) -> void:
	if not multiplayer.is_server():
		return
	if on:
		_watching[_sender()] = true
	else:
		_watching.erase(_sender())


func ask_delete(uid: String) -> void:
	_request_delete.rpc_id(1, uid)


@rpc("any_peer", "call_local", "reliable")
func _request_record(on: bool, phone: bool) -> void:
	var peer: int = _sender()
	var refusal: String = host_record(peer, on, phone) if multiplayer.is_server() else ""
	if refusal != "":
		_tell(peer, refusal)


@rpc("any_peer", "call_local", "reliable")
func _request_view(up: bool) -> void:
	if multiplayer.is_server():
		host_view(_sender(), up)


@rpc("any_peer", "call_local", "reliable")
func _request_zoom(direction: int) -> void:
	if multiplayer.is_server():
		host_zoom(_sender(), direction)


@rpc("any_peer", "call_local", "reliable")
func _request_night() -> void:
	if multiplayer.is_server():
		host_night(_sender())


@rpc("any_peer", "call_local", "reliable")
func _request_delete(uid: String) -> void:
	if multiplayer.is_server():
		host_delete(_sender(), uid)


func _sender() -> int:
	var remote: int = multiplayer.get_remote_sender_id()
	return remote if remote != 0 else multiplayer.get_unique_id()


func _tell(peer: int, key: String) -> void:
	var player: Player = player_of(peer)
	if player != null:
		player.show_message(key)


# ---- the host decides ------------------------------------------------------------------------------------

func player_of(peer: int) -> Player:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player != null and player.get_multiplayer_authority() == peer:
			return player
	return null


## What the player holds, as an `ItemData.Tool` value (NONE when nothing).
static func held_tool(player: Player) -> int:
	var item: WorldItem = player.inventory.held_item() if player != null else null
	return int(item.data.tool) if item != null and item.data != null else int(ItemData.Tool.NONE)


## Host: a record start (`on`) or stop. Returns "" when done, else the translation key of the refusal.
func host_record(peer: int, on: bool, phone: bool = false) -> String:
	if not on:
		end_recording(peer)
		return ""
	if _recordings.has(peer):
		return ""
	var player: Player = player_of(peer)
	if player == null or player.is_dead:
		return ""
	var wanted: int = PHONE_TOOL if phone else int(ItemData.Tool.CAMCORDER)
	if held_tool(player) != wanted:
		return MSG_NOT_HELD
	if _is_driving(peer):
		return MSG_DRIVING
	var list: Array[Dictionary] = clips()
	var by: String = _character_key(player)
	if phone:
		var mine: int = 0
		for clip: Dictionary in list:
			if str(clip.get("device")) == TapeRecording.DEVICE_PHONE and str(clip.get("by")) == by:
				mine += 1
		if mine >= PHONE_MAX_CLIPS:
			return MSG_PHONE_FULL
	else:
		if recording_peer != 0:
			return ""
		if camera.is_empty():
			return MSG_NO_BATTERY
	if list.size() >= MAX_CLIPS:
		return MSG_FULL
	var recording: TapeRecording = TapeRecording.new()
	recording.uid = _new_uid(list)
	recording.peer = peer
	recording.device = TapeRecording.DEVICE_PHONE if phone else TapeRecording.DEVICE_CAM
	recording.by = by
	recording.chapter = ChapterDirector.current.chapter if ChapterDirector.current != null else 1
	recording.play_seconds = int(CheckpointService.current.play_seconds) if CheckpointService.current != null else 0
	_recordings[peer] = recording
	if not phone:
		recording.last_forward = -player.view_transform().basis.z
		camera.recording = true
		recording_peer = peer
		_send_camera()
		_sweep_old_stills()
	else:
		_apply_phone.rpc(peer, true)
	_ask_still(recording, 0)
	return ""


## Host: ends the recording of a peer and turns it into a clip (when it is worth keeping).
func end_recording(peer: int) -> void:
	var recording: TapeRecording = _recordings.get(peer)
	if recording == null:
		return
	_recordings.erase(peer)
	var asked: bool = recording.is_phone() or not _by_itself
	if not recording.is_phone():
		_by_itself = false
		camera.recording = false
		recording_peer = 0
		_send_camera()
	else:
		_apply_phone.rpc(peer, false)
	var clip: Dictionary = recording.to_clip(0)
	if clip.is_empty():
		if asked:
			_tell(peer, MSG_EMPTY)
		_notify_ended(peer, "")
		return
	if asked and int(clip["quality"]) < 20 and not _hinted:
		_hinted = true
		_tell(peer, MSG_HINT_CLOSER)
	var connected: bool = peer == multiplayer.get_unique_id() or multiplayer.get_peers().has(peer)
	_pending[recording.uid] = {"clip": clip, "peer": peer, "wait": STILLS_WAIT if connected else 0.0}
	_notify_ended(peer, recording.uid)


func _notify_ended(peer: int, uid: String) -> void:
	if peer == multiplayer.get_unique_id() or multiplayer.get_peers().has(peer):
		_recording_ended.rpc_id(peer, uid)


## Host: the gauges as a checkpoint had them, [battery, NightShot]; anything else is left alone.
func host_restore_camera(saved: Variant) -> void:
	if not saved is Array or (saved as Array).size() != 2 or not (saved as Array).all(func(value: Variant) -> bool: return value is float or value is int):
		return
	if not is_finite(float(saved[0])) or not is_finite(float(saved[1])):
		return
	camera.battery = clampf(float(saved[0]), 0.0, 1.0)
	camera.night_charge = clampf(float(saved[1]), 0.0, 1.0)
	camera.night_rest = 0.0
	_send_camera()


## Host, five times a second: starts and ends the recordings nobody has to press for.
func _film_by_itself() -> void:
	if not films_by_itself:
		return
	var holder: int = _who_looks_through()
	if holder == 0:
		return
	if _is_worth_it(holder):
		_worth_clock = FILMS_ON
	else:
		_worth_clock = maxf(_worth_clock - SAMPLE_STEP, 0.0)
	if _worth_clock > 0.0 and recording_peer == 0:
		_make_room()
		_by_itself = host_record(holder, true) == ""
	elif _worth_clock <= 0.0 and _by_itself:
		end_recording(holder)


func _who_looks_through() -> int:
	for peer: int in _views:
		if _views[peer] and held_tool(player_of(peer)) == int(ItemData.Tool.CAMCORDER):
			return peer
	return 0


func _is_worth_it(peer: int) -> bool:
	var player: Player = player_of(peer)
	if PlaceRules.ask(player, &"is_big_moment", false) or _sees_a_monster(player):
		return true
	var found: Dictionary[int, Dictionary] = TapeSampler.sample(get_tree(), player.view_transform(), {
		"hfov": ClipScorer.hfov(ClipScorer.CAMCORDER_HFOV, camera.zoom()), "zoom": camera.zoom(), "night": camera.night_shot,
		"phone": false, "omega": 0.0, "walking": false, "vehicle": player.vehicle != null, "exclude": [player.get_rid()],
		"now": Time.get_ticks_msec() / 1000.0,
	})
	return found.values().any(func(entry: Dictionary) -> bool: return float(entry["q"]) > 0.0)


## One of them is there to see, near enough and in the picture.
func _sees_a_monster(player: Player) -> bool:
	var view: Transform3D = player.view_transform()
	for node: Node in get_tree().get_nodes_in_group(&"monsters"):
		var monster: Node3D = node as Node3D
		if monster == null or not monster.is_visible_in_tree():
			continue
		var to: Vector3 = monster.global_position + Vector3.UP - view.origin
		if to.length() < MONSTER_REACH and (-view.basis.z).angle_to(to) < deg_to_rad(ClipScorer.CAMCORDER_HFOV * 0.5):
			return true
	return false


## A full tape loses its poorest clip; Arman's stay.
func _make_room() -> void:
	var list: Array[Dictionary] = clips()
	if list.size() < MAX_CLIPS:
		return
	var own: Array[Dictionary] = list.filter(func(clip: Dictionary) -> bool: return str(clip.get("by")) != "arman")
	if own.is_empty():
		return
	own.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("quality", 0)) < int(b.get("quality", 0)))
	var poorest: String = str(own[0]["uid"])
	ChapterDirector.current.set_flag(FLAG, list.filter(func(clip: Dictionary) -> bool: return str(clip["uid"]) != poorest))


func host_view(peer: int, up: bool) -> void:
	var player: Player = player_of(peer)
	if player == null or player.is_dead:
		return
	if up and held_tool(player) != int(ItemData.Tool.CAMCORDER) and held_tool(player) != PHONE_TOOL:
		return
	_views[peer] = up
	if held_tool(player) == int(ItemData.Tool.CAMCORDER):
		camera.viewfinder_up = up
		if not up:
			camera.night_shot = false
			if _by_itself:
				end_recording(peer)
		_send_camera()


func host_zoom(peer: int, direction: int) -> bool:
	var player: Player = player_of(peer)
	if player == null or player.is_dead or held_tool(player) != int(ItemData.Tool.CAMCORDER):
		return false
	if not camera.step_zoom(direction):
		return false
	_send_camera()
	return true


func host_night(peer: int) -> bool:
	var player: Player = player_of(peer)
	if player == null or player.is_dead or held_tool(player) != int(ItemData.Tool.CAMCORDER):
		return false
	if not camera.night_shot and not camera.can_see_by_night():
		_tell(peer, MSG_NIGHT_RESTS)
		return false
	camera.night_shot = not camera.night_shot
	_send_camera()
	return true


## Host: deletes a clip the peer made or may delete (the holder of the camcorder). Arman's tape stays.
func host_delete(peer: int, uid: String) -> bool:
	var player: Player = player_of(peer)
	if player == null or player.is_dead or held_tool(player) != int(ItemData.Tool.CAMCORDER):
		return false
	var clip: Dictionary = clip_of(uid)
	if clip.is_empty() or str(clip.get("by")) == "arman":
		return false
	var list: Array[Dictionary] = clips().filter(func(entry: Dictionary) -> bool: return str(entry["uid"]) != uid)
	ChapterDirector.current.set_flag(FLAG, list)
	return true


## Host: the PNGs the owner kept (4 slots, some empty) for a pending clip. Returns how many were accepted.
func host_stills(peer: int, uid: String, pngs: Array) -> int:
	var entry: Dictionary = _pending.get(uid, {})
	if entry.is_empty() or int(entry["peer"]) != peer:
		return -1
	var accepted: int = 0
	for slot: int in mini(pngs.size(), TapeStills.SLOTS):
		if pngs[slot] is PackedByteArray and stills.put(uid, slot, pngs[slot] as PackedByteArray):
			accepted += 1
	_finish_pending(uid)
	return accepted


func _finish_pending(uid: String) -> void:
	var entry: Dictionary = _pending.get(uid, {})
	if entry.is_empty():
		return
	_pending.erase(uid)
	var clip: Dictionary = entry["clip"]
	clip["stills"] = stills.count(uid)
	_publish_stills(uid)
	var list: Array[Dictionary] = clips()
	if list.size() < MAX_CLIPS:
		_append_clip(clip)
	else:
		stills.delete(uid)


func _is_driving(peer: int) -> bool:
	var ride: Vehicle = Vehicle.of_peer(peer, get_tree())
	return ride != null and ride.occupants.find(peer) == 0


func _character_key(player: Player) -> String:
	var index: int = player.character
	return PlayerRegistry.CHARACTERS[index] if index >= 0 and index < PlayerRegistry.CHARACTERS.size() else ""


func _on_peer_left(peer: int) -> void:
	if multiplayer.is_server():
		end_recording(peer)
		_views.erase(peer)
		_watching.erase(peer)


## The host's clock: charging and draining, the 5 Hz samples, the checks that a recording may go on.
func _host_tick(delta: float) -> void:
	_tick_camera(delta)
	_tick_pending(delta)
	_accum += delta
	while _accum >= SAMPLE_STEP:
		_accum -= SAMPLE_STEP
		_film_by_itself()
		for peer: int in _recordings.keys():
			_sample(peer)


func _tick_camera(delta: float) -> void:
	var changed: bool = false
	var charging: bool = _charging()
	if charging and camera.battery < 1.0:
		camera.charge(delta)
		changed = true
	if camera.drain_rate() > 0.0:
		var before: float = camera.battery
		var ran_out: bool = camera.tick(delta)
		changed = changed or before != camera.battery
		if ran_out and recording_peer != 0:
			var holder: int = recording_peer
			_tell(holder, MSG_NO_BATTERY)
			end_recording(holder)
	_broadcast_clock += delta
	if changed and _broadcast_clock >= BROADCAST_EVERY:
		_broadcast_clock = 0.0
		_send_camera()


## Charging: the camcorder is in the hands or pocket of somebody seated in a car with the engine running, or lies
## next to a powered `TapeDock`.
func _charging() -> bool:
	for node: Node in get_tree().get_nodes_in_group(WorldItem.GROUP):
		var item: WorldItem = node as WorldItem
		if item == null or item.data == null or item.data.tool != ItemData.Tool.CAMCORDER or item.state == WorldItem.State.CONSUMED:
			continue
		if item.state == WorldItem.State.HELD:
			var ride: Vehicle = Vehicle.of_peer(item.holder_id, get_tree())
			if ride != null and ride.engine == Vehicle.EngineState.RUNNING:
				return true
		for dock: Node in get_tree().get_nodes_in_group(TapeDock.GROUP):
			if (dock as TapeDock).charges(item.global_position):
				return true
	return false


func _tick_pending(delta: float) -> void:
	for uid: String in _pending.keys():
		var entry: Dictionary = _pending[uid]
		entry["wait"] = float(entry["wait"]) - delta
		if float(entry["wait"]) <= 0.0:
			_finish_pending(uid)


## One 5 Hz sample of one recording; also ends the recording when the holder cannot film any more.
func _sample(peer: int) -> void:
	var recording: TapeRecording = _recordings.get(peer)
	var player: Player = player_of(peer)
	var wanted: int = PHONE_TOOL if recording.is_phone() else int(ItemData.Tool.CAMCORDER)
	if player == null or player.is_dead or held_tool(player) != wanted or _is_driving(peer):
		end_recording(peer)
		return
	if recording.is_phone() and recording.duration() >= PHONE_MAX_SECONDS:
		end_recording(peer)
		return
	var view: Transform3D = player.view_transform()
	var forward: Vector3 = -view.basis.z
	var omega: float = rad_to_deg(recording.last_forward.angle_to(forward)) / SAMPLE_STEP if recording.last_forward != Vector3.ZERO else 0.0
	recording.last_forward = forward
	var found: Dictionary[int, Dictionary] = {}
	if _views.get(peer, false):
		var zoom: float = 1.0 if recording.is_phone() else camera.zoom()
		var base: float = ClipScorer.PHONE_HFOV if recording.is_phone() else ClipScorer.CAMCORDER_HFOV
		var speed: float = player.global_position.distance_to(recording.last_position) / SAMPLE_STEP if recording.last_position.is_finite() else 0.0
		recording.last_position = player.global_position
		found = TapeSampler.sample(get_tree(), view, {
			"hfov": ClipScorer.hfov(base, zoom), "zoom": zoom, "night": camera.night_shot and not recording.is_phone(),
			"phone": recording.is_phone(), "omega": omega, "walking": speed > 0.8,
			"vehicle": Vehicle.of_peer(peer, get_tree()) != null, "exclude": [player.get_rid()],
			"now": Time.get_ticks_msec() / 1000.0,
		})
	var events: PackedStringArray = recording.add_sample(found)
	var now_msec: int = Time.get_ticks_msec()
	if recording.captures < MAX_CAPTURES and now_msec - recording.last_stills_msec >= STILL_GAP_MSEC:
		if events.has("action"):
			_ask_still(recording, 2)
		elif events.has("best"):
			_ask_still(recording, 1)


func _ask_still(recording: TapeRecording, slot: int) -> void:
	recording.captures += 1
	recording.last_stills_msec = Time.get_ticks_msec()
	if recording.peer == multiplayer.get_unique_id() or multiplayer.get_peers().has(recording.peer):
		_capture_still.rpc_id(recording.peer, slot, recording.is_phone())


# ---- the owner keeps stills ------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _capture_still(slot: int, phone: bool) -> void:
	if slot < 0 or slot >= TapeStills.SLOTS:
		return
	var image: Image = capture_view(phone)
	if image != null:
		_captured[slot] = image


@rpc("authority", "call_local", "reliable")
func _recording_ended(uid: String) -> void:
	if uid == "":
		_captured.clear()
		recording_ended.emit("")
		return
	# The last still is taken now; slots without one stay empty (the viewer shows "no signal").
	if not _captured.has(3):
		var last: Image = capture_view(false)
		if last != null:
			_captured[3] = last
	var pngs: Array = []
	for slot: int in TapeStills.SLOTS:
		var image: Image = _captured.get(slot)
		pngs.append(TapeStills.encode(image) if image != null else PackedByteArray())
	_captured.clear()
	_submit_stills.rpc_id(1, uid, pngs)
	recording_ended.emit(uid)


@rpc("any_peer", "call_local", "reliable")
func _submit_stills(uid: String, pngs: Array) -> void:
	if multiplayer.is_server() and pngs.size() <= TapeStills.SLOTS:
		host_stills(_sender(), uid, pngs)


## A picture of what the local player sees (the 3D world, without any overlay), or null where nothing renders.
func capture_view(_phone: bool = false) -> Image:
	if DisplayServer.get_name() == "headless":
		return null
	var viewport: Viewport = get_viewport()
	var local: Player = local_player()
	if local != null:
		viewport = local.get_viewport()
	var texture: ViewportTexture = viewport.get_texture()
	var image: Image = texture.get_image() if texture != null else null
	return image if image != null and not image.is_empty() else null


func local_player() -> Player:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player != null and player.is_multiplayer_authority():
			return player
	return null


## Host: files of a previous session that belong to no clip of the tape go (a new game, a crash).
func _sweep_old_stills() -> void:
	var keep: Array[String] = []
	keep.append_array(_known_uids)
	keep.append_array(_pending.keys())
	stills.sweep(keep)


# ---- the local viewfinder (owner) ------------------------------------------------------------------------

## The camcorder handler: the aim button went down or up with `item` in the hands.
func local_aim(player: Player, item: WorldItem, wants_up: bool) -> void:
	_local_wants_up = wants_up
	_local_item = item if wants_up else null
	if not wants_up:
		_set_view_up(player, false)


## True while the local player's viewfinder (or phone screen) is up.
func view_is_up() -> bool:
	return _view_up


var _view_up: bool = false


## Aim held and nothing in the way: not while sprinting, climbing, entering a hiding spot or driving.
func can_raise(player: Player) -> bool:
	if player.is_dead or player.is_sprinting or player.is_climbing or player.hiding.is_entering():
		return false
	return not (player.vehicle != null and is_instance_valid(player.vehicle) and player.seat == 0)


func _follow_local_view() -> void:
	var player: Player = local_player()
	if player == null:
		_view_up = false
		return
	var want: bool = _local_wants_up and is_instance_valid(_local_item) and can_raise(player)
	if want != _view_up:
		_set_view_up(player, want)
	if _view_up and held_tool(player) == int(ItemData.Tool.CAMCORDER):
		player.fov_override = lens_fov()
	elif _view_up:
		player.fov_override = ClipScorer.vfov(ClipScorer.PHONE_HFOV)


## The vertical angle of the camcorder's lens at the zoom of now.
func lens_fov() -> float:
	return ClipScorer.vfov(ClipScorer.hfov(ClipScorer.CAMCORDER_HFOV, camera.zoom()))


func _set_view_up(player: Player, up: bool) -> void:
	if _view_up == up:
		return
	_view_up = up
	if not up:
		player.fov_override = 0.0
	ask_view(up)


func _release_view() -> void:
	var player: Player = local_player() if is_inside_tree() else null
	if player != null and _view_up:
		player.fov_override = 0.0
	_view_up = false
