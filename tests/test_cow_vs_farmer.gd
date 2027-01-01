extends GutTest
## The figures of the fight between the cow and the farmer (`CowFarmerBeats`, `CowFarmerFight`); what of it the team sees
## at the end of chapter 2 is in test_farm_finale.gd.


func test_the_beats_ease_between_keys() -> void:
	var keys: Array = [[0.0, 0.0], [2.0, 10.0]]
	assert_almost_eq(CowFarmerBeats.number(keys, -1.0), 0.0, 0.001)
	assert_almost_eq(CowFarmerBeats.number(keys, 1.0), 5.0, 0.001)
	assert_almost_eq(CowFarmerBeats.number(keys, 3.0), 10.0, 0.001)


func test_she_walks_in_over_the_fence_and_stands_inside() -> void:
	assert_lt(CowFarmerBeats.cow_frame(0.0).origin.z, -10.0, "she starts outside, far off")
	assert_gt(CowFarmerBeats.cow_frame(CowFarmerBeats.FACE_OFF + 1.0).origin.z, 3.0, "and fights inside the yard")


func test_her_feet_stand_still_while_she_stands() -> void:
	for leg: int in CowFarmerBeats.FEET.size():
		var at: Vector3 = CowFarmerBeats.foot(leg, 19.0)
		assert_almost_eq(at.y, 0.0, 0.001, "on the ground")
		assert_almost_eq(at, CowFarmerBeats.foot(leg, 20.0), Vector3.ONE * 0.001, "not moving")


func test_her_steps_are_heard_only_while_she_walks() -> void:
	var steps: Array = CowFarmerBeats.touchdowns(CowFarmerBeats.FACE_OFF + 1.0)
	assert_gt(steps.size(), 8)
	for step: Array in steps:
		assert_gt(float(step[0]), CowFarmerBeats.APPROACH - 0.5, "nothing before she sets off")


func test_he_is_all_the_way_in_when_he_is_gone() -> void:
	assert_almost_eq(CowFarmerBeats.number(CowFarmerBeats.FARMER_SINK, CowFarmerBeats.GONE), CowFarmerBeats.SINK, 0.001)
	assert_almost_eq(CowFarmerBeats.number(CowFarmerBeats.FARMER_SINK, CowFarmerBeats.SWALLOW), 0.0, 0.001, "feet first")


func test_the_figures_end_with_her_in_her_last_body_and_him_gone() -> void:
	var fight: CowFarmerFight = add_child_autofree(CowFarmerFight.new()) as CowFarmerFight
	fight.set_process(false)
	var t: float = 0.0
	var cut_seen: bool = false
	while t < CowFarmerBeats.NEW_BODY + 1.0:
		fight.pose(t, 0.1)
		if t > 19.0 and t < 19.2:
			cut_seen = fight.get_node(^"Farmer").visible
		t += 0.1
	assert_true(cut_seen, "he is still seen half in her mouth")
	assert_eq(fight.form.stage, ZorkaClips.Stage.S4)
	assert_false(fight.get_node(^"Farmer").visible, "eaten")
	for limb: FleshTentacle in fight.legs + fight.arms:
		assert_false(limb.visible, "the flesh limbs went back into her")



## Cut once, worn by all of that length: six of them were sewn in one frame, just as he ran out after the truck.
func test_limbs_of_one_length_share_their_flesh() -> void:
	var limbs: Array[FleshTentacle] = []
	for length: float in [CowFarmerBeats.LEG_LENGTH, CowFarmerBeats.LEG_LENGTH, CowFarmerBeats.ARM_LENGTH]:
		limbs.append(add_child_autofree(FleshTentacle.create(length)) as FleshTentacle)
		limbs[-1].name = "Limb%d" % limbs.size()
	assert_eq(limbs[0]._mesh.mesh, limbs[1]._mesh.mesh)
	assert_ne(limbs[0]._mesh.mesh, limbs[2]._mesh.mesh)
	assert_gt(limbs[2].length, limbs[0].length)
	# Each lies where it is laid.
	limbs[0].lay([Vector3.ZERO, Vector3(0.0, 0.0, 20.0)])
	limbs[1].lay([Vector3.ZERO, Vector3(20.0, 0.0, 0.0)])
	assert_almost_eq(limbs[0].bone_at(limbs[0].bone_count() - 1).x, 0.0, 0.01)
	assert_gt(limbs[1].bone_at(limbs[1].bone_count() - 1).x, 19.0)
	assert_gte(limbs[0].length, CowFarmerBeats.LEG_LENGTH)
