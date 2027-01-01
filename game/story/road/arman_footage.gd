class_name ArmanFootage
extends Node
## Arman's own recording (the owner's request of 2026-12-22): what his camcorder really saw, filmed as it happened, not
## a replay. The host renders a small picture from the lens of `ArmanCamcorder` every so often into a hidden SubViewport
## and keeps it as a PNG; whoever was in front of the lens then is on the tape later. Three parts: the ride (the last
## frames that show somebody), the tree (he films round himself while he stands there, up to the blow) and the taking
## (the camera lies in the grass where it fell, still recording). A part is sent to every peer when it is closed; a
## peer that joins later gets the closed parts. Every frame from the network is checked (`TapeStills.decode`).
## Besides the parts it films single recordings of the day for the camera's menu (`film_clip`, kept in `ArmanReel`).

enum Part { RIDE, TREE, TAKEN }

const NODE_NAME: String = "ArmanFootage"
const SIZE: Vector2i = Vector2i(160, 120)
## How many frames each part keeps (the newest), and the seconds between two frames (also how long one is shown).
const KEEP: Array[int] = [14, 16, 40]
const EVERY: Array[float] = [0.5, 0.5, 0.25]
## A ride frame that shows nobody is kept only while the part has fewer than this.
const EMPTY_KEPT: int = 4
## Frames go on a channel of their own: a megabyte of pictures never holds up the story's own messages.
const FRAME_CHANNEL: int = 3
## A wide lens, as camcorders of the time had at their widest.
const FOV: float = 70.0
## Nearer than this is his own hand, or the arm it lies in: never in the picture.
const NEAR: float = 0.15
const FAR: float = 120.0
## Somebody this near and inside the picture is "in frame".
const REACH: float = 40.0
## Seen only by the tape camera: the host's own head for the moment of a frame (the owner's view never draws it).
## (The own-body shader draws the whole body, neck included, for a camera that sees this layer.)
const TAPE_LAYER: int = OwnBodyLook.WHOLE_BODY_LAYER
## A recording of the day (`film_clip`): the seconds between two frames.
const CLIP_EVERY: float = 0.4
## The camcorder's gain: night footage is brighter and paler than the eye sees it.
const GAIN: float = 1.3
const CONTRAST: float = 1.15
const SATURATION: float = 0.65

## The camcorder that films; null: nothing is filmed.
var camcorder: ArmanCamcorder
## How near the lens brings them (its field of view now, degrees).
var zoom: float = FOV
## The part being filmed now (host), -1 for none.
var recording: int = -1

var _frames: Array[Array] = [[], [], []]
var _closed: Array[bool] = [false, false, false]
var _textures: Dictionary[int, Texture2D] = {}
var _clock: float = 0.0
## Host: the recording of the day being filmed (empty: none), its frames so far and the seconds left.
var _clip_key: StringName = &""
var _clip: Array[PackedByteArray] = []
var _clip_left: float = 0.0
var _busy: bool = false
var _viewport: SubViewport
var _camera: Camera3D
## The host's head meshes while a frame is being taken (put back however the frame ends).
var _heads_out: Dictionary[MeshInstance3D, Array] = {}


static func create(parent: Node) -> ArmanFootage:
	var made: ArmanFootage = ArmanFootage.new()
	made.name = NODE_NAME
	parent.add_child(made)
	return made


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer)
	set_process(multiplayer.is_server())


## The level may go in the middle of a frame: the host's head goes back to how it was drawn.
func _exit_tree() -> void:
	_hide_own_head(_heads_out)
	_heads_out.clear()


func _on_peer(peer_id: int) -> void:
	if multiplayer.is_server():
		send_state(peer_id)


# ---- the host -------------------------------------------------------------------------------------------------------

## Host: films `part` from now on (the part before it goes on being kept as it is).
func start(part: Part) -> void:
	if multiplayer.is_server() and not _closed[part]:
		recording = part
		_clock = EVERY[part]


## Host: nothing is filmed for a while; the part goes on with `start`.
func pause() -> void:
	recording = -1


## Host: that part is over; its frames go to everybody.
func close(part: Part) -> void:
	if not multiplayer.is_server() or _closed[part]:
		return
	if recording == part:
		recording = -1
	_closed[part] = true
	for peer_id: int in multiplayer.get_peers():
		_send_part(peer_id, part)


func send_state(peer_id: int) -> void:
	for part: int in Part.size():
		if _closed[part]:
			_send_part(peer_id, part)
	for key: StringName in ArmanReel.KEYS:
		if ArmanReel.has(key):
			_send_clip(peer_id, key)


func _send_part(peer_id: int, part: int) -> void:
	# One frame per message: a whole part is up to a megabyte.
	_apply_clear.rpc_id(peer_id, part)
	for index: int in _frames[part].size():
		_apply_frame.rpc_id(peer_id, part, index, _frames[part][index] as PackedByteArray)


