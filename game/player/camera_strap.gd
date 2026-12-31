class_name CameraStrap
extends Node
## Arman's camcorder on its strap: whoever picked it up has it round the neck, outside the backpack, and cannot throw it
## away. Its own key (`camcorder`) takes it to the eyes and back, N to the eyes with NightShot at once. Every player has
## this node; it does nothing while the camera is with somebody else.
##
## The owner only asks; the host says who has the camera, whether it is up, and to whom it goes:
##   raise(), lower()      owner: to the eyes, back to the strap
##   ask_hand_over()       owner: to the friend in front, only where it is calm (PlaceRules.is_calm)
##   pass_on()             host: its carrier is dead or gone, somebody living has it now
## `lift` (0..2, CamcorderPose) runs on every peer, so everybody sees it go up. TapeLog does the filming.

const NODE_NAME: String = "CameraStrap"
const ACTION: StringName = &"camcorder"
const NIGHT_ACTION: StringName = &"camera_mode"
const DROP_ACTION: StringName = &"drop_item"
## From here on the picture of the camera fills the screen.
const VIEW_AT: float = 1.9
const SEEN_LIFT: float = 1.15
## A friend this near and this far off the middle of the view can take it (metres, cosine).
const HAND_REACH: float = 2.6
const HAND_FACING: float = 0.6
## The live picture on the flip screen while it goes up.
const LIVE_SIZE: Vector2i = Vector2i(192, 144)
## How fast the picture of the camera comes over the screen (a second).
const VIEW_FADE: float = 9.0
## The picture is clean from here on and torn all over this close (metres).
const TEARS_FROM: float = 14.0
const TEARS_ALL: float = 3.0
## Where the strap is tied to the camera.
const BAND_AT: Vector3 = Vector3(0.03, 0.05, 0.03)
const MSG_TENSE: String = "CAM_MSG_TENSE"
const MSG_NOBODY: String = "CAM_MSG_NOBODY"
const MSG_GIVEN: String = "CAM_MSG_GIVEN"
const MSG_YOURS: String = "CAM_MSG_YOURS"
const MSG_DRIVING: String = "TAPE_MSG_DRIVING"

var player: Player
## Every peer: up or going up.
var is_raised: bool = false
var lift: float = 0.0
## Owner: how far it has come round from the lens to its files (CamcorderPose.leaf_place).
var leaf: float = 0.0
## Every peer: it is held for others to look too (TapeCircle says so), and how far it has come down to the breast for it.
var is_shared: bool = false
var shared: float = 0.0
## Owner: how much of the camera's picture lies over the screen (0..1), and what disturbs it (0..1).
var view_amount: float = 0.0
var interference: float = 0.0

var _night_next: bool = false
## Owner: wanted while the phone was still in the hand.
var _raise_next: bool = false
var _look: CamcorderLook
var _look_of: WorldItem
var _live: SubViewport
var _live_camera: Camera3D
## Something else than the live picture was on the flip screen.
var _live_is_off: bool = false
var _night: NightEye
var _band: StrapBand


static func create(of_player: Player) -> CameraStrap:
	var strap: CameraStrap = CameraStrap.new()
	strap.name = NODE_NAME
	strap.player = of_player
	strap.set_multiplayer_authority(of_player.get_multiplayer_authority())
	of_player.add_child(strap)
	return strap


func _ready() -> void:
	multiplayer.peer_connected.connect(_tell_newcomer)


## The camcorder this player carries, or null.
func camera() -> WorldItem:
	return player.inventory.strap_item()


## It is off the strap: in the hands, on its way up or down.
func is_out() -> bool:
	return player.inventory.model.strap_out


## Owner: the picture of the camera fills the screen.
func is_viewing() -> bool:
	return is_raised and lift >= VIEW_AT and not is_browsing()


## Owner: the files on the flip screen are open: the picture waits meanwhile.
func is_browsing() -> bool:
	if not is_multiplayer_authority():
		return false
	var tool: CamcorderTool = _tool()
	return player.key_owner is TapeCircle or (tool != null and tool.is_browsing())


## Owner: the flip screen stands square before the eyes.
func is_square() -> bool:
	return leaf >= 1.0 and lift >= CamcorderPose.OPEN and player.camera().current


func _tool() -> CamcorderTool:
	return ItemTools.handler_for(ItemData.Tool.CAMCORDER) as CamcorderTool


