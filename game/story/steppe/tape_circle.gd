class_name TapeCircle
extends Node3D
## Arman's camera is watched together (the edit sheet of 2026-12-29). Whoever has lifted it stands with it before their
## face and leafs through it; the others come up, press [E] and have its screen as near, and see every key the first one
## presses. When all of them are there for the first time the camera goes by itself, for some seconds and for whoever is alone as
## well, to what he photographed here on the Tuesday before; then it stands on his last recording and trembles. That one stays locked until everybody living is there; then it is opened, or starts by itself when
## nobody presses anything for a while. From outside they stand close together, their faces lit by one small screen.
##
## The host decides: who holds it (whoever has the item), who stands where, what a key does. Everybody gets the whole
## state with each change (`_apply`), a peer that joins later too, and each draws its own picture. The story moves it with
## `begin`, `tick` and `finish`, and plays the recording when `tape_wanted` comes. Nothing of it is saved: a checkpoint
## from before begins with the camera in the grass, one from after without the circle.

## Host: his last recording is to be played now, for all at once.
signal tape_wanted

const NODE_NAME: String = "TapeCircle"
const PROMPT: String = "CAM_PROMPT_LOOK"
const NOBODY: int = 0
## Everybody is there and presses nothing for so long: it starts by itself (seconds).
const STARTS_AFTER: float = 15.0
## So long after everybody was there for the first time it starts whatever is pressed: nobody keeps the others there.
const STARTS_AT_LAST: float = 90.0
## All are there: so soon after that the camera shows them his lights of Tuesday, for so long (seconds).
const LIGHTS_AFTER: float = 1.0
const LIGHTS_FOR: float = 4.0
## So near one can look (metres, with some slack for lag); farther from a new holder than this one is not in the circle.
const REACH: float = 3.4
const STAYS_WITHIN: float = 3.8
## The camera lies about with nobody: after so long it is given to the nearest (seconds).
const LIES_FOR: float = 4.0
## Two keys and two requests of one player are at least this far apart (ms).
const KEY_EVERY: int = 70
const ASK_EVERY: int = 200
## The places shoulder to shoulder with the one who holds it: how far to their right and behind them (metres). The third
## looks over the right shoulder. SCREEN_AHEAD: the screen before the holder's middle.
const SEATS: Array[Vector2] = [Vector2(0.5, -0.12), Vector2(-0.5, -0.06), Vector2(0.22, 0.42)]
const SCREEN_AHEAD: float = 0.33
## For whoever holds it here it is before their own eyes: the others look at this height of theirs (metres).
const SCREEN_HEIGHT: float = 1.35
## Nobody is pushed off their place by less than this (metres).
const STAYS_PUT: float = 0.4
## The step into the circle, and the way of the copy to the face (seconds). From farther off one is simply there (metres).
const STEP_SECONDS: float = 0.4
const NEAR_SECONDS: float = 0.35
const GLIDES: float = 3.5
## The copy comes up from here (from the eyes, metres).
const COMES_FROM: Vector3 = Vector3(0.05, -0.3, -0.2)
const FACE_LIGHT: float = 2.9
## The film flickers on them: so much of the light, so quickly (a second).
const FLICKER: float = 0.22
const FLICKER_RATE: float = 7.0
const ZONE_AT: float = 1.3
const ZONE_SIZE: Vector3 = Vector3(0.7, 0.9, 0.7)
## Physics layer of things one uses.
const USED: int = 1 << 2
const CLICK_DB: float = -14.0
const CLICK_REACH: float = 5.0
const MODEL: PackedScene = preload("res://game/evidence/camcorder_model.tscn")

## The peer with the camera, or NOBODY: no circle.
var holder: int = NOBODY
## The peers at the places beside them (NOBODY: free).
var seats: Array[int] = [NOBODY, NOBODY, NOBODY]
## How many of how many are there.
var here: int = 0
var needed: int = 0
## His last recording runs: nobody leaves.
var is_playing: bool = false
## Every peer: where they are among the files.
var browser: CameraBrowser

