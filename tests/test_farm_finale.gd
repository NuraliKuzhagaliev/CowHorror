extends GutTest
## The end of chapter 2 on the track behind the gate (`FarmFinale`, `FarmFinaleShow`, `Storm`).

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _level: Node3D
var _player: Player
var _finale: FarmFinale
var _truck: PickupTruck


func before_each() -> void:
	add_child_autofree(NoiseSystem.new())
	add_child_autofree(DeathDirector.new())
	add_child_autofree(Notebook.new())
	_level = add_child_autofree(LEVEL.instantiate())
	_player = add_child_autofree(PLAYER.instantiate())
	_player.global_position = FarmPickup.AT + Vector3(0.0, 0.3, 2.2)
	await wait_physics_frames(3)
	_finale = _level.finale
	_truck = _level.pickup.vehicle
	_level.story.set_physics_process(false)
	_level.pickup._apply_uncovered()
	for step: FarmsteadRules.Step in FarmsteadRules.Step.values():
		_level.pickup._apply_step(step)
	_truck.occupants[0] = 1
	_player.vehicle = _truck
	_player.seat = 0
	_truck.set_engine(Vehicle.EngineState.RUNNING)


func _drive_to(mark: String) -> void:
	_truck.global_position = SteppeKit.marker(_level.farm, mark) + Vector3.UP * 0.4
	_truck.reset_physics_interpolation()


## Up to the bolt, without the seconds of it.
func _to_the_bolt() -> void:
	_drive_to("trigger_farm_exit")
	_truck.global_position.x += 1.0
	_finale.tick(0.1, true)
	_drive_to("marker_exit_stall")
	_finale.tick(0.1, true)
	_finale.show.clock = FarmFinaleShow.STRIKE - 0.05
	_finale.tick(60.0, true)


## She has the lantern and stands up with it.
func _with_the_light() -> void:
	_to_the_bolt()
	# Her last body is there from the bolt on: one frame of it first.
	await wait_seconds(0.3)
	_finale.show.clock = FarmFinaleShow.UPRIGHT_AGAIN - 0.1
	await wait_seconds(0.3)


func test_the_weather_turns_only_with_everybody_aboard_and_outside() -> void:
	_drive_to("marker_pickup")
	_finale.tick(0.1, true)
	assert_eq(_finale.stage, FarmFinale.Stage.NONE)
	_drive_to("marker_farmer_caught")
	_finale.tick(0.1, false)
	assert_eq(_finale.stage, FarmFinale.Stage.NONE, "somebody is still on the farm")
	_finale.tick(0.1, true)
	assert_eq(_finale.stage, FarmFinale.Stage.STORM)
	assert_true(_finale.storm.is_on)
	await wait_seconds(0.5)
	assert_gt(_finale.storm.power, 0.0)


func test_the_engine_dies_and_no_try_helps_until_she_stands_up() -> void:
	_drive_to("marker_farmer_caught")
	_finale.tick(0.1, true)
	_drive_to("marker_exit_stall")
	_finale.tick(0.1, true)
	assert_eq(_finale.stage, FarmFinale.Stage.STALL)
	assert_false(_level.hunters.farmer.is_active, "the one who runs up the track is the scene's")
	assert_not_null(_finale.show)
	await wait_seconds(VehicleRules.SPUTTER_SECONDS + 0.3)
	assert_eq(_truck.engine, Vehicle.EngineState.STALLED)
	for attempt: int in 3:
		_truck._begin_crank()
		_truck._finish_crank()
		assert_eq(_truck.engine, Vehicle.EngineState.OFF, "it only coughs")
	_finale._clock = FarmFinale.HE_COMES_AFTER + FarmFinaleShow.RUN_SECONDS + FarmFinaleShow.STRIKE
	_finale.tick(FarmFinaleShow.ENGINE_AFTER - 0.2, true)
	assert_eq(_finale.stage, FarmFinale.Stage.STALL, "not yet with the bolt: she has to take the light first")
	_finale.tick(0.3, true)
	assert_eq(_finale.stage, FarmFinale.Stage.GO)
	assert_eq(_truck.engine, Vehicle.EngineState.RUNNING, "at that very moment")