## `lift` as the body shows it: quite at the eye the camera would be inside the head for everybody else.
func shown_lift() -> float:
	return lift if is_multiplayer_authority() else minf(lift, SEEN_LIFT)


## `shared` as the body shows it: whoever holds it has it before their own eyes all the same.
func shown_shared() -> float:
	return 0.0 if is_multiplayer_authority() else shared


# ---- the owner's keys --------------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not is_multiplayer_authority() or player.is_dead or event.is_echo() or camera() == null:
		return
	if event.is_action_pressed(ACTION):
		if is_raised:
			lower()
		else:
			raise()
	elif event.is_action_pressed(NIGHT_ACTION) and not is_raised:
		raise(true)
	else:
		return
	get_viewport().set_input_as_handled()


## Owner: to the eyes. The phone goes into the pocket first.
func raise(with_night: bool = false) -> void:
	if camera() == null or is_raised or player.is_dead or player.hiding.is_in_spot() or (player.input_locked and player.vehicle == null):
		return
	if player.is_pushing():
		player.show_message("MSG_HANDS_FULL")
		return
	_night_next = with_night
	if player.pocket_light.kind == PocketLight.Kind.PHONE:
		player.pocket_light.shine(PocketLight.Kind.NONE)
	_raise_next = true


## Owner: back to the strap.
func lower() -> void:
	_raise_next = false
	_night_next = false
	if is_raised:
		_request_raise.rpc_id(1, false)


## Owner: something is there to be seen (`ScareKit`): it is down at once, whatever it was used for.
func drop_from_eyes() -> void:
	_raise_next = false
	_night_next = false
	if not is_raised and lift <= 0.0:
		return
	is_raised = false
	lift = 0.0
	leaf = 0.0
	_let_go_of_the_view(camera())
	_request_down.rpc_id(1)


func ask_hand_over() -> void:
	_request_hand_over.rpc_id(1)


# ---- the host decides ----------------------------------------------------------------------------------------

@rpc("any_peer", "call_local", "reliable")
func _request_raise(up: bool) -> void:
	if not _is_from_owner() or up == is_raised or not _may_ask_again():
		return
	if not up:
		host_lower()
		return
	if camera() == null or player.is_dead or player.carrier != null or player.hiding.is_in_spot():
		return
	if player.inventory.model.heavy != "":
		player.show_message("MSG_HANDS_FULL")
		return
	var ride: Vehicle = Vehicle.of_peer(get_multiplayer_authority(), get_tree())
	if ride != null and ride.seat_of(get_multiplayer_authority()) == 0:
		player.show_message(MSG_DRIVING)
		return
	_apply_raised.rpc(true)


## Always granted, also right after another request: with its owner it is down already.
@rpc("any_peer", "call_local", "reliable")
func _request_down() -> void:
	if _is_from_owner():
		_apply_raised.rpc(false)


## Host: the story has it before their face (TapeCircle), whatever else was in the hands.
func host_raise() -> void:
	if camera() == null or is_raised or player.is_dead:
		return
	var heavy: WorldItem = player.inventory.held_item() if player.inventory.model.heavy != "" else null
	if heavy != null:
		heavy.release(player.global_position + Vector3.UP * 0.5, Vector3.ZERO)
	_apply_raised.rpc(true)


## Host.
func host_lower() -> void:
	if is_raised:
		_apply_raised.rpc(false)


@rpc("any_peer", "call_local", "reliable")
func _request_hand_over() -> void:
	if _is_from_owner() and camera() != null and _may_ask_again():
		host_hand_over()


## Host: to the living friend in front. True when it changed hands.
func host_hand_over() -> bool:
	var item: WorldItem = camera()
	if item == null:
		return false
	if not PlaceRules.is_calm(player):
		player.show_message(MSG_TENSE)
		return false
	var friend: Player = _friend_in_front()
	if friend == null:
		player.show_message(MSG_NOBODY)
		return false
	_apply_raised.rpc(false)
	item.take(friend)
	player.show_message(MSG_GIVEN)
	friend.show_message(MSG_YOURS)
	return true


