extends GutTest
## The end of chapter 2: the cow comes into the farm, kills the farmer, eats him and becomes S4
## (`FarmsteadScenes.COW_VS_FARMER`, `CowFarmerBeats`, `CowFarmerFight`).

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const GATE: Vector3 = Vector3(140.0, 0.0, -70.0)
const TRUCK: Vector3 = Vector3(160.0, 0.0, -70.0)

var _scenes_before: bool = false


func before_each() -> void:
	_scenes_before = CutscenePlayer.enabled
	FarmsteadScenes.register()


func after_each() -> void:
	CutscenePlayer.enabled = _scenes_before


func _scene() -> CutsceneScript:
	return CutsceneLibrary.build(FarmsteadScenes.COW_VS_FARMER, {"gate": GATE, "truck": TRUCK})


func test_the_scene_is_registered_takes_the_camera_and_can_be_skipped() -> void:
	var scene: CutsceneScript = _scene()
	assert_not_null(scene)
	assert_true(scene.takes_camera)
	assert_true(scene.skippable, "everybody holding the key may skip it")
	assert_between(scene.duration(), 25.0, 40.0, "short enough to sit through")


func test_every_peer_builds_the_same_scene_from_the_same_arguments() -> void:
	assert_eq(_scene().signature(), _scene().signature())


func test_the_real_farmer_and_cow_are_hidden_even_when_skipped() -> void:
	var hidden: Dictionary[String, bool] = {}
	for step: CutsceneStep in _scene().steps:
		if step.kind == CutsceneStep.WORLD and step.keep_on_skip and str(step.args["property"]) == "visible":
			hidden[str(step.args["node"])] = not bool(step.args["value"])
	assert_true(hidden.get(FarmsteadScenes.FARMER_NODE, false), "he is eaten")
	assert_true(hidden.get(FarmsteadScenes.COW_NODE, false), "the corn cow is not seen twice")


func test_it_ends_in_black_before_the_chapter_changes() -> void:
	var scene: CutsceneScript = _scene()
	var black_at: float = INF
	for step: CutsceneStep in scene.steps:
		if step.kind == CutsceneStep.FADE and is_equal_approx(float(step.args["alpha"]), 1.0):
			black_at = minf(black_at, step.end_time())
	assert_lt(black_at, scene.duration(), "black before it ends")
	assert_gt(black_at, CowFarmerBeats.NEW_BODY, "after she is in her new body")


func test_every_sound_of_the_scene_exists() -> void:
	var count: int = 0
	for step: CutsceneStep in _scene().steps:
		if step.kind != CutsceneStep.SOUND:
			continue
		var source: String = str(step.args["source"])
		count += 1
		if source.begins_with("res://"):
			assert_true(ResourceLoader.exists(source), source)
		else:
			assert_not_null(Sfx.stream(source), source)
	assert_gt(count, 20, "her steps, the blows, the gulps and the change are all heard")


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
	var fight: CowFarmerFight = add_child_autofree(CowFarmerFight.make({})) as CowFarmerFight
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


func test_the_end_of_the_chapter_plays_the_fight_and_the_farmer_stays_gone() -> void:
	CutscenePlayer.enabled = true
	add_child_autofree(NoiseSystem.new())
	add_child_autofree(DeathDirector.new())
	add_child_autofree(Notebook.new())
	var level: Node3D = add_child_autofree(LEVEL.instantiate())
	await wait_physics_frames(2)
	var story: FarmsteadStory = level.story as FarmsteadStory
	story._finish()
	var player: CutscenePlayer = CutscenePlayer.ensure(level)
	assert_true(player.is_running)
	assert_eq(player.scene_id, FarmsteadScenes.COW_VS_FARMER)
	await wait_process_frames(2)
	player.force_skip()
	await wait_process_frames(2)
	var farmer: FarmsteadFarmer = level.hunters.farmer
	assert_false(player.is_running)
	assert_false(farmer.visible, "eaten")
	assert_eq(farmer.process_mode, Node.PROCESS_MODE_DISABLED)
	assert_eq(level.hunters.cow.process_mode, Node.PROCESS_MODE_DISABLED, "the corn cow does not come back on the clients")
	assert_eq(story.phase, FarmsteadStory.Phase.DONE)
