extends GutTest
## Zorka's decay into the tentacle form and her regeneration (`ZorkaCombat`, docs/ZORKA_FORMS.md): the timeline and
## its rules, the bodies on it (S0 to S2 textures and parts, then the S3 spider and its legs), the face that falls off
## and stays, and the real `Zorka` decaying at 10 m, trotting while she changes, sprinting at the table's speed after,
## stopping at a caught player for the kill scene, and regenerating once nobody has been near for a while.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const Stage: Dictionary = ZorkaClips.Stage

var _noise: NoiseSystem
var _deaths: DeathDirector


func _ground() -> void:
	var ground: StaticBody3D = add_child_autofree(StaticBody3D.new())
	ground.collision_layer = 1
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(200.0, 1.0, 200.0)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5


func _form_on_holder(stage: int) -> ZorkaForm:
	var holder: Node3D = add_child_autofree(Node3D.new())
	var form: ZorkaForm = ZorkaForm.new()
	holder.add_child(form)
	form.setup(stage)
	return form


## A real cow and a real player on open ground; the player starts far behind her.
func _arena() -> Array:
	_ground()
	_noise = add_child_autofree(NoiseSystem.new())
	_deaths = add_child_autofree(DeathDirector.new())
	var zorka: Zorka = Zorka.new()
	zorka.position = Vector3(0.0, 0.05, 0.0)
	add_child_autofree(zorka)
	var player: Player = PLAYER.instantiate()
	player.name = "1"
	player.position = Vector3(0.0, 0.05, 60.0)
	add_child_autofree(player)
	await wait_physics_frames(3)
	return [zorka, player]


func _player(peer: int, at: Vector3) -> Player:
	var player: Player = PLAYER.instantiate()
	player.name = str(peer)
	player.position = at
	add_child_autofree(player)
	return player


func _reveal(mesh: MeshInstance3D) -> float:
	var material: ShaderMaterial = mesh.get_surface_override_material(0) as ShaderMaterial
	return float(material.get_shader_parameter(&"reveal"))


# ---- the rules and the timeline ---------------------------------------------------------------------

func test_she_decays_at_ten_metres_only_while_hunting() -> void:
	assert_eq(ZorkaCombat.TRANSFORM_RANGE, 10.0)
	assert_true(ZorkaCombat.should_transform(true, 10.0))
	assert_true(ZorkaCombat.should_transform(true, 3.0))
	assert_false(ZorkaCombat.should_transform(true, 10.5), "too far")
	assert_false(ZorkaCombat.should_transform(false, 3.0), "a cow that only walks past does not change")


func test_she_regenerates_only_after_four_seconds_alone_and_never_while_hunting() -> void:
	assert_eq(ZorkaCombat.REGEN_RADIUS, 25.0)
	assert_eq(ZorkaCombat.REGEN_DELAY, 4.0)
	assert_true(ZorkaCombat.should_regenerate(false, 4.0))
	assert_false(ZorkaCombat.should_regenerate(false, 3.9))
	assert_false(ZorkaCombat.should_regenerate(true, 100.0), "never during a chase")
	assert_true(ZorkaCombat.should_keep_hunting(25.0), "after a kill, 25 m keeps her in the form")
	assert_false(ZorkaCombat.should_keep_hunting(25.5))


func test_only_the_cow_bodies_decay() -> void:
	assert_true(ZorkaCombat.allowed_for_stage(Stage.S0))
	assert_true(ZorkaCombat.allowed_for_stage(Stage.S1))
	assert_true(ZorkaCombat.allowed_for_stage(Stage.S2))
	assert_false(ZorkaCombat.allowed_for_stage(Stage.S3), "the spider is already a monster")
	assert_false(ZorkaCombat.allowed_for_stage(Stage.S4))