## The team size the files on it were made for.
var _files_for: int = 1
var _item: WorldItem
var _patience: TeamPatience = TeamPatience.new()
var _idle: float = 0.0
## Since everybody was there for the first time (seconds); no key and no step aside puts it back.
var _since_all: float = 0.0
## Host: how long all have been there before the lights, and how long these are on the screen yet; they are shown once.
var _all_there: float = 0.0
var _lights_left: float = 0.0
var _lights_are_shown: bool = false
var _lies: float = 0.0
var _viewing_since: int = 0
var _is_asked: bool = false
var _keyed_at: int = -KEY_EVERY
var _asked_at: Dictionary[int, int] = {}
## The light of the screen on the camera that is really there.
var _light: float = 0.0
var _flickers: float = 0.0
var _lit: CamcorderLook
## The names over the heads are put out.
var _names_are_off: bool = false
var _shared_by: int = NOBODY
var _zone: StaticBody3D
# This machine's player while they are in it.
var _me: Player
var _menu: CameraMenu
var _copy: CamcorderLook
var _near: float = 0.0
var _drawn_angle: float = -1.0
var _goes: float = 1.0
var _from: Transform3D
var _to: Transform3D
var _from_pitch: float = 0.0


static func create(level: Node3D) -> TapeCircle:
	var made: TapeCircle = TapeCircle.new()
	made.name = NODE_NAME
	level.add_child(made)
	return made


func _ready() -> void:
	browser = _new_browser(1)
	_zone = StaticBody3D.new()
	_zone.name = "Zone"
	_zone.collision_layer = 0
	_zone.collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = ZONE_SIZE
	shape.shape = box
	_zone.add_child(shape)
	var use: Interactable = Interactable.new()
	use.name = "Interactable"
	use.prompt_key = PROMPT
	use.interacted.connect(func(player: Player) -> void: host_look(player))
	_zone.add_child(use)
	add_child(_zone)


func _exit_tree() -> void:
	_let_go()
	_show_names(true)
	_share_the_camera(NOBODY)
	if is_instance_valid(_lit):
		_put_out(_lit)


static func _new_browser(players: int) -> CameraBrowser:
	var made: CameraBrowser = CameraBrowser.of(players)
	made.has_team_tape = false
	made.guards_the_last = true
	return made


func is_on() -> bool:
	return holder != NOBODY


func holds(player: Player) -> bool:
	return is_on() and is_instance_valid(player) and player.get_multiplayer_authority() == holder


func has_in(peer: int) -> bool:
	return is_on() and peer != NOBODY and (peer == holder or seats.has(peer))


## Everybody living is there.
func is_complete() -> bool:
	return is_on() and here >= needed


# ---- the host ----------------------------------------------------------------------------------------------

## Host: this player has lifted the camera.
func begin(item: WorldItem, player: Player, team: Array[Player]) -> void:
	if not multiplayer.is_server():
		return
	_item = item
	_files_for = team.size()
	browser = _new_browser(_files_for)
	holder = player.get_multiplayer_authority()
	seats.fill(NOBODY)
	is_playing = false
	_is_asked = false
	_idle = 0.0
	_since_all = 0.0
	_all_there = 0.0
	_lights_left = 0.0
	_lights_are_shown = false
	_lies = 0.0
	_patience = TeamPatience.new()
	_follow_the_item(team)
	_count(team)
	_send()


