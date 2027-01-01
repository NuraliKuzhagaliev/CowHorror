class_name Interactor
extends RayCast3D
## Finds what the player is looking at and uses it with E.

## Empty string when there is nothing to use.
signal prompt_changed(prompt_key: String)
## How far a held action has come, from 0 to 1.
signal hold_changed(progress: float)

## The ray length plus the size of the largest object, with some slack for lag.
const MAX_REQUEST_DISTANCE: float = 3.5

## A look aside no longer than this does not end what is held (seconds).
const LOOK_ASIDE: float = 0.4
## Going down on the knees and up again the eyes stay on the work: the most the view turns for it (radians a second).
const FOLLOW_SPEED: float = 3.0
## Down there they find the work within this long (seconds), then they are free.
const SETTLES: float = 0.35

## A thing whose middle is this near to where one looks is looked at there (metres).
const NEAR_ITS_MIDDLE: float = 0.6

## On the knees the eyes come this near to the middle of the work (metres, flat), no further ahead than this, and stay so
## far from a wall.
const WORKS_AT: float = 0.45
const LEANS_MOST: float = 0.6
const OFF_THE_WALL: float = 0.35

## While the use button is held, everybody hears this often that the hand is still at it (seconds).
const WORK_EVERY: float = 0.4

## What can be eased (an old door) is swung when the button is let go before this, and comes slowly from the moment the
## hand is there; the feet go along so that the handle stays this near to the body (metres, flat), so quickly for each
## metre it is further, and no faster than this. The pad trembles this much when the door does.
const TAPPED_WITHIN: float = 0.3
const HANDLE_NEAR: float = 0.78
const GOES_ALONG: float = 8.0
const GOES_ALONG_MOST: float = 0.8
const TREMBLE_PAD: float = 0.3
const TREMBLE_EVERY: float = 0.1

@export var player: Player

var focus: Interactable
## Something near that needs no aiming: a friend who hangs over the edge (BridgeHand). It goes before what the eyes meet, and
## a scene that holds the feet leaves the hand for it.
var called_to: Interactable

var _prompt_key: String = ""
var _holding: Interactable
## The host said no to what is held: the key has to be pressed anew.
var _is_refused: bool = false
## A refusal is heard no oftener than this (seconds).
const REFUSED_EVERY: float = 0.25
var _refused_at: float = -REFUSED_EVERY
## Host: how many requests this player may still make right now.
const REQUESTS_A_SECOND: float = 8.0
var _requests_left: float = REQUESTS_A_SECOND
var _asked_at: float = 0.0
var _aside_for: float = 0.0
## The place of low work (world) while the eyes go down to it and come up; INF: none.
var _low_place: Vector3 = Vector3.INF
## The body is down for this long still, for something the hand does by itself (laying a thing on the floor).
var _bends_for: float = 0.0
var _last_eyes: Vector2 = Vector2.ZERO
var _still_for: float = 0.0
## What the low work is held by now.
var _worked_by: DoorHandle
var _work_clock: float = 0.0
## A door under the hand since the button went down, for so long, and what the hand does with it now (DoorEase.Way).
var _door_use: Interactable
var _door_grip: DoorHandle
var _door_for: float = 0.0
var _door_way: int = DoorEase.Way.LET_GO
var _shown_progress: float = 0.0
var _lit: Node3D
var _glow: StandardMaterial3D = _make_glow()


func _input(event: InputEvent) -> void:
	HandFeel.notice(event)