func test_the_timeline_runs_s0_s1_s2_s3_in_about_five_to_six_seconds() -> void:
	assert_between(ZorkaCombat.TOTAL, 5.0, 6.0)
	assert_almost_eq(ZorkaCombat.TOTAL / ZorkaCombat.REGEN_RATE, 4.0, 0.01, "the way back takes 4 s")
	assert_eq(ZorkaCombat.display_stage(0.0), Stage.S0)
	assert_eq(ZorkaCombat.display_stage(ZorkaCombat.TEAR_END), Stage.S1)
	assert_eq(ZorkaCombat.display_stage(ZorkaCombat.SKULL_END), Stage.S2)
	assert_eq(ZorkaCombat.display_stage(ZorkaCombat.LEGS_START), Stage.S3)
	assert_lt(ZorkaCombat.HEAD_DROP_AT, ZorkaCombat.SKULL_END, "the face falls before the skull is the whole head")
	assert_lt(ZorkaCombat.SETTLE_AT, ZorkaCombat.LEGS_START, "the scream is cut before the swap")
	assert_gt(ZorkaCombat.SETTLE_AT, ZorkaCombat.SCREAM_AT)
	assert_lt(ZorkaCombat.start_of(Stage.S0), ZorkaCombat.start_of(Stage.S1))
	assert_lt(ZorkaCombat.start_of(Stage.S1), ZorkaCombat.start_of(Stage.S2))
	assert_eq(ZorkaCombat.body_blend(0.0), [0, 1, 0.0])
	assert_eq(ZorkaCombat.body_blend(ZorkaCombat.TEAR_END), [0, 1, 1.0])
	assert_eq(ZorkaCombat.body_blend(ZorkaCombat.TOTAL), [1, 2, 1.0])


func test_the_tentacles_come_last() -> void:
	# Everything on the cow happens before the spider shows and its legs unfold.
	for mesh_name: String in ZorkaCombat.PART_IN:
		assert_lt(float(ZorkaCombat.PART_IN[mesh_name][1]), ZorkaCombat.LEGS_START, mesh_name)
	assert_eq(ZorkaCombat.spider_reveal(ZorkaCombat.SETTLE_AT), 0.0)
	assert_eq(ZorkaCombat.legs_clip_time(ZorkaCombat.LEGS_START), 0.0)
	assert_almost_eq(ZorkaCombat.legs_clip_time(ZorkaCombat.TOTAL), 3.6, 0.001, "the whole clip of the legs")
	assert_eq(ZorkaCombat.quadruped_reveal(ZorkaCombat.LEGS_START + ZorkaCombat.SWAP_SECONDS), 0.0)
	assert_eq(ZorkaCombat.spider_reveal(ZorkaCombat.LEGS_START + ZorkaCombat.SWAP_SECONDS), 1.0)
	assert_false(ZorkaCombat.is_still(ZorkaCombat.SETTLE_AT), "she keeps coming while the cow body decays")
	assert_true(ZorkaCombat.is_still(ZorkaCombat.LEGS_START + 0.5), "she stands while the legs unfold")
	assert_false(ZorkaCombat.is_still(ZorkaCombat.TOTAL), "and runs once they are out")


func test_no_hole_shows_through_her_while_the_hide_tears() -> void:
	# A wound is whole under its hide before the hide starts to dissolve.
	assert_lte(float(ZorkaCombat.PART_IN["zorka_wound_s1"][1]), float(ZorkaCombat.PART_OUT["zorka_hide_left"][0]))
	assert_lte(float(ZorkaCombat.PART_IN["zorka_wound_s2"][1]), float(ZorkaCombat.PART_OUT["zorka_hide_right"][0]))
	assert_eq(ZorkaCombat.part_reveal("zorka_hide_left", 0.0), 1.0)
	assert_eq(ZorkaCombat.part_reveal("zorka_hide_left", 1.2), 0.0)
	assert_eq(ZorkaCombat.part_reveal("zorka_skull_s2", 0.0), 0.0)
	assert_eq(ZorkaCombat.part_reveal("zorka_skull_s2", ZorkaCombat.HEAD_DROP_AT), 1.0, "the skull is there when the face falls")
	assert_eq(ZorkaCombat.part_reveal("zorka_body", 2.0), 1.0, "a part not listed always shows")
	assert_eq(ZorkaCombat.face_reveal_forward(ZorkaCombat.HEAD_DROP_AT - 0.01), 1.0)
	assert_eq(ZorkaCombat.face_reveal_forward(ZorkaCombat.HEAD_DROP_AT), 0.0, "the face goes at once (the prop has it)")
	assert_eq(ZorkaCombat.head_melt(ZorkaCombat.HEAD_DROP_AT), 1.0)
	assert_eq(ZorkaCombat.head_melt(ZorkaCombat.HEAD_DROP_AT - 0.4), 0.0)


