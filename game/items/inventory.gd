class_name Inventory
extends Node
## A player's hand and backpack. The host changes what is in them; the owner only asks.

signal changed

## Opens the backpack (BackpackPanel reads it; ControlBindings adds it with its key).
const BACKPACK_ACTION: StringName = &"backpack"
## The wheel zooms a camcorder while aiming.
const NEXT_ACTION: StringName = &"slot_next"
const PREVIOUS_ACTION: StringName = &"slot_previous"
const DROP_ACTION: StringName = &"drop_item"
const THROW_ACTION: StringName = &"throw_item"
## Holding the button longer than MIN charges the throw; MAX is as far as it goes.
const MIN_CHARGE: float = 0.2
const MAX_CHARGE: float = 1.0
## Metres per second: about 6 m and 18 m of range.
const SLOW_THROW: float = 7.0
const FAST_THROW: float = 13.5
const THROW_LIFT: float = 0.12
## A hand further than this from the eyes at the release is not believed (metres).
const MAX_RELEASE_REACH: float = 1.2
const DROP_FORWARD: float = 0.55
## What falls out of the hands of somebody who is caught or dead falls from here: it is heard to land.
const DROP_ALL_HIGH: float = 0.5
## Something put down leaves the hand this fast, ahead and down (m/s), and turns a little (radians a second).
const PUT_DOWN_SPEED: Vector2 = Vector2(0.7, -0.4)
const PUT_DOWN_SPIN: float = 1.6
## Put down while walking, it goes along no faster than this.
const PUT_DOWN_ALONG: float = 1.5
const THROW_SPIN: float = 7.0
const HEAVY_SPEED_FACTOR: float = 0.7
## The flare pistol hits the first target on a straight line (docs/MOVEMENT_CONTROLS.md).
const FLARE_RANGE: float = 25.0
const FLARE_STUN_SECONDS: float = 5.0
const FLARE_NOISE: float = 20.0
const FIRE_COOLDOWN: float = 0.6
## A spare battery gives a flashlight half a charge back, a dead one too (docs/STRESS_AND_SHOP.md).
const BATTERY_REFILL: float = 0.5
## The right mouse button, R and N while an item with an `ItemTools` handler is in the hands (project.godot).
const AIM_ACTION: StringName = &"aim"
const RELOAD_ACTION: StringName = &"reload"
const CAMERA_MODE_ACTION: StringName = &"camera_mode"

@export var player: Player

var model: InventoryModel = InventoryModel.new()
## Set by a level where things must not get lost (`LostThings`): func(player: Player, count: int) -> Array[Vector3], a floor
## for each thing that falls when somebody is caught or dies.
static var falls_to: Callable = Callable()

## Node path of each carried item, by the same path text the model holds.
var _items: Dictionary[String, WorldItem] = {}
var _charge: float = -1.0
var _is_press_taken: bool = false
## Host only: a throw was asked for and the arm is swinging; the item leaves the hand at the release moment.
var _throw_pending: bool = false
## Host only: the hand is on its way down with this item.
var _putting_down: WorldItem
## Every peer: what is just being laid down, where, for how long already, and whether it has touched down. Host: it said yes.
var _laying: WorldItem
var _laying_at: Transform3D = PutDown.NOWHERE
var _laying_for: float = 0.0
var _has_touched: bool = false
var _is_lay_granted: bool = false
## A hand that is told nothing more by the host comes back after this long (seconds).
const LAY_GIVES_UP: float = 1.5
## Owner: what is being eaten or drunk, for how long already (-1 nothing), and how many bites were heard.
var _meal: WorldItem
var _meal_for: float = -1.0
var _bites: int = 0
var _next_shot: float = 0.0
## The item and handler that got `aim_changed(true)` and are waiting for the false (owner's peer only).
var _aim_item: WorldItem
var _aim_handler: ItemTools.Handler


static func throw_speed(charge: float) -> float:
	return lerpf(SLOW_THROW, FAST_THROW, clampf(inverse_lerp(MIN_CHARGE, MAX_CHARGE, charge), 0.0, 1.0))


func _ready() -> void:
	add_controls()