func test_he_is_torn_apart_and_she_stands_on_two_legs() -> void:
	_to_the_bolt()
	var show: FarmFinaleShow = _finale.show
	await wait_seconds(0.4)
	assert_eq(show.seen, [&"cow", &"torn", &"strike"] as Array[StringName])
	assert_false((show.get_node(^"Farmer") as Node3D).visible)
	assert_eq(show.form.stage, ZorkaClips.Stage.S4)
	for limb: FleshTentacle in show.legs + show.arms:
		assert_false(limb.visible, "nothing of the long limbs is left")
	var blood: MeshInstance3D = _level.farm.find_child("event_farmer_blood", true, false) as MeshInstance3D
	assert_true(blood.visible)
	_finale.reset()
	await wait_process_frames(2)
	assert_null(_finale.show)
	assert_false(blood.visible, "a checkpoint: it never happened")
	assert_false(_finale.storm.is_on)


func test_whoever_only_looks_is_dead_after_nine_seconds() -> void:
	watch_signals(_finale)
	_to_the_bolt()
	_finale.tick(FarmFinale.PATIENCE - 0.5, true)
	assert_eq(_finale.stage, FarmFinale.Stage.GO)
	_finale.tick(1.0, true)
	assert_eq(_finale.stage, FarmFinale.Stage.RUSH)
	await wait_seconds(FarmFinaleShow.RUSH_SECONDS + 0.3)
	assert_has(_finale.show.seen, &"face")
	assert_signal_not_emitted(_finale, "lost")
	_finale.tick(FarmFinale.SCARE_SECONDS, true)
	assert_signal_emit_count(_finale, "lost", 1)


func test_who_drives_on_gets_away() -> void:
	watch_signals(_finale)
	_to_the_bolt()
	_truck.speed = 6.0
	_finale.tick(FarmFinale.PATIENCE * 2.0, true)
	assert_eq(_finale.stage, FarmFinale.Stage.GO, "on the move nobody is late")
	_drive_to("marker_exit_end")
	_finale.tick(0.1, false)
	assert_signal_not_emitted(_finale, "driven_off", "not without everybody")
	_finale.tick(0.1, true)
	assert_signal_emit_count(_finale, "driven_off", 1)


func test_whoever_turns_back_to_her_does_not_wait() -> void:
	_to_the_bolt()
	_truck.speed = -4.0
	_truck.global_position = _finale.show.global_position + Vector3(3.0, 0.4, 0.0)
	_finale.tick(0.1, true)
	assert_eq(_finale.stage, FarmFinale.Stage.RUSH)


## He slows down, lifts the lantern and points at everybody who sits in the truck, one after the other.
func test_he_counts_them() -> void:
	_drive_to("marker_exit_stall")
	_truck.occupants[1] = 2
	_truck.occupants[4] = 3
	_finale._apply_stage(FarmFinale.Stage.STALL, FarmFinale.HE_COMES_AFTER + FarmFinaleShow.RUN_SECONDS + FarmFinaleShow.COUNTS_FROM - 0.3)
	var show: FarmFinaleShow = _finale.show
	assert_eq(show._heads().size(), 3)
	assert_false(show.counted_now().is_finite())
	await wait_until(func() -> bool: return show.clock > FarmFinaleShow.COUNTS_FROM + 0.3, 3.0)
	assert_eq(show.counted_now(), show._heads()[0])
	assert_gt(show.rig.show_light, 0.9, "the lantern is up")
	var farmer: Node3D = show.get_node(^"Farmer") as Node3D
	var from: Vector3 = farmer.to_global(show.rig.arm_root())
	assert_gt(from.direction_to(farmer.to_global(show.rig.wrist())).dot(from.direction_to(show._heads()[0])), 0.9, "his arm points there")
	show.clock = FarmFinaleShow.COUNTS_FROM + FarmFinaleShow.COUNT_SECONDS * 2.5
	assert_eq(show.counted_now(), show._heads()[2])
	show.clock = FarmFinaleShow.COUNTS_FROM + FarmFinaleShow.COUNT_SECONDS * 3.5
	assert_false(show.counted_now().is_finite(), "nobody is left")


