class_name ArmanFootage
extends Node
## Arman's own recording (the owner's request of 2026-12-22): what his camcorder really saw, filmed as it happened, not
## a replay. The host renders a small picture from `ArmanCamcorder` every so often through a lens of its own (`TapeLens`)
## and keeps it (`TapeFrame`); whoever was there then is on the tape later. He knows how to film: whoever is before the lens is
## large and in the middle (`TapeShot.of_people`). Three parts: the ride (the last frames that show somebody), the tree (the others
## mending, then how they stand there, up to his own face and the blow) and the taking (the camera lies in the grass where it fell,
## still recording). What the camera sees of himself is the director's (`TreeTaken`). A part is sent to every peer when it is closed; a
## peer that joins later gets the closed parts. Every frame from the network is checked (`TapeFrame.decode`).
## Besides the parts it films single recordings of the day for the camera's menu (`film_clip`, kept in `ArmanReel`).

enum Part { RIDE, TREE, TAKEN }

const NODE_NAME: String = "ArmanFootage"
const SIZE: Vector2i = TapeLens.SIZE
## How many frames each part keeps (the newest), and the seconds between two frames (also how long one is shown).
const KEEP: Array[int] = [28, 32, 40]
const EVERY: Array[float] = [0.25, 0.25, 0.25]
## A ride frame that shows nobody is kept only while the part has fewer than this.
const EMPTY_KEPT: int = 4
## Frames go on a channel of their own: a megabyte of pictures never holds up the story's own messages.
const FRAME_CHANNEL: int = 3
## A wide lens, as camcorders of the time had at their widest.
const FOV: float = TapeShot.WIDEST
## Somebody this near and inside the picture is "in frame".
const REACH: float = 40.0
## Whoever is so far round from where the camera points (radians) is found by it and filmed.
const FINDS: float = 1.25
## By day he turns the camera to somebody this near, and holds it out to them so far and so high.
const TURNS_TO: float = 30.0
const HOLDS_OUT: Vector2 = Vector2(1.3, 0.65)
const PAST_HIMSELF: float = 0.8
const EYES: float = 1.45
## Somebody is beside him when he is nearer than this, and so far off the two of them are filmed (metres).
const BESIDE: float = 3.2
## On foot he steps back from somebody who is nearer than this (metres).
const STEPS_BACK: float = 1.9
## A hand holds it: how far it sways (radians, at the widest; less the nearer it is zoomed), and how quickly.
const SWAYS: Vector2 = Vector2(0.022, 0.016)
const SWAY_RATE: Vector2 = Vector2(1.3, 1.9)
## A layer that no camera of the game draws.
const NOBODY_SEES: int = 1 << 25
## A recording of the day (`film_clip`): the seconds between two frames.
const CLIP_EVERY: float = 0.4
## The recordings of the day that were made when the sun was down: his lamp is on.
const AFTER_DARK: Array[StringName] = [ArmanReel.AFTER_THE_BRIDGE]

## The camcorder that films; null: nothing is filmed.
var camcorder: ArmanCamcorder
## Who holds it, where it matters whether he is in the picture; null: nobody is left out.
var keeper: RoadFriend
## What his camera sees of himself behind the tree (host); null: nothing of it is filmed.
var director: TreeTaken
## The part being filmed now (host), -1 for none.
var recording: int = -1

var _frames: Array[Array] = [[], [], []]
var _closed: Array[bool] = [false, false, false]
## How many of the first frames of a part stay, however many come after them (`hold`).
var _held: Array[int] = [0, 0, 0]
var _textures: Dictionary[int, Texture2D] = {}
var _clock: float = 0.0
## Host: the recording of the day being filmed (empty: none), its frames so far and the seconds left.
var _clip_key: StringName = &""
var _clip: Array[PackedByteArray] = []
var _clip_left: float = 0.0
var _busy: bool = false
var _sway_clock: float = 0.0
var _lens: TapeLens
## The meshes drawn otherwise while a frame is being taken, the host's head first of all (put back however the frame ends).
var _heads_out: Dictionary[GeometryInstance3D, Array] = {}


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
	if multiplayer.is_server() and not _closed[part] and recording != part:
		recording = part
		_clock = EVERY[part]


## Host: nothing is filmed for a while; the part goes on with `start`.
func pause() -> void:
	recording = -1


## Host: what this part shows so far stays on it; only what comes after gives way to what is newer.
func hold(part: Part) -> void:
	_held[part] = mini(_frames[part].size(), KEEP[part] - 1)