## Host, every tick until the recording runs. `may_start`: nobody is in the middle of a sentence.
func tick(delta: float, team: Array[Player], may_start: bool) -> void:
	if not multiplayer.is_server() or _item == null or is_playing or team.is_empty():
		return
	var before: Array = [holder, seats.duplicate(), here, needed]
	_follow_the_item(team)
	_give_it_to_somebody(delta, team)
	for seat: int in seats.size():
		if seats[seat] != NOBODY and _of(seats[seat], team) == null:
			seats[seat] = NOBODY
	if is_on():
		var late: Array[Player] = team.filter(func(player: Player) -> bool: return not has_in(player.get_multiplayer_authority()))
		if late.is_empty():
			_patience.waited = 0.0
		else:
			for player: Player in _patience.due(team, late, delta):
				_take_in(player)
		_player(holder).camera_strap.host_raise()
	_count(team)
	if before != [holder, seats, here, needed]:
		_idle = 0.0
		_send()
	if team.size() > 1:
		# From before his lights of Tuesday on: whoever steps in and out keeps the others no longer for it.
		_since_all += delta if is_complete() or _since_all > 0.0 else 0.0
	if not _show_the_lights(delta):
		return
	var starts_by_itself: bool = false
	if team.size() > 1:
		_idle += delta if is_complete() else 0.0
		starts_by_itself = _idle >= STARTS_AFTER or _since_all >= STARTS_AT_LAST
	if is_complete() and may_start and (_is_asked or starts_by_itself):
		_ask_for_the_tape()


## Host: what he told nobody. True when it is over.
func _show_the_lights(delta: float) -> bool:
	if _lights_are_shown:
		return true
	if _lights_left > 0.0:
		_lights_left -= delta
		if _lights_left <= 0.0:
			_lights_are_shown = true
			_idle = 0.0
			browser.go_to_the_last()
			_send(CameraBrowser.Press.BACK, CameraBrowser.Did.WENT_BACK)
		return false
	if _since_all >= STARTS_AT_LAST:
		# They have waited long enough: not that as well.
		_lights_are_shown = true
		return true
	_all_there = _all_there + delta if is_complete() else 0.0
	if _all_there < LIGHTS_AFTER:
		return false
	if not browser.show_the_lights():
		_lights_are_shown = true
		return true
	_lights_left = LIGHTS_FOR
	_viewing_since = GameClock.msec()
	_send(CameraBrowser.Press.LEFT, CameraBrowser.Did.MOVED)
	return false


func _ask_for_the_tape() -> void:
	_is_asked = false
	_idle = 0.0
	tape_wanted.emit()


## Host: it runs for all now.
func play() -> void:
	if multiplayer.is_server():
		is_playing = true
		browser.by_itself = CameraBrowser.ByItself.NO
		_send()


## Host: the recording is over, and the camera goes back by itself, to the group picture; behind their backs somebody stands
## who was not there. Still nobody leaves. False when nobody has the camera.
func show_one_more() -> bool:
	if not multiplayer.is_server() or not is_on() or not browser.jump_to(CameraFiles.TEAM_PHOTO):
		return false
	browser.has_one_more = true
	_viewing_since = GameClock.msec()
	_send(CameraBrowser.Press.LEFT, CameraBrowser.Did.MOVED)
	return true


## Host: it is over, or never was. Everybody goes their own way.
func finish() -> void:
	if not multiplayer.is_server():
		return
	var carrier: Player = _player(holder)
	holder = NOBODY
	seats.fill(NOBODY)
	is_playing = false
	_is_asked = false
	_item = null
	browser.has_one_more = false
	browser.by_itself = CameraBrowser.ByItself.NO
	_send()
	if carrier != null:
		carrier.camera_strap.host_lower()


func send_state(peer_id: int) -> void:
	if is_on():
		_apply.rpc_id(peer_id, holder, PackedInt32Array(seats), here, needed, is_playing, browser.state(), _second(), -1, 0)


## Host: this player comes up and looks. False when they cannot.
func host_look(player: Player) -> bool:
	if not multiplayer.is_server() or not is_on() or is_playing or not is_instance_valid(player) or has_in(player.get_multiplayer_authority()):
		return false
	var carrier: Player = _player(holder)
	if carrier == null or not player.has_free_hands() or player.is_climbing or player.down_left > 0.0 or _is_riding(player) \
			or player.global_position.distance_to(carrier.global_position) > REACH or not _may_ask(player.get_multiplayer_authority()):
		return false
	var seat: int = _nearest_seat(player, carrier)
	if seat < 0:
		return false
	seats[seat] = player.get_multiplayer_authority()
	_changed()
	return true