## Host: the carrier is dead or has left. The nearest living one of the team has it now; alone, it stays where it is.
func pass_on() -> void:
	var item: WorldItem = camera()
	if item == null:
		return
	host_lower()
	var heir: Player = null
	for other: Player in _others():
		if heir == null or other.global_position.distance_to(player.global_position) < heir.global_position.distance_to(player.global_position):
			heir = other
	if heir != null:
		item.take(heir)
		heir.show_message(MSG_YOURS)


func _friend_in_front() -> Player:
	var view: Transform3D = player.view_transform()
	var ahead: Vector3 = -view.basis.z
	var best: Player = null
	var facing: float = HAND_FACING
	for other: Player in _others():
		var to: Vector3 = other.global_position + Vector3.UP * 1.2 - view.origin
		if to.length() <= HAND_REACH and ahead.dot(to.normalized()) > facing:
			best = other
			facing = ahead.dot(to.normalized())
	return best


func _others() -> Array[Player]:
	var team: Array[Player] = []
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var other: Player = node as Player
		if other != null and other != player and not other.is_dead and other.multiplayer == multiplayer and not other.is_queued_for_deletion() \
				and other.inventory.strap_item() == null:
			team.append(other)
	return team


## Host: so many requests a second and no more: each is heard and seen by everybody.
func _may_ask_again() -> bool:
	return (player.get_node(^"%Interactor") as Interactor).may_ask_again()


func _is_from_owner() -> bool:
	return multiplayer.is_server() and multiplayer.get_remote_sender_id() in [0, get_multiplayer_authority()]


## Every peer, on the host's word.
@rpc("any_peer", "call_local", "reliable")
func _apply_raised(up: bool) -> void:
	var from: int = multiplayer.get_remote_sender_id()
	if from != 0 and from != 1:
		return
	is_raised = up and camera() != null
	if is_raised:
		player.inventory.raise_strap(true)
	ItemSounds.play(player, "cam_open" if is_raised else "cam_off", -10.0, 8.0)


func _tell_newcomer(peer_id: int) -> void:
	if not multiplayer.is_server():
		return
	await get_tree().create_timer(Flashlight.NEWCOMER_SECONDS, false).timeout
	if is_inside_tree() and is_raised and multiplayer.get_peers().has(peer_id):
		_apply_raised.rpc_id(peer_id, true)


# ---- up and down, on every peer ------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_raise_when_free()
	var item: WorldItem = camera()
	_lay_the_band(item)
	if item == null or not is_out():
		_stop(item)
		return
	_follow_the_look(item)
	var goal: float = 0.0
	if is_raised:
		goal = CamcorderPose.AT_EYE if _may_come_near() else CamcorderPose.OPEN
	if item.draw_amount() >= 1.0 or not is_raised:
		var before: float = lift
		lift = CamcorderPose.step(lift, goal, delta)
		if before > 0.3 and lift <= 0.3:
			ItemSounds.play(player, "cam_close", -12.0, 8.0)
	leaf = move_toward(leaf, 1.0 if is_browsing() else 0.0, delta / CamcorderPose.LEAF_SECONDS)
	if is_shared or is_raised:
		# (Lowered from there it goes straight to the strap, not by way of the eyes.)
		shared = move_toward(shared, 1.0 if is_shared else 0.0, delta / CamcorderPose.SHARED_SECONDS)
	_look.set_open(lift)
	if is_multiplayer_authority():
		_see_through(item, delta)
	if not is_raised and lift <= 0.0:
		player.inventory.raise_strap(false)


func _lay_the_band(item: WorldItem) -> void:
	var is_shown: bool = item != null and item.visible and not is_multiplayer_authority()
	if _band == null:
		if not is_shown:
			return
		_band = StrapBand.new()
		add_child(_band)
	var way: PackedVector3Array = player.animator.strap_way() if is_shown else PackedVector3Array()
	if way.size() == 2:
		# Up at the face it hangs straight from the neck.
		way[1] = way[1].lerp((way[0] + item.global_position) * 0.5, clampf(lift, 0.0, 1.0))
		way.append(item.global_transform * BAND_AT)
	_band.lay(way)


## Running, climbing or over the files it is only held before the face.
func _may_come_near() -> bool:
	if is_browsing():
		return false
	return not is_multiplayer_authority() or TapeLog.current == null or TapeLog.current.can_raise(player)


## Owner: the phone is away, now the camera.
func _raise_when_free() -> void:
	if _raise_next and player.animator.light_amount(ItemCatalog.PHONE) <= 0.0:
		_raise_next = false
		_request_raise.rpc_id(1, true)


