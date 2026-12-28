extends GutTest
## One law for everything one touches (docs/UPGRADE_PLAN.md, stage 2): the thing waits for the hand, goes with it, is heard
## when it gives and when it stands; long work moves with the hold, keeps what is done, and gives nobody away in silence;
## what does not give says so in the hand first.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const DOOR: PackedScene = preload("res://game/interaction/door.tscn")
const FARM: PackedScene = preload("res://assets/farm/models/env_farm.glb")
## The palm is on the handle within this (metres).
const ON_HANDLE: float = 0.05

var _stage: Node3D
var _player: Player


func _stand(at: Vector3 = Vector3(0.0, 0.05, 0.0)) -> void:
	_stage = add_child_autofree(Node3D.new()) as Node3D
	var ground: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	_stage.add_child(ground)
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.character = 1
	_player.position = at
	_stage.add_child(_player)
	await wait_physics_frames(5)


func _point(seconds: float, noise: float = 0.0) -> RepairPoint:
	var point: RepairPoint = RepairPoint.new()
	point.name = "Point"
	point.seconds = seconds
	point.noise_radius = noise
	point.position = Vector3(0.0, 1.2, -0.7)
	_stage.add_child(point)
	return point


func test_long_work_moves_the_thing_and_keeps_what_is_done() -> void:
	await _stand()
	var point: RepairPoint = _point(2.0, 12.0)
	var shares: Array[float] = []
	point.moves(func(share: float) -> void: shares.append(share), JobMotion.rhythm("bolt_scrape", 3, 0.2, 0.8))
	var heard: Array[float] = []
	var listen: Callable = func(_at: Vector3, _radius: float, _kind: int, _peer: int) -> void: heard.append(point.motion.share)
	var noise: NoiseSystem = NoiseSystem.new()
	_stage.add_child(noise)
	noise.noise_made.connect(listen)
	point.interactable().set_holding(_player, true)
	await wait_seconds(1.15)
	point.interactable().set_holding(_player, false)
	await wait_seconds(0.4)
	var kept: float = point.motion.share
	assert_between(kept, 0.5, 0.75, "half of it is done and stays")
	assert_eq(heard.size(), 2, "who hunts hears the beats the player hears, no more")
	await wait_seconds(0.5)
	assert_eq(point.motion.share, kept)
	var steps: float = 0.0
	for index: int in range(1, shares.size()):
		steps = maxf(steps, shares[index] - shares[index - 1])
	assert_lt(steps, 0.05, "it moves, it does not jump")
	watch_signals(point)
	point.interactable().set_holding(_player, true)
	await wait_seconds(1.3)
	assert_signal_emitted(point, "completed")
	assert_eq(shares[-1], 1.0, "shown to the end")
	assert_eq(heard.size(), 3)


func test_what_somebody_cannot_do_lets_go_of_the_hand() -> void:
	await _stand()
	var point: RepairPoint = _point(2.0)
	point.needs_in_hands = load("res://game/items/data/pickup_wheel.tres") as ItemData
	watch_signals(_player)
	point.interactable().set_holding(_player, true)
	await wait_physics_frames(3)
	assert_signal_emitted(_player, "message_requested")
	assert_true((_player.get_node(^"%Interactor") as Interactor).get(&"_is_refused") as bool, "the key has to be pressed anew")
	assert_eq(point.interactable().progress, 0.0)


func test_a_locked_door_gives_a_little_and_says_why() -> void:
	await _stand(Vector3(0.12, 0.05, 0.0))
	var door: Door = DOOR.instantiate() as Door
	door.position = Vector3(-0.49, 0.0, -0.85)
	door.is_locked = true
	door.locked_message = "MSG_LOCKED_INSIDE"
	_stage.add_child(door)
	await wait_physics_frames(2)
	watch_signals(_player)
	(door.get_node(^"%Interactable") as Interactable).interact(_player)
	assert_signal_emitted_with_parameters(_player, "message_requested", ["MSG_LOCKED_INSIDE"])
	var most: float = 0.0
	for _tick: int in 30:
		await wait_physics_frames(1)
		most = maxf(most, absf(door.rotation.y))
	assert_between(rad_to_deg(most), 0.8, 2.5, "it jolts in its frame")
	await wait_seconds(0.2)
	assert_almost_eq(door.rotation.y, 0.0, 0.001, "and is shut as before")


