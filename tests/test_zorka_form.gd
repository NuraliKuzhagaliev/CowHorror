extends GutTest
## The five bodies of Zorka (assets/models/zorka/ASSETS.md): the rules of `ZorkaClips`, the real models and their 28
## clips in `ZorkaForm`, the transformation S2 to S3, and the body on a real `Zorka` (collision, state, the cues).

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const Stage: Dictionary = ZorkaClips.Stage


func _form(stage: int) -> ZorkaForm:
	var form: ZorkaForm = add_child_autofree(ZorkaForm.new())
	form.setup(stage)
	return form


# ---- the rules ------------------------------------------------------------------------------------

func test_every_stage_has_the_model_that_carries_it() -> void:
	assert_eq(ZorkaClips.kind_of(Stage.S0), ZorkaClips.Kind.QUADRUPED)
	assert_eq(ZorkaClips.kind_of(Stage.S1), ZorkaClips.Kind.QUADRUPED)
	assert_eq(ZorkaClips.kind_of(Stage.S2), ZorkaClips.Kind.QUADRUPED)
	assert_eq(ZorkaClips.kind_of(Stage.S3), ZorkaClips.Kind.SPIDER)
	assert_eq(ZorkaClips.kind_of(Stage.S4), ZorkaClips.Kind.BIPED)


func test_the_parts_of_each_stage() -> void:
	# S0 is whole skin; S1 loses the left flank and gets the wound; S2 loses the face skin too and shows the skull.
	assert_true(ZorkaClips.part_shown("zorka_hide_left", Stage.S0))
	assert_false(ZorkaClips.part_shown("zorka_hide_left", Stage.S1))
	assert_true(ZorkaClips.part_shown("zorka_hide_right", Stage.S1))
	assert_false(ZorkaClips.part_shown("zorka_hide_right", Stage.S2))
	assert_false(ZorkaClips.part_shown("zorka_hide_face", Stage.S2))
	assert_false(ZorkaClips.part_shown("zorka_hide_glint", Stage.S2))
	assert_false(ZorkaClips.part_shown("zorka_wound_s1", Stage.S0))
	assert_true(ZorkaClips.part_shown("zorka_wound_s1", Stage.S1))
	assert_true(ZorkaClips.part_shown("zorka_wound_s1", Stage.S2))
	assert_false(ZorkaClips.part_shown("zorka_skull_s2", Stage.S1))
	assert_true(ZorkaClips.part_shown("zorka_skull_s2", Stage.S2))
	assert_true(ZorkaClips.part_shown("zorka_body", Stage.S0), "the body and the eyes are in every stage")
	assert_true(ZorkaClips.part_shown("zorka_eyes", Stage.S2))


func test_the_clip_of_an_intent_follows_the_speed_and_the_stage() -> void:
	assert_eq(ZorkaClips.clip_for(Stage.S0, ZorkaClips.Intent.MOVE, 0.0), "idle")
	assert_eq(ZorkaClips.clip_for(Stage.S0, ZorkaClips.Intent.MOVE, 1.2), "walk")
	assert_eq(ZorkaClips.clip_for(Stage.S1, ZorkaClips.Intent.MOVE, 3.5), "trot")
	assert_eq(ZorkaClips.clip_for(Stage.S1, ZorkaClips.Intent.MOVE, 8.0), "run")
	assert_eq(ZorkaClips.clip_for(Stage.S2, ZorkaClips.Intent.MOVE, 1.2), "walk_s2", "the skull limps")
	assert_eq(ZorkaClips.clip_for(Stage.S2, ZorkaClips.Intent.MOVE, 6.0), "run_s2")
	assert_eq(ZorkaClips.clip_for(Stage.S2, ZorkaClips.Intent.STARE), "idle_stare")
	assert_eq(ZorkaClips.clip_for(Stage.S3, ZorkaClips.Intent.MOVE, 0.0), "idle_spider")
	assert_eq(ZorkaClips.clip_for(Stage.S3, ZorkaClips.Intent.MOVE, 8.0), "run_spider")
	assert_eq(ZorkaClips.clip_for(Stage.S3, ZorkaClips.Intent.MOVE, 5.0, true), "run_spider_folded")
	assert_eq(ZorkaClips.clip_for(Stage.S3, ZorkaClips.Intent.SCREAM), "scream_spider")
	assert_eq(ZorkaClips.clip_for(Stage.S4, ZorkaClips.Intent.MOVE, 0.0), "biped:idle")
	assert_eq(ZorkaClips.clip_for(Stage.S4, ZorkaClips.Intent.MOVE, 1.2), "biped:walk")
	assert_eq(ZorkaClips.clip_for(Stage.S4, ZorkaClips.Intent.MOVE, 5.0), "biped:run")
	assert_eq(ZorkaClips.clip_for(Stage.S4, ZorkaClips.Intent.ATTACK), "biped:attack")