func _stop(item: WorldItem) -> void:
	shared = 0.0
	if lift > 0.0 or is_raised:
		lift = 0.0
		leaf = 0.0
		is_raised = false
		if is_multiplayer_authority():
			_let_go_of_the_view(item)
	if _look != null and is_instance_valid(_look):
		_look.set_open(0.0)
		_look = null
		_look_of = null


func _follow_the_look(item: WorldItem) -> void:
	if item != _look_of or not is_instance_valid(_look):
		_look_of = item
		_look = CamcorderLook.inside(item)
		if _live != null:
			_look.set_picture(_live.get_texture(), Vector2(LIVE_SIZE), true)


# ---- the owner's own eye ---------------------------------------------------------------------------------------

func _see_through(item: WorldItem, delta: float) -> void:
	var log: TapeLog = TapeLog.current
	if log == null:
		return
	log.local_aim(player, item, is_viewing())
	if log.view_is_up():
		if _night_next and log.camera.viewfinder_up:
			_night_next = false
			if not log.camera.night_shot:
				log.ask_night()
	elif lift > CamcorderPose.OPEN:
		# The angle of the eye goes over into that of the lens on the way, so nothing jumps when the picture takes over.
		player.fov_override = lerpf(Settings.field_of_view, log.lens_fov(), smoothstep(CamcorderPose.OPEN, VIEW_AT, lift))
	else:
		player.fov_override = 0.0
	view_amount = move_toward(view_amount, 1.0 if log.view_is_up() else 0.0, delta * VIEW_FADE)
	_show_live(log)
	_see_in_the_dark(log)
	_feel_what_is_near(delta)


## A small picture of what is ahead on the flip screen, only while it can be seen there.
func _show_live(log: TapeLog) -> void:
	var is_seen: bool = lift > 0.1 and view_amount < 1.0 and not is_browsing()
	if _live == null:
		if not is_seen or DisplayServer.get_name() == "headless":
			return
		_live = SubViewport.new()
		_live.name = "Live"
		_live.size = LIVE_SIZE
		_live_camera = Camera3D.new()
		_live.add_child(_live_camera)
		add_child(_live)
		_look.set_picture(_live.get_texture(), Vector2(LIVE_SIZE), true)
	if is_browsing():
		_live_is_off = true
	elif _live_is_off:
		_live_is_off = false
		_look.set_picture(_live.get_texture(), Vector2(LIVE_SIZE), true)
	_live.render_target_update_mode = SubViewport.UPDATE_ALWAYS if is_seen else SubViewport.UPDATE_DISABLED
	var eye: Camera3D = player.camera()
	_live_camera.global_transform = eye.global_transform
	_live_camera.near = eye.near
	_live_camera.far = eye.far
	_live_camera.fov = log.lens_fov()
	_live_camera.environment = eye.environment
	_live_camera.cull_mask = eye.cull_mask & ~CharacterAnimator.OWN_BODY_LAYER


func _see_in_the_dark(log: TapeLog) -> void:
	var wants: bool = log.camera.night_shot and log.view_is_up()
	if _night == null:
		if not wants:
			return
		_night = NightEye.create(player.camera())
	_night.is_on = wants
	_night.charge = log.camera.night_charge


## How green the picture is now (0..1).
func night_amount() -> float:
	return _night.amount if _night != null else 0.0


## The picture tears when something that should not be there is close.
func _feel_what_is_near(delta: float) -> void:
	var nearest: float = INF
	for node: Node in get_tree().get_nodes_in_group(&"monsters"):
		var monster: Node3D = node as Node3D
		if monster != null and monster.is_visible_in_tree():
			nearest = minf(nearest, monster.global_position.distance_to(player.global_position))
	interference = move_toward(interference, smoothstep(TEARS_FROM, TEARS_ALL, nearest), delta)


func _let_go_of_the_view(item: WorldItem) -> void:
	player.fov_override = 0.0
	view_amount = 0.0
	if _tool() != null:
		_tool().shut()
	if TapeLog.current != null:
		TapeLog.current.local_aim(player, item, false)
	if _night != null:
		_night.is_on = false
	if _live != null:
		_live.render_target_update_mode = SubViewport.UPDATE_DISABLED
