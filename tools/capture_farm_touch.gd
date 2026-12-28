extends Node3D
## Things of the farm under a player's hand, in the real level, frame by frame: the own view and a look from the side in
## pairs. For looking at what moves. Not shipped.
## godot --path . --fixed-fps 30 --resolution 960x540 res://tools/capture_farm_touch.tscn -- OUT_PREFIX [case ...]

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const CELL: Vector2i = Vector2i(384, 216)
const PAIRS: int = 8
## The side of the bedroom door one stands on: 1 before its +Z.
const EASED_FROM: float = 1.0

var _level: Node3D
var _player: Player
## What the eyes turn to in the second half of the film.
var _looks_after: Vector3 = Vector3.INF


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	(_level.get(&"story") as Node).set_physics_process(false)
	await _wait(10)
	for called: String in args.slice(1):
		await _film(args[0] + called, called)
	get_tree().quit()


## Sets the case up: [where one stands, what one looks at, seconds the key is held (0: a tap), seconds of film].
func _stage(called: String) -> Array:
	var cages: FarmCages = _level.get(&"cages") as FarmCages
	cages.set_physics_process(false)
	match called:
		"bolt_out", "bolt_in", "bolt_below":
			var cage: int = 4 if called == "bolt_below" else 0
			var bar: CageBolt = (cages.get(&"_doors") as Array[Door])[cage].find_child("Bolt", true, false) as CageBolt
			(cages.get(&"_doors") as Array[Door])[cage].shut()
			if called == "bolt_in":
				cages._apply_shut_in(1, cage)
				return [cages.door_at(cage) + Vector3(0.75, 0.05, -0.75), bar.handle, 12.0, 12.5]
			cages._apply_shut_in(77, cage)
			return [cages.door_at(cage) + Vector3(0.75, 0.05, 0.85), bar.handle, 3.2, 4.2]
		"grate":
			var under: FarmUnderground = FarmUnderground.current
			under.set_physics_process(false)
			under._apply_stage(UndergroundRules.Stage.OPEN, true)
			return [Vector3(79.35, -2.95, -88.5), (under.get(&"_pry") as RepairPoint).interactable().grip, 5.1, 6.2]
		"spanner", "nuts":
			var jacked: PickupTruck = _level.pickup.vehicle as PickupTruck
			_level.pickup._apply_all(false, [FarmsteadRules.Step.JACK_UP])
			var tool_item: WorldItem = _level.parts[FarmPickup.SPANNER] as WorldItem
			var by: Vector3 = jacked.global_transform * Vector3(2.05, 0.1, 2.0)
			await _wait(20)
			print("SPANNER ", tool_item.global_position, " truck ", jacked.global_position)
			if called == "spanner":
				return [jacked.global_transform * Vector3(2.3, 0.1, 2.75), tool_item, 0.0, 2.0]
			_player.global_position = by
			_player.inventory.pick_up(tool_item)
			await _wait(20)
			return [by, _level.pickup._points[FarmsteadRules.Step.NUTS].get_child(0), 7.9, 8.2]
		"keys":
			var ring: WorldItem = _level.parts["pickup_keys"] as WorldItem
			return [Vector3(64.75, 3.65, -40.45), ring.get_node(^"Shape"), 0.0, 1.2]
		"arman":
			var chest: Vector3 = (_level.get(&"arman") as ArmanRemains).body.bone_position(&"chest")
			var mark: Marker3D = Marker3D.new()
			add_child(mark)
			mark.global_position = chest
			return [_beside(chest), mark, 0.0, 1.2]
		"belt_key":
			var ways: FarmUnderground = FarmUnderground.current
			ways.set_physics_process(false)
			var farmer: FarmsteadFarmer = _level.hunters.farmer as FarmsteadFarmer
			farmer.activate(Vector3(60.0, 0.2, -20.0))
			farmer.set_physics_process(false)
			farmer.rotation.y = 0.0
			farmer.set(&"_errand", farmer.global_position)
			ways.belt._apply_at(UndergroundRules.KeyAt.BELT)
			ways.belt._apply_loose(true)
			await _wait(6)
			print("FARMER ", farmer.global_position, " shown ", farmer.visible, " ring ", (ways.belt.get(&"_ring") as Node3D).global_position)
			return [Vector3(60.0, 0.1, -18.75), ways.belt.get(&"_ring"), 1.3, 1.9]
		"bear_battery", "bear_wheel":
			var load: WorldItem = _level.parts["pickup_" + called.trim_prefix("bear_")] as WorldItem
			var friend: Player = PLAYER.instantiate() as Player
			friend.name = "2"
			friend.character = 2
			friend.set_multiplayer_authority(2)
			add_child(friend)
			friend.global_position = Vector3(60.0, 0.1, -21.5)
			friend.rotation.y = PI
			var word: PlayerSync = friend.get_node(^"Sync") as PlayerSync
			word.net_position = friend.global_position
			word.net_yaw = PI
			_player.global_position = Vector3(60.0, 0.1, -20.0)
			_player.inventory.pick_up(load)
			load._apply_helper(2)
			return [Vector3(60.0, 0.1, -20.0), friend, 0.0, 1.0]
		"ignition":
			var truck: PickupTruck = _level.pickup.vehicle as PickupTruck
			for step: int in FarmsteadRules.Step.values():
				_level.pickup._apply_step(step)
			truck.set_boardable(true)
			_player.global_position = truck.to_global(truck.seat_offsets[0] + Vector3(-1.3, 0.0, 0.0)) * Vector3(1.0, 0.0, 1.0) + Vector3.UP * 0.1
			await _wait(5)
			truck._take_seat(_player, truck.seat_offsets[0] + Vector3(-0.8, 0.0, 0.0))
			await _wait(240)
			print("SEATS ", truck.occupants, " key ", truck.body.key_place(), " me ", _player.global_position)
			return [_player.global_position, truck.body.get(&"_key"), 1.7, 3.2]
	if called == "ease":
		# The bedroom door, held down for two seconds, and he stands behind it with his back to it.
		var door: Door = _level.find_child("BedroomDoor", true, false) as Door
		var grip: DoorHandle = door.find_child("HandleFront" if EASED_FROM > 0.0 else "HandleBack", true, false) as DoorHandle
		var out: Vector3 = grip.global_basis.z.normalized()
		var behind: Vector3 = door.global_transform * Vector3(0.75, 0.0, 0.0) - out * 2.2
		var him: FarmsteadFarmer = _level.hunters.farmer as FarmsteadFarmer
		him.activate(Vector3(behind.x, _floor_under(behind + Vector3.UP), behind.z))
		him.set_physics_process(false)
		him.rotation.y = atan2(out.x, out.z)
		var stand: Vector3 = door.global_transform * Vector3(0.62, 0.0, 0.0) + out * 0.8
		_looks_after = him.global_position + Vector3.UP * 1.5
		print("DOOR cries at ", rad_to_deg(door.easing.cry_at()), " he is at ", him.global_position, " free ", door.easing.is_held())
		return [Vector3(stand.x, _floor_under(stand + Vector3.UP), stand.z), grip, 1.9, 2.4]
	if called.begins_with("hide_"):
		var spot: HideSpot = _level.get_node(NodePath(called.to_pascal_case())) as HideSpot
		return [spot.exit_position(), spot, 0.0, 1.5]
	if called.begins_with("tyre_"):
		var flat: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
		flat.name = called.to_pascal_case()
		flat.position = Vector3(60.0, 0.2, -20.0)
		add_child(flat)
		flat.tyres.set_to({"tyre_tape": BikeTyres.State.FLAT, "tyre_flame": BikeTyres.State.TAPED, "tyre_pump": BikeTyres.State.SEALED}[called])
		return [Vector3(61.0, 0.1, -19.45), flat.tyres.interactable().grip, 2.05, 2.6]
	if called == "bike":
		var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
		bike.name = "TheBike"
		bike.position = Vector3(60.0, 0.2, -20.0)
		add_child(bike)
		return [Vector3(61.3, 0.1, -20.4), bike, 0.0, 1.2]
	var furniture: Openables = _level.get(&"furniture") as Openables
	for part: Openables.Part in furniture.parts:
		if part.id == called:
			var out: Vector3 = part.node.global_basis.z.normalized()
			var at: Vector3 = part.prompt.grip.global_position + out * 0.85
			return [Vector3(at.x, _floor_under(at), at.z), part.prompt.grip, 0.0, 1.2]
	push_error("no case " + called)
	return []