func test_the_look_of_the_decay() -> void:
	assert_almost_eq(ZorkaCombat.eye_glow(0.0), 1.0, 0.001)
	assert_almost_eq(ZorkaCombat.eye_glow(ZorkaCombat.SKULL_END), ZorkaCombat.EYE_GLOW, 0.001)
	assert_eq(ZorkaCombat.shudder(0.0, 1.0), Vector3.ZERO, "no shiver at rest")
	assert_eq(ZorkaCombat.shudder(ZorkaCombat.TOTAL, 1.0), Vector3.ZERO, "none in the full form")
	assert_gt(ZorkaCombat.shudder(1.0, 0.031).length(), 0.0)


func test_the_combat_speed_is_the_old_chase_speed_for_every_team() -> void:
	for players: int in range(1, 5):
		assert_eq(DifficultyTable.for_players(players).combat_chase_speed, Zorka.CHASE_SPEED)


# ---- the body ---------------------------------------------------------------------------------------

func test_the_body_decays_forward_and_the_face_falls_once() -> void:
	var form: ZorkaForm = _form_on_holder(Stage.S0)
	watch_signals(form)
	await wait_frames(2)
	form.start_decay()
	assert_true(form.is_combat())
	assert_signal_emitted_with_parameters(form, "combat_started", [true])
	await wait_seconds(0.6)
	assert_between(form.decay_time, 0.4, 0.8, "the timeline runs in real seconds")
	assert_true(form.part("zorka_hide_left").visible, "the hide tears slowly, not at once")
	assert_lt(_reveal(form.part("zorka_hide_left")), 1.0)
	assert_eq(_reveal(form.part("zorka_wound_s1")), 1.0, "the wound is under it")
	# Jump close to the moment the face falls.
	form.set_decay(ZorkaCombat.HEAD_DROP_AT - 0.1, 1)
	await wait_seconds(0.3)
	assert_signal_emit_count(form, "face_fell", 1)
	assert_false(form.part("zorka_hide_face").visible, "the face is off her skull")
	assert_true(form.part("zorka_skull_s2").visible)
	form.set_decay(ZorkaCombat.LEGS_START - 0.05, 1)
	await wait_seconds(ZorkaCombat.TOTAL - ZorkaCombat.LEGS_START + 0.4)
	assert_true(form.is_in_tentacle_form())
	assert_signal_emitted_with_parameters(form, "combat_finished", [true])
	assert_signal_emit_count(form, "face_fell", 1, "once")
	var spider: Node3D = form.model_node()
	assert_true(spider.visible)
	assert_not_null(spider.find_child("zorka_spider_legs_s3", true, false), "the spider model with its legs")
	assert_false(form.is_busy(), "she may run now")


func test_regeneration_gives_back_the_plain_cow() -> void:
	var form: ZorkaForm = _form_on_holder(Stage.S0)
	await wait_frames(2)
	form.set_decay(ZorkaCombat.TOTAL, 0)
	watch_signals(form)
	assert_true(form.is_in_tentacle_form())
	form.start_regen()
	assert_true(form.is_regenerating())
	assert_true(form.is_busy(), "she stands while she heals")
	assert_signal_emitted_with_parameters(form, "combat_started", [false])
	await wait_seconds(ZorkaCombat.TOTAL / ZorkaCombat.REGEN_RATE + 0.3)
	assert_false(form.is_combat())
	assert_false(form.is_regenerating())
	assert_eq(form.decay_time, 0.0)
	assert_signal_emitted_with_parameters(form, "combat_finished", [false])
	assert_signal_not_emitted(form, "face_fell", "nothing falls on the way back")
	assert_true(form.part("zorka_hide_face").visible, "the face grew back")
	assert_true(form.part("zorka_hide_left").visible)
	assert_eq(_reveal(form.part("zorka_hide_left")), 1.0)
	assert_false(form.part("zorka_skull_s2").visible, "an S0 cow has no skull showing")
	assert_true(form.model_node().visible)
	assert_not_null(form.model_node().find_child("zorka_hide_left", true, false), "the cow model leads again")


func test_she_can_decay_again_after_regenerating() -> void:
	var form: ZorkaForm = _form_on_holder(Stage.S0)
	await wait_frames(2)
	form.set_decay(ZorkaCombat.TOTAL, 0)
	form.set_decay(0.0, 0)
	assert_false(form.is_combat())
	watch_signals(form)
	form.start_decay()
	assert_true(form.is_combat())
	form.set_decay(ZorkaCombat.HEAD_DROP_AT - 0.05, 1)
	await wait_seconds(0.2)
	assert_signal_emit_count(form, "face_fell", 1, "the face falls again the second time")