## Host: this player steps away; whoever has the camera stays with it, and nobody goes before the recording is over.
func host_leave(peer: int) -> bool:
	if not multiplayer.is_server() or is_playing or not seats.has(peer) or not _may_ask(peer):
		return false
	seats[seats.find(peer)] = NOBODY
	_changed()
	return true


## Host: a key of the camera. Only from the one who has it.
func host_press(peer: int, key: int) -> bool:
	if not multiplayer.is_server() or not is_on() or peer != holder or is_playing or key < 0 or key >= CameraBrowser.Press.size():
		return false
	var now: int = GameClock.msec()
	if now - _keyed_at < KEY_EVERY or browser.by_itself == CameraBrowser.ByItself.SHOWS_THE_LIGHTS:
		return false
	_keyed_at = now
	_idle = 0.0
	_is_asked = false
	var did: CameraBrowser.Did = browser.press(key as CameraBrowser.Press)
	if did in [CameraBrowser.Did.MOVED, CameraBrowser.Did.WENT_IN]:
		_viewing_since = now
	if did == CameraBrowser.Did.LAST_TAPE and is_complete():
		# At the next tick, or when the one who speaks has done so.
		_is_asked = true
		did = CameraBrowser.Did.WENT_IN
	_send(key, did)
	return true


func _changed() -> void:
	_idle = 0.0
	here = _in_it()
	_send()


func _may_ask(peer: int) -> bool:
	var now: int = GameClock.msec()
	if now - int(_asked_at.get(peer, -ASK_EVERY)) < ASK_EVERY:
		return false
	_asked_at[peer] = now
	return true


## Whoever has the camera now is the one who holds it: it is passed on when its carrier dies or leaves (CameraStrap).
func _follow_the_item(team: Array[Player]) -> void:
	var carrier: Player = _of(_item.holder_id, team) if is_instance_valid(_item) else null
	var now: int = carrier.get_multiplayer_authority() if carrier != null else NOBODY
	if now == holder:
		return
	holder = now
	if carrier != null:
		_off_the_bike(carrier)
	for seat: int in seats.size():
		var other: Player = _of(seats[seat], team)
		if carrier == null or other == null or other == carrier or other.global_position.distance_to(carrier.global_position) > STAYS_WITHIN:
			seats[seat] = NOBODY


func _give_it_to_somebody(delta: float, team: Array[Player]) -> void:
	if is_on() or not is_instance_valid(_item):
		_lies = 0.0
		return
	_lies += delta
	if _lies < LIES_FOR:
		return
	_lies = 0.0
	var heir: Player = team[0]
	for player: Player in team:
		if player.global_position.distance_to(_item.global_position) < heir.global_position.distance_to(_item.global_position):
			heir = player
	_item.take(heir)


## Somebody who does not come is brought (TeamPatience): away from the keyboard, or the others have waited very long.
func _take_in(player: Player) -> void:
	var peer: int = player.get_multiplayer_authority()
	var seat: int = _nearest_seat(player, _player(holder))
	if seat < 0 or player.carrier != null:
		return
	_off_the_bike(player)
	Arrivals.moved(player, _player(holder).global_position)
	seats[seat] = peer


func _off_the_bike(player: Player) -> void:
	var ride: Vehicle = Vehicle.of_peer(player.get_multiplayer_authority(), get_tree())
	if ride != null:
		ride.dismount_to_walk(player.get_multiplayer_authority())


func _is_riding(player: Player) -> bool:
	return Vehicle.of_peer(player.get_multiplayer_authority(), get_tree()) != null


