class_name CutscenePlayer
extends Node
## Plays scripted scenes (docs/CUTSCENES.md). The host calls play(); an authority rpc makes every
## peer build the same CutsceneScript from the same id and arguments and run it on its own clock.
## While a scene runs the players' input is locked (their bodies stay where they are), the HUD is
## hidden and a scene camera is current. Nothing here hurts or moves a player. The scene ends by
## itself, or early when EVERY player holds the skip key (the host counts them and tells everyone);
## it is cleaned up if the level is freed, the host leaves, or cancel() is called.
##
## Add one per level with CutscenePlayer.ensure(level): the node name must be the same on every peer.

signal started(scene_id: StringName)
## The scene played to its end or was skipped.
signal finished(scene_id: StringName, was_skipped: bool)
## The scene was torn down without finishing (level freed, host left, cancel()).
signal cancelled(scene_id: StringName)

const NODE_NAME: String = "Cutscenes"
## Held by every player for this long, the scene is skipped.
const HOLD_SECONDS: float = 1.2
const SKIP_ACTION: StringName = &"jump"
const RUNNING_GROUP: StringName = &"cutscene_running"
const HUD_GROUP: StringName = &"hud"
const CAMERA_GROUP: StringName = &"cutscene_camera"
const OVERLAY_SCENE_NAME: String = "CutsceneOverlay"

## Whether the story plays its scenes. Main turns it on; a level built on its own (a test, a tool) has
## no scenes, so the story runs by its own clock and nothing waits for a camera.
static var enabled: bool = false
## Scenes running right now in the whole tree (other systems may check it: nothing may hurt a player meanwhile).
static var running_count: int = 0

var scene_id: StringName = &""
var is_running: bool = false
## How long the local player has held the skip key (seconds).
var hold: float = 0.0
## The scene camera while a scene that takes the camera runs.
var camera: Camera3D
var overlay: CutsceneOverlay
## Every spawned figure by id (tests read it).
var figures: Dictionary[StringName, Node3D] = {}

var _script: CutsceneScript
var _runner: CutsceneRunner
var _cam_pos: Vector3 = Vector3.ZERO
var _cam_look: Vector3 = Vector3.FORWARD
var _cam_fov: float = 70.0
## Where the local player's eyes were when the scene began (the view the scene hands back).
var _home_pos: Vector3 = Vector3.ZERO
var _home_look: Vector3 = Vector3.FORWARD
var _home_fov: float = 70.0
var _cam_tween: Tween
var _tweens: Array[Tween] = []
var _holding: bool = false
## Host: the peers that report holding the skip key.
var _holders: Dictionary[int, bool] = {}
var _hidden_huds: Dictionary[int, bool] = {}
var _locked: Dictionary[int, Array] = {}
var _player_camera: Camera3D
## The local player's head meshes and how they were drawn (the owner never sees his own head, a scene may).
var _heads: Dictionary[int, Array] = {}
var _mp: MultiplayerAPI
var _counted: bool = false
## What the host last told everybody about how many hold the skip key.
var _holder_count: int = 0
## Host: the peers that were told to start the running scene. A peer that joins later never got it,
## so it does not count for the skip rule (empty when the scene was started locally).
var _participants: Array[int] = []


## The level's CutscenePlayer, made on first use (the same name on every peer, so the rpcs match).
static func ensure(level: Node) -> CutscenePlayer:
	var found: CutscenePlayer = level.get_node_or_null(NODE_NAME) as CutscenePlayer
	if found != null:
		return found
	found = CutscenePlayer.new()
	found.name = NODE_NAME
	level.add_child(found)
	return found


## Host: plays a scene of the story if scenes are on and this level has a player; false means "no scene,
## carry on as without it" (the caller does what the scene would have led to).
static func play_story_scene(level: Node, id: StringName, args: Dictionary = {}) -> CutscenePlayer:
	if not enabled or level == null or not level.multiplayer.is_server():
		return null
	var player: CutscenePlayer = ensure(level)
	return player if player.play(id, args) else null


static func is_any_running() -> bool:
	return running_count > 0