func test_the_rain_stops_for_her() -> void:
	_drive_to("marker_exit_stall")
	_finale._apply_stage(FarmFinale.Stage.STALL, 0.0)
	_finale.show.clock = (FarmFinaleShow.LIFTED.y + FarmFinaleShow.TORN) / 2.0
	await wait_seconds(0.2)
	assert_lt(_finale.storm.hush_db, -20.0)
	assert_not_null(get_tree().get_first_node_in_group(RiversideAmbience.STILL))
	_finale.show.clock = FarmFinaleShow.STRIKE - 0.02
	await wait_seconds(0.2)
	assert_eq(_finale.storm.hush_db, 0.0, "with the bolt it falls again")
	assert_null(get_tree().get_first_node_in_group(RiversideAmbience.STILL))


## Held up he hangs over his lantern, before the fire of its oil, and nothing moves for two seconds.
func test_she_holds_him_up_over_his_lantern() -> void:
	_drive_to("marker_exit_stall")
	_finale._apply_stage(FarmFinale.Stage.STALL, 0.0)
	var show: FarmFinaleShow = _finale.show
	await wait_physics_frames(2)
	show.clock = 0.3
	await wait_seconds(0.8)
	show.clock = FarmFinaleShow.LIFTED.y + 0.2
	await wait_seconds(0.3)
	var farmer: Node3D = show.get_node(^"Farmer") as Node3D
	assert_true(farmer.visible and show.fire.visible)
	assert_gt(farmer.global_position.y - show.lantern_lies().y, 0.7, "off the ground")
	var before: Vector3 = farmer.global_position
	await wait_seconds(1.2)
	assert_lt(farmer.global_position.distance_to(before), 0.2)


func test_she_takes_his_lantern_and_it_follows_them() -> void:
	await _with_the_light()
	var show: FarmFinaleShow = _finale.show
	assert_has(show.seen, &"takes")
	assert_not_null(show.hand)
	assert_lt(show._lantern.global_position.distance_to(show.hand.palm), GiantRig.LANTERN_DROP + FarmFinaleShow.FROM_CLAWS + 0.1, "it hangs from her claws")
	var start: Vector3 = _truck.global_position
	var ahead: Vector3 = (start - show.global_position).normalized() * Vector3(1.0, 0.0, 1.0)
	_truck.set_physics_process(false)
	var nearest: float = INF
	for step: int in 300:
		_truck.global_position += ahead * 7.0 / 60.0
		await wait_physics_frames(1)
		if step > 120:
			nearest = minf(nearest, FarmFinale._flat(show.her_place(), _truck.global_position))
	assert_gte(nearest, FarmFinaleShow.NEAREST - 0.6, "never nearer")
	assert_lt(FarmFinale._flat(show.her_place(), _truck.global_position), FarmFinaleShow.FARTHEST + 0.6, "the light does not get smaller")
	assert_gt(show.her_place().distance_to(show.global_position), 5.0, "she walks")
	assert_has(show.seen, &"whistle_0")
	# The truck stands: from where she is she comes for them.
	var place: Vector3 = show.her_place()
	_finale.tick(FarmFinale.PATIENCE + 0.1, true)
	assert_eq(_finale.stage, FarmFinale.Stage.RUSH)
	assert_lt(show._rush_from.origin.distance_to(place), 1.0)


## Whoever sits in the cab leans to the rear window to see it, and is back in their seat when the engine catches.
func test_the_driver_leans_to_the_rear_window() -> void:
	_drive_to("marker_exit_stall")
	_player.vehicle = _truck
	_player.seat = 0
	_truck.occupants[0] = 1
	_finale._apply_stage(FarmFinale.Stage.STALL, 0.0)
	_finale.tick(FarmFinale.EYES[1].x + 0.1, true)
	await wait_seconds(1.0)
	var leant: Vector3 = _truck.global_basis.inverse() * _player.eyes_leant
	assert_gt(leant.x, 0.3, "to the middle of the cab")
	assert_gt(leant.z, 0.5, "and back to the window")
	_finale._apply_stage(FarmFinale.Stage.GO, 0.0)
	await wait_seconds(1.0)
	assert_eq(_player.eyes_leant, Vector3.ZERO)
	assert_eq(_finale._lean_of(_player).y, 0.0)
	_player.seat = 5
	assert_eq(_finale._lean_of(_player), Vector3.ZERO, "from the open bed one sees it as it is")