func test_a_door_with_somebody_behind_it_bumps_and_stays_open() -> void:
	await _stand(Vector3(0.0, 0.05, -0.2))
	var door: Door = DOOR.instantiate() as Door
	door.position = Vector3(-0.49, 0.0, -0.85)
	_stage.add_child(door)
	await wait_physics_frames(2)
	door.swing(true, Vector3(0.0, 0.0, -3.0), 0.1)
	await wait_seconds(0.3)
	var open_at: float = door.rotation.y
	watch_signals(_player)
	(door.get_node(^"%Interactable") as Interactable).interact(_player)
	if not door.is_open:
		fail_test("nobody stood in its way")
		return
	assert_signal_emitted_with_parameters(_player, "message_requested", ["MSG_DOOR_IN_THE_WAY"])
	var moved: float = 0.0
	for _tick: int in 40:
		await wait_physics_frames(1)
		moved = maxf(moved, absf(angle_difference(door.rotation.y, open_at)))
	assert_gt(rad_to_deg(moved), 5.0, "it starts to shut")
	await wait_seconds(0.3)
	assert_almost_eq(door.rotation.y, open_at, 0.01, "and comes back")


## A drawer, a cupboard door and a lid of the real farm, each before a player.
func test_the_hand_is_on_the_handle_of_furniture_while_it_moves() -> void:
	for piece: String in ["open_drawer_house_desk_a_s39", "open_door_house_sideboard_a_n110", "open_lid_house_trunk_n75"]:
		await _stand()
		var farm: Node3D = FARM.instantiate() as Node3D
		var mesh: MeshInstance3D = farm.find_child(piece, true, false) as MeshInstance3D
		mesh.get_parent().remove_child(mesh)
		mesh.owner = null
		farm.free()
		var part: Openables.Part = Openables.read_part(mesh)
		var place: Vector3 = Openables.handle_of(part).origin
		var height: float = {&"drawer": 0.85, &"door": 0.95, &"lid": 0.7}[part.kind]
		mesh.transform = Transform3D(Basis.IDENTITY, Vector3(0.12, height, -0.62) - place)
		part.rest = mesh.transform
		_stage.add_child(mesh)
		var kind: DoorHandle.Kind = DoorHandle.Kind.BAR if part.kind == &"door" else DoorHandle.Kind.RAIL
		var handle: DoorHandle = DoorHandle.on(mesh, kind, Openables.handle_of(part), true)
		(_player.get_node(^"Sync") as PlayerSync).gesture(&"door", handle.global_position)
		var tween: Tween = create_tween()
		tween.tween_interval(Door.HAND_SECONDS)
		tween.tween_method(func(time: float) -> void: part.pose(Openables._swing(part.kind, true, time)), 0.0, 1.0, Openables.SECONDS[part.kind])
		var pose: InteractionPose = (_player.get_node(^"%Animator") as CharacterAnimator).pose_modifier()
		var skeleton: Skeleton3D = pose.get_skeleton()
		var held: int = 0
		var moving: int = 0
		var until: int = Time.get_ticks_msec() + 800
		while Time.get_ticks_msec() < until:
			await skeleton.skeleton_updated
			var palm: Vector3 = RigMeasure.shown(skeleton) * skeleton.get_bone_global_pose(pose.rig.hand_item[RigMeasure.RIGHT]).origin
			if part.share > 0.0 and part.share < 0.6:
				moving += 1
				held += 1 if palm.distance_to(handle.global_transform * handle.grip(RigMeasure.RIGHT).contact) < ON_HANDLE else 0
		assert_gt(moving, 5, piece)
		assert_gt(float(held) / maxf(moving, 1.0), 0.5, "%s: the hand goes with it" % piece)
		_stage.queue_free()
		await wait_physics_frames(2)