func test_a_body_that_starts_later_decays_from_its_own_stage() -> void:
	var form: ZorkaForm = _form_on_holder(Stage.S1)
	await wait_frames(2)
	assert_eq(form.decay_time, ZorkaCombat.start_of(Stage.S1))
	assert_false(form.is_combat(), "an S1 cow at rest is not decaying")
	form.set_decay(ZorkaCombat.TOTAL, 0)
	form.start_regen()
	await wait_seconds(ZorkaCombat.TOTAL / ZorkaCombat.REGEN_RATE + 0.3)
	assert_eq(form.decay_time, ZorkaCombat.start_of(Stage.S1), "she heals back to S1, not further")
	assert_false(form.is_combat())


func test_the_spider_never_decays_and_leaving_a_cow_stage_drops_it() -> void:
	var spider: ZorkaForm = _form_on_holder(Stage.S3)
	spider.start_decay()
	assert_false(spider.is_combat())
	spider.set_decay(3.0, 1)
	assert_false(spider.is_combat())
	var cow: ZorkaForm = _form_on_holder(Stage.S2)
	cow.set_decay(ZorkaCombat.TOTAL, 0)
	assert_true(cow.is_combat())
	cow.set_stage(Stage.S3, false)
	assert_false(cow.is_combat())
	await wait_frames(2)


func test_the_decay_uses_the_artists_textures_on_the_cow_body() -> void:
	var form: ZorkaForm = _form_on_holder(Stage.S0)
	await wait_frames(2)
	form.set_decay(2.4, 0)
	var material: ShaderMaterial = form.part("zorka_body").get_surface_override_material(0) as ShaderMaterial
	assert_not_null(material, "the body wears the decay shader")
	assert_eq(material.get_shader_parameter(&"albedo_tex"), ZorkaForm.body_texture(Stage.S1))
	assert_eq(material.get_shader_parameter(&"albedo_tex_b"), ZorkaForm.body_texture(Stage.S2))
	assert_between(float(material.get_shader_parameter(&"blend")), 0.4, 0.6, "half way from S1 to S2")


func test_reach_for_turns_the_front_legs_of_the_spider_to_the_target() -> void:
	var form: ZorkaForm = _form_on_holder(Stage.S0)
	await wait_frames(2)
	form.set_decay(ZorkaCombat.TOTAL, 0)
	var target: Node3D = add_child_autofree(Node3D.new())
	target.position = Vector3(1.5, 0.0, -2.5)
	await wait_frames(3)
	var skeleton: Skeleton3D = form.model_node().find_child("Skeleton3D", true, false) as Skeleton3D
	var root: int = skeleton.find_bone("spider_leg_1_upper.L")
	var claw: int = skeleton.find_bone("spider_leg_1_claw.L")
	assert_gt(root, -1)
	assert_gt(claw, -1)
	var misses: Array[float] = []
	# The modified pose exists only between the modifiers and the drawing: read it when the skeleton says it is done.
	skeleton.skeleton_updated.connect(func() -> void:
		var from: Vector3 = skeleton.global_transform * skeleton.get_bone_global_pose(root).origin
		var tip: Vector3 = skeleton.global_transform * skeleton.get_bone_global_pose(claw).origin
		var chest: Vector3 = target.global_position + Vector3.UP * ZorkaLegReach.CHEST_HEIGHT
		misses.append((tip - from).angle_to(chest - from)))
	await wait_frames(3)
	var before: float = misses.back()
	form.reach_for(target)
	assert_true(form.is_reaching())
	await wait_seconds(ZorkaLegReach.REACH_SECONDS + 0.2)
	assert_lt(misses.back(), 0.05, "the claw points at the chest (%.3f rad, %.3f before)" % [misses.back(), before])
	assert_gt(before, 0.2, "it did not already")
	form.retract()
	await wait_seconds(ZorkaLegReach.REACH_SECONDS + 0.2)
	assert_false(form.is_reaching())
	assert_gt(misses.back(), 0.2, "the leg went back to the clip")


# ---- the real Zorka -----------------------------------------------------------------------------------