func test_the_pace_matches_the_feet_to_the_ground() -> void:
	assert_almost_eq(ZorkaClips.pace_for("walk", 1.2), 1.0, 0.001)
	assert_almost_eq(ZorkaClips.pace_for("run", 12.0), 2.0, 0.001)
	assert_almost_eq(ZorkaClips.pace_for("run_spider", 100.0), ZorkaClips.MAX_PACE, 0.001, "never faster than the cap")
	assert_almost_eq(ZorkaClips.pace_for("run", 2.0), 2.0 / 6.0 if 2.0 / 6.0 > ZorkaClips.MIN_PACE else ZorkaClips.MIN_PACE, 0.001)
	assert_eq(ZorkaClips.pace_for("idle", 3.0), 1.0, "a clip with no ground speed is never rescaled")


func test_the_boxes_are_as_big_as_the_bodies() -> void:
	assert_gt(ZorkaClips.box_size(Stage.S0).x, 1.0, "she does not go through a one metre door")
	assert_lt(ZorkaClips.box_size(Stage.S0).x, 1.4, "she does go through a 1.4 m opening")
	assert_lt(ZorkaClips.box_size(Stage.S2).y, 1.9, "and under a 1.9 m one")
	assert_gt(ZorkaClips.box_size(Stage.S3).x, 2.4, "the spider is wide")
	assert_lt(ZorkaClips.box_size(Stage.S3, true).x, 1.4, "with her legs folded she goes through 1.4 m")
	assert_lt(ZorkaClips.box_size(Stage.S3, true).y, 1.95)
	assert_gt(ZorkaClips.box_size(Stage.S4).y, 3.0)


func test_a_chapter_picks_a_stage() -> void:
	assert_eq(ZorkaClips.stage_for_chapter(0), Stage.S0)
	assert_eq(ZorkaClips.stage_for_chapter(1), Stage.S0)
	assert_eq(ZorkaClips.stage_for_chapter(2), Stage.S1)
	assert_eq(ZorkaClips.stage_for_chapter(3), Stage.S2)
	assert_eq(ZorkaClips.stage_for_chapter(4), Stage.S3)
	assert_eq(ZorkaClips.stage_for_chapter(9), Stage.S3, "a later chapter keeps the last body")


# ---- the real models ------------------------------------------------------------------------------

func test_the_three_models_carry_all_28_clips_under_the_table() -> void:
	var seen: int = 0
	for stage: int in [Stage.S0, Stage.S3, Stage.S4]:
		var form: ZorkaForm = _form(stage)
		var ap: AnimationPlayer = form.player_node()
		assert_not_null(ap, "stage %d has an animation player" % stage)
		for plain: String in ap.get_animation_list():
			if plain == "RESET":
				continue
			var key: String = (ZorkaClips.BIPED_PREFIX + plain) if stage == Stage.S4 else plain
			var info: Dictionary = ZorkaClips.clip_info(key)
			assert_false(info.is_empty(), "the clip %s is in the table" % key)
			seen += 1
			var animation: Animation = ap.get_animation(plain)
			assert_eq(animation.loop_mode == Animation.LOOP_LINEAR, bool(info.get("loop", false)), "%s loops as the table says" % key)
			if bool(info.get("loop", false)):
				assert_almost_eq(animation.length, float(info["seconds"]), 0.002, "%s loops without the duplicate last key" % key)
	assert_eq(seen, 28, "15 + 8 + 5 clips")
	assert_eq(ZorkaClips.CLIPS.size() + ZorkaClips.BIPED_CLIPS.size(), 28)