## Only the player's own peer reads the controls.
func _process(delta: float) -> void:
	_go_on_laying(delta)
	if is_multiplayer_authority():
		_go_on_eating(delta)
	if not is_multiplayer_authority() or player.is_dead or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		_charge = -1.0
		tool_aim(false)
		return
	if player.pocket_light.is_reading or player.keys_go_elsewhere() or (player.inspect != null and player.inspect.is_open()):
		# The mouse presses the keys of the phone or turns the thing before the eyes: nothing is eaten, thrown or fired meanwhile.
		_charge = -1.0
		tool_aim(false)
		return
	_update_tool_aim()
	if Input.is_action_just_pressed(NEXT_ACTION) and _wheel_zooms():
		tool_secondary(ItemTools.ZOOM_OUT)
	if Input.is_action_just_pressed(PREVIOUS_ACTION) and _wheel_zooms():
		tool_secondary(ItemTools.ZOOM_IN)
	if Input.is_action_just_pressed(DROP_ACTION):
		put_down()
	_tool_keys()
	if _is_press_taken:
		_is_press_taken = Input.is_action_pressed(THROW_ACTION)
		return
	if ItemTools.handler_of(held_item()) != null:
		# A camcorder, a walkie: the left button belongs to the tool, not to the throw.
		_charge = -1.0
		if Input.is_action_just_pressed(THROW_ACTION):
			tool_use(true)
		elif Input.is_action_just_released(THROW_ACTION):
			tool_use(false)
		return
	if Input.is_action_just_pressed(THROW_ACTION):
		_charge = 0.0
	elif _charge >= 0.0:
		_charge += delta
	if _charge >= 0.0 and Input.is_action_just_released(THROW_ACTION):
		use_held(_charge)
		_charge = -1.0


## Owner: what is in the right hand is put down, else the flashlight in the left one. Not with the hands on a bike or in
## the pickup; in a hiding place, yes, and it is heard (WorldItem).
func put_down() -> void:
	if player.vehicle != null or player.carrier != null or player.down_left > 0.0 or BikePush.of_peer(player.get_multiplayer_authority(), get_tree()) != null:
		return
	var light: Flashlight = player.flashlight
	if held_item() == null and light.is_out and is_instance_valid(light.item) and player.pocket_light.kind == PocketLight.Kind.NONE:
		_request_drop_light.rpc_id(1, String(light.item.get_path()))
		return
	var held: WorldItem = held_item()
	if held != null and held == _laying:
		return
	if held != null and held != strap_item():
		var place: Transform3D = PutDown.find(player, held) if _can_be_laid(held) else PutDown.NOWHERE
		if place.origin.is_finite():
			# The hand does not wait for the host.
			_lay(held, place)
			_request_lay.rpc_id(1, place)
			return
		(player.get_node(^"Sync") as PlayerSync).gesture(&"put_down")
	_request_drop.rpc_id(1)


func _can_be_laid(item: WorldItem) -> bool:
	return item.helper_id == 0 and PutDown.may_lay(player) and _meal_for < 0.0 and _charge < 0.0


## Every peer: the hand sets off with it.
func _lay(item: WorldItem, place: Transform3D) -> void:
	_laying = item
	_laying_at = place
	_laying_for = 0.0
	_has_touched = false
	if is_multiplayer_authority() and PutDown.is_low(player, place):
		(player.get_node(^"%Interactor") as Interactor).bend_to(place.origin, PutDown.KNEEL_SECONDS)


## Something is on its way down in the hand.
func is_laying() -> bool:
	return _laying != null


## Every peer, each frame: it goes to its place, touches down there, and the host lets go of it.
func _go_on_laying(delta: float) -> void:
	if _laying == null:
		return
	_laying_for += delta
	if not is_instance_valid(_laying) or held_item() != _laying or player.is_dead or player.carrier != null or _laying_for > LAY_GIVES_UP:
		_stop_laying()
		return
	player.animator.offer(_laying_at, 1.0)
	if _laying_for < PutDown.seconds_for(_laying):
		return
	if not _has_touched:
		_has_touched = true
		PutDown.hear(player, _laying, _laying_at)
		HandFeel.set_down(_laying, player)
	if multiplayer.is_server() and _is_lay_granted:
		var item: WorldItem = _laying
		var place: Transform3D = _laying_at
		_stop_laying()
		item.release(place.origin, Vector3.ZERO, place.basis)


func _stop_laying() -> void:
	_laying = null
	_is_lay_granted = false