func _enter_tree() -> void:
	_mp = get_tree().get_multiplayer()
	_mp.server_disconnected.connect(_on_host_left)
	_mp.peer_disconnected.connect(_on_peer_left)


func _exit_tree() -> void:
	if _mp != null:
		if _mp.server_disconnected.is_connected(_on_host_left):
			_mp.server_disconnected.disconnect(_on_host_left)
		if _mp.peer_disconnected.is_connected(_on_peer_left):
			_mp.peer_disconnected.disconnect(_on_peer_left)
	cancel()


func _ready() -> void:
	set_process(false)


# ---- starting and ending ------------------------------------------------------------------

## Host: starts a scene on every peer. False if one is already running, the id is unknown, or this is a client.
func play(id: StringName, args: Dictionary = {}) -> bool:
	if not multiplayer.is_server() or is_running or CutsceneLibrary.build(id, args) == null:
		return false
	_participants = _connected_peers()
	_begin.rpc(String(id), args)
	return true


## Host: ends the scene on every peer now (the host's decision; a scripted rescue, a test).
func force_skip() -> void:
	if multiplayer.is_server() and is_running:
		_apply_skip.rpc()


## Tears the running scene down on this peer only, without a finish. Safe at any time.
func cancel() -> void:
	if not is_running:
		return
	var id: StringName = scene_id
	_teardown()
	cancelled.emit(id)


@rpc("authority", "call_local", "reliable")
func _begin(id: String, args: Dictionary) -> void:
	start_local(StringName(id), args)


## Runs a scene on this peer (what the rpc does; tests may call it directly).
func start_local(id: StringName, args: Dictionary = {}) -> bool:
	if is_running:
		return false
	var built: CutsceneScript = CutsceneLibrary.build(id, args)
	if built == null:
		push_warning("CutscenePlayer: no scene %s" % id)
		return false
	_script = built
	_runner = CutsceneRunner.new(built)
	scene_id = id
	is_running = true
	hold = 0.0
	_holding = false
	_holders.clear()
	running_count += 1
	_counted = true
	add_to_group(RUNNING_GROUP)
	overlay = CutsceneOverlay.new()
	overlay.name = OVERLAY_SCENE_NAME
	add_child(overlay)
	if built.takes_camera:
		_lock_players()
		_hide_huds()
		_take_camera()
	set_process(true)
	# What is due at 0 happens now, so the first frame already shows the black cover and the first shot.
	for step: CutsceneStep in _runner.advance(0.0):
		_execute(step)
	started.emit(id)
	return true


func _process(delta: float) -> void:
	if not is_running:
		return
	_watch_skip(delta)
	for step: CutsceneStep in _runner.advance(delta):
		_execute(step)
	if is_running and _runner.is_done():
		_end(false)


func _end(was_skipped: bool) -> void:
	var id: StringName = scene_id
	if was_skipped:
		for step: CutsceneStep in _runner.skip():
			_execute(step)
	_teardown()
	finished.emit(id, was_skipped)


## Gives everything back: camera, HUD, input, the figures. Idempotent.
func _teardown() -> void:
	if not is_running:
		return
	is_running = false
	set_process(false)
	for tween: Tween in _tweens:
		if tween != null and tween.is_valid():
			tween.kill()
	_tweens.clear()
	if _cam_tween != null and _cam_tween.is_valid():
		_cam_tween.kill()
	_restore_camera()
	_restore_huds()
	_unlock_players()
	for figure: Node3D in figures.values():
		if is_instance_valid(figure):
			figure.queue_free()
	figures.clear()
	if overlay != null and is_instance_valid(overlay):
		overlay.queue_free()
	overlay = null
	if _counted:
		_counted = false
		running_count = maxi(running_count - 1, 0)
	remove_from_group(RUNNING_GROUP)
	_holders.clear()
	_participants.clear()
	_holding = false
	hold = 0.0


# ---- skipping: every player must hold the key -----------------------------------------------