func test_every_named_sound_is_there() -> void:
	for sound: String in WorldSfx.SETS:
		for take: int in range(1, WorldSfx.SETS[sound] + 1):
			assert_true(ResourceLoader.exists(WorldSfx.FOLDER % [sound, take]), "%s %d" % [sound, take])
	var named: Array = Openables.WOODEN.values() + Openables.MADE_OF.values()
	for sounds: Array in named:
		for sound: String in sounds:
			assert_true(sound == "" or WorldSfx.has(sound), sound)
	for leaf: int in Door.Leaf.values():
		assert_eq((Door.SOUNDS[leaf as Door.Leaf] as Array).size(), 4)


## Whoever dies, sleeps or is carried off lets go; a thing that is shut away is given to nobody.
func test_nobody_works_who_cannot_and_nobody_takes_what_is_shut_away() -> void:
	await _stand()
	var point: RepairPoint = _point(2.0)
	point.interactable().set_holding(_player, true)
	await wait_seconds(0.3)
	assert_eq(point.interactable().holders().size(), 1)
	_player.is_dead = true
	await wait_physics_frames(2)
	assert_true(point.interactable().holders().is_empty(), "the dead let go")
	_player.is_dead = false
	var item: WorldItem = Graybox.item(_stage, "Can", ItemCatalog.data(ItemCatalog.WATER), Vector3(0.0, 1.0, -0.7))
	await wait_physics_frames(2)
	item.set_dormant(true)
	item._on_interacted(_player)
	assert_eq(item.state, WorldItem.State.IN_WORLD, "shut away")
	item.set_dormant(false)
	item._on_interacted(_player)
	assert_eq(item.holder_id, 1)


## A body baked into the map stands at the map's middle: how far it is counts from its shape.
func test_a_baked_thing_is_as_far_as_its_shape() -> void:
	var body: StaticBody3D = add_child_autofree(StaticBody3D.new()) as StaticBody3D
	var shape: CollisionShape3D = CollisionShape3D.new()
	var baked: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
	baked.set_faces(PackedVector3Array([Vector3(1500.0, 0.0, 0.0), Vector3(1501.0, 0.0, 0.0), Vector3(1501.0, 2.0, 0.0)]))
	shape.shape = baked
	body.add_child(shape)
	assert_almost_eq(Interactable.gap_to(body, Vector3(1500.5, 1.0, 2.0)), 2.0, 0.01)


## So many requests a second from one guest and no more; one press now and then always counts.
func test_a_flood_of_requests_is_cut_short() -> void:
	await _stand()
	var hand: Interactor = _player.get_node(^"%Interactor") as Interactor
	var passed: int = 0
	for press: int in 60:
		passed += 0 if hand._is_flooding() else 1
	assert_between(passed, 6, 9)
	await wait_seconds(0.5)
	assert_false(hand._is_flooding())


## Whoever leaves the game in the middle of their work leaves no trace in it.
func test_somebody_leaves_the_game_while_they_work() -> void:
	await _stand()
	var point: RepairPoint = _point(2.0)
	var other: Player = PLAYER.instantiate() as Player
	other.name = "5"
	other.position = Vector3(0.6, 0.05, 0.0)
	_stage.add_child(other)
	point.interactable().set_holding(other, true)
	point.interactable()._holders[5] = other
	await wait_physics_frames(3)
	other.free()
	await wait_physics_frames(3)
	assert_true(point.interactable().holders().is_empty())


## Each refusal is heard, not only the first.
func test_every_refusal_is_heard() -> void:
	await _stand()
	var hand: Interactor = _player.get_node(^"%Interactor") as Interactor
	var before: int = get_tree().get_nodes_in_group(Sfx.GROUP).size()
	hand.refuse()
	await wait_seconds(Interactor.REFUSED_EVERY + 0.05)
	hand.refuse()
	assert_eq(get_tree().get_nodes_in_group(Sfx.GROUP).size(), before + 2)