## A step from a place, on whichever side there is room to stand.
func _beside(at: Vector3) -> Vector3:
	for index: int in 12:
		var out: Vector3 = at + Vector3.RIGHT.rotated(Vector3.UP, TAU * index / 12.0) * 0.95
		var eyes: Vector3 = Vector3(out.x, _floor_under(out) + 1.6, out.z)
		var way: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(eyes, at + (eyes - at).normalized() * 0.12, 1)
		var body: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
		var form: CapsuleShape3D = CapsuleShape3D.new()
		form.radius = 0.28
		form.height = 1.5
		body.shape = form
		body.transform.origin = eyes + Vector3.DOWN * 0.7
		body.collision_mask = 1
		var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
		var wall: Dictionary = space.intersect_ray(way)
		if (wall.is_empty() or (wall["position"] as Vector3).distance_to(at) < 0.3) and space.intersect_shape(body, 1).is_empty():
			return eyes + Vector3.DOWN * 1.55
	print("NO ROOM by ", at)
	return at + Vector3(0.9, 0.1, 0.0)


func _floor_under(at: Vector3) -> float:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.2, at + Vector3.DOWN * 3.0, 1)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(ray)
	return (hit["position"] as Vector3).y + 0.05 if not hit.is_empty() else at.y - 1.0