func test_she_trots_while_she_decays_stands_for_the_legs_and_sprints_after() -> void:
	var pair: Array = await _arena()
	var zorka: Zorka = pair[0]
	assert_eq(zorka.hunt_speed(), Zorka.CHASE_SPEED, "the balance before the change is untouched")
	zorka.set_combat(true, true)
	assert_true(zorka.combat)
	assert_eq(zorka.hunt_speed(), zorka.trot_speed, "while the cow body decays she keeps coming at her trot")
	zorka.set_combat(true, false)
	assert_true(zorka.is_in_tentacle_form())
	assert_eq(zorka.hunt_speed(), zorka.difficulty.combat_chase_speed)
	zorka.difficulty.combat_chase_speed = 5.5
	assert_eq(zorka.hunt_speed(), 5.5, "the table number is the one the tentacle form uses")
	zorka.combat_enabled = false
	assert_eq(zorka.hunt_speed(), Zorka.CHASE_SPEED, "a cow that never changes keeps the old chase")


func test_a_hunt_within_ten_metres_starts_the_decay_and_she_keeps_coming() -> void:
	var pair: Array = await _arena()
	var zorka: Zorka = pair[0]
	var player: Player = pair[1]
	zorka.caught_player.connect(func(_p: Player, _d: Vector3) -> void: pass)
	zorka.rotation.y = PI
	var decaying: Array[float] = []
	var still: Array[float] = []
	var sprint: Array[float] = []
	var charged: bool = false
	# 4 m ahead: inside her reach to see, outside the charge range (5 to 14 m) and the catch (1.5 m).
	for tick: int in 700:
		player.global_position = zorka.global_position + (-zorka.global_basis.z) * 4.0 + Vector3.UP * 0.05
		await wait_physics_frames(1)
		if not zorka.combat:
			continue
		charged = charged or zorka.state in [Zorka.State.WINDUP, Zorka.State.CHARGE]
		var flat: float = Vector2(zorka.velocity.x, zorka.velocity.z).length()
		var t: float = zorka.form.decay_time
		if ZorkaCombat.is_still(t):
			still.append(flat)
		elif zorka.state == Zorka.State.CHASE and t < ZorkaCombat.LEGS_START - 0.1:
			decaying.append(flat)
		elif zorka.state == Zorka.State.CHASE and zorka.is_in_tentacle_form():
			sprint.append(flat)
	assert_true(zorka.combat, "within 10 m she began to decay")
	assert_false(charged, "no charge while she decays")
	assert_gt(decaying.size(), 20, "she chased while she decayed")
	assert_almost_eq(decaying.max(), zorka.trot_speed, 0.15)
	assert_gt(still.size(), 30, "she stood while the legs unfolded")
	# The first samples of the still window can carry the velocity of the tick before it began.
	assert_lt(still.slice(2).max(), 0.05)
	assert_gt(sprint.size(), 30, "and ran after")
	assert_almost_eq(sprint.max(), zorka.difficulty.combat_chase_speed, 0.15)


## She stood at the end of the clock and began to change anew at every step of a hunt: bones and groans without an end.
func test_once_changed_she_does_not_change_again_at_every_step() -> void:
	var pair: Array = await _arena()
	var zorka: Zorka = pair[0]
	var player: Player = pair[1]
	zorka.caught_player.connect(func(_p: Player, _d: Vector3) -> void: pass)
	zorka.rotation.y = PI
	zorka.set_combat(true, false)
	watch_signals(zorka.form)
	var hunted: int = 0
	for tick: int in 120:
		player.global_position = zorka.global_position + (-zorka.global_basis.z) * 4.0 + Vector3.UP * 0.05
		await wait_physics_frames(1)
		hunted += int(zorka.is_hunting())
	assert_gt(hunted, 30, "she was after them")
	assert_true(zorka.is_in_tentacle_form())
	assert_signal_not_emitted(zorka.form, "combat_finished", "she is what she is")