func _watch_skip(delta: float) -> void:
	if not _script.skippable:
		return
	var pressed: bool = Input.is_action_pressed(SKIP_ACTION) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	hold = next_hold(hold, pressed, delta)
	var now_holding: bool = hold >= HOLD_SECONDS
	if now_holding != _holding:
		_holding = now_holding
		if multiplayer.is_server():
			_set_holder(1, now_holding)
		else:
			_report_holding.rpc_id(1, now_holding)
	if overlay != null:
		overlay.show_hint(_hint_text())


func _hint_text() -> String:
	var key: String = ControlBindings.label_of(SKIP_ACTION)
	if _mp.get_peers().is_empty():
		return tr("CUT_SKIP_HINT_SOLO").format({"key": key})
	var text: String = tr("CUT_SKIP_HINT").format({"key": key})
	if _mp.get_peers().size() > 0:
		text += " (%d/%d)" % [_holder_count, _everyone().size()]
	return text



@rpc("any_peer", "call_remote", "reliable")
func _report_holding(is_holding: bool) -> void:
	if multiplayer.is_server():
		_set_holder(multiplayer.get_remote_sender_id(), is_holding)


## Host: records who holds the key and skips the scene once everybody does.
func _set_holder(peer: int, is_holding: bool) -> void:
	if is_holding:
		_holders[peer] = true
	else:
		_holders.erase(peer)
	_count_holders.rpc(_holders.size())
	if is_running and _script.skippable and everyone_holds():
		_apply_skip.rpc()


@rpc("authority", "call_local", "reliable")
func _count_holders(count: int) -> void:
	_holder_count = count


## The skip rule: every peer in `peers` must be in `holders`, and there must be somebody.
static func all_hold(holders: Dictionary, peers: Array[int]) -> bool:
	if peers.is_empty():
		return false
	for peer: int in peers:
		if not holders.has(peer):
			return false
	return true


## How long the key has been held after one more frame: it starts over when released.
static func next_hold(previous: float, pressed: bool, delta: float) -> float:
	return previous + delta if pressed else 0.0


## True when every connected peer (the host included) holds the skip key.
func everyone_holds() -> bool:
	return all_hold(_holders, _everyone())


func _everyone() -> Array[int]:
	return skip_peers(_connected_peers(), _participants)


## Who counts for the skip rule: the connected peers that were told to start the scene. A peer that
## joined during the scene never got it, so it is not waited for. No list means a local scene: everyone.
static func skip_peers(connected: Array[int], participants: Array[int]) -> Array[int]:
	if participants.is_empty():
		return connected
	var counted: Array[int] = []
	for peer: int in connected:
		if participants.has(peer):
			counted.append(peer)
	return counted


func _connected_peers() -> Array[int]:
	var peers: Array[int] = [1]
	for peer: int in _mp.get_peers():
		peers.append(peer)
	return peers


@rpc("authority", "call_local", "reliable")
func _apply_skip() -> void:
	if is_running:
		_end(true)


func _on_host_left() -> void:
	cancel()


func _on_peer_left(peer: int) -> void:
	if not multiplayer.is_server():
		return
	_holders.erase(peer)
	if is_running and _script.skippable and not _holders.is_empty() and everyone_holds():
		_apply_skip.rpc()


# ---- the steps -------------------------------------------------------------------------------

func _execute(step: CutsceneStep) -> void:
	match step.kind:
		CutsceneStep.CAMERA:
			_do_camera(step.args)
		CutsceneStep.SUBTITLE:
			overlay.show_subtitle(
				tr(String(step.args["speaker"])), tr(String(step.args["text"])), float(step.args["seconds"]),
				step.args["colour"] as Color, Settings.subtitles,
			)
		CutsceneStep.SOUND:
			_do_sound(step.args)
		CutsceneStep.FADE:
			overlay.fade_to(float(step.args["alpha"]), float(step.args["seconds"]))
		CutsceneStep.TITLE:
			var key: String = String(step.args["text"])
			overlay.type_title(tr(key) if key != "" else "", float(step.args["seconds"]))
		CutsceneStep.SPAWN:
			_do_spawn(step.args)
		CutsceneStep.NPC:
			_do_npc(step.args)
		CutsceneStep.WORLD:
			_do_world(step.args)