## Host: the owner lays the thing in their hand down there.
@rpc("any_peer", "call_local", "reliable")
func _request_lay(place: Transform3D) -> void:
	if not _is_from_owner():
		return
	var item: WorldItem = held_item()
	if item == null or item == strap_item() or item.helper_id != 0 or item == _putting_down or _is_lay_granted or not PutDown.is_allowed(player, item, place):
		_apply_lay_refused.rpc_id(player.get_multiplayer_authority())
		return
	_apply_lay.rpc(String(item.get_path()), place)
	_is_lay_granted = true


@rpc("any_peer", "call_local", "reliable")
func _apply_lay(path: String, place: Transform3D) -> void:
	var item: WorldItem = _items.get(path)
	# Its owner's hand is on the way already.
	if _is_from_host() and item != null and place.is_finite() and _laying != item:
		_lay(item, place)


## The host says no: the hand comes back with it.
@rpc("any_peer", "call_local", "reliable")
func _apply_lay_refused() -> void:
	if _is_from_host():
		_stop_laying()


## Owner: the thing in the hand goes to the mouth. It is used up with the last bite (ShopService asks the host); until
## then nothing is lost by stopping.
func eat_held() -> void:
	var food: WorldItem = held_item()
	if food == null or food.data.tool != ItemData.Tool.EAT or _meal_for >= 0.0 or food.draw_amount() < CharacterAnimator.IN_HAND:
		return
	_meal = food
	_meal_for = 0.0
	_bites = 0
	(player.get_node(^"Sync") as PlayerSync).gesture(&"drink" if MouthPose.way_of(food.data.size) == MouthPose.Way.DRINK else &"eat")


func _go_on_eating(delta: float) -> void:
	if _meal_for < 0.0:
		return
	_meal_for += delta
	var is_looked_at: bool = player.inspect != null and is_instance_valid(_meal) and player.inspect.shows(_meal)
	if not is_instance_valid(_meal) or held_item() != _meal or is_looked_at or player.is_dead or player.hiding.is_in_spot() or player.carrier != null or player.down_left > 0.0:
		_meal_for = -1.0
		(player.get_node(^"Sync") as PlayerSync).gesture(&"stop")
		return
	var way: MouthPose.Way = MouthPose.way_of(_meal.data.size)
	if _meal_for >= MouthPose.DONE[way]:
		_meal_for = -1.0
		if ShopService.current != null:
			ShopService.current.request_eat.rpc_id(1, _meal.get_path())


## Something is on its way to the mouth or at it.
func is_eating() -> bool:
	return _meal_for >= 0.0


## The use button was let go after `charge` seconds (owner's peer): a battery goes into the flashlight, the flare
## pistol fires, anything throwable is thrown where the player looks, up and down included.
func use_held(charge: float) -> void:
	var aim: Vector3 = -player.view_transform().basis.z
	var held: WorldItem = held_item()
	if held == null or not player.animator.right_hand_free():
		return
	if held.data.tool == ItemData.Tool.BATTERY:
		_request_battery.rpc_id(1)
	elif held.data.tool == ItemData.Tool.FLARE_PISTOL:
		_request_fire.rpc_id(1, aim)
	elif charge >= MIN_CHARGE and held.data.is_throwable:
		_request_throw.rpc_id(1, charge, aim)
		(player.get_node(^"Sync") as PlayerSync).gesture(&"throw")


## Owner: this press of the throw button was meant for something else: the hands know nothing of it until it comes up.
func take_press() -> void:
	_is_press_taken = true
	_charge = -1.0


## The throw button is held down with something throwable in the hands (owner's peer): the arm waits cocked back.
func is_charging_throw() -> bool:
	var held: WorldItem = held_item()
	return _charge >= 0.0 and held != null and held.data.is_throwable and ItemTools.handler_of(held) == null and player.animator.right_hand_free()


# ---- tools with a handler (ItemTools) -------------------------------------------------------------

## The use button went down (true) or up (false) with the item in the hands. True when a handler took it.
func tool_use(pressed: bool) -> bool:
	var item: WorldItem = held_item()
	var handler: ItemTools.Handler = ItemTools.handler_of(item)
	if handler == null:
		return false
	if pressed:
		handler.use_pressed(player, item)
	else:
		handler.use_released(player, item)
	return true