func test_the_face_falls_off_and_stays_on_the_ground() -> void:
	var pair: Array = await _arena()
	var zorka: Zorka = pair[0]
	var player: Player = pair[1]
	# Behind her and within 25 m: unseen, and she is never alone, so she keeps the form she has.
	player.global_position = Vector3(0.0, 0.05, -15.0)
	zorka.set_combat(true, true)
	zorka._set_decay_here(ZorkaCombat.HEAD_DROP_AT - 0.1, 1)
	await wait_until(func() -> bool: return zorka.fallen_face() != null, 1.0)
	var face: ZorkaHead = zorka.fallen_face()
	assert_not_null(face, "the face fell")
	assert_eq(face.get_parent(), zorka.get_parent(), "it lies in the world, not on her")
	assert_false(face.freeze, "the host lets it fall")
	var material: ShaderMaterial = (face.get_child(0) as MeshInstance3D).material_override as ShaderMaterial
	assert_eq(material.get_shader_parameter(&"albedo_tex"), ZorkaForm.body_texture(ZorkaCombat.FACE_STAGE), "her own fur")
	var start_y: float = face.global_position.y
	await wait_seconds(3.0)
	assert_true(zorka.is_in_tentacle_form())
	assert_eq(zorka.fallen_face(), face, "one face, and it stays")
	assert_lt(face.global_position.y, start_y - 0.5, "it dropped")
	assert_lt(face.global_position.y, 0.4, "it lies on the ground (%.2f)" % face.global_position.y)
	await wait_seconds(2.0)
	assert_true(is_instance_valid(face), "no timer takes it away")


func test_alone_for_four_seconds_she_regenerates_the_face_melts_and_she_can_decay_again() -> void:
	var pair: Array = await _arena()
	var zorka: Zorka = pair[0]
	var player: Player = pair[1]
	player.global_position = Vector3(0.0, 0.05, -15.0)
	zorka.set_combat(true, true)
	zorka._set_decay_here(ZorkaCombat.HEAD_DROP_AT - 0.05, 1)
	await wait_until(func() -> bool: return zorka.fallen_face() != null, 1.0)
	zorka.set_combat(true, false)
	assert_true(zorka.is_in_tentacle_form())
	player.global_position = Vector3(0.0, 0.05, -60.0)
	await wait_seconds(ZorkaCombat.REGEN_DELAY - 0.5)
	assert_false(zorka.is_regenerating(), "not before 4 s alone")
	await wait_until(func() -> bool: return zorka.is_regenerating(), 1.5)
	assert_true(zorka.is_regenerating())
	var melted: Array[float] = []
	var face: ZorkaHead = zorka.fallen_face()
	for frame: int in 400:
		await wait_frames(1)
		if not is_instance_valid(face) or not zorka.combat:
			break
		melted.append(face.melt())
	await wait_until(func() -> bool: return not zorka.combat, 5.0)
	assert_false(zorka.combat, "she healed")
	assert_false(zorka.is_in_tentacle_form())
	assert_eq(zorka.form_stage, Stage.S0)
	assert_eq(zorka.form.decay_time, 0.0)
	assert_null(zorka.fallen_face(), "the face on the ground is gone")
	assert_gt(melted.max(), 0.3, "it melted away first, it did not pop")
	# She can change again.
	zorka.caught_player.connect(func(_p: Player, _d: Vector3) -> void: pass)
	zorka.rotation.y = PI
	player.global_position = Vector3(0.0, 0.05, 9.0)
	await wait_until(func() -> bool: return zorka.combat, 3.0)
	assert_true(zorka.combat, "the next hunt starts it again")


func test_after_a_kill_she_keeps_the_form_and_hunts_anybody_within_25_metres() -> void:
	var pair: Array = await _arena()
	var zorka: Zorka = pair[0]
	var first: Player = pair[1]
	var second: Player = _player(2, Vector3(15.0, 0.05, 10.0))
	await wait_physics_frames(2)
	zorka.set_combat(true, false)
	first.global_position = Vector3(0.0, 0.05, 1.0)
	first.is_dead = true
	zorka._after_kill(first.global_position)
	assert_eq(zorka.state, Zorka.State.CHASE)
	assert_eq(zorka.selector.current, second.get_multiplayer_authority(), "the next one")
	assert_true(zorka.is_in_tentacle_form(), "she keeps the form")
	second.global_position = Vector3(40.0, 0.05, 10.0)
	zorka._after_kill(first.global_position)
	assert_eq(zorka.state, Zorka.State.SEARCH, "nobody near: she looks around (and regenerates later)")