## Host: films `seconds` from the lens of `camcorder` for the camera file with this `record_key`. When the time is up
## (or `end_clip` is called: the "beep" at a time skip) every peer gets it, for this level and the ones after it. One at
## a time, and not while a part of the tape is filmed. Nothing is filmed where nothing renders (a headless host).
func film_clip(key: StringName, seconds: float) -> void:
	if not multiplayer.is_server() or not ArmanReel.KEYS.has(key):
		return
	end_clip()
	if key == ArmanReel.KEYS[0]:
		# The first recording of the day: nothing of an earlier game is on the camera.
		_apply_reel_clear.rpc()
	_clip_key = key
	_clip_left = seconds
	_clock = CLIP_EVERY


## Host: the recording of the day stops here.
func end_clip() -> void:
	if _clip_key == &"":
		return
	var key: StringName = _clip_key
	_clip_key = &""
	if not _clip.is_empty():
		ArmanReel.keep(key, _clip)
		for peer_id: int in multiplayer.get_peers():
			_send_clip(peer_id, key)
	_clip = []


func is_filming_clip() -> bool:
	return _clip_key != &""


## Host: which recording of the day is being filmed now; empty: none.
func clip_running() -> StringName:
	return _clip_key


func _send_clip(peer_id: int, key: StringName) -> void:
	_apply_clip_clear.rpc_id(peer_id, key)
	for index: int in ArmanReel.count(key):
		_apply_clip_frame.rpc_id(peer_id, key, index, ArmanReel.frame(key, index))


func _process(delta: float) -> void:
	if camcorder == null or not is_instance_valid(camcorder):
		return
	if recording < 0:
		_film_clip_on(delta)
		return
	_clock += delta
	if _clock < EVERY[recording] or _busy:
		return
	_clock = 0.0
	if recording == Part.RIDE and in_frame() == 0 and _frames[Part.RIDE].size() >= EMPTY_KEPT:
		return
	_film(recording)


func _film_clip_on(delta: float) -> void:
	if _clip_key == &"":
		return
	_clock += delta
	_clip_left -= delta
	if _clip_left <= 0.0:
		end_clip()
	elif _clock >= CLIP_EVERY and not _busy:
		_clock = 0.0
		var key: StringName = _clip_key
		var bytes: PackedByteArray = await _shoot()
		if key == _clip_key and not bytes.is_empty():
			_clip.append(bytes)
			if _clip.size() > ArmanReel.MAX_FRAMES:
				_clip.pop_front()


## How many players are in the picture of the lens now.
func in_frame() -> int:
	if camcorder == null:
		return 0
	return count_in_frame(camcorder.lens(), Graybox.players(get_tree()))


## Pure: how many of `team` stand within REACH in front of `lens` and inside its picture.
static func count_in_frame(lens: Transform3D, team: Array[Player]) -> int:
	var found: int = 0
	var half_h: float = deg_to_rad(FOV) * 0.5
	var half_w: float = atan(tan(half_h) * float(SIZE.x) / float(SIZE.y))
	for player: Player in team:
		var local: Vector3 = lens.affine_inverse() * (player.global_position + Vector3.UP * 1.1)
		var ahead: float = -local.z
		if ahead <= NEAR or local.length() > REACH:
			continue
		if absf(atan2(local.x, ahead)) <= half_w and absf(atan2(local.y, ahead)) <= half_h:
			found += 1
	return found


## Host: one frame for a part.
func _film(part: int) -> void:
	var bytes: PackedByteArray = await _shoot()
	if is_inside_tree():
		put(part, bytes)


## Host: one frame, rendered from the lens now (empty where nothing renders: a headless server, a test).
func _shoot() -> PackedByteArray:
	if DisplayServer.get_name() == "headless":
		return PackedByteArray()
	_busy = true
	_build_view()
	_camera.global_transform = camcorder.lens()
	_camera.fov = zoom
	_heads_out = _show_own_head()
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	_hide_own_head(_heads_out)
	_heads_out.clear()
	_busy = false
	if not is_inside_tree():
		return PackedByteArray()
	var image: Image = _viewport.get_texture().get_image()
	if image == null or image.is_empty():
		return PackedByteArray()
	return TapeStills.encode(develop(image), SIZE)


## The picture as the camcorder makes it: brighter, flatter, paler.
static func develop(image: Image) -> Image:
	var made: Image = image.duplicate() as Image
	made.convert(Image.FORMAT_RGB8)
	made.adjust_bcs(GAIN, CONTRAST, SATURATION)
	return made


## Host: keeps a frame of `part` (the oldest goes when there are too many). Also what a test feeds in.
func put(part: int, bytes: PackedByteArray) -> void:
	if bytes.is_empty() or _closed[part]:
		return
	var list: Array = _frames[part]
	list.append(bytes)
	while list.size() > KEEP[part]:
		list.pop_front()
	_forget_textures(part)