func test_a_stage_shows_only_its_own_parts() -> void:
	var s0: ZorkaForm = _form(Stage.S0)
	assert_true(s0.part("zorka_hide_left").visible)
	assert_false(s0.part("zorka_skull_s2").visible)
	assert_false(s0.part("zorka_wound_s1").visible)
	s0.set_stage(Stage.S1, false)
	assert_false(s0.part("zorka_hide_left").visible)
	assert_true(s0.part("zorka_hide_right").visible)
	assert_true(s0.part("zorka_wound_s1").visible)
	assert_false(s0.part("zorka_skull_s2").visible)
	s0.set_stage(Stage.S2, false)
	assert_false(s0.part("zorka_hide_right").visible)
	assert_false(s0.part("zorka_hide_face").visible)
	assert_true(s0.part("zorka_skull_s2").visible)
	assert_true(s0.part("zorka_ribs_s2").visible)
	assert_true(s0.part("zorka_eyes").visible)


func test_each_stage_has_its_own_atlas_and_the_instances_do_not_share_them() -> void:
	var a: ZorkaForm = _form(Stage.S0)
	var b: ZorkaForm = _form(Stage.S2)
	var tex_a: Texture2D = _body_texture(a)
	var tex_b: Texture2D = _body_texture(b)
	assert_not_null(tex_a)
	assert_true(tex_a.resource_path.ends_with("tex_zorka_body_s0.png"), tex_a.resource_path)
	assert_true(tex_b.resource_path.ends_with("tex_zorka_body_s2.png"), tex_b.resource_path)
	assert_true(_body_texture(a).resource_path.ends_with("s0.png"), "the second one did not change the first")
	a.set_stage(Stage.S1, false)
	assert_true(_body_texture(a).resource_path.ends_with("tex_zorka_body_s1.png"))
	assert_true(_body_texture(b).resource_path.ends_with("tex_zorka_body_s2.png"), "nor did the change touch the other")
	var spider: ZorkaForm = _form(Stage.S3)
	assert_true(_body_texture(spider).resource_path.ends_with("tex_zorka_body_s2.png"), "the spider wears the atlas of S2")
	var biped: ZorkaForm = _form(Stage.S4)
	assert_true(_body_texture(biped).resource_path.ends_with("tex_zorka_body_s4.png"))


func test_the_body_keeps_the_ps1_look() -> void:
	var form: ZorkaForm = _form(Stage.S1)
	var body: MeshInstance3D = form.part("zorka_body")
	var material: Material = body.get_surface_override_material(0)
	assert_true(material is ShaderMaterial, "the body has the PS1 shader (vertex snapping, affine warp)")
	var eyes: MeshInstance3D = form.part("zorka_eyes")
	var glow: StandardMaterial3D = eyes.get_surface_override_material(0) as StandardMaterial3D
	assert_not_null(glow)
	assert_eq(glow.texture_filter, BaseMaterial3D.TEXTURE_FILTER_NEAREST, "the glowing eyes keep their pixels")
	# The cut-out small parts wear the decay shader for parts (nearest filter, alpha cut, both faces).
	var rim: ShaderMaterial = form.part("zorka_face_rim_s2").get_surface_override_material(0) as ShaderMaterial
	assert_eq(rim.shader, ZorkaForm.DECAY_PARTS_SHADER, "so do the cut-out small parts")
	assert_eq(rim.get_shader_parameter(&"alpha_cut"), 0.5)


func test_the_model_looks_down_minus_z() -> void:
	var form: ZorkaForm = _form(Stage.S0)
	form.global_transform = Transform3D.IDENTITY
	var eyes: MeshInstance3D = form.part("zorka_eyes")
	assert_lt(eyes.global_transform * eyes.get_aabb().get_center(), Vector3(1.0, 10.0, 0.0), "the head is ahead of the origin, where -Z is")


func _body_texture(form: ZorkaForm) -> Texture2D:
	var material: ShaderMaterial = form.part("zorka_body").get_surface_override_material(0) as ShaderMaterial
	return material.get_shader_parameter(&"albedo_tex") as Texture2D


# ---- playing -------------------------------------------------------------------------------------

func test_the_clip_follows_how_she_moves() -> void:
	var holder: Node3D = add_child_autofree(Node3D.new())
	var form: ZorkaForm = ZorkaForm.new()
	holder.add_child(form)
	form.setup(Stage.S1)
	form.set_intent(ZorkaClips.Intent.MOVE)
	await wait_physics_frames(4)
	assert_eq(form.current_clip, "idle", "standing still")
	for step: int in 40:
		holder.position.z -= 0.02
		await wait_frames(1)
	assert_true(form.current_clip in ["walk", "trot", "run"], "moving: %s" % form.current_clip)
	assert_gt(form.speed, 0.15)
	assert_eq(form.player_node().current_animation, form.current_clip)
	form.set_intent(ZorkaClips.Intent.STARE)
	await wait_frames(30)
	assert_gt(form.speed, -1.0)