func test_in_the_combat_form_she_stops_at_the_player_and_reports_it() -> void:
	var pair: Array = await _arena()
	var zorka: Zorka = pair[0]
	var player: Player = pair[1]
	var caught: Array = []
	zorka.caught_player.connect(func(who: Player, from: Vector3) -> void: caught.append([who, from]))
	zorka.rotation.y = PI
	player.global_position = Vector3(0.0, 0.05, 6.0)
	await wait_until(func() -> bool: return not caught.is_empty(), 8.0)
	assert_eq(caught.size(), 1, "caught once")
	assert_eq(caught[0][0], player)
	var from: Vector3 = caught[0][1]
	assert_almost_eq(from.length(), 1.0, 0.01)
	assert_lt(from.z, -0.5, "she came from the -z side of the player")
	assert_false(player.is_dead, "the kill is the kill scene's job")
	assert_eq(zorka.state, Zorka.State.HOLD)
	await wait_physics_frames(2)
	assert_lt(Vector2(zorka.velocity.x, zorka.velocity.z).length(), 0.05, "she stands at the player")
	zorka.release_hold()
	assert_ne(zorka.state, Zorka.State.HOLD)


func test_with_nobody_listening_the_old_kill_still_runs() -> void:
	var pair: Array = await _arena()
	var zorka: Zorka = pair[0]
	var player: Player = pair[1]
	watch_signals(zorka.form)
	zorka.rotation.y = PI
	player.global_position = Vector3(0.0, 0.05, 6.0)
	await wait_until(func() -> bool: return player.is_dead, 8.0)
	assert_signal_emitted_with_parameters(zorka.form, "combat_started", [true], 0)
	assert_true(player.is_dead)
	assert_eq(zorka.state, Zorka.State.SEARCH, "nobody else near: she searches, and heals once she has been alone")


func test_anything_that_ends_the_hold_lets_the_grab_go() -> void:
	var pair: Array = await _arena()
	var zorka: Zorka = pair[0]
	var player: Player = pair[1]
	var holding: Array[bool] = []
	zorka.caught_player.connect(func(_p: Player, _d: Vector3) -> void:
		zorka.reach_for(player)
		holding.append(zorka.state == Zorka.State.HOLD))
	zorka.rotation.y = PI
	player.global_position = Vector3(0.0, 0.05, 6.0)
	await wait_until(func() -> bool: return zorka.state == Zorka.State.HOLD, 8.0)
	assert_eq(holding, [true], "she is already holding when the kill scene hears of it")
	assert_true(zorka.form.is_reaching())
	zorka.on_stunned(1.0)
	assert_ne(zorka.state, Zorka.State.HOLD)
	assert_false(zorka.form.is_reaching(), "a flare made her let go")


func test_backstage_and_a_checkpoint_give_back_a_plain_cow_at_once() -> void:
	var pair: Array = await _arena()
	var zorka: Zorka = pair[0]
	zorka.set_combat(true, true)
	zorka._set_decay_here(ZorkaCombat.HEAD_DROP_AT - 0.05, 1)
	await wait_until(func() -> bool: return zorka.fallen_face() != null, 1.0)
	# Nobody sees her (the player is 60 m away), so she can leave at once.
	zorka.go_backstage(5.0)
	await wait_physics_frames(2)
	assert_false(zorka.combat)
	assert_eq(zorka.form.decay_time, 0.0)
	assert_null(zorka.fallen_face(), "no face left lying where she vanished")
	zorka._enter(Zorka.State.PATROL, 0.0)
	zorka.visible = true
	zorka.set_combat(true, false)
	zorka.set_state({"pos": [1.0, 0.05, 1.0], "yaw": 0.0, "state": "PATROL", "pause": 0.0, "form": 0})
	assert_false(zorka.combat)
	assert_eq(zorka.form.decay_time, 0.0)


func test_the_farmer_never_changes() -> void:
	_ground()
	var farmer: Farmer = Farmer.new()
	add_child_autofree(farmer)
	await wait_physics_frames(2)
	assert_false(farmer.takes_combat_form())
	farmer.set_combat(true, false)
	assert_false(farmer.combat)
	assert_eq(farmer.hunt_speed(), farmer.chase_speed)


func test_reach_for_on_the_host_shows_on_her_body() -> void:
	var pair: Array = await _arena()
	var zorka: Zorka = pair[0]
	var player: Player = pair[1]
	zorka.set_combat(true, false)
	zorka.reach_for(player)
	assert_true(zorka.form.is_reaching())
	assert_eq(zorka.form._leg_reach.target, player)
	zorka.retract()
	assert_false(zorka.form.is_reaching())