func test_what_they_say_at_the_end() -> void:
	watch_signals(_finale)
	_drive_to("marker_exit_stall")
	_finale._apply_stage(FarmFinale.Stage.STALL, 0.0)
	_finale.tick(FarmFinale.COUNTED_AT + 0.1, true)
	_finale.tick(0.1, true)
	assert_signal_emit_count(_finale, "wants_said", 1, "once")
	_finale._go(FarmFinale.Stage.GO)
	_truck.speed = 6.0
	_finale.tick(FarmFinale.LIGHT_SEEN_AT + 0.1, true)
	_finale.tick(FarmFinale.NOT_HIM_AT, true)
	assert_signal_emit_count(_finale, "wants_said", 3)
	for table: Array in [FarmTalks.COUNTS, FarmTalks.LANTERN, FarmTalks.NOT_HIM]:
		assert_ne(DialogueDirector.resolve(str(table[0][1]), 0, true), "")


## Over the black: the light and the tune, cut off in its middle; then the chapter is over.
func test_the_light_in_the_dark() -> void:
	var scene: CutsceneScript = FarmsteadScenes.to_village({})
	assert_almost_eq(scene.duration(), FarmsteadScenes.END, 0.01)
	assert_lt(DarkLantern.seconds(), FarmsteadScenes.END)
	var dark: DarkLantern = DarkLantern.begin(_level, 101)
	dark.clock = DarkLantern.TUNE_FROM - 0.05
	await wait_seconds(0.4)
	assert_true(dark._voice.playing)
	assert_gt(dark._glow.modulate.a, 0.2)
	dark.clock = DarkLantern.seconds()
	await wait_seconds(0.1)
	assert_false(is_instance_valid(dark))


## Hand and fear are not written over that black, and a checkpoint loaded after it gives them back.
func test_nothing_stays_over_the_black() -> void:
	var hud: Control = add_child_autofree((load("res://ui/hud/hud.tscn") as PackedScene).instantiate()) as Control
	var story: FarmsteadStory = _level.story
	story._go_dark()
	assert_false(hud.visible)
	story.set_state(story.get_state())
	assert_true(hud.visible)
	for child: Node in _level.get_children():
		if child is DarkLantern:
			child.free()


## The story ends the chapter with it: the flags go on, the screen goes black with the engine still heard.
func test_the_story_ends_when_they_are_away() -> void:
	var story: FarmsteadStory = _level.story
	story.phase = FarmsteadStory.Phase.ESCAPE
	_finale.driven_off.emit()
	assert_eq(story.phase, FarmsteadStory.Phase.DONE)


func test_the_beats_only_go_forward() -> void:
	var last: float = -INF
	var clock: float = float(FarmFinaleShow.BEATS[0][0])
	while clock < FarmFinaleShow.STRIKE + 3.0:
		var second: float = FarmFinaleShow.second(clock)
		assert_gte(second, last)
		last = second
		clock += 0.05


## The way on is open for the truck: driven by its own keys along the artist's points.
func test_the_track_can_be_driven_to_the_end() -> void:
	_to_the_bolt()
	# The seconds of the scene were skipped, and with them the last coughs of the engine.
	await wait_seconds(VehicleRules.SPUTTER_SECONDS + 0.2)
	_truck.set_engine(Vehicle.EngineState.RUNNING)
	var points: Array[Vector3] = []
	for mark: String in ["path_exit_after", "path_exit_02", "path_exit_03", "marker_exit_end"]:
		points.append(SteppeKit.marker(_level.farm, mark))
	var to: Vector3 = points[0] - _truck.global_position
	_truck.rotation.y = atan2(-to.x, -to.z)
	Input.action_press(&"move_forward")
	var spent: float = 0.0
	while not points.is_empty() and spent < 30.0:
		await wait_physics_frames(1)
		spent += 1.0 / 60.0
		var way: Vector3 = _truck.to_local(points[0])
		var off: float = atan2(-way.x, -way.z)
		for key: Array in [[&"move_left", off > 0.05], [&"move_right", off < -0.05]]:
			if key[1]:
				Input.action_press(key[0])
			else:
				Input.action_release(key[0])
		if Vector2(way.x, way.z).length() < 6.0:
			points.pop_front()
	for key: StringName in [&"move_forward", &"move_left", &"move_right"]:
		Input.action_release(key)
	assert_true(points.is_empty(), "stuck at %s before %s" % [_truck.global_position, points])