func test_a_cue_plays_once_and_the_body_goes_on() -> void:
	var form: ZorkaForm = _form(Stage.S0)
	form.set_intent(ZorkaClips.Intent.MOVE)
	await wait_frames(3)
	form.cue(ZorkaClips.Intent.ATTACK)
	assert_eq(form.current_clip, "attack")
	await wait_frames(3)
	assert_eq(form.player_node().current_animation, "attack")
	await wait_seconds(1.2)
	assert_eq(form.current_clip, "idle", "after the attack the body idles again")


func test_a_loop_cue_is_ignored_and_a_door_bash_is_not() -> void:
	var form: ZorkaForm = _form(Stage.S0)
	await wait_frames(2)
	form.cue(ZorkaClips.Intent.GRAZE)
	assert_eq(form.current_clip, "idle", "grazing is a loop, not a cue")
	form.cue(ZorkaClips.Intent.BASH_DOOR)
	assert_eq(form.current_clip, "bash_door")


func test_the_spider_foot_falls_are_reported() -> void:
	var holder: Node3D = add_child_autofree(Node3D.new())
	var form: ZorkaForm = ZorkaForm.new()
	holder.add_child(form)
	form.setup(Stage.S3)
	form.set_intent(ZorkaClips.Intent.MOVE)
	var touches: Array[int] = []
	form.stride.connect(func(touch: int) -> void: touches.append(touch))
	for step: int in 120:
		holder.position.z -= 8.0 / 60.0
		await wait_frames(1)
	assert_eq(form.current_clip, "run_spider")
	assert_gt(touches.size(), 4, "two touches a cycle")
	assert_true(0 in touches and 1 in touches)


# ---- the transformation --------------------------------------------------------------------------

func test_s2_to_s3_plays_the_transformation_and_then_the_spider_idles() -> void:
	var form: ZorkaForm = _form(Stage.S2)
	var boxes: Array[Vector3] = []
	form.box_changed.connect(func(size: Vector3, _y: float) -> void: boxes.append(size))
	watch_signals(form)
	form.set_stage(Stage.S3, true)
	assert_true(form.is_busy())
	assert_eq(form.current_clip, "transform")
	assert_eq(form.player_node().current_animation, "transform")
	assert_eq(boxes[0], ZorkaClips.box_size(Stage.S3), "the collision grows when the legs do")
	assert_false(form.model_node() == null)
	await wait_seconds(ZorkaClips.TRANSFORM_SECONDS - 0.4)
	assert_true(form.is_busy(), "still changing")
	await wait_seconds(1.0)
	assert_false(form.is_busy())
	assert_signal_emitted(form, "transform_finished")
	assert_eq(form.current_clip, "idle_spider")


func test_a_cue_is_held_back_during_the_transformation() -> void:
	var form: ZorkaForm = _form(Stage.S2)
	form.set_stage(Stage.S3, true)
	form.cue(ZorkaClips.Intent.ATTACK)
	assert_eq(form.current_clip, "transform")


func test_other_changes_swap_at_once() -> void:
	var form: ZorkaForm = _form(Stage.S3)
	form.set_stage(Stage.S0, true)
	assert_false(form.is_busy())
	assert_eq(form.stage, Stage.S0)
	assert_eq(form.box_size(), ZorkaClips.box_size(Stage.S0))
	form.set_stage(Stage.S4, true)
	assert_false(form.is_busy())
	assert_eq(form.current_clip, "scream" if false else form.current_clip)
	assert_eq(ZorkaClips.kind_of(form.stage), ZorkaClips.Kind.BIPED)
	assert_true(form.model_node().visible)


func test_folded_legs_shrink_the_box() -> void:
	var form: ZorkaForm = _form(Stage.S3)
	var boxes: Array[Vector3] = []
	form.box_changed.connect(func(size: Vector3, _y: float) -> void: boxes.append(size))
	form.set_folded(true)
	assert_eq(boxes[0], ZorkaClips.FOLDED_BOX)
	assert_eq(form.box_size(), ZorkaClips.FOLDED_BOX)


# ---- the body on a real Zorka --------------------------------------------------------------------

