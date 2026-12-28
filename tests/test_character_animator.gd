extends GutTest
## Which animation a character plays, and that every model has all of them.


func test_pick_follows_the_movement() -> void:
	assert_eq(CharacterAnimator.pick(Vector3.ZERO, false), &"idle")
	assert_eq(CharacterAnimator.pick(Vector3(0.0, 0.0, -3.74), false), &"walk")
	assert_eq(CharacterAnimator.pick(Vector3(5.2, 0.0, 0.0), false), &"run")
	assert_eq(CharacterAnimator.pick(Vector3(0.0, 3.0, 0.0), false), &"jump")
	assert_eq(CharacterAnimator.pick(Vector3.ZERO, true), &"crouch_idle")
	assert_eq(CharacterAnimator.pick(Vector3(1.4, 0.0, 0.0), true), &"crouch_walk")


func test_every_character_has_every_animation() -> void:
	assert_eq(Player.BODY_MODELS.size(), PlayerRegistry.CHARACTERS.size())
	for scene: PackedScene in Player.BODY_MODELS:
		var model: Node = add_child_autofree(scene.instantiate())
		var player: AnimationPlayer = (
			model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		)
		var wanted: Array = HumanRig.CLIPS.keys() if player.has_animation(&"bike_ride") else CharacterAnimator.LOOPED + [&"jump"]
		for animation_name: StringName in wanted:
			assert_true(
				player.has_animation(animation_name),
				"%s lacks %s" % [scene.resource_path, animation_name]
			)


func test_a_seated_body_sits_and_a_hugging_one_carries() -> void:
	assert_eq(CharacterAnimator.pick(Vector3(0, 0, -5), false, true, false), &"sit")
	assert_eq(CharacterAnimator.pick(Vector3.ZERO, false, false, true), &"carry")
	assert_eq(CharacterAnimator.pick(Vector3(0, 0, -3), false, false, true), &"walk", "walking, the arms swing")


func test_a_gesture_plays_once_then_walking_resumes() -> void:
	var model: Node3D = add_child_autofree((Player.BODY_MODELS[0] as PackedScene).instantiate()) as Node3D
	var animator: CharacterAnimator = CharacterAnimator.new()
	add_child_autofree(animator)
	animator.setup(model, false)
	var clips: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	for clip: StringName in [&"throw", &"interact"]:
		assert_true(clips.has_animation(clip), "model lacks %s" % clip)
	animator.update(Vector3.ZERO, false, 0.0, 0.0, 0.016)
	animator.gesture(&"interact")
	animator.update(Vector3.ZERO, false, 0.0, 0.0, 0.016)
	assert_eq(clips.assigned_animation, &"interact")
	animator.update(Vector3.ZERO, false, 0.0, 0.0, 2.0)
	animator.update(Vector3.ZERO, false, 0.0, 0.0, 0.016)
	assert_eq(clips.assigned_animation, &"idle")


func test_a_throw_swings_the_arm_and_the_legs_keep_walking() -> void:
	var model: Node3D = add_child_autofree((Player.BODY_MODELS[0] as PackedScene).instantiate()) as Node3D
	var animator: CharacterAnimator = CharacterAnimator.new()
	add_child_autofree(animator)
	animator.setup(model, false)
	var clips: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	animator.update(Vector3(0, 0, -3.74), false, 0.0, 0.0, 0.016)
	animator.gesture(&"throw")
	animator.update(Vector3(0, 0, -3.74), false, 0.0, 0.0, 0.016)
	assert_eq(clips.assigned_animation, &"idle", "the clip only breathes")
	var before: float = animator.clock.phase
	animator.update(Vector3(0, 0, -3.74), false, 0.0, 0.0, 0.016)
	assert_ne(animator.clock.phase, before, "the legs go on walking")
	assert_eq(animator.current_targets().arm_weight[RigMeasure.RIGHT] > 0.0, true, "the arm is posed by the throw")


func test_no_gesture_while_seated() -> void:
	var model: Node3D = add_child_autofree((Player.BODY_MODELS[0] as PackedScene).instantiate()) as Node3D
	var animator: CharacterAnimator = CharacterAnimator.new()
	add_child_autofree(animator)
	animator.setup(model, false)
	animator.seated = true
	animator.update(Vector3.ZERO, false, 0.0, 0.0, 0.016)
	animator.gesture(&"interact")
	animator.update(Vector3.ZERO, false, 0.0, 0.0, 0.016)
	var clips: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	assert_eq(clips.assigned_animation, &"sit")