func _build_view() -> void:
	if _viewport != null:
		return
	_viewport = SubViewport.new()
	_viewport.name = "Lens"
	_viewport.size = SIZE
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_viewport.msaa_3d = Viewport.MSAA_DISABLED
	add_child(_viewport)
	_camera = Camera3D.new()
	_camera.name = "Camera"
	_camera.fov = FOV
	_camera.near = NEAR
	_camera.far = FAR
	_camera.cull_mask = 1048575 | TAPE_LAYER
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_viewport.add_child(_camera)
	_camera.make_current()


## The host's own player is filmed with a head: the owner's view draws it only as a shadow.
func _show_own_head() -> Dictionary[MeshInstance3D, Array]:
	var saved: Dictionary[MeshInstance3D, Array] = {}
	for player: Player in Graybox.players(get_tree()):
		if not player.is_multiplayer_authority():
			continue
		var body: Node = player.get_node_or_null(^"%Body")
		if body == null:
			continue
		for node: Node in body.find_children("*", "MeshInstance3D", true, false):
			var mesh: MeshInstance3D = node as MeshInstance3D
			if HumanRig.is_head_mesh(String(mesh.name)) and mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
				saved[mesh] = [mesh.layers, int(mesh.cast_shadow)]
				mesh.layers = TAPE_LAYER
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return saved


static func _hide_own_head(saved: Dictionary[MeshInstance3D, Array]) -> void:
	for mesh: MeshInstance3D in saved:
		if is_instance_valid(mesh):
			mesh.layers = int(saved[mesh][0])
			mesh.cast_shadow = int(saved[mesh][1]) as GeometryInstance3D.ShadowCastingSetting


# ---- every peer -----------------------------------------------------------------------------------------------------

@rpc("authority", "call_remote", "reliable", FRAME_CHANNEL)
func _apply_clear(part: int) -> void:
	if multiplayer.get_remote_sender_id() != 1 or part < 0 or part >= Part.size():
		return
	_frames[part] = []
	_closed[part] = true
	_forget_textures(part)


@rpc("authority", "call_remote", "reliable", FRAME_CHANNEL)
func _apply_frame(part: int, index: int, bytes: PackedByteArray) -> void:
	if multiplayer.get_remote_sender_id() != 1 or part < 0 or part >= Part.size():
		return
	var list: Array = _frames[part]
	if index != list.size() or index >= KEEP[part] or TapeStills.decode(bytes) == null:
		return
	list.append(bytes)
	_forget_textures(part)


@rpc("authority", "call_local", "reliable", FRAME_CHANNEL)
func _apply_reel_clear() -> void:
	ArmanReel.clear()


@rpc("authority", "call_remote", "reliable", FRAME_CHANNEL)
func _apply_clip_clear(key: StringName) -> void:
	if multiplayer.get_remote_sender_id() == 1:
		ArmanReel.forget(key)


@rpc("authority", "call_remote", "reliable", FRAME_CHANNEL)
func _apply_clip_frame(key: StringName, index: int, bytes: PackedByteArray) -> void:
	if multiplayer.get_remote_sender_id() == 1:
		ArmanReel.add_frame(key, index, bytes)


## Every peer: the whole tape (the parts one after another) goes on the reel as the newest file.
func keep_on_reel() -> void:
	var all: Array = []
	for part: int in Part.size():
		all.append_array(_frames[part])
	if not all.is_empty():
		ArmanReel.keep(ArmanReel.BEHIND_THE_TREE, all)


## How many frames each part has here.
func counts() -> Array[int]:
	var found: Array[int] = []
	for part: int in Part.size():
		found.append(_frames[part].size())
	return found


func is_closed(part: Part) -> bool:
	return _closed[part]


## A frame as a picture, or null (never filmed, or broken).
func texture(part: int, index: int) -> Texture2D:
	if part < 0 or part >= Part.size() or index < 0 or index >= _frames[part].size():
		return null
	var key: int = part * 1000 + index
	if not _textures.has(key):
		var image: Image = TapeStills.decode(_frames[part][index] as PackedByteArray)
		_textures[key] = ImageTexture.create_from_image(image) if image != null else null
	return _textures[key]


## A frame as an image (the team's tape keeps a few of them).
func image(part: int, index: int) -> Image:
	if part < 0 or part >= Part.size() or index < 0 or index >= _frames[part].size():
		return null
	return TapeStills.decode(_frames[part][index] as PackedByteArray)


func _forget_textures(part: int) -> void:
	for key: int in _textures.keys():
		if key / 1000 == part:
			_textures.erase(key)


## The footage of a level, if it has one.
static func of(level: Node) -> ArmanFootage:
	return level.get_node_or_null(NODE_NAME) as ArmanFootage if level != null else null
