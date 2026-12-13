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
		for animation_name: StringName in CharacterAnimator.LOOPED + [&"jump"]:
			assert_true(
				player.has_animation(animation_name),
				"%s lacks %s" % [scene.resource_path, animation_name]
			)


func test_a_seated_body_sits_and_a_hugging_one_carries() -> void:
	assert_eq(CharacterAnimator.pick(Vector3(0, 0, -5), false, true, false), &"sit")
	assert_eq(CharacterAnimator.pick(Vector3.ZERO, false, false, true), &"carry")
	assert_eq(CharacterAnimator.pick(Vector3(0, 0, -3), false, false, true), &"walk", "walking, the arms swing")
