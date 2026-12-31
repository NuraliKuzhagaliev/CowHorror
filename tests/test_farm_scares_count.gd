extends GutTest
## The count at the gate (docs/SCARES.md, S16): one more finger than there are people, the tarpaulin moves, she is there and gone again, her tag lies on the
## flat cloth; and nothing of the finale takes a moment longer for it.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _level: Node3D
var _player: Player
var _finale: FarmFinale
var _truck: PickupTruck
var _guest: BedGuest


func before_each() -> void:
	ScareDirector.forget_the_evening()
	add_child_autofree(NoiseSystem.new())
	add_child_autofree(DeathDirector.new())
	add_child_autofree(Notebook.new())
	_level = add_child_autofree(LEVEL.instantiate())
	_player = PLAYER.instantiate()
	add_child_autofree(_player)
	await wait_physics_frames(3)
	_finale = _level.finale
	_truck = _level.pickup.vehicle
	_guest = BedGuest.of(_truck)
	_level.story.set_physics_process(false)
	_truck.global_position = SteppeKit.marker(_level.farm, "marker_exit_stall") + Vector3.UP * 0.4
	_truck.occupants[0] = 1
	# She is drawn once behind the loading picture.
	await wait_until(func() -> bool: return _level.get_node_or_null(^"WarmUpAsel") == null, 3.0)


func _stalled() -> FarmFinaleShow:
	_finale._apply_stage(FarmFinale.Stage.STALL, FarmFinale.HE_COMES_AFTER + FarmFinaleShow.RUN_SECONDS + FarmFinaleShow.COUNTS_FROM - 0.2)
	return _finale.show


func test_something_lies_there_and_nobody_knows_what() -> void:
	assert_not_null(_guest)
	assert_eq(_guest.filled, 1.0)
	assert_false(_guest._tag.visible)
	assert_false(_guest.asel.visible)


func test_he_points_once_more_and_she_is_there() -> void:
	_truck.occupants[1] = 2
	_truck.occupants[4] = 3
	var show: FarmFinaleShow = _stalled()
	assert_almost_eq(show.counted_until(), FarmFinaleShow.COUNTS_FROM + 3.0 * FarmFinaleShow.COUNT_SECONDS, 0.001)
	assert_false(show.one_more().is_finite(), "first the three of them")
	assert_false(_guest.asel.visible)
	show.clock = show.counted_until() + 0.05
	assert_true(show.one_more().is_finite())
	assert_lt(show.one_more().distance_to(_guest.global_position), 0.5)
	assert_false(show.counted_now().is_finite(), "and that is none of them")
	show.clock = show.counted_until() + BedGuest.UP_AFTER + BedGuest.RISES_FOR + 0.05
	await wait_process_frames(2)
	assert_true(_guest.asel.visible)
	assert_gt(_guest.risen, 0.95)
	show.clock = BedGuest.DUCKS_AT + BedGuest.DUCKS_FOR + 0.05
	await wait_process_frames(2)
	assert_false(_guest.asel.visible, "the cow has him, and she is gone")
	assert_eq(_guest.filled, 1.0, "she still lies under it")
	show.clock = FarmFinaleShow.UPRIGHT_AGAIN + 0.1
	show.follow(BedGuest.GONE_AT + BedGuest.SINKS_FOR + 0.1)
	await wait_process_frames(2)
	assert_eq(_guest.filled, 0.0, "flat")
	assert_true(_guest._tag.visible)
	_finale.reset()
	await wait_process_frames(3)
	assert_eq(_guest.filled, 1.0, "a checkpoint: it never happened")
	assert_false(_guest._tag.visible)


func test_alone_and_with_a_full_truck_there_is_time_for_it() -> void:
	for seats: Array in [[0], [0, 1, 2, 3], [0, 4, 5, 6]]:
		_truck.occupants.fill(0)
		for seat: int in seats:
			_truck.occupants[seat] = seat + 1
		var show: FarmFinaleShow = _stalled()
		assert_lt(show.counted_until() + BedGuest.UP_AFTER + BedGuest.RISES_FOR, 0.0, "she is up before the cow comes")
		_finale.reset()
		await wait_process_frames(2)


func test_their_eyes_come_back_to_him() -> void:
	var show: FarmFinaleShow = _stalled()
	_finale._clock = FarmFinale.HE_COMES_AFTER + FarmFinaleShow.RUN_SECONDS + show.counted_until() + 0.2
	_finale._look_past_them()
	assert_true(_finale._done.has(&"eyes_past"))
	assert_false(_finale._done.has(&"eyes_again"))
	_finale._clock = FarmFinale.HE_COMES_AFTER + FarmFinaleShow.RUN_SECONDS + FarmFinale.BACK_ON_HIM + 0.05
	_finale._look_past_them()
	assert_true(_finale._done.has(&"eyes_again"))


## From wherever they sit her face is before them, and her eyes are on them.
func test_she_is_to_be_seen_from_every_seat() -> void:
	for seat: int in TruckLayout.SEAT_COUNT:
		_truck.occupants.fill(0)
		_truck.occupants[seat] = 1
		var show: FarmFinaleShow = _stalled()
		show.clock = show.counted_until() + BedGuest.UP_AFTER + BedGuest.RISES_FOR + 0.05
		await wait_process_frames(2)
		var face: Vector3 = _guest.asel.face_point()
		assert_lt(face.distance_to(_guest.face_for(seat)), 0.16, "seat %d: there the eyes are brought" % seat)
		if TruckLayout.is_bed(seat):
			var sits: Vector3 = _truck.to_global(TruckLayout.SEATS[seat])
			var gap: Vector3 = (sits - _guest.asel.global_position) * Vector3(1.0, 0.0, 1.0)
			assert_gt(gap.length(), 0.5, "seat %d: not in their face" % seat)
			assert_gt((-_guest.asel.global_basis.z).dot(gap.normalized()), 0.95, "seat %d: she looks at them" % seat)
		_finale.reset()
		await wait_process_frames(2)