func _do_camera(args: Dictionary) -> void:
	if camera == null:
		return
	var seconds: float = float(args["seconds"])
	var pos: Vector3 = _cam_pos
	var look: Vector3 = _cam_look
	var fov: float = _cam_fov
	if bool(args.get("back", false)):
		pos = _home_pos
		look = _home_look
		fov = _home_fov
	else:
		pos = args["pos"]
		look = args["look"]
		fov = float(args["fov"])
	if _cam_tween != null and _cam_tween.is_valid():
		_cam_tween.kill()
	if seconds <= 0.0:
		_set_view(pos, look, fov)
		return
	var from_pos: Vector3 = _cam_pos
	var from_look: Vector3 = _cam_look
	var from_fov: float = _cam_fov
	_cam_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_cam_tween.tween_method(
		func(amount: float) -> void: _set_view(from_pos.lerp(pos, amount), from_look.lerp(look, amount), lerpf(from_fov, fov, amount)),
		0.0, 1.0, seconds,
	)


func _set_view(pos: Vector3, look: Vector3, fov: float) -> void:
	_cam_pos = pos
	_cam_look = look
	_cam_fov = fov
	if camera == null or not camera.is_inside_tree():
		return
	var up: Vector3 = Vector3.UP
	var forward: Vector3 = look - pos
	if forward.length() < 0.001:
		return
	if absf(forward.normalized().dot(up)) > 0.999:
		up = Vector3.FORWARD
	camera.look_at_from_position(pos, look, up)
	camera.fov = fov


func _do_sound(args: Dictionary) -> void:
	var source: String = String(args["source"])
	var stream: AudioStream = null
	if source.begins_with("synth:"):
		stream = SynthSounds.get_sound(source.trim_prefix("synth:"))
	elif source.begins_with("res://"):
		stream = load(source) as AudioStream
	else:
		stream = Sfx.stream(source)
	if stream == null:
		push_warning("CutscenePlayer: no sound %s" % source)
		return
	var speaker: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	speaker.stream = stream
	speaker.volume_db = float(args["db"])
	speaker.pitch_scale = float(args["pitch"])
	speaker.max_distance = float(args["reach"])
	speaker.unit_size = 4.0
	speaker.bus = Settings.BUS_SFX
	speaker.finished.connect(speaker.queue_free)
	add_child(speaker)
	speaker.global_position = args["at"]
	speaker.play()


func _do_spawn(args: Dictionary) -> void:
	var id: StringName = args["id"]
	if figures.has(id):
		return
	var figure: Node3D = CutsceneProps.make(args["prop"], args)
	if figure == null:
		return
	add_child(figure)
	figure.global_position = args["pos"]
	figure.rotation.y = float(args["yaw"])
	figures[id] = figure


func _do_npc(args: Dictionary) -> void:
	var id: StringName = args["id"]
	var figure: Node3D = figures.get(id) as Node3D
	if figure == null or not is_instance_valid(figure):
		return
	match StringName(args["action"]):
		&"play":
			if figure.has_method(&"play"):
				figure.call(&"play", StringName(args["anim"]))
		&"move":
			var tween: Tween = create_tween().set_trans(Tween.TRANS_LINEAR)
			_tweens.append(tween)
			tween.tween_property(figure, "global_position", args["to"], maxf(float(args["seconds"]), 0.01))
		&"turn":
			var turn: Tween = create_tween().set_trans(Tween.TRANS_SINE)
			_tweens.append(turn)
			turn.tween_property(figure, "rotation:y", float(args["yaw"]), maxf(float(args["seconds"]), 0.01))
		&"fall":
			if figure.has_method(&"die"):
				figure.call(&"die")
		&"blink":
			var ball: Node3D = figure.get_node_or_null(^"Ball") as Node3D
			if ball != null:
				var blink: Tween = create_tween()
				_tweens.append(blink)
				var open: Vector3 = ball.scale
				blink.tween_property(ball, "scale:y", 0.05, 0.12)
				blink.tween_property(ball, "scale:y", open.y, 0.18)
		&"free":
			figures.erase(id)
			figure.queue_free()