func _physics_process(delta: float) -> void:
	var blocked: bool = (
		player.is_climbing or player.input_locked or (player.feet_locked and called_to == null) or player.keys_go_elsewhere() or player.is_dead or player.hiding.is_in_spot() or player.down_left > 0.0
		or NotebookPanel.blocks_interaction() or (player.inspect != null and player.inspect.blocks_interaction())
	)
	var found: Interactable = null if blocked else _find_interactable()
	if _door_use != null or player.door_step.is_finite():
		found = _work_the_door(found, blocked, delta)
	if found != _holding and not blocked and is_instance_valid(_holding) and _aside_for < LOOK_ASIDE and Input.is_action_pressed(&"interact"):
		_aside_for += delta
		found = _holding
	else:
		_aside_for = 0.0
	focus = found
	_go_down_to_it(delta)
	# With the hand on a door the eyes are for what is behind it.
	var is_shown: bool = focus != null and _door_way == DoorEase.Way.LET_GO
	_highlight(_glowing(focus if is_shown else null))
	# Somebody whose hand one has already: no words across his face.
	var has_him: bool = called_to != null and focus == called_to and _holding == focus
	var key: String = focus.prompt_key if is_shown and not has_him else ""
	if key != _prompt_key:
		_prompt_key = key
		prompt_changed.emit(key)
	if _holding != null and _holding != focus:
		_set_hold(_holding, false)
		_holding = null
	var progress: float = focus.progress if focus != null and focus.kind != Interactable.Kind.TAP else 0.0
	if not is_equal_approx(progress, _shown_progress):
		_shown_progress = progress
		hold_changed.emit(progress)
	if focus == null:
		return
	if focus.kind == Interactable.Kind.TAP:
		if Input.is_action_just_pressed(&"interact") and focus != _door_use:
			if focus.eases:
				_take_the_handle(focus)
			else:
				_use(focus)
		return
	var is_pressed: bool = Input.is_action_pressed(&"interact")
	_is_refused = _is_refused and is_pressed
	is_pressed = is_pressed and not _is_refused
	if is_pressed != (_holding == focus):
		_holding = focus if is_pressed else null
		_set_hold(focus, is_pressed)
		_work_clock = 0.0
	if is_pressed and not focus.is_done_with_the_thing:
		# The hand works at it for as long as the button is held: everybody is told now and then.
		_work_clock -= delta
		if _work_clock <= 0.0 and (is_colliding() or is_instance_valid(focus.grip)):
			_work_clock = WORK_EVERY
			(player.get_node(^"Sync") as PlayerSync).gesture(&"work", _place_of(focus))


## Low work is done on the knees, and the eyes stay on it on the way down and up.
func _go_down_to_it(delta: float) -> void:
	var stance: Stance = player.get_node(^"%Stance") as Stance
	var works_low: bool = is_instance_valid(_holding) and _holding == focus and _holding.kneels
	var handle: DoorHandle = focus.grip if works_low and is_instance_valid(focus.grip) else null
	if handle != _worked_by:
		# The work goes on at another place (from the wheel to the pump): the hand and the eyes go there at once.
		_worked_by = handle
		_still_for = 0.0
		_work_clock = 0.0
	# A handle may only now be where it is used (a pump off its frame): the eyes follow it for a moment.
	if works_low and (not stance.kneels or (is_instance_valid(focus.grip) and _still_for < SETTLES)):
		_low_place = _middle_of(focus)
		player.lean_ahead = _lean_for(_low_place)
	_bends_for = maxf(_bends_for - delta, 0.0)
	var is_down: bool = works_low or _bends_for > 0.0
	stance.kneels = is_down
	# How low the eyes are, and on the way down also how far ahead.
	var eyes: Vector2 = Vector2(stance.eye_height, player.animator.own_ahead if is_down else 0.0)
	var moved: float = eyes.distance_to(_last_eyes)
	_last_eyes = eyes
	if not _low_place.is_finite():
		return
	_still_for = _still_for + delta if moved < 0.0001 else 0.0
	if _still_for > 0.0:
		if not is_down and _still_for > 0.1:
			_low_place = Vector3.INF
		if not is_down or _still_for > SETTLES:
			return
	# From where the eyes are, not from over the feet: the body leans in to the work, and from there it is steeper down.
	var way: Vector3 = _low_place - global_position
	var wanted: float = atan2(way.y, Vector2(way.x, way.z).length())
	player.set_pitch(move_toward(player.get_pitch(), wanted, FOLLOW_SPEED * delta))
	if works_low:
		player.rotation.y = rotate_toward(player.rotation.y, atan2(-way.x, -way.z), FOLLOW_SPEED * 0.6 * delta)


## Down on a knee to a place near the floor (world), the eyes on it, and up again after so many seconds.
func bend_to(place: Vector3, seconds: float) -> void:
	_low_place = place
	_bends_for = seconds