func _nearest_seat(player: Player, carrier: Player) -> int:
	var best: int = -1
	for seat: int in seats.size():
		if seats[seat] == NOBODY and (best < 0 or player.global_position.distance_to(seat_of(carrier, seat).origin) < player.global_position.distance_to(seat_of(carrier, best).origin)):
			best = seat
	return best


func _count(team: Array[Player]) -> void:
	needed = team.size()
	here = _in_it()


func _in_it() -> int:
	return (1 if is_on() else 0) + seats.filter(func(peer: int) -> bool: return peer != NOBODY).size()


func _second() -> float:
	return (GameClock.msec() - _viewing_since) / 1000.0 if browser.is_viewing else 0.0


func _send(key: int = -1, did: int = 0) -> void:
	_apply.rpc(holder, PackedInt32Array(seats), here, needed, is_playing, browser.state(), _second(), key, did)


@rpc("any_peer", "call_remote", "reliable")
func _request_key(key: int) -> void:
	host_press(multiplayer.get_remote_sender_id(), key)


@rpc("any_peer", "call_remote", "reliable")
func _request_leave() -> void:
	host_leave(multiplayer.get_remote_sender_id())


# ---- every peer --------------------------------------------------------------------------------------------

## The whole state, and the key that changed it (-1: none) with what it did (CameraBrowser.Did).
@rpc("authority", "call_local", "reliable")
func _apply(of: int, at: PackedInt32Array, are_here: int, are_needed: int, playing: bool, place: PackedInt32Array, second: float, key: int, did: int) -> void:
	if at.size() != seats.size():
		return
	if are_needed != _files_for:
		# One photograph shows as many people as there are.
		_files_for = are_needed
		browser.folders = CameraFiles.folders(are_needed)
	if not multiplayer.is_server():
		holder = of
		for seat: int in seats.size():
			seats[seat] = at[seat]
		here = are_here
		needed = are_needed
		is_playing = playing
		browser.restore(place)
	_find_me()
	if key >= 0 and key < CamcorderLook.KEYS.size():
		_show_key(key, did as CameraBrowser.Did, second)
	elif is_instance_valid(_menu):
		_menu.here = here
		_menu.needed = needed


## The key goes in on the camera itself and on every copy of it, and is heard.
func _show_key(key: int, did: CameraBrowser.Did, second: float) -> void:
	for look: CamcorderLook in [_real_look(), _copy]:
		if look != null:
			look.keys.tap(CamcorderLook.KEYS[key])
	var carrier: Player = _player(holder)
	if carrier != null:
		var is_no: bool = did in [CameraBrowser.Did.REFUSED, CameraBrowser.Did.LAST_TAPE]
		ItemSounds.play(carrier, "cam_denied" if is_no else "cam_nav", CLICK_DB, CLICK_REACH)
	if is_instance_valid(_menu):
		_menu.here = here
		_menu.needed = needed
		_menu.follow(did, second)


## The camera in the hands of its holder.
func _real_look() -> CamcorderLook:
	var carrier: Player = _player(holder)
	return CamcorderLook.inside(carrier.camera_strap.camera()) if carrier != null else null


func _player(peer: int) -> Player:
	if peer == NOBODY:
		return null
	for player: Player in _players():
		if not player.is_dead and player.get_multiplayer_authority() == peer:
			return player
	return null


## Everybody of this game, the dead too. (In a test two games run side by side.)
func _players() -> Array[Player]:
	var found: Array[Player] = []
	if not is_inside_tree():
		return found
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player != null and player.is_node_ready() and player.multiplayer == multiplayer:
			found.append(player)
	return found


static func _of(peer: int, team: Array[Player]) -> Player:
	for player: Player in team:
		if peer != NOBODY and is_instance_valid(player) and player.get_multiplayer_authority() == peer:
			return player
	return null