## The aim button went down or up. Aiming ends by itself when the item leaves the hands. True when a handler took it.
func tool_aim(on: bool) -> bool:
	if not on:
		if _aim_handler == null:
			return false
		var handler: ItemTools.Handler = _aim_handler
		var item: WorldItem = _aim_item if is_instance_valid(_aim_item) else null
		_aim_handler = null
		_aim_item = null
		handler.aim_changed(player, item, false)
		return true
	var held: WorldItem = held_item()
	var wanted: ItemTools.Handler = ItemTools.handler_of(held)
	if wanted == null or (_aim_handler != null and _aim_item == held):
		return wanted != null
	tool_aim(false)
	_aim_handler = wanted
	_aim_item = held
	wanted.aim_changed(player, held, true)
	return true


func is_aiming() -> bool:
	return _aim_handler != null


func _wheel_zooms() -> bool:
	return (is_aiming() or player.camera_strap.is_viewing()) and not NotebookPanel.takes_the_wheel()


## ZOOM_IN, ZOOM_OUT, RELOAD or CAMERA_MODE for the held item's handler. True when a handler took it.
func tool_secondary(action: StringName) -> bool:
	var item: WorldItem = held_item()
	var handler: ItemTools.Handler = ItemTools.handler_of(item)
	if handler == null:
		return false
	handler.secondary(player, item, action)
	return true


## Follows the aim button; changing the held item ends the aim of the old one.
func _update_tool_aim() -> void:
	var held: WorldItem = held_item()
	if _aim_handler != null and (held != _aim_item or not Input.is_action_pressed(AIM_ACTION)):
		tool_aim(false)
	if _aim_handler == null and Input.is_action_pressed(AIM_ACTION):
		tool_aim(true)


## R and N. R is the bike's bell while riding a bike, so it is the tool's only when not on one.
func _tool_keys() -> void:
	var on_bike: bool = player.vehicle != null and is_instance_valid(player.vehicle) and player.vehicle.kind == Vehicle.Kind.BIKE
	if InputMap.has_action(RELOAD_ACTION) and Input.is_action_just_pressed(RELOAD_ACTION) and not on_bike:
		tool_secondary(ItemTools.RELOAD)
	if InputMap.has_action(CAMERA_MODE_ACTION) and Input.is_action_just_pressed(CAMERA_MODE_ACTION):
		tool_secondary(ItemTools.CAMERA_MODE)


func speed_factor() -> float:
	if model.heavy == "":
		return 1.0
	# Shared between two, the load slows neither.
	var item: WorldItem = held_item()
	return 1.0 if item != null and item.helper_id != 0 else HEAVY_SPEED_FACTOR


## Any carried item of this kind, or null.
func find_item(data: ItemData) -> WorldItem:
	for item: WorldItem in _items.values():
		if item.data == data:
			return item
	return null


func carries(item: WorldItem) -> bool:
	return _items.values().has(item)


## The carried flashlight with the most light left, or null when none works.
func best_torch() -> WorldItem:
	var best: WorldItem = null
	for item: WorldItem in _items.values():
		if item.data.tool == ItemData.Tool.TORCH and item.charge > 0.0 and (best == null or item.charge > best.charge):
			best = item
	return best


## The carried flashlight with the least light left (a dead one too), or null.
func emptiest_torch() -> WorldItem:
	var emptiest: WorldItem = null
	for item: WorldItem in _items.values():
		if item.data.tool == ItemData.Tool.TORCH and (emptiest == null or item.charge < emptiest.charge):
			emptiest = item
	return emptiest


## The item in the hands, or null.
func held_item() -> WorldItem:
	return _items.get(model.held())


## Owner: this thing from the backpack into the hand (what the hand holds goes into the backpack).
func ask_take_out(item: WorldItem) -> void:
	if item != null and item == strap_item():
		player.camera_strap.raise()
	elif item != null and item.data.tool == ItemData.Tool.TORCH:
		# The other hand has the lights; the one that is out already is put away.
		if player.flashlight.is_out and player.flashlight.item == item:
			player.flashlight.stow()
		else:
			player.flashlight.hold(item)
		changed.emit()
	elif item != null:
		_request_take_out.rpc_id(1, String(item.get_path()))


## Owner: the hand's thing into the backpack.
func ask_put_away() -> void:
	if model.strap_out:
		player.camera_strap.lower()
		return
	_request_put_away.rpc_id(1)


