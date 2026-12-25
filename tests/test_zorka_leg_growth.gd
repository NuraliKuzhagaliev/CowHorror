extends GutTest
## Stage 3.5 (owner, 2026-12-22): the tentacle form as it is, with her four red flesh legs 5 m long; back to her own legs
## when asked; on every peer when the host asks.


func _form_in_tentacles() -> ZorkaForm:
	var form: ZorkaForm = ZorkaForm.new()
	add_child_autofree(form)
	form.setup(ZorkaClips.Stage.S0)
	form.set_decay(ZorkaCombat.TOTAL, 0)
	return form


## Root to the tip of the claw of each flesh leg as the skin is drawn this frame (metres, in the world): measured when
## the skeleton has its final pose (the modifiers' work is undone after it).
func _leg_lengths(form: ZorkaForm) -> Array[float]:
	var skeleton: Skeleton3D = form.find_child("LegGrowth", true, false).get_parent() as Skeleton3D
	var out: Array[float] = []
	skeleton.skeleton_updated.connect(func() -> void: out.assign(_measure(skeleton)), CONNECT_ONE_SHOT)
	await wait_process_frames(2)
	return out


func _measure(skeleton: Skeleton3D) -> Array[float]:
	var out: Array[float] = []
	for leg: Array in ZorkaLegGrowth.LEGS:
		var root: Transform3D = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(str(leg[0])))
		var middle: Transform3D = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(str(leg[1])))
		var claw: Transform3D = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(str(leg[2])))
		var claw_scale: float = claw.basis.get_scale().x
		out.append(root.origin.distance_to(middle.origin) + middle.origin.distance_to(claw.origin) + ZorkaLegGrowth.CLAW_LENGTH * claw_scale)
	return out


func test_her_own_legs_are_much_shorter_than_five_metres() -> void:
	var form: ZorkaForm = _form_in_tentacles()
	var growth: ZorkaLegGrowth = form.find_child("LegGrowth", true, false) as ZorkaLegGrowth
	assert_not_null(growth, "the spider body carries the growth")
	for own: float in growth.own_lengths():
		assert_between(own, 2.0, 3.5)


func test_the_legs_grow_to_five_metres_and_shrink_back() -> void:
	var form: ZorkaForm = _form_in_tentacles()
	form.set_intent(ZorkaClips.Intent.MOVE)
	await wait_process_frames(2)
	var before: Array[float] = await _leg_lengths(form)
	form.set_leg_length(Zorka.GIANT_LEGS)
	await wait_seconds(ZorkaLegGrowth.GROW_SECONDS + 0.3)
	assert_almost_eq(form.leg_growth(), 1.0, 0.001)
	var grown_all: Array[float] = await _leg_lengths(form)
	for index: int in 4:
		var grown: float = grown_all[index]
		# The clip bends the leg, so the length along its bones is the measure, not the reach.
		assert_almost_eq(grown / before[index], ZorkaLegGrowth.factor_for(
			(form.find_child("LegGrowth", true, false) as ZorkaLegGrowth).own_lengths()[index], Zorka.GIANT_LEGS), 0.05, "leg %d" % index)
	await wait_seconds(0.5)
	var later: Array[float] = await _leg_lengths(form)
	assert_almost_eq(later[0], grown_all[0], 0.5, "the scale does not pile up frame after frame")
	assert_almost_eq(later[0], Zorka.GIANT_LEGS, 0.6, "about five metres along the bones")
	form.set_leg_length(0.0)
	await wait_seconds(ZorkaLegGrowth.GROW_SECONDS + 0.3)
	assert_almost_eq(form.leg_growth(), 0.0, 0.001, "her own legs again")


func test_the_host_gives_every_peer_the_long_legs() -> void:
	var cow: Zorka = Zorka.new()
	add_child_autofree(cow)
	await wait_physics_frames(1)
	cow.set_leg_length(Zorka.GIANT_LEGS)
	assert_eq(cow.leg_length, Zorka.GIANT_LEGS)
	assert_eq(cow.form.leg_length, Zorka.GIANT_LEGS)
	cow._apply_leg_length(-3.0)
	assert_eq(cow.leg_length, Zorka.GIANT_LEGS, "nonsense from the wire is ignored")


## Height over the ground of the tip of each claw as drawn this frame, and of her body.
func _heights(skeleton: Skeleton3D) -> Array[float]:
	var out: Array[float] = []
	for leg: Array in ZorkaLegGrowth.LEGS:
		var claw: Transform3D = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(str(leg[2])))
		out.append((claw.origin + claw.basis.y * ZorkaLegGrowth.CLAW_LENGTH).y)
	out.append((skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(str(ZorkaLegGrowth.LEGS[0][0])))).origin.y)
	return out


## The owner, 2026-12-25: she stands on the five metre legs, she does not wear them on her sides.
func test_she_stands_on_them_high_over_the_ground() -> void:
	var form: ZorkaForm = _form_in_tentacles()
	form.set_leg_length(Zorka.GIANT_LEGS, 0.1)
	await wait_seconds(ZorkaLegGrowth.STOOP_SECONDS + 0.3)
	var skeleton: Skeleton3D = form.find_child("LegGrowth", true, false).get_parent() as Skeleton3D
	var out: Array[float] = []
	skeleton.skeleton_updated.connect(func() -> void: out.assign(_heights(skeleton)), CONNECT_ONE_SHOT)
	await wait_process_frames(2)
	for leg: int in 4:
		assert_between(out[leg], -0.25, 0.35, "claw %d is on the ground" % leg)
	assert_almost_eq(out[4], Zorka.GIANT_LEGS * ZorkaLegGrowth.ROOT_HEIGHT, 0.5, "her body hangs four metres up")


func test_she_comes_down_to_whom_she_has_caught() -> void:
	var form: ZorkaForm = _form_in_tentacles()
	form.set_leg_length(Zorka.GIANT_LEGS, 0.1)
	await wait_seconds(ZorkaLegGrowth.STOOP_SECONDS + 0.3)
	var growth: ZorkaLegGrowth = form.find_child("LegGrowth", true, false) as ZorkaLegGrowth
	assert_gt(growth.lift(), 1.5)
	var pose: KillCowPose = KillCowPose.take(growth.get_skeleton())
	await wait_seconds(ZorkaLegGrowth.STOOP_SECONDS + 0.2)
	assert_almost_eq(growth.lift(), 0.0, 0.01)
	pose.detach()
	await wait_seconds(ZorkaLegGrowth.STOOP_SECONDS + 0.2)
	assert_gt(growth.lift(), 1.5, "and up again after the others")