func _film(path: String, called: String) -> void:
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.character = 1
	add_child(_player)
	await _wait(2)
	@warning_ignore("redundant_await")
	var plan: Array = await _stage(called)
	_player.global_position = plan[0]
	_player.reset_physics_interpolation()
	var target: Node3D = plan[1]
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.omni_range = 5.0
	lamp.light_energy = 1.4
	add_child(lamp)
	lamp.global_position = _player.global_position + Vector3(0.3, 2.0, 0.0)
	var to: Vector3 = target.global_position + (Vector3.UP * (1.2 if called.begins_with("hide_") else 0.7) if target is CollisionObject3D else Vector3.ZERO) - (_player.global_position + Vector3.UP * 1.62)
	_player.rotation.y = atan2(-to.x, -to.z)
	_player.set_pitch(atan2(to.y, Vector2(to.x, to.z).length()))
	await _wait(25)
	var focus: Interactable = (_player.get_node(^"%Interactor") as Interactor).focus
	var ray: RayCast3D = _player.get_node(^"%Interactor") as RayCast3D
	if focus == null and ray.is_colliding():
		print("FOCUS hits ", (ray.get_collider() as Node).get_path(), " at ", ray.get_collision_point(), " wanted ", target.global_position)
	print("FOCUS %s: %s" % [called, str(focus.get_parent().name) + " " + focus.prompt_key if focus != null else "NOTHING"])
	var own: Camera3D = _player.camera()
	var side: Camera3D = Camera3D.new()
	side.fov = 55.0
	add_child(side)
	var flat: Vector3 = Vector3(to.x, 0.0, to.z).normalized()
	var middle: Vector3 = _player.global_position + flat * 0.45 + Vector3.UP * 1.0
	var far: float = 2.0 if target is CollisionObject3D else 1.5
	side.global_position = middle + flat.cross(Vector3.UP) * far + Vector3.UP * 0.5 - flat * 0.7
	side.look_at(middle)
	var strip: Image = Image.create_empty(CELL.x * 4, CELL.y * (PAIRS / 2), false, Image.FORMAT_RGB8)
	var every: int = maxi(roundi(float(plan[3]) * 30.0 / PAIRS), 1)
	_key(true)
	for frame: int in every * PAIRS:
		if frame == maxi(roundi(float(plan[2]) * 30.0), 2):
			_key(false)
		if _looks_after.is_finite() and frame > every * PAIRS / 3:
			var way: Vector3 = _looks_after - own.global_position
			_player.rotation.y = lerp_angle(_player.rotation.y, atan2(-way.x, -way.z), 0.12)
			_player.set_pitch(lerpf(_player.get_pitch(), atan2(way.y, Vector2(way.x, way.z).length()), 0.12))
		if frame % every == every / 2:
			var at: int = frame / every
			for view: int in 2:
				(side if view == 1 else own).make_current()
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				var shot: Image = get_viewport().get_texture().get_image()
				shot.convert(Image.FORMAT_RGB8)
				shot.resize(CELL.x, CELL.y, Image.INTERPOLATE_BILINEAR)
				strip.blit_rect(shot, Rect2i(Vector2i.ZERO, CELL), Vector2i((at % 2) * 2 + view, at / 2) * CELL)
		await get_tree().process_frame
	strip.save_jpg(path + ".jpg", 0.85)
	for other: Node in get_tree().get_nodes_in_group(&"players"):
		if other != _player:
			var driver: Object = (other as Player).animator.get(&"_driver")
			print("FOCUS FRIEND bears ", driver.get(&"_bears"), " at ", driver.get(&"_borne"))
	print("FILM ", path)
	side.free()
	lamp.free()
	_player.free()
	await _wait(3)


func _key(down: bool) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = &"interact"
	event.pressed = down
	Input.parse_input_event(event)


## Nobody plays the friend: their body is told here what it does.
func _physics_process(delta: float) -> void:
	for other: Node in get_tree().get_nodes_in_group(&"players"):
		if other != _player and other is Player:
			(other as Player).animator.update(Vector3.ZERO, false, (other as Player).rotation.y, 0.0, delta)


func _wait(frames: int) -> void:
	for i: int in frames:
		await get_tree().physics_frame