## The things in the backpack, in order.
func backpack_items() -> Array[WorldItem]:
	var found: Array[WorldItem] = []
	for path: String in model.backpack:
		if _items.has(path):
			found.append(_items[path])
	return found


## The thing in the hand (not a heavy one), or null.
func hand_item() -> WorldItem:
	return _items.get(model.hand)


## The thing on the strap (the camcorder), or null.
func strap_item() -> WorldItem:
	return _items.get(model.strap)


## Every peer (`CameraStrap`, on the host's word): the camcorder up into the hands, or back to its strap.
func raise_strap(up: bool) -> void:
	if model.raise_strap(up):
		changed.emit()


## Host only.
func pick_up(item: WorldItem) -> void:
	if not has_room_for(item):
		var key: String = "MSG_HANDS_FULL" if model.heavy != "" else "MSG_BACKPACK_FULL"
		player.show_message("CAM_MSG_ONE" if item.data.is_on_strap else key)
		return
	item.take(player)


## Tried on a copy, so that a refusal changes nothing.
func has_room_for(item: WorldItem) -> bool:
	return model.copy().add(String(item.get_path()), item.data.is_heavy, item.data.is_on_strap, item.data.tool == ItemData.Tool.TORCH)


## Every peer, when an item reaches this player.
func remember(item: WorldItem) -> void:
	var path: String = String(item.get_path())
	var is_light: bool = item.data.tool == ItemData.Tool.TORCH
	if model.add(path, item.data.is_heavy, item.data.is_on_strap, is_light):
		_items[path] = item
		# The carried thing must not block the E ray.
		_interactor().add_exception(item)
		changed.emit()
		if is_light and is_multiplayer_authority() and not player.flashlight.is_in_hand() and player.pocket_light.kind == PocketLight.Kind.NONE:
			player.flashlight.hold(item)


## Every peer, when an item leaves this player.
func forget(item: WorldItem) -> void:
	for path: String in _items.keys():
		if _items[path] == item:
			_items.erase(path)
			model.remove(path)
			_interactor().remove_exception(item)
			changed.emit()


## The hand, the backpack and the heavy item by their place in the level, for a save (the hand first).
func snapshot(level: Node) -> Dictionary:
	var slots: Array = []
	for path: String in model.slots:
		var item: WorldItem = _items.get(path)
		slots.append(str(level.get_path_to(item)) if item != null else "")
	var heavy: WorldItem = _items.get(model.heavy)
	var carried: Dictionary = {
		"slots": slots, "heavy": str(level.get_path_to(heavy)) if heavy != null else "",
		"flashlight": _flashlight_charge(),
	}
	if strap_item() != null and TapeLog.current != null:
		carried["camera"] = [TapeLog.current.camera.battery, TapeLog.current.camera.night_charge]
	return carried


## Host only: takes the items a snapshot lists, if they are still there.
func restore_from(level: Node, carried: Dictionary) -> void:
	_restore_flashlight(carried)
	if carried.has("camera") and TapeLog.current != null:
		TapeLog.current.host_restore_camera(carried["camera"])
	var paths: Array = CheckpointService.item_paths(carried)
	for path: Variant in paths:
		if str(path) == "":
			continue
		var item: WorldItem = CheckpointService._inside(level, str(path)) as WorldItem
		if item != null:
			item.take(player)


## The battery level of this player's flashlight (1.0 when it cannot be found), for the checkpoint save.
func _flashlight_charge() -> float:
	var light: Flashlight = player.get_node_or_null(^"%Flashlight") as Flashlight
	return light.charge if light != null else 1.0


## Host only: a reload puts the battery back where the checkpoint had it, so a failed attempt does not burn the 8 minutes.
func _restore_flashlight(carried: Dictionary) -> void:
	var saved: Variant = carried.get("flashlight")
	var light: Flashlight = player.get_node_or_null(^"%Flashlight") as Flashlight
	if light != null and (saved is float or saved is int):
		light.restore_charge(float(saved))


