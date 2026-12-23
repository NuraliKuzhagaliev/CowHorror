extends GutTest
## Playtest of 2026-12-23, change 12: Arman's camera arm and the arms of whoever walks a bike never go behind the back and
## never jump. Measured on the final pose of every frame (PoseWatch); pictures: tools/hands/pose_strip.tscn.

const PoseWatch: GDScript = preload("res://tests/pose_watch.gd")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const DT: float = 1.0 / 60.0
## The hand stays at least this far ahead of the chest plane, and moves no further against the body in one frame (metres).
const AHEAD: float = 0.1
const FILM_AHEAD: float = 0.15
const MOST_JUMP: float = 0.03
const MOST_ELBOW_JUMP: float = 0.05


func _dummy(title: String, character: int = 0) -> Player:
	var player: Player = PLAYER.instantiate() as Player
	player.name = title
	player.character = character
	add_child_autofree(player)
	player.set_physics_process(false)
	(player.get_node(^"Sync") as PlayerSync).set_physics_process(false)
	return player


func _assert_steady(watch: RefCounted, side: int, least_ahead: float, what: String) -> void:
	assert_gt(watch.get(&"frames") as int, 60, what + ": it was measured")
	assert_gt((watch.get(&"hand_ahead") as Array[float])[side], least_ahead, "%s: hand %d before the chest" % [what, side])
	assert_lt((watch.get(&"jump") as Array[float])[side], MOST_JUMP, "%s: hand %d is steady" % [what, side])
	assert_lt((watch.get(&"elbow_jump") as Array[float])[side], MOST_ELBOW_JUMP, "%s: elbow %d does not flip" % [what, side])


## Somebody walks right round him, others stand on all sides, and he goes on or turns: the camera stays before him.
func test_arman_holds_the_camera_before_him() -> void:
	for motion: String in ["round", "crowd", "walking", "turning"]:
		var friend: RoadFriend = RoadFriend.new()
		add_child_autofree(friend)
		var camcorder: ArmanCamcorder = ArmanCamcorder.new()
		add_child_autofree(camcorder)
		friend.carry_camera(camcorder)
		friend.set_physics_process(false)
		friend.dismount(Transform3D(Basis.IDENTITY, Vector3(0.0, -20.0, 0.0)))
		friend.film(true)
		var guests: Array[Player] = []
		for index: int in (4 if motion == "crowd" else 1):
			guests.append(_dummy("%d" % (index + 11)))
		var watch: RefCounted = PoseWatch.new(friend.get(&"_pose"), 50)
		for frame: int in 290:
			await get_tree().physics_frame
			var at: float = frame * DT
			if motion == "turning":
				friend.rotation.y = at * 1.2
			if motion == "walking":
				friend.position += -friend.basis.z * 2.4 * DT
			for index: int in guests.size():
				var angle: float = PI * 0.5 * index + sin(at * 1.7 + index) * 0.5 if motion == "crowd" else at * TAU / 4.0
				var far: float = 3.0 + 0.8 * sin(at * 2.6 + index * 2.0)
				guests[index].global_position = friend.global_position + Vector3(sin(angle), 0.0, -cos(angle)) * far
		watch.call(&"stop")
		_assert_steady(watch, RigMeasure.RIGHT, FILM_AHEAD, "filming, " + motion)
		for guest: Player in guests:
			guest.free()


func test_he_turns_to_whoever_stands_behind_him() -> void:
	var friend: RoadFriend = RoadFriend.new()
	add_child_autofree(friend)
	var camcorder: ArmanCamcorder = ArmanCamcorder.new()
	add_child_autofree(camcorder)
	friend.carry_camera(camcorder)
	friend.dismount(Transform3D(Basis.IDENTITY, Vector3(0.0, -20.0, 0.0)))
	friend.film(true)
	var guest: Player = _dummy("11")
	guest.global_position = Vector3(1.0, 0.0, 5.0)
	await wait_seconds(4.0)
	assert_eq(ArmanFootage.count_in_frame(camcorder.lens(), [guest] as Array[Player]), 1, "he films them")


func test_the_camera_stands_on_his_bike_while_he_walks_it() -> void:
	var friend: RoadFriend = RoadFriend.new()
	add_child_autofree(friend)
	var camcorder: ArmanCamcorder = ArmanCamcorder.new()
	add_child_autofree(camcorder)
	friend.carry_camera(camcorder)
	friend.walk_bike(true)
	friend.film(true)
	var watch: RefCounted = PoseWatch.new(friend.get(&"_pose"), 50)
	await wait_physics_frames(150)
	watch.call(&"stop")
	for side: int in 2:
		_assert_steady(watch, side, AHEAD, "his bike")
	var to_camera: Vector3 = friend.global_transform.affine_inverse() * camcorder.global_position
	assert_gt(to_camera.z, 0.2, "it stands on the rack behind the saddle, not in the hand on the bars")


func test_everybody_walks_a_bike_with_both_hands_before_them() -> void:
	for character: int in 4:
		for motion: String in ["walk", "look round"]:
			for on: int in [1, -1]:
				var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
				add_child_autofree(bike)
				bike.set_physics_process(false)
				var player: Player = _dummy("2", character)
				var push: BikePush = bike.get_node(BikePush.NODE_NAME) as BikePush
				push.set_physics_process(false)
				push.side = on
				bike.limb.steer_limit = BikePush.STEER
				var animator: CharacterAnimator = player.get_node(^"%Animator") as CharacterAnimator
				animator.pushed = bike
				animator.pushed_side = on
				var watch: RefCounted = PoseWatch.new(animator.pose_modifier(), 50)
				for frame: int in 200:
					await get_tree().physics_frame
					var speed: float = 3.0 if motion == "walk" else 0.0
					if motion == "look round":
						player.rotation.y = sin(frame * DT * 2.0) * 1.6
					var velocity: Vector3 = -player.basis.z * speed
					player.global_position += velocity * DT
					push.place(player)
					bike.speed = speed
					animator.update(velocity, false, player.rotation.y, 0.0, DT)
				watch.call(&"stop")
				for side: int in 2:
					_assert_steady(watch, side, AHEAD, "%s, %s, bike on %d" % [PlayerRegistry.CHARACTERS[character], motion, on])
				bike.free()
				player.free()