## The hand goes to the door at once; what it does there is told by how long the button stays down.
func _take_the_handle(target: Interactable) -> void:
	_door_use = target
	_door_for = 0.0
	_door_way = DoorEase.Way.LET_GO
	_work_clock = 0.0
	var place: Vector3 = _place_of(target)
	_door_grip = DoorHandle.nearest(get_tree(), place, player.global_position)
	(player.get_node(^"Sync") as PlayerSync).gesture(gesture_of(target), place)


## Let go soon it swings. Kept down it comes a finger at a time, for as long as the button is held and wherever the eyes
## are meanwhile: at the crack. Returns what the hand is at.
func _work_the_door(found: Interactable, blocked: bool, delta: float) -> Interactable:
	if not is_instance_valid(_door_use) or blocked:
		_leave_the_door()
		return found
	var target: Interactable = _door_use
	var is_down: bool = Input.is_action_pressed(&"interact")
	_door_for += delta
	if not is_down:
		_leave_the_door()
		if _door_for < TAPPED_WITHIN:
			DoorEase.tell(player, target)
			_ask(target, _door_for)
		return found
	if _door_for < Door.HAND_SECONDS:
		return target
	var feet: float = Input.get_axis(&"move_forward", &"move_back")
	var way: int = DoorEase.Way.DRAW if feet > 0.5 else (DoorEase.Way.PUSH if feet < -0.5 else DoorEase.Way.ON)
	player.door_step = _step_with_the_handle(way == DoorEase.Way.DRAW)
	if way != _door_way:
		_door_way = way
		_set_ease(target, way)
	_work_clock -= delta
	if _work_clock <= 0.0:
		_work_clock = TREMBLE_EVERY if target.trembles else WORK_EVERY
		if is_instance_valid(_door_grip):
			(player.get_node(^"Sync") as PlayerSync).gesture(&"work", _door_grip.global_position)
		if target.trembles:
			HandFeel.rumble(player, TREMBLE_PAD, 0.0, TREMBLE_EVERY * 1.3)
			DoorEase.tell(player, target)
	return target


## The leaf takes the body along, so that the hand stays on it: in with the door, and back out when it is drawn to.
func _step_with_the_handle(draws: bool) -> Vector3:
	if not is_instance_valid(_door_grip):
		return Vector3.ZERO
	var way: Vector3 = (_door_grip.global_position - player.global_position) * Vector3(1.0, 0.0, 1.0)
	var pace: float = clampf((way.length() - HANDLE_NEAR) * GOES_ALONG, -GOES_ALONG_MOST if draws else 0.0, GOES_ALONG_MOST)
	return way.normalized() * pace


func _leave_the_door() -> void:
	if _door_way != DoorEase.Way.LET_GO and is_instance_valid(_door_use):
		_set_ease(_door_use, DoorEase.Way.LET_GO)
	_door_way = DoorEase.Way.LET_GO
	_door_use = null
	_door_grip = null
	player.door_step = Vector3.INF


func _set_ease(target: Interactable, way: int) -> void:
	if multiplayer.is_server():
		target.ease_by(player, way)
	else:
		_request_ease.rpc_id(1, target.get_path(), way)


func _use(target: Interactable) -> void:
	(player.get_node(^"Sync") as PlayerSync).gesture(gesture_of(target), _place_of(target))
	var item: WorldItem = target.get_parent() as WorldItem
	if item != null and not item.data.is_lore and player.inspect != null:
		player.inspect.expect(item)
	_ask(target)


## `waited`: how long the hand has been on its way to it already (seconds).
func _ask(target: Interactable, waited: float = 0.0) -> void:
	if target.is_local or multiplayer.is_server():
		_interact_with(target, waited)
	else:
		_request_interact.rpc_id(1, target.get_path(), waited)


func _interact_with(target: Interactable, waited: float) -> void:
	target.head_start = clampf(waited, 0.0, 1.0) if is_finite(waited) else 0.0
	target.interact(player)
	if is_instance_valid(target):
		target.head_start = 0.0


## Where the hand goes for it (world).
func _place_of(target: Interactable) -> Vector3:
	if is_instance_valid(target.grip):
		return target.grip.global_position
	var item: WorldItem = target.get_parent() as WorldItem
	if item != null and item.hold_grip().style == ItemGrip.Style.HANG:
		# By its handle.
		return item.global_transform * item.hold_grip().palm
	return get_collision_point() if is_colliding() else (target.get_parent() as Node3D).global_position