## Host only: everything falls where the player stands (or on a better floor beside, `falls_to`), but for the camcorder on
## its strap. `for_good` (dead, gone): that one goes to somebody else of the team, it is never lost.
func drop_all(for_good: bool = false) -> void:
	var lying: Array[Vector3] = []
	if falls_to.is_valid():
		lying.assign(falls_to.call(player, _items.size()) as Array)
	for item: WorldItem in _items.values():
		if item == strap_item():
			player.camera_strap.host_lower()
			if for_good:
				player.camera_strap.pass_on()
		elif item.helper_id == player.get_multiplayer_authority():
			item.let_go_helper()
		else:
			var at: Vector3 = lying.pop_front() if not lying.is_empty() else player.global_position
			item.release(at + Vector3.UP * DROP_ALL_HIGH, Vector3.ZERO)


@rpc("any_peer", "call_local", "reliable")
func _request_take_out(path: String) -> void:
	if not _is_from_owner() or not model.backpack.has(path) or not _may_ask_again():
		return
	if model.copy().take_out(path):
		_apply_take_out.rpc(path)
	elif model.heavy == "":
		player.show_message("MSG_BACKPACK_FULL")


@rpc("any_peer", "call_local", "reliable")
func _request_put_away() -> void:
	if not _is_from_owner() or model.hand == "" or not _may_ask_again():
		return
	if model.copy().put_away():
		_apply_put_away.rpc()
	else:
		player.show_message("MSG_BACKPACK_FULL")


@rpc("any_peer", "call_local", "reliable")
func _request_drop() -> void:
	if not _is_from_owner():
		return
	var item: WorldItem = held_item()
	if item != null and item.helper_id == player.get_multiplayer_authority():
		item.let_go_helper()
	elif item != null and item == strap_item():
		player.camera_strap.host_hand_over()
	elif item != null and item != _putting_down:
		_putting_down = item
		get_tree().create_timer(CharacterAnimator.PUT_DOWN_SECONDS, false, true).timeout.connect(_let_fall.bind(item))


## Host: the flashlight in the left hand, which only its owner knows to be in it.
@rpc("any_peer", "call_local", "reliable")
func _request_drop_light(path: String) -> void:
	var torch: WorldItem = _items.get(path)
	if _is_from_owner() and torch != null and torch.data.tool == ItemData.Tool.TORCH:
		_let_fall(torch)


## Host: the hand is down and opens. (Untyped: the level may have gone with the thing meanwhile.)
func _let_fall(what: Variant) -> void:
	_putting_down = null
	if not is_instance_valid(what) or not is_inside_tree():
		return
	var item: WorldItem = what as WorldItem
	if item.state != WorldItem.State.HELD or player.is_dead or not carries(item) or item.holder_id != player.get_multiplayer_authority():
		return
	var ahead: Vector3 = -player.global_basis.z
	var place: Transform3D = _place_in_hand(item)
	var along: Vector3 = ((player.get_node(^"Sync") as PlayerSync).motion * Vector3(1.0, 0.0, 1.0)).limit_length(PUT_DOWN_ALONG)
	item.release(release_point(place.origin), ahead * PUT_DOWN_SPEED.x + Vector3.UP * PUT_DOWN_SPEED.y + along, place.basis, player.global_basis.x * -PUT_DOWN_SPIN)


## Where a carried thing is drawn in its hand: the item itself, or the model of the light in the left one.
func _place_in_hand(item: WorldItem) -> Transform3D:
	var model: Node3D = player.animator.light_model(ItemCatalog.id_of(item.data)) if item.data.tool == ItemData.Tool.TORCH else null
	if model != null and model.visible:
		return model.global_transform
	return item.global_transform if item.visible else Transform3D(player.global_basis, Vector3.INF)


## Host: the owner let go of a charged throw. The arm swings on every peer (PlayerSync gesture) and the item leaves
## the hand at the swing's release moment, from where the hand is, along the owner's look (up and down included).
@rpc("any_peer", "call_local", "reliable")
func _request_throw(charge: float, direction: Vector3) -> void:
	if not _is_from_owner() or not direction.is_finite() or not is_finite(charge) or _throw_pending:
		return
	var item: WorldItem = held_item()
	if item == null or not item.data.is_throwable or direction.length() < 0.5:
		return
	_throw_pending = true
	var aim: Vector3 = throw_direction(direction)
	var timer: SceneTreeTimer = get_tree().create_timer(PosePlanner.THROW_RELEASE, false, true)
	timer.timeout.connect(_release_throw.bind(item, aim, throw_speed(charge)))