## The place in the circle, facing the screen (world).
static func seat_of(carrier: Player, seat: int) -> Transform3D:
	var place: Vector2 = SEATS[clampi(seat, 0, SEATS.size() - 1)]
	var at: Vector3 = carrier.global_position + Basis(Vector3.UP, carrier.global_rotation.y) * Vector3(place.x, 0.0, place.y)
	return Transform3D(Basis.looking_at(screen_of(carrier) - at, Vector3.UP), at)


## The screen over the ground, at the height of the holder's feet (world).
static func screen_of(carrier: Player) -> Vector3:
	return carrier.global_position - Basis(Vector3.UP, carrier.global_rotation.y).z * SCREEN_AHEAD


func _process(delta: float) -> void:
	_find_me()
	if is_on() or _names_are_off:
		_show_names(not is_on())
	_share_the_camera(holder)
	_bend_the_heads()
	_shine(delta)
	if _me == null:
		return
	# While the scene plays the picture fills the screen, and what is before the face is out of sight.
	var is_seen: bool = not CutscenePlayer.is_any_running()
	if is_instance_valid(_copy):
		_near = move_toward(_near, 1.0, delta / NEAR_SECONDS)
		_copy.visible = is_seen
		_bring_the_copy()
	if is_instance_valid(_menu):
		_menu.is_copy_square = is_seen and _near >= 1.0 and _me.camera().current


func _physics_process(delta: float) -> void:
	var carrier: Player = _player(holder)
	_zone.collision_layer = USED if carrier != null and not is_playing and _me == null else 0
	if carrier != null:
		_zone.global_position = carrier.global_position + Vector3.UP * ZONE_AT
		(_zone.get_node(^"Interactable") as Interactable).shows = carrier.camera_strap.camera()
	if _me != null and _goes < 1.0:
		_step_in(delta)
	elif _me != null:
		var off: Vector3 = (_to.origin - _me.global_position) * Vector3(1.0, 0.0, 1.0)
		if off.length() < STAYS_PUT:
			_me.global_position += off


## The names over the heads of all, also of whoever came later: out while they stand there.
func _show_names(on: bool) -> void:
	if on and not _names_are_off:
		return
	_names_are_off = not on
	for player: Player in _players():
		player.show_name(on)


## The camera of this one is held low for all to see, everybody else's as usual.
func _share_the_camera(peer: int) -> void:
	if peer == _shared_by and peer == NOBODY:
		return
	_shared_by = peer
	for player: Player in _players():
		player.camera_strap.is_shared = player.get_multiplayer_authority() == peer


## Everybody in it looks at the screen, wherever their own view points.
func _bend_the_heads() -> void:
	var carrier: Player = _player(holder)
	if carrier == null:
		return
	var look: CamcorderLook = _real_look()
	var at: Vector3 = screen_of(carrier) + Vector3.UP * SCREEN_HEIGHT
	if look != null and not carrier.is_multiplayer_authority():
		at = look.global_transform * CamcorderLook.SCREEN_AT
	for player: Player in _players():
		if has_in(player.get_multiplayer_authority()):
			player.animator.gaze_at(at)


## Its screen lights the faces round it, for everybody who sees them.
func _shine(delta: float) -> void:
	var look: CamcorderLook = _real_look()
	var carrier: Player = _player(holder)
	var is_open: bool = carrier != null and carrier.camera_strap.lift > 0.4
	_light = move_toward(_light, FACE_LIGHT if is_open else 0.0, delta * 2.0)
	_flickers += delta * FLICKER_RATE
	if is_instance_valid(_lit) and _lit != look:
		_put_out(_lit)
	_lit = look
	if look != null:
		# Whoever holds it has its case before their eyes: it does not blind them.
		var is_own: bool = carrier.is_multiplayer_authority()
		look.light_faces(0.0 if is_own else _light * flicker(_flickers))
		look.light_case(_light / FACE_LIGHT if is_own else 0.0)
	if is_instance_valid(_copy):
		_copy.light_case(_near)