## How far ahead the eyes go for work there: nearer than the feet can, but into nothing solid.
func _lean_for(place: Vector3) -> float:
	var flat: Vector3 = (place - player.global_position) * Vector3(1.0, 0.0, 1.0)
	var wanted: float = clampf(flat.length() - WORKS_AT, Player.LEAN_IN, LEANS_MOST)
	var from: Vector3 = player.global_position + Vector3.UP * Stance.KNEEL_EYE
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + flat.normalized() * (wanted + OFF_THE_WALL), 1, [player.get_rid()])
	var hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(ray)
	return wanted if hit.is_empty() else clampf(from.distance_to(hit["position"] as Vector3) - OFF_THE_WALL, 0.0, wanted)


## Where the eyes stay while they go down to it (world): its middle, for from lower down its upper edge is soon looked over.
func _middle_of(target: Interactable) -> Vector3:
	var place: Vector3 = _place_of(target)
	var body: Node3D = target.get_parent() as Node3D
	if is_instance_valid(target.grip) or body == null or body.global_position.distance_to(place) > NEAR_ITS_MIDDLE:
		return place
	return body.global_position


## The own hand holds on to something now.
func is_at_work() -> bool:
	return is_instance_valid(_holding)


## The own hand is at something that is done with the breath held.
func holds_breath() -> bool:
	return (is_instance_valid(_holding) and _holding.is_breathless) or _door_way != DoorEase.Way.LET_GO


## Host: this player cannot do what they hold the key for: the hand comes back.
func refuse() -> void:
	if player.is_multiplayer_authority():
		_draw_back()
	elif multiplayer.get_peers().has(player.get_multiplayer_authority()):
		_apply_refused.rpc_id(player.get_multiplayer_authority())


@rpc("any_peer", "call_remote", "reliable")
func _apply_refused() -> void:
	if multiplayer.get_remote_sender_id() == 1:
		_draw_back()


## The hand comes back with nothing done: seen, and heard a little by whoever it belongs to.
func _draw_back() -> void:
	_is_refused = true
	var now: float = GameClock.msec() / 1000.0
	if now < _refused_at + REFUSED_EVERY:
		return
	_refused_at = now
	var at: Vector3 = get_collision_point() if is_colliding() else player.global_position + Vector3.UP
	WorldSfx.play_at(self, "body_cloth", at, -14.0, 1.25, 8.0)


## What the hand does for this: takes an item, works a door by its handle, or just touches it.
static func gesture_of(target: Interactable) -> StringName:
	if target.hand != &"":
		return target.hand
	var item: WorldItem = target.get_parent() as WorldItem
	if item != null:
		return &"take_light" if item.data.tool == ItemData.Tool.TORCH else &"take"
	var node: Node = target.get_parent()
	while node != null and node is Node3D:
		if node is Door:
			return &"door"
		node = node.get_parent()
	return &"interact"


func _set_hold(target: Interactable, is_holding: bool) -> void:
	if not is_instance_valid(target):
		return
	if multiplayer.is_server():
		target.set_holding(player, is_holding)
	else:
		_request_hold.rpc_id(1, target.get_path(), is_holding)


## Host: a request counts only from the peer that owns this player, and not while the player is dead (MA-38) or in the
## farmer's hands: pressed a moment before he took them, it arrives after.
func accepts_request_from(sender: int) -> bool:
	return multiplayer.is_server() and sender == player.get_multiplayer_authority() and player.has_free_hands()


## Host: so many requests a second and no more: each may be heard and seen by everybody.
func _is_flooding() -> bool:
	var now: float = GameClock.msec() / 1000.0
	_requests_left = minf(_requests_left + (now - _asked_at) * REQUESTS_A_SECOND, REQUESTS_A_SECOND)
	_asked_at = now
	if _requests_left < 1.0:
		return true
	_requests_left -= 1.0
	return false


## Host: whether one more request of this player may be answered, of the hands or of what they carry (Inventory,
## CameraStrap): one budget for all. The host's own keys are not counted.
func may_ask_again() -> bool:
	return player.is_multiplayer_authority() or not _is_flooding()


