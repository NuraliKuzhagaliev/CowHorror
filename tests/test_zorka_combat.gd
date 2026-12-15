extends GutTest
## Zorka's combat form (docs/ZORKA_FORMS.md, `ZorkaCombat`): the rules and the picture of the change, the red
## tentacles that walk from her real speed, and the real `Zorka` changing at 10 m, running at the table's speed,
## stopping at a caught player for the kill scene and changing back when everybody is 40 m away.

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


# ---- the rules ------------------------------------------------------------------------------------

func test_she_changes_at_ten_metres_only_while_hunting() -> void:
	assert_eq(ZorkaCombat.TRANSFORM_RANGE, 10.0)
	assert_true(ZorkaCombat.should_transform(true, 10.0))
	assert_true(ZorkaCombat.should_transform(true, 3.0))
	assert_false(ZorkaCombat.should_transform(true, 10.5), "too far")
	assert_false(ZorkaCombat.should_transform(false, 3.0), "a cow that only walks past does not change")


func test_she_changes_back_only_after_the_hunt_and_past_forty_metres() -> void:
	assert_eq(ZorkaCombat.REVERT_RANGE, 40.0)
	assert_true(ZorkaCombat.should_revert(false, 41.0))
	assert_false(ZorkaCombat.should_revert(false, 39.0), "somebody is still near")
	assert_false(ZorkaCombat.should_revert(true, 100.0), "never during a chase")


func test_only_the_cow_bodies_take_the_combat_form() -> void:
	assert_true(ZorkaCombat.allowed_for_stage(Stage.S0))
	assert_true(ZorkaCombat.allowed_for_stage(Stage.S1))
	assert_true(ZorkaCombat.allowed_for_stage(Stage.S2))
	assert_false(ZorkaCombat.allowed_for_stage(Stage.S3), "the spider is already a monster")
	assert_false(ZorkaCombat.allowed_for_stage(Stage.S4))


func test_the_change_lasts_one_to_one_and_a_half_seconds() -> void:
	assert_between(ZorkaCombat.TRANSFORM_SECONDS, 1.0, 1.5)
	assert_between(ZorkaCombat.REVERT_SECONDS, 0.5, 1.5)


func test_the_picture_of_the_change_starts_plain_and_ends_full() -> void:
	assert_eq(ZorkaCombat.lift(0.0), 0.0)
	assert_almost_eq(ZorkaCombat.lift(1.0), ZorkaCombat.LIFT, 0.001)
	assert_almost_eq(ZorkaCombat.swell(0.0), 1.0, 0.001)
	assert_almost_eq(ZorkaCombat.swell(1.0), 1.0 + ZorkaCombat.SWELL, 0.001)
	assert_gt(ZorkaCombat.swell(0.12), ZorkaCombat.swell(1.0), "it throbs bigger than it stays")
	assert_eq(ZorkaCombat.shudder(1.0, 3.0), Vector3.ZERO, "no shaking in the full form")
	assert_gt(ZorkaCombat.shudder(0.25, 0.031).length(), 0.0)
	assert_almost_eq(ZorkaCombat.eye_glow(0.35), 1.0, 0.001, "the eyes glow first")
	assert_eq(ZorkaCombat.extend(0.1, 0, 10), 0.0, "no tentacle before they burst")
	for index: int in 10:
		assert_almost_eq(ZorkaCombat.extend(1.0, index, 10), 1.0, 0.001)
	assert_gt(ZorkaCombat.extend(0.5, 0, 10), ZorkaCombat.extend(0.5, 9, 10), "they come out in a ripple")
	assert_eq(ZorkaCombat.plant(0.5), 0.0, "flailing in the air first")
	assert_almost_eq(ZorkaCombat.plant(1.0), 1.0, 0.001)
	assert_almost_eq(ZorkaCombat.leg_fold(1.0), 1.0, 0.001)


func test_the_combat_speed_is_the_old_chase_speed_for_every_team() -> void:
	for players: int in range(1, 5):
		assert_eq(DifficultyTable.for_players(players).combat_chase_speed, Zorka.CHASE_SPEED)


func test_the_walking_groups_alternate_diagonally() -> void:
	assert_ne(ZorkaTentacles.group_of(0), ZorkaTentacles.group_of(1), "neighbours on one side")
	assert_ne(ZorkaTentacles.group_of(0), ZorkaTentacles.group_of(4), "the same place on the two sides")
	assert_eq(ZorkaTentacles.group_of(0), ZorkaTentacles.group_of(5), "diagonal")
	assert_true(ZorkaTentacles.is_reacher(0) and ZorkaTentacles.is_reacher(4))
	assert_true(ZorkaTentacles.is_reacher(ZorkaTentacles.WALKERS))
	assert_false(ZorkaTentacles.is_reacher(2))