static func _put_out(look: CamcorderLook) -> void:
	look.light_faces(0.0)
	look.light_case(0.0)


## How bright the film is at this moment (0..1): steady for whoever wants nothing to move.
static func flicker(at: float) -> float:
	if Settings.camera_shake <= 0.0 and not Settings.head_bob:
		return 1.0
	return 1.0 - FLICKER * (0.5 + 0.3 * sin(at) + 0.2 * sin(at * 2.7 + 1.3))


# ---- this machine's player ---------------------------------------------------------------------------------

func _find_me() -> void:
	var own: Player = null
	if is_on():
		own = _player(multiplayer.get_unique_id())
		if own != null and (own.is_dead or not has_in(multiplayer.get_unique_id())):
			own = null
	if own == null:
		_let_go()
	elif own != _me or holds(own) != (_copy == null):
		_let_go()
		_come_in(own)


## Into the circle: the keys are the camera's, the feet go to the place, the screen comes to the face.
func _come_in(own: Player) -> void:
	_me = own
	own.key_owner = self
	own.pocket_light.shine(PocketLight.Kind.NONE)
	# Only the screen shines here.
	own.flashlight.make_room()
	_from = own.global_transform
	_from_pitch = own.get_pitch()
	_goes = 0.0
	var item: WorldItem = own.camera_strap.camera() if holds(own) else null
	if holds(own):
		_to = Transform3D(Basis(Vector3.UP, own.global_rotation.y), own.global_position)
	else:
		_to = _free_place(own, seat_of(_player(holder), seats.find(own.get_multiplayer_authority())))
		_copy = _make_copy(own)
	_menu = CameraMenu.create(self)
	_menu.here = here
	_menu.needed = needed
	_menu.share(self, own, item, _copy, browser)
	if TapeLog.current != null:
		TapeLog.current.ask_watching(true)


func _let_go() -> void:
	if is_instance_valid(_menu):
		_menu.close()
		_menu.queue_free()
	_menu = null
	if is_instance_valid(_copy):
		_copy.queue_free()
	_copy = null
	_near = 0.0
	_drawn_angle = -1.0
	if is_instance_valid(_me):
		if _me.key_owner == self:
			_me.key_owner = null
			_me.flashlight.come_back()
		if TapeLog.current != null and TapeLog.current.is_inside_tree():
			TapeLog.current.ask_watching(false)
	_me = null


## A body fits there, else as near to it as one does.
func _free_place(own: Player, seat: Transform3D) -> Transform3D:
	var at: Vector3 = FreeSpot.first_on_ground(own, _player(holder).global_position, [seat.origin], Vector3.INF)
	if not at.is_finite():
		at = FreeSpot.near(own, seat.origin)
	var way: Vector3 = (screen_of(_player(holder)) - at) * Vector3(1.0, 0.0, 1.0)
	return Transform3D(Basis.looking_at(way.normalized(), Vector3.UP) if way.length() > 0.05 else seat.basis, at)


func _step_in(delta: float) -> void:
	var is_far: bool = _from.origin.distance_to(_to.origin) > GLIDES
	_goes = 1.0 if is_far else minf(_goes + delta / STEP_SECONDS, 1.0)
	var share: float = smoothstep(0.0, 1.0, _goes)
	_me.velocity = Vector3.ZERO
	if not holds(_me):
		var at: Vector3 = _from.origin.lerp(_to.origin, share)
		_me.global_position = at
	_me.rotation.y = lerp_angle(_from.basis.get_euler().y, _to.basis.get_euler().y, share)
	_me.set_pitch(lerpf(_from_pitch, 0.0, share))
	if is_far:
		_me.reset_physics_interpolation()


## The camera as whoever looks over a shoulder has it before their own eyes; nobody else sees this one.
func _make_copy(own: Player) -> CamcorderLook:
	var copy: CamcorderLook = MODEL.instantiate() as CamcorderLook
	copy.name = "CameraCopy"
	copy.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	own.camera().add_child(copy)
	PsxMaterial.apply_to(copy)
	copy.set_open(1.0)
	for node: Node in copy.find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).layers = CharacterAnimator.OWN_BODY_LAYER
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return copy