## The fall of the camera is never pushed off the tape by the grass that comes after it: this part keeps its first frames.
func is_full(part: Part) -> bool:
	return part == Part.TAKEN and _frames[part].size() >= KEEP[part]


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
	_sway_clock += delta
	if recording < 0:
		_film_clip_on(delta)
		return
	_clock += delta
	if _clock < EVERY[recording] or _busy or is_full(recording as Part):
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
		var light: TapeShot.Light = TapeShot.Light.LAMP if key in AFTER_DARK else TapeShot.Light.DAY
		var bytes: PackedByteArray = await _shoot(_in_his_hand(_shot_of_the_day(light)))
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
		if ahead <= TapeLens.NEAR or local.length() > REACH:
			continue
		if absf(atan2(local.x, ahead)) <= half_w and absf(atan2(local.y, ahead)) <= half_h:
			found += 1
	return found


## Host: one frame for a part.
func _film(part: int) -> void:
	var bytes: PackedByteArray = await _shoot(_shot_for(part))
	if is_inside_tree():
		put(part, bytes)


## Host: how the next frame of this part is taken.
func _shot_for(part: int) -> TapeShot:
	if director == null or part == Part.RIDE:
		return _in_his_hand(_shot_of_them(TapeShot.Light.LAMP))
	var near: Array[Vector3] = _feet().filter(func(at: Vector3) -> bool: return at.distance_to(camcorder.global_position) <= REACH)
	var shot: TapeShot = director.shot(part, _frames[part].size() * EVERY[part], near)
	return shot if part == Part.TAKEN else _in_his_hand(shot)


## The same picture with the sway of a hand.
func _in_his_hand(shot: TapeShot) -> TapeShot:
	var share: float = shot.fov / FOV
	shot.from.basis = shot.from.basis * Basis.from_euler(Vector3(sin(_sway_clock * SWAY_RATE.y) * SWAYS.y, sin(_sway_clock * SWAY_RATE.x) * SWAYS.x, 0.0) * share)
	return shot


## Whoever stands before the camera, large; nobody there: what it looks at.
func _shot_of_them(light: TapeShot.Light) -> TapeShot:
	var lens: Transform3D = camcorder.lens()
	var ahead: float = PathWalker.yaw_of(-lens.basis.z)
	var before_it: Array[Vector3] = _feet().filter(func(at: Vector3) -> bool:
		return at.distance_to(lens.origin) <= REACH and absf(wrapf(PathWalker.yaw_of(at - lens.origin) - ahead, -PI, PI)) <= FINDS)
	return TapeShot.of_people(lens.origin, before_it, light) if not before_it.is_empty() else TapeShot.make(lens, FOV, light)


## A recording of the day is never an empty road while somebody is there: with nobody before the lens he turns it to them.
func _shot_of_the_day(light: TapeShot.Light) -> TapeShot:
	var lens: Transform3D = camcorder.lens()
	if in_frame() == 0:
		var feet: Array[Vector3] = _feet().filter(func(at: Vector3) -> bool: return at.distance_to(lens.origin) <= TURNS_TO)
		if not feet.is_empty():
			if keeper != null and not keeper.is_riding:
				return _from_his_hand(lens.origin, feet, light)
			return turned_to(lens, feet, light)
	return _shot_of_them(light)


## On foot he turns round with it: he is behind the camera, not in the picture.
func _from_his_hand(lens: Vector3, feet: Array[Vector3], light: TapeShot.Light) -> TapeShot:
	var nearest: Vector3 = feet[0]
	for one: Vector3 in feet:
		if one.distance_squared_to(lens) < nearest.distance_squared_to(lens):
			nearest = one
	var way: Vector3 = Vector3(nearest.x - lens.x, 0.0, nearest.z - lens.z)
	var back: float = maxf(STEPS_BACK - way.length(), 0.0)
	var shot: TapeShot = TapeShot.of_people(lens - way.normalized() * back, feet, light)
	shot.hidden = [keeper, camcorder]
	return shot


## Pure: the camera in his stretched hand, past his own back, at whoever is nearest. With somebody right beside him it is turned round on
## them both.
static func turned_to(lens: Transform3D, feet: Array[Vector3], light: TapeShot.Light) -> TapeShot:
	var nearest: Vector3 = feet[0]
	for one: Vector3 in feet:
		if one.distance_squared_to(lens.origin) < nearest.distance_squared_to(lens.origin):
			nearest = one
	var way: Vector3 = Vector3(nearest.x - lens.origin.x, 0.0, nearest.z - lens.origin.z)
	# At the height of their eyes, not over their heads.
	var up: Vector3 = Vector3.UP * clampf(nearest.y + EYES - lens.origin.y, 0.0, HOLDS_OUT.y)
	if way.length() > BESIDE:
		return TapeShot.of_people(lens.origin + way.normalized() * clampf(way.length() - BESIDE, PAST_HIMSELF, HOLDS_OUT.x) + up, feet, light)
	var back: Vector3 = Vector3(lens.basis.z.x, 0.0, lens.basis.z.z).normalized()
	var himself: Vector3 = Vector3(lens.origin.x, nearest.y, lens.origin.z)
	return TapeShot.of_people(nearest.lerp(himself, 0.5) + back * BESIDE + Vector3.UP * (lens.origin.y - nearest.y) + up, [nearest, himself] as Array[Vector3], light)