# ---- the body ---------------------------------------------------------------------------------------

func test_the_body_changes_over_the_set_time_and_back() -> void:
	var form: ZorkaForm = _form_on_holder(Stage.S0)
	watch_signals(form)
	await wait_frames(2)
	assert_false(form.tentacles.get_node("TentacleMesh").visible, "no tentacles on a cow")
	form.set_combat(true)
	assert_true(form.is_combat())
	assert_signal_emitted_with_parameters(form, "combat_started", [true])
	assert_eq(form.current_clip, "scream", "she screams as she changes")
	await wait_seconds(ZorkaCombat.TRANSFORM_SECONDS * 0.5)
	assert_between(form.combat_progress, 0.3, 0.75)
	await wait_seconds(ZorkaCombat.TRANSFORM_SECONDS * 0.5 + 0.2)
	assert_eq(form.combat_progress, 1.0)
	assert_signal_emitted_with_parameters(form, "combat_finished", [true])
	assert_true(form.tentacles.get_node("TentacleMesh").visible)
	assert_almost_eq(form.model_node().position.y, ZorkaCombat.LIFT, 0.01, "the tentacles lift her")
	var mesh: ArrayMesh = (form.tentacles.get_node("TentacleMesh") as MeshInstance3D).mesh as ArrayMesh
	assert_eq(mesh.get_surface_count(), 1, "one mesh for all ten tentacles")
	var triangles: int = (mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	assert_between(triangles, 900, 1400, "low poly: %d triangles" % triangles)
	form.set_combat(false)
	await wait_seconds(ZorkaCombat.REVERT_SECONDS + 0.2)
	assert_eq(form.combat_progress, 0.0)
	assert_almost_eq(form.model_node().position.y, 0.0, 0.001)
	await wait_frames(2)
	assert_false(form.tentacles.get_node("TentacleMesh").visible)


func test_the_tentacles_are_red() -> void:
	var form: ZorkaForm = _form_on_holder(Stage.S1)
	form.set_combat(true, false)
	await wait_frames(3)
	var mesh: ArrayMesh = (form.tentacles.get_node("TentacleMesh") as MeshInstance3D).mesh as ArrayMesh
	var colors: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	for colour: Color in colors:
		assert_gt(colour.r, colour.g * 3.0)
		assert_gt(colour.r, colour.b * 3.0)
	assert_eq(ZorkaCombat.GLOW_COLOR.g < 0.2 and ZorkaCombat.GLOW_COLOR.r > 0.9, true, "the eyes glow red")


func test_the_legs_fold_and_the_eyes_glow_in_the_full_form() -> void:
	var form: ZorkaForm = _form_on_holder(Stage.S0)
	form.set_combat(true, false)
	await wait_frames(3)
	var skeleton: Skeleton3D = form.model_node().find_child("Skeleton3D", true, false) as Skeleton3D
	var hoof: int = skeleton.find_bone("leg_front_hoof.L")
	var seen: Array[float] = []
	# The modified pose exists only between the modifiers and the drawing: read it when the skeleton says it is done.
	skeleton.skeleton_updated.connect(func() -> void: seen.append(skeleton.get_bone_global_pose(hoof).origin.y))
	await wait_frames(3)
	assert_false(seen.is_empty())
	assert_gt(seen.back(), 0.45, "the hoof is folded up under the belly (%.2f)" % seen.back())
	var eyes: Array[Node] = form.model_node().find_children("GlowEye*", "MeshInstance3D", true, false)
	assert_eq(eyes.size(), 2)
	for eye: Node in eyes:
		assert_true((eye as MeshInstance3D).visible)


func test_the_spider_never_takes_the_form_and_leaving_a_cow_stage_drops_it() -> void:
	var spider: ZorkaForm = _form_on_holder(Stage.S3)
	spider.set_combat(true)
	assert_false(spider.is_combat())
	var cow: ZorkaForm = _form_on_holder(Stage.S2)
	cow.set_combat(true, false)
	cow.set_stage(Stage.S3, false)
	assert_false(cow.is_combat())
	assert_eq(cow.combat_progress, 0.0)


func test_the_tentacles_walk_with_her_real_speed() -> void:
	_ground()
	var form: ZorkaForm = _form_on_holder(Stage.S0)
	var holder: Node3D = form.get_parent()
	form.set_combat(true, false)
	await wait_frames(3)
	var touches: Array[int] = []
	form.stride.connect(func(group: int) -> void: touches.append(group))
	var steps_before: int = form.tentacles.steps_done
	for frame: int in 120:
		holder.position.z -= Zorka.CHASE_SPEED / 60.0
		await wait_frames(1)
	var steps: int = form.tentacles.steps_done - steps_before
	assert_gt(steps, 12, "the tips keep stepping at a run (%d steps)" % steps)
	assert_true(0 in touches and 1 in touches, "both groups take turns")
	# A planted tip does not slide: frame after frame it stays where it touched the ground.
	var slid: float = 0.0
	for frame: int in 30:
		var before: PackedVector3Array = form.tentacles.tips.duplicate()
		var planted_before: Array[bool] = []
		for index: int in ZorkaTentacles.WALKERS:
			planted_before.append(form.tentacles.is_planted(index))
		holder.position.z -= Zorka.CHASE_SPEED / 60.0
		await wait_frames(1)
		for index: int in ZorkaTentacles.WALKERS:
			if planted_before[index] and form.tentacles.is_planted(index):
				slid = maxf(slid, form.tentacles.tips[index].distance_to(before[index]))
	assert_lt(slid, 0.001, "planted tips stay put (%.4f m)" % slid)
	for index: int in ZorkaTentacles.WALKERS:
		var tip: Vector3 = form.tentacles.tips[index]
		assert_lt(absf(tip.z - holder.position.z), 3.2, "tip %d keeps up with the body" % index)
		assert_lt(tip.y, ZorkaTentacles.STEP_HEIGHT + 0.2, "tip %d is on or near the ground" % index)
	# Standing still, every tip settles on the ground.
	await wait_seconds(0.8)
	var planted: int = 0
	for index: int in ZorkaTentacles.WALKERS:
		if form.tentacles.tips[index].y < 0.08:
			planted += 1
	assert_eq(planted, ZorkaTentacles.WALKERS)


func test_reach_for_sends_the_front_tentacles_and_whips_to_the_target() -> void:
	var form: ZorkaForm = _form_on_holder(Stage.S0)
	form.set_combat(true, false)
	var target: Node3D = add_child_autofree(Node3D.new())
	target.position = Vector3(0.0, 0.0, -2.2)
	await wait_frames(3)
	form.reach_for(target)
	await wait_seconds(ZorkaTentacles.REACH_SECONDS + 0.2)
	var chest: Vector3 = target.global_position + Vector3.UP * 1.1
	for index: int in [0, 4, ZorkaTentacles.WALKERS, ZorkaTentacles.WALKERS + 1]:
		assert_lt(form.tentacles.tips[index].distance_to(chest), 0.7, "tentacle %d grabs" % index)
	assert_gt(form.tentacles.tips[2].distance_to(chest), 0.8, "the others keep walking")
	form.retract()
	await wait_seconds(ZorkaTentacles.REACH_SECONDS + 0.4)
	assert_false(form.tentacles.is_reaching())
	assert_gt(form.tentacles.tips[ZorkaTentacles.WALKERS].distance_to(chest), 0.7, "the whip let go")


# ---- the real Zorka -----------------------------------------------------------------------------------

func test_the_cow_keeps_her_old_chase_and_the_combat_form_takes_the_table_speed() -> void:
	var pair: Array = await _arena()
	var zorka: Zorka = pair[0]
	assert_eq(zorka.hunt_speed(), Zorka.CHASE_SPEED, "the balance before the change is untouched")
	zorka.set_combat(true, false)
	assert_eq(zorka.hunt_speed(), zorka.difficulty.combat_chase_speed)
	zorka.difficulty.combat_chase_speed = 5.5
	assert_eq(zorka.hunt_speed(), 5.5, "the table number is the one the combat form uses")
	zorka.combat_enabled = false
	assert_eq(zorka.hunt_speed(), Zorka.CHASE_SPEED, "a cow that never changes keeps the old chase")


func test_a_hunt_that_comes_within_ten_metres_changes_her_and_she_runs_on_the_tentacles() -> void:
	var pair: Array = await _arena()
	var zorka: Zorka = pair[0]
	var player: Player = pair[1]
	zorka.caught_player.connect(func(_p: Player, _d: Vector3) -> void: pass)
	zorka.rotation.y = PI
	player.global_position = Vector3(0.0, 0.05, 9.0)
	await wait_seconds(2.0)
	assert_true(zorka.is_hunting() or player.is_dead, "she saw the player")
	assert_true(zorka.combat, "within 10 m she changed")
	assert_true(zorka.form.is_combat())
	# Keep the player out of reach in front of her: she should run at the table's chase speed.
	var speeds: Array[float] = []
	# 4 m ahead: inside her reach to see, outside the charge range (5 to 14 m) and the catch (1.5 m).
	# A charge that began earlier ends first (2.5 s run, 2 s recovery).
	for tick: int in 420:
		player.global_position = zorka.global_position + (-zorka.global_basis.z) * 4.0 + Vector3.UP * 0.05
		await wait_physics_frames(1)
		if zorka.state == Zorka.State.CHASE:
			speeds.append(Vector2(zorka.velocity.x, zorka.velocity.z).length())
	assert_gt(speeds.size(), 30, "she chased (a charge is its own, older speed)")
	assert_almost_eq(speeds.max(), zorka.difficulty.combat_chase_speed, 0.15)


func test_in_the_combat_form_she_stops_at_the_player_and_reports_it() -> void:
	var pair: Array = await _arena()
	var zorka: Zorka = pair[0]
	var player: Player = pair[1]
	var caught: Array = []
	zorka.caught_player.connect(func(who: Player, from: Vector3) -> void: caught.append([who, from]))
	zorka.rotation.y = PI
	player.global_position = Vector3(0.0, 0.05, 6.0)
	await wait_seconds(5.0)
	assert_eq(caught.size(), 1, "caught once")
	assert_eq(caught[0][0], player)
	var from: Vector3 = caught[0][1]
	assert_almost_eq(from.length(), 1.0, 0.01)
	assert_lt(from.z, -0.5, "she came from the -z side of the player")
	assert_false(player.is_dead, "the kill is the kill scene's job")
	assert_eq(zorka.state, Zorka.State.HOLD)
	assert_lt(Vector2(zorka.velocity.x, zorka.velocity.z).length(), 0.05, "she stands at the player")
	zorka.release_hold()
	assert_eq(zorka.state, Zorka.State.SEARCH)


func test_with_nobody_listening_the_old_kill_still_runs() -> void:
	var pair: Array = await _arena()
	var zorka: Zorka = pair[0]
	var player: Player = pair[1]
	watch_signals(zorka.form)
	zorka.rotation.y = PI
	player.global_position = Vector3(0.0, 0.05, 6.0)
	await wait_seconds(5.0)
	assert_signal_emitted_with_parameters(zorka.form, "combat_started", [true], 0)
	assert_true(player.is_dead)
	assert_false(zorka.combat, "nobody alive near her: she is a cow again")


func test_anything_that_ends_the_hold_lets_the_grab_go() -> void:
	var pair: Array = await _arena()
	var zorka: Zorka = pair[0]
	var player: Player = pair[1]
	var released: Array[bool] = []
	zorka.caught_player.connect(func(_p: Player, _d: Vector3) -> void:
		zorka.reach_for(player)
		released.append(zorka.state == Zorka.State.HOLD))
	zorka.rotation.y = PI
	player.global_position = Vector3(0.0, 0.05, 6.0)
	await wait_until(func() -> bool: return zorka.state == Zorka.State.HOLD, 6.0)
	assert_eq(released, [true], "she is already holding when the kill scene hears of it")
	assert_true(zorka.form.tentacles.is_reaching())
	zorka.on_stunned(1.0)
	assert_ne(zorka.state, Zorka.State.HOLD)
	assert_false(zorka.form.tentacles.is_reaching(), "a flare made her let go")


func test_she_changes_back_when_the_hunt_is_over_and_everybody_is_far() -> void:
	var pair: Array = await _arena()
	var zorka: Zorka = pair[0]
	var player: Player = pair[1]
	zorka.set_combat(true, false)
	player.global_position = Vector3(0.0, 0.05, 30.0)
	await wait_physics_frames(5)
	assert_true(zorka.combat, "30 m is not far enough")
	player.global_position = Vector3(0.0, 0.05, 45.0)
	await wait_physics_frames(3)
	assert_false(zorka.combat)
	assert_true(zorka.form.is_changing(), "the change back is shown")
	await wait_seconds(ZorkaCombat.REVERT_SECONDS + 0.1)
	assert_eq(zorka.form.combat_progress, 0.0)


func test_backstage_and_a_checkpoint_give_back_a_plain_cow_at_once() -> void:
	var pair: Array = await _arena()
	var zorka: Zorka = pair[0]
	zorka.set_combat(true, false)
	zorka.go_backstage(5.0)
	await wait_physics_frames(2)
	assert_false(zorka.combat)
	assert_eq(zorka.form.combat_progress, 0.0)
	zorka._enter(Zorka.State.PATROL, 0.0)
	zorka.visible = true
	zorka.set_combat(true, false)
	zorka.set_state({"pos": [1.0, 0.05, 1.0], "yaw": 0.0, "state": "PATROL", "pause": 0.0, "form": 0})
	assert_false(zorka.combat)
	assert_eq(zorka.form.combat_progress, 0.0)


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
	assert_true(zorka.form.tentacles.is_reaching())
	assert_eq(zorka.form.tentacles.reach_target, player)
	zorka.retract()
	assert_false(zorka.form.tentacles.is_reaching())