@rpc("any_peer", "call_remote", "reliable")
func _request_hold(path: NodePath, is_holding: bool) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	# Letting go always counts, whatever has become of them meanwhile.
	var may: bool = multiplayer.is_server() and sender == player.get_multiplayer_authority() if not is_holding else accepts_request_from(sender) and not _is_flooding()
	if not may:
		return
	var target: Interactable = get_node_or_null(path) as Interactable
	if target != null and not target.is_local:
		target.set_holding(player, is_holding)


## Host: a guest's hand on a door. Letting go always counts, like with a hold.
@rpc("any_peer", "call_remote", "reliable")
func _request_ease(path: NodePath, way: int) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or sender != player.get_multiplayer_authority() or way < DoorEase.Way.LET_GO or way > DoorEase.Way.DRAW:
		return
	if way != DoorEase.Way.LET_GO and (not accepts_request_from(sender) or _is_flooding()):
		return
	var target: Interactable = get_node_or_null(path) as Interactable
	if target != null and not target.is_local:
		target.ease_by(player, way)


## Host side. Never trusts the request (docs/TECH_ARCHITECTURE.md section 5.4).
@rpc("any_peer", "call_remote", "reliable")
func _request_interact(path: NodePath, waited: float = 0.0) -> void:
	if not accepts_request_from(multiplayer.get_remote_sender_id()) or _is_flooding():
		return
	var target: Interactable = get_node_or_null(path) as Interactable
	# What is held is done by the host's clock alone (`_request_hold`): a tap on it would finish it at once.
	if target == null or target.is_local or target.kind != Interactable.Kind.TAP:
		return
	var body: Node3D = target.get_parent() as Node3D
	if _distance_to(body) <= MAX_REQUEST_DISTANCE:
		_interact_with(target, waited)


## From the player's feet to a thing: to the nearest side of it.
func _distance_to(body: Node3D) -> float:
	var at: Vector3 = player.global_position
	var car: Vehicle = body as Vehicle
	if car == null or car.own_size == Vector3.ZERO:
		return Interactable.gap_to(body, at)
	var inside: Vector3 = car.to_local(at)
	var half: Vector3 = car.own_size / 2.0
	return inside.distance_to(inside.clamp(Vector3(-half.x, 0.0, -half.z), Vector3(half.x, car.own_size.y, half.z)))


## What glows for this target. A whole car would turn into one yellow block at night, and it is not hard to find; so
## would a barred door, whose bars are cut out of a plain card.
static func _glowing(target: Interactable) -> Node3D:
	if target != null and is_instance_valid(target.shows):
		return target.shows
	var body: Node3D = target.get_parent() as Node3D if target != null else null
	var car: Vehicle = body as Vehicle
	var door: Door = body.get_parent() as Door if body != null else null
	if (car != null and car.kind == Vehicle.Kind.CAR) or (door != null and (door.handles == DoorHandle.Kind.BAR or not door.glows)):
		return null
	return body


## A faint glow over the object in view, so that small things can be found. What can be taken has its rim all the time
## (ItemAura) and only gets brighter.
func _highlight(body: Node3D) -> void:
	if body == _lit:
		return
	# What glowed may be gone by now (a sleeper's body to shake, a thing used up).
	if is_instance_valid(_lit):
		_light(_lit, false)
	if body != null:
		_light(body, true)
	_lit = body


func _light(body: Node3D, on: bool) -> void:
	if ItemAura.has(body):
		ItemAura.set_focus(body, on)
		return
	if body is MeshInstance3D:
		(body as MeshInstance3D).material_overlay = _glow if on else null
	for mesh: Node in body.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).material_overlay = _glow if on else null


## Lit like the thing under it: it only answers to the light that falls there. An unshaded one turned a door or an apron in the dark into one
## flat yellow shape.
static func _make_glow() -> StandardMaterial3D:
	var glow: StandardMaterial3D = StandardMaterial3D.new()
	glow.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.albedo_color = Color(1.0, 0.85, 0.5, 0.05)
	return glow


func _find_interactable() -> Interactable:
	if is_instance_valid(called_to):
		return called_to
	var body: Node = get_collider() as Node
	if body == null:
		return null
	return body.get_node_or_null(^"Interactable") as Interactable