## Where a throw goes for a look direction: along it, lifted a little.
static func throw_direction(look: Vector3) -> Vector3:
	return (look.normalized() + Vector3.UP * THROW_LIFT).normalized()


## Host: the release moment of a throw. Nothing happens if the item left the hands (or the world) in the meantime.
func _release_throw(what: Variant, aim: Vector3, speed: float) -> void:
	_throw_pending = false
	if not is_instance_valid(what) or not is_inside_tree():
		return
	var item: WorldItem = what as WorldItem
	if item.state != WorldItem.State.HELD or player.is_dead:
		return
	if item.holder_id != player.get_multiplayer_authority() or held_item() != item:
		return
	# From a moving vehicle the item keeps the vehicle's speed.
	var ride: Vehicle = Vehicle.of_peer(player.get_multiplayer_authority(), get_tree())
	var carried: Vector3 = (-ride.global_basis.z * ride.speed) if ride != null else Vector3.ZERO
	item.throw(release_point(item.global_position), aim * speed + carried, item.global_basis, player.global_basis.x * -THROW_SPIN)


## Host: where a thrown item leaves the hand: the hand itself, kept on this side of any wall and never far from the
## eyes (a body whose skeleton is not posed falls back to a point ahead of the chest).
func release_point(hand: Vector3) -> Vector3:
	var eyes: Vector3 = player.view_transform().origin
	if not hand.is_finite() or hand.distance_to(eyes) > MAX_RELEASE_REACH:
		return _clear_point(-player.view_transform().basis.z * DROP_FORWARD)
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(eyes, hand, 1)
	var hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(ray)
	return hand if hit.is_empty() else eyes.lerp(hit["position"] as Vector3, 0.7)


@rpc("any_peer", "call_local", "reliable")
func _request_fire(direction: Vector3) -> void:
	if not _is_from_owner() or not direction.is_finite() or direction.length() < 0.5:
		return
	var gun: WorldItem = held_item()
	if gun == null or gun.data.tool != ItemData.Tool.FLARE_PISTOL:
		return
	var now: float = GameClock.msec() / 1000.0
	if now < _next_shot:
		return
	var flare: WorldItem = _find_flare()
	if flare == null:
		player.show_message("MSG_NO_FLARES")
		return
	_next_shot = now + FIRE_COOLDOWN
	flare._apply_consumed.rpc()
	var from: Vector3 = player.view_transform().origin
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		from, from + direction.normalized() * FLARE_RANGE
	)
	ray.exclude = [player.get_rid()]
	var hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(ray)
	var target: Node = stunnable_of(hit.get("collider") as Node)
	if target != null:
		target.call(&"on_stunned", FLARE_STUN_SECONDS)
	_apply_flare_shot.rpc(from, hit.get("position", from + direction.normalized() * FLARE_RANGE) as Vector3)
	NoiseSystem.report(from, FLARE_NOISE, NoiseSystem.Kind.ITEM, player.get_multiplayer_authority())


## Host only: the owner uses the battery in their hands on their own flashlight.
@rpc("any_peer", "call_local", "reliable")
func _request_battery() -> void:
	if not _is_from_owner():
		return
	var cell: WorldItem = held_item()
	var light: Flashlight = player.get_node(^"%Flashlight") as Flashlight
	if cell == null or cell.data.tool != ItemData.Tool.BATTERY:
		return
	var torch: WorldItem = light.item if light.item != null else emptiest_torch()
	if torch == null:
		player.show_message("MSG_NO_TORCH")
		return
	if torch.charge >= 0.999:
		player.show_message("MSG_BATTERY_FULL")
		return
	cell._apply_consumed.rpc()
	_apply_recharge.rpc_id(player.get_multiplayer_authority(), BATTERY_REFILL)


## The host tells the owner's flashlight to take the charge.
@rpc("any_peer", "call_local", "reliable")
func _apply_recharge(amount: float) -> void:
	var from: int = multiplayer.get_remote_sender_id()
	if from != 0 and from != 1:
		return
	var light: Flashlight = player.get_node(^"%Flashlight") as Flashlight
	light.refill(amount)
	Sfx.play_flat(player, "click", -2.0)