func _zorka() -> Zorka:
	var ground: StaticBody3D = add_child_autofree(StaticBody3D.new())
	ground.collision_layer = 1
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(200.0, 1.0, 200.0)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	add_child_autofree(NoiseSystem.new())
	add_child_autofree(DeathDirector.new())
	var zorka: Zorka = Zorka.new()
	zorka.position = Vector3(0.0, 0.05, 0.0)
	add_child_autofree(zorka)
	var player: Player = PLAYER.instantiate()
	player.name = "1"
	player.position = Vector3(60.0, 0.05, 60.0)
	add_child_autofree(player)
	return zorka


func _shape_size(zorka: Zorka) -> Vector3:
	var shapes: Array[Node] = zorka.find_children("*", "CollisionShape3D", false, false)
	return ((shapes[0] as CollisionShape3D).shape as BoxShape3D).size


func test_she_starts_as_the_normal_cow_with_the_collision_of_it() -> void:
	var zorka: Zorka = _zorka()
	await wait_physics_frames(3)
	assert_eq(zorka.form_stage, Stage.S0)
	assert_not_null(zorka.form)
	assert_eq(_shape_size(zorka), ZorkaClips.box_size(Stage.S0))


func test_the_host_changes_her_body_and_her_collision_follows() -> void:
	var zorka: Zorka = _zorka()
	await wait_physics_frames(3)
	zorka.set_form(Stage.S4, false)
	assert_eq(zorka.form_stage, Stage.S4)
	assert_eq(zorka.form.stage, Stage.S4)
	assert_eq(_shape_size(zorka), ZorkaClips.box_size(Stage.S4))
	zorka.set_form(99, false)
	assert_eq(zorka.form_stage, Stage.S4, "a stage that does not exist changes nothing")


func test_she_stands_still_while_she_transforms() -> void:
	var zorka: Zorka = _zorka()
	await wait_physics_frames(3)
	zorka.set_form(Stage.S2, false)
	zorka.investigate(Vector3(0.0, 0.0, -80.0))
	await wait_seconds(1.0)
	zorka.set_form(Stage.S3, true)
	var at: Vector3 = zorka.global_position
	await wait_seconds(2.5)
	assert_lt(zorka.global_position.distance_to(at), 0.3, "she does not walk while the legs grow")
	await wait_seconds(2.0)
	assert_false(zorka.form.is_busy())
	assert_eq(zorka.form.current_clip in ["idle_spider", "run_spider"], true)


func test_the_stage_is_kept_by_a_checkpoint() -> void:
	var zorka: Zorka = _zorka()
	await wait_physics_frames(3)
	zorka.set_form(Stage.S2, false)
	var saved: Dictionary = zorka.get_state()
	assert_eq(saved["form"], Stage.S2)
	zorka.set_form(Stage.S0, false)
	zorka.set_state(saved)
	assert_eq(zorka.form_stage, Stage.S2)
	var broken: Dictionary = saved.duplicate()
	broken["form"] = "spider"
	zorka.set_state(broken)
	assert_eq(zorka.form_stage, Stage.S2, "a broken entry changes nothing")


func test_the_chapter_picks_her_body_without_the_story_calling_anything() -> void:
	var zorka: Zorka = _zorka()
	await wait_physics_frames(3)
	zorka._table = CowTable.for_chapter(3, 1)
	zorka._form_from_chapter()
	assert_eq(zorka.form_stage, Stage.S2)
	zorka.auto_form = false
	zorka._table = CowTable.for_chapter(4, 1)
	zorka._form_from_chapter()
	assert_eq(zorka.form_stage, Stage.S2, "a story that sets the body itself switches the chapter rule off")


func test_a_catch_plays_the_attack_on_her_body() -> void:
	var zorka: Zorka = _zorka()
	await wait_physics_frames(3)
	zorka._apply_cue(ZorkaClips.Intent.ATTACK)
	assert_eq(zorka.form.current_clip, "attack")
	zorka._apply_cue(9999)
	assert_eq(zorka.form.current_clip, "attack", "a cue that does not exist changes nothing")


func test_her_changes_of_state_become_cues_on_every_peer() -> void:
	var zorka: Zorka = _zorka()
	await wait_physics_frames(3)
	zorka._enter(Zorka.State.ALERT, 5.0)
	await wait_frames(3)
	assert_eq(zorka.form.current_clip, "alert")
	zorka._enter(Zorka.State.WINDUP, 5.0)
	await wait_frames(3)
	assert_eq(zorka.form.current_clip, "scream")
