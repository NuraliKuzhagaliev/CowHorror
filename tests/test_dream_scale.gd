extends GutTest
## The two scales of a dream (DreamScale): what lifts and lowers the hidden one, the rot of the place, when it is too late.

var _scale: DreamScale


func before_each() -> void:
	_scale = DreamScale.new()


func _wait_out(seconds: float) -> void:
	for tick: int in roundi(seconds * 10.0):
		_scale.advance(0.1)


func test_eight_marks_or_five_doors_are_the_whole_way() -> void:
	for mark: int in 7:
		_scale.reach(DreamScale.MARK)
	assert_false(_scale.is_out())
	_scale.reach(DreamScale.MARK)
	assert_true(_scale.is_out())
	_scale = DreamScale.new()
	for door: int in 5:
		assert_false(_scale.is_out())
		_scale.reach(DreamScale.DOOR)
	assert_true(_scale.is_out())


func test_it_sinks_faster_with_every_minute() -> void:
	_wait_out(59.0)
	assert_eq(_scale.value, 0.0, "all is clean: nothing is lost")
	_wait_out(61.0)
	assert_almost_eq(_scale.value, -30.0, 1.0)
	_wait_out(59.5)
	assert_almost_eq(_scale.value, -90.0, 1.5)
	_wait_out(3.0)
	assert_true(_scale.is_doomed(), "rotten through: a few seconds more")


func test_nobody_lives_long_in_a_rotten_dream_wherever_they_stand() -> void:
	_scale.known_for = DreamScale.ROT_SECONDS
	_scale.value = 95.0
	_scale.reach(DreamScale.MARK)
	assert_eq(_scale.value, 95.0, "a right mark helps no more")
	_wait_out(33.0)
	assert_true(_scale.is_doomed())


func test_a_right_mark_holds_it_for_a_while() -> void:
	_scale.known_for = 70.0
	_scale.reach(DreamScale.MARK)
	_wait_out(DreamScale.HOLDS)
	assert_almost_eq(_scale.value, DreamScale.MARK, 0.01)
	_wait_out(10.0)
	assert_almost_eq(_scale.value, DreamScale.MARK - 5.0, 0.1)


func test_a_fright_counts_once_in_six_seconds() -> void:
	assert_true(_scale.be_scared())
	assert_false(_scale.be_scared())
	assert_eq(_scale.value, -DreamScale.SCARE)
	_wait_out(DreamScale.SCARE_EVERY + 0.1)
	assert_true(_scale.be_scared())
	_wait_out(DreamScale.SCARE_EVERY + 0.1)
	_scale.fall_for_it()
	assert_false(_scale.be_scared(), "the scare of a false mark is in its price")
	assert_eq(_scale.value, -2.0 * DreamScale.SCARE - DreamScale.FALSE_MARK)


func test_there_is_no_way_back_from_the_bottom() -> void:
	for mark: int in 5:
		_scale.fall_for_it()
	assert_true(_scale.is_doomed())
	_scale.reach(DreamScale.MARK)
	assert_true(_scale.is_doomed())
	assert_false(_scale.is_out())


## Every so many seconds a mark, the false ones first.
func _walk(pace: float, mistakes: int) -> bool:
	_scale = DreamScale.new()
	while not _scale.is_over():
		_wait_out(pace)
		if mistakes > 0:
			mistakes -= 1
			_scale.fall_for_it()
		else:
			_scale.reach(DreamScale.MARK)
	return _scale.is_out()


func test_two_mistakes_are_forgiven_and_three_are_too_many() -> void:
	assert_true(_walk(11.0, 0))
	assert_true(_walk(11.0, 2))
	assert_false(_walk(11.5, 3))


func test_the_lower_the_more_often_it_frightens() -> void:
	assert_eq(DreamScale.scare_period(_scale.dread()), 20.0)
	_scale.value = 60.0
	assert_eq(DreamScale.scare_period(_scale.dread()), 20.0)
	_scale.value = -100.0
	assert_eq(DreamScale.scare_period(_scale.dread()), 6.0)


func test_the_place_rots_in_three_minutes_and_hardly_in_the_first() -> void:
	assert_eq(_scale.rot(), 0.0)
	var last: float = 0.0
	for second: int in 200:
		_scale.known_for = second
		assert_gte(_scale.rot(), last)
		last = _scale.rot()
	_scale.known_for = 59.0
	assert_lt(_scale.rot(), 0.06)
	_scale.known_for = 120.0
	assert_almost_eq(_scale.rot(), 0.5, 0.01)
	_scale.known_for = DreamScale.ROT_SECONDS
	assert_eq(_scale.rot(), 1.0)