func _do_world(args: Dictionary) -> void:
	var level: Node = get_parent()
	var target: Node = level.get_node_or_null(NodePath(String(args["node"]))) if level != null else null
	if target == null:
		push_warning("CutscenePlayer: no node %s" % args["node"])
		return
	var property: String = String(args["property"])
	var seconds: float = float(args["seconds"])
	if seconds <= 0.0:
		target.set_indexed(NodePath(property), args["value"])
		return
	var tween: Tween = create_tween()
	_tweens.append(tween)
	tween.tween_property(target, property, args["value"], seconds)


# ---- taking the stage and giving it back -----------------------------------------------------

func _take_camera() -> void:
	var local: Player = _local_player()
	_player_camera = local.get_node_or_null(^"%Camera") as Camera3D if local != null else null
	camera = Camera3D.new()
	camera.name = "SceneCamera"
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.add_to_group(CAMERA_GROUP)
	add_child(camera)
	if _player_camera != null:
		_cam_pos = _player_camera.global_position
		_cam_look = _cam_pos - _player_camera.global_basis.z * 10.0
		_cam_fov = _player_camera.fov
		_home_pos = _cam_pos
		_home_look = _cam_look
		_home_fov = _cam_fov
		camera.cull_mask = _player_camera.cull_mask | CharacterAnimator.OWN_BODY_LAYER
	_show_own_head(local)
	_set_view(_cam_pos, _cam_look, _cam_fov)
	camera.make_current()


## The owner's body is in the shot: give it its head, remembering how the head was drawn.
func _show_own_head(local: Player) -> void:
	if local == null:
		return
	var body: Node = local.get_node_or_null(^"%Body")
	if body == null:
		return
	for node: Node in body.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if not HumanRig.is_head_mesh(String(mesh.name)):
			continue
		_heads[mesh.get_instance_id()] = [mesh.visible, int(mesh.cast_shadow)]
		mesh.visible = true
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func _restore_heads() -> void:
	for id: int in _heads.keys():
		var mesh: MeshInstance3D = instance_from_id(id) as MeshInstance3D
		if mesh != null and is_instance_valid(mesh):
			var saved: Array = _heads[id]
			mesh.visible = bool(saved[0])
			mesh.cast_shadow = int(saved[1]) as GeometryInstance3D.ShadowCastingSetting
	_heads.clear()


func _restore_camera() -> void:
	_restore_heads()
	if camera != null and is_instance_valid(camera):
		camera.clear_current(false)
		camera.queue_free()
	camera = null
	if _player_camera != null and is_instance_valid(_player_camera) and _player_camera.is_inside_tree():
		_player_camera.make_current()
		_player_camera.reset_physics_interpolation()
	_player_camera = null


func _local_player() -> Player:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player != null and player.is_multiplayer_authority():
			return player
	return null


## Players stop walking where they are; what each had (riding, climbing) is put back afterwards.
func _lock_players() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player == null:
			continue
		_locked[player.get_instance_id()] = [player.input_locked, player.rotation.y, player.get_pitch(), player.vehicle != null]
		player.input_locked = true


func _unlock_players() -> void:
	for id: int in _locked.keys():
		var player: Player = instance_from_id(id) as Player
		if player == null or not is_instance_valid(player):
			continue
		var saved: Array = _locked[id]
		var was_riding: bool = saved.size() > 3 and bool(saved[3])
		if player.vehicle == null:
			# A rider who got off during the scene is free (the lock was the seat's); everyone else gets back what they had.
			player.input_locked = false if was_riding else bool(saved[0])
		if player.is_multiplayer_authority() and player.vehicle == null and not was_riding:
			player.rotation.y = float(saved[1])
			player.set_pitch(float(saved[2]))
	_locked.clear()


func _hide_huds() -> void:
	for node: Node in get_tree().get_nodes_in_group(HUD_GROUP):
		var item: CanvasItem = node as CanvasItem
		if item != null:
			_hidden_huds[item.get_instance_id()] = item.visible
			item.visible = false


func _restore_huds() -> void:
	for id: int in _hidden_huds.keys():
		var item: CanvasItem = instance_from_id(id) as CanvasItem
		if item != null and is_instance_valid(item):
			item.visible = bool(_hidden_huds[id])
	_hidden_huds.clear()