## Where the others stand who live.
func _feet() -> Array[Vector3]:
	var feet: Array[Vector3] = []
	for player: Player in Graybox.players(get_tree()):
		if not player.is_dead:
			feet.append(player.global_position)
	return feet


## Host: one frame (empty where nothing renders: a headless server, a test).
func _shoot(shot: TapeShot) -> PackedByteArray:
	if DisplayServer.get_name() == "headless":
		return PackedByteArray()
	_busy = true
	if _lens == null:
		_lens = TapeLens.create(self)
	_heads_out = _show_own_head()
	_leave_out(_not_for_a_camera())
	_leave_out(shot.hidden)
	var image: Image = await _lens.take(shot, _how_far(shot))
	_hide_own_head(_heads_out)
	_heads_out.clear()
	_busy = false
	return TapeFrame.encode(image) if is_inside_tree() else PackedByteArray()


## They are not in the frame that is being taken (put back with the heads: whoever hides or shows them meanwhile is not disturbed).
## On a layer no camera sees, not on none: the lamps that shine on them lose count of them otherwise (an error of the engine).
func _leave_out(nodes: Array[Node]) -> void:
	for node: Node in nodes:
		if not is_instance_valid(node):
			continue
		for part: Node in [node] + node.find_children("*", "GeometryInstance3D", true, false):
			var drawn: GeometryInstance3D = part as GeometryInstance3D
			if drawn != null and not _heads_out.has(drawn):
				_heads_out[drawn] = [drawn.layers, int(drawn.cast_shadow)]
				drawn.layers = NOBODY_SEES


## What is there for the eyes of the players and not for a camera: the names over their heads, the sheets of mist over the ground.
func _not_for_a_camera() -> Array[Node]:
	var found: Array[Node] = get_tree().get_nodes_in_group(MapDress.MIST_GROUP)
	for player: Player in Graybox.players(get_tree()):
		found.append(player.get_node_or_null(^"%NameTag"))
	return found.filter(func(node: Node) -> bool: return node != null)


## How far off they are whom it shows (metres).
func _how_far(shot: TapeShot) -> float:
	if shot.far > 0.0:
		return shot.far
	var nearest: float = REACH
	for at: Vector3 in _feet():
		nearest = minf(nearest, at.distance_to(shot.from.origin))
	return nearest


## Host: keeps a frame of `part` (the oldest that is not held goes when there are too many). Also what a test feeds in.
func put(part: int, bytes: PackedByteArray) -> void:
	if bytes.is_empty() or _closed[part] or is_full(part as Part):
		return
	var list: Array = _frames[part]
	list.append(bytes)
	while list.size() > KEEP[part]:
		list.remove_at(_held[part])
	_forget_textures(part)


## The host's own player is filmed with a head: the owner's view draws it only as a shadow.
func _show_own_head() -> Dictionary[GeometryInstance3D, Array]:
	var saved: Dictionary[GeometryInstance3D, Array] = {}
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
				mesh.layers = TapeLens.LAYER
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return saved


static func _hide_own_head(saved: Dictionary[GeometryInstance3D, Array]) -> void:
	for mesh: GeometryInstance3D in saved:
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
	if index != list.size() or index >= KEEP[part] or TapeFrame.decode(bytes) == null:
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
		var image: Image = TapeFrame.decode(_frames[part][index] as PackedByteArray)
		_textures[key] = ImageTexture.create_from_image(image) if image != null else null
	return _textures[key]


## A frame as an image (the team's tape keeps a few of them).
func image(part: int, index: int) -> Image:
	if part < 0 or part >= Part.size() or index < 0 or index >= _frames[part].size():
		return null
	return TapeFrame.decode(_frames[part][index] as PackedByteArray)


func _forget_textures(part: int) -> void:
	for key: int in _textures.keys():
		if key / 1000 == part:
			_textures.erase(key)


## The footage of a level, if it has one.
static func of(level: Node) -> ArmanFootage:
	return level.get_node_or_null(NODE_NAME) as ArmanFootage if level != null else null