func _bring_the_copy() -> void:
	var share: float = smoothstep(0.0, 1.0, _near)
	var there: Transform3D = CamcorderPose.leaf_place()
	_copy.transform = Transform3D(there.basis, there.origin + COMES_FROM * (1.0 - share))
	var angle: float = PhonePose.angle_at(_near, _me.camera().fov, CamcorderPose.leaf_angle(float(get_tree().root.size.y)))
	if not is_equal_approx(angle, _drawn_angle):
		_drawn_angle = angle
		HeldLook.show(_copy, angle, HeldLook.NEAR)


# ---- the keys ----------------------------------------------------------------------------------------------

## Before anything else hears of them: nothing is taken out, used or put down meanwhile. Whoever leafs can still pause from
## the first list, and while the camera shows the lights by itself (no key of it does anything then); everybody can talk.
func _input(event: InputEvent) -> void:
	if _me == null or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or CutscenePlayer.is_any_running():
		return
	if not (event is InputEventKey or event is InputEventMouse or event is InputEventJoypadButton):
		return
	if event.is_action(VoiceChat.ACTION) or event.is_action(VoiceChat.WALKIE_ACTION):
		return
	var is_pause: bool = event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel")
	if is_pause and holds(_me) and is_esc_the_pause():
		return
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo() or is_playing:
		return
	if holds(_me):
		var key: int = key_of(event)
		if key >= 0:
			press(key)
	elif is_pause or key_of(event) == CameraBrowser.Press.BACK:
		step_away()


## For whoever has the camera Esc is its key BACK, but where that key does nothing it is the pause, as everywhere.
func is_esc_the_pause() -> bool:
	return not browser.in_folder or browser.by_itself == CameraBrowser.ByItself.SHOWS_THE_LIGHTS


## The key of the camera this event is (CameraBrowser.Press), or -1.
static func key_of(event: InputEvent) -> int:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null:
		return {
			MOUSE_BUTTON_LEFT: CameraBrowser.Press.OK, MOUSE_BUTTON_RIGHT: CameraBrowser.Press.BACK,
			MOUSE_BUTTON_WHEEL_UP: CameraBrowser.Press.UP, MOUSE_BUTTON_WHEEL_DOWN: CameraBrowser.Press.DOWN,
		}.get(button.button_index, -1)
	var ways: Dictionary[StringName, CameraBrowser.Press] = {
		&"move_forward": CameraBrowser.Press.UP, &"ui_up": CameraBrowser.Press.UP, &"move_back": CameraBrowser.Press.DOWN,
		&"ui_down": CameraBrowser.Press.DOWN, &"move_left": CameraBrowser.Press.LEFT, &"ui_left": CameraBrowser.Press.LEFT,
		&"move_right": CameraBrowser.Press.RIGHT, &"ui_right": CameraBrowser.Press.RIGHT, &"interact": CameraBrowser.Press.OK,
		&"ui_accept": CameraBrowser.Press.OK, &"pause": CameraBrowser.Press.BACK, &"ui_cancel": CameraBrowser.Press.BACK,
	}
	for action: StringName in ways:
		if event.is_action(action):
			return ways[action]
	var typed: InputEventKey = event as InputEventKey
	return CameraBrowser.Press.BACK if typed != null and typed.physical_keycode == KEY_BACKSPACE else -1


## Whoever has the camera presses a key of it. It goes in at once; what it does comes from the host.
func press(key: int) -> void:
	if multiplayer.is_server():
		host_press(1, key)
	else:
		_request_key.rpc_id(1, key)


func step_away() -> void:
	if multiplayer.is_server():
		host_leave(1)
	else:
		_request_leave.rpc_id(1)