## Everybody sees the flare streak out and burst where it lands. Only the host says so (this node belongs to its player).
@rpc("any_peer", "call_local", "reliable")
func _apply_flare_shot(from: Vector3, to: Vector3) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if (sender != 0 and sender != 1) or not from.is_finite() or not to.is_finite():
		return
	Sfx.play_at(player, "bang", from, 0.0, 1.4, 60.0)
	Vfx.flash(player, from, Color(1.0, 0.4, 0.25), 3.0, 6.0, 0.15)
	var streak: Node3D = Node3D.new()
	player.get_tree().root.add_child(streak)
	streak.global_position = from
	var glow: OmniLight3D = OmniLight3D.new()
	glow.light_color = Color(1.0, 0.35, 0.2)
	glow.light_energy = 2.5
	glow.omni_range = 7.0
	streak.add_child(glow)
	var sparks: CPUParticles3D = Vfx.smoke(streak, Color(1.0, 0.6, 0.3, 0.9), 20, 0.1)
	sparks.emitting = true
	var tween: Tween = streak.create_tween()
	tween.tween_property(streak, "global_position", to, maxf(from.distance_to(to) / 60.0, 0.05))
	tween.tween_callback(func() -> void:
		if not is_instance_valid(player):
			streak.queue_free()
			return
		Vfx.burst(player, to, Color(1.0, 0.5, 0.25), 24, 6.0, 0.08)
		Vfx.flash(player, to, Color(1.0, 0.4, 0.25), 4.0, 10.0, 1.2)
		streak.queue_free())


## What a flare hits, if it can be stunned: the object or one of its parents has on_stunned().
static func stunnable_of(node: Node) -> Node:
	while node != null:
		if node.has_method(&"on_stunned"):
			return node
		node = node.get_parent()
	return null


func _find_flare() -> WorldItem:
	for item: WorldItem in _items.values():
		if item.data.tool == ItemData.Tool.FLARE_AMMO:
			return item
	return null


@rpc("any_peer", "call_local", "reliable")
func _apply_take_out(path: String) -> void:
	if _is_from_host() and model.take_out(path):
		changed.emit()


@rpc("any_peer", "call_local", "reliable")
func _apply_put_away() -> void:
	if _is_from_host() and model.put_away():
		changed.emit()


## A change of the hand and backpack is only taken from the host (or the host's own call).
func _is_from_host() -> bool:
	var sender: int = multiplayer.get_remote_sender_id()
	return sender == 1 or (sender == 0 and multiplayer.is_server())


func _interactor() -> RayCast3D:
	return player.get_node(^"%Interactor") as RayCast3D


## Host: so many requests a second and no more: each is heard and seen by everybody.
func _may_ask_again() -> bool:
	return (_interactor() as Interactor).may_ask_again()


## Only the host acts on requests, and only on those of this player.
func _is_from_owner() -> bool:
	return (
		multiplayer.is_server()
		and not player.is_dead
		and multiplayer.get_remote_sender_id() == player.get_multiplayer_authority()
	)


## A point this far from the player's chest, kept on this side of any wall.
func _clear_point(offset: Vector3) -> Vector3:
	var from: Vector3 = player.view_transform().origin + Vector3.DOWN * 0.25
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + offset, 1)
	var hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():
		return from + offset
	return from.lerp(hit["position"] as Vector3, 0.7)


## Added here until the settings menu owns the controls (project.godot has the older ones). ControlBindings adds them again
## when it goes back to the keys of the project.
static func add_controls() -> void:
	var keys: Dictionary[StringName, Key] = {DROP_ACTION: KEY_G}
	for action: StringName in keys:
		if not InputMap.has_action(action):
			var key: InputEventKey = InputEventKey.new()
			key.physical_keycode = keys[action]
			InputMap.add_action(action)
			InputMap.action_add_event(action, key)
	var buttons: Dictionary[StringName, MouseButton] = {
		THROW_ACTION: MOUSE_BUTTON_LEFT,
		NEXT_ACTION: MOUSE_BUTTON_WHEEL_DOWN,
		PREVIOUS_ACTION: MOUSE_BUTTON_WHEEL_UP,
	}
	for action: StringName in buttons:
		if not InputMap.has_action(action):
			var click: InputEventMouseButton = InputEventMouseButton.new()
			click.button_index = buttons[action]
			InputMap.add_action(action)
			InputMap.action_add_event(action, click)
