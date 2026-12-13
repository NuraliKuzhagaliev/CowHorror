extends GutTest
## MA-10: escalation after escapes, capped per chapter, reset on a chapter change.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _noise: NoiseSystem
var _deaths: DeathDirector
var _zorka: Zorka
var _player: Player
var _director: MonsterDirector


func before_each() -> void:
	var ground: StaticBody3D = add_child_autofree(StaticBody3D.new())
	ground.collision_layer = 1
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(100.0, 1.0, 100.0)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	_noise = add_child_autofree(NoiseSystem.new())
	_deaths = add_child_autofree(DeathDirector.new())
	_zorka = Zorka.new()
	_zorka.position = Vector3(0.0, 0.05, 0.0)
	add_child_autofree(_zorka)
	_player = PLAYER.instantiate()
	_player.name = "1"
	_player.position = Vector3(0.0, 0.05, 40.0)
	add_child_autofree(_player)
	_director = add_child_autofree(MonsterDirector.new())
	await wait_physics_frames(3)


func _spot(kind: HideSpot.Kind, at: Vector3) -> HideSpot:
	var spot: HideSpot = HideSpot.new()
	spot.kind = kind
	var interactable: Interactable = Interactable.new()
	interactable.name = "Interactable"
	spot.add_child(interactable)
	spot.position = at
	add_child_autofree(spot)
	return spot


func _escape(count: int, at: Vector3) -> void:
	for i: int in count:
		_zorka.chase_lost.emit(1, at)


# ---- the tracker ----------------------------------------------------------------------------

func test_two_escapes_in_one_zone_escalate_it_and_other_zones_stay_calm() -> void:
	var tracker: EscalationTracker = EscalationTracker.new()
	tracker.record_escape("yard")
	assert_false(tracker.is_escalated("yard"))
	tracker.record_escape("yard")
	assert_true(tracker.is_escalated("yard"))
	assert_false(tracker.is_escalated("barn"))


func test_nothing_escalates_before_chapter_four() -> void:
	var tracker: EscalationTracker = EscalationTracker.new()
	tracker.reset(3)
	tracker.record_escape("z")
	tracker.record_escape("z")
	assert_false(tracker.is_escalated("z"))


func test_the_headbutts_and_weak_checks_are_capped_per_chapter() -> void:
	var tracker: EscalationTracker = EscalationTracker.new()
	tracker.record_escape("z")
	tracker.record_escape("z")
	for i: int in EscalationTracker.MAX_HEADBUTTS_PER_CHAPTER:
		assert_true(tracker.can_headbutt("z"))
		tracker.commit_headbutt()
	assert_false(tracker.can_headbutt("z"))
	for i: int in 3:
		assert_true(tracker.can_weak_check("z"))
		tracker.commit_weak_check()
	assert_false(tracker.can_weak_check("z"))
	assert_eq(tracker.weak_cue_checks_left(), 0)


func test_a_chapter_change_resets_everything() -> void:
	var tracker: EscalationTracker = EscalationTracker.new()
	tracker.record_escape("z")
	tracker.record_escape("z")
	tracker.commit_headbutt()
	tracker.reset(5)
	assert_eq(tracker.escapes_in("z"), 0)
	assert_eq(tracker.headbutts_used, 0)
	assert_eq(tracker.chapter, 5)


func test_weak_barriers_break_only_in_chapter_four_and_rams_only_in_chapter_five() -> void:
	var tracker: EscalationTracker = EscalationTracker.new()
	for chapter: int in [1, 2, 3, 4, 5]:
		tracker.reset(chapter)
		assert_eq(tracker.can_break_weak_barriers(), chapter == 4, "barrier in %d" % chapter)
		assert_eq(tracker.can_ram(), chapter == 5, "ram in %d" % chapter)


func test_zones_come_from_the_nearest_patrol_point_or_a_grid() -> void:
	var tracker: EscalationTracker = EscalationTracker.new()
	assert_eq(tracker.zone_of(get_tree(), Vector3(65.0, 0.0, -5.0)), "g2_-1")
	var point: Marker3D = Marker3D.new()
	point.position = Vector3(10.0, 0.0, 10.0)
	point.add_to_group(&"patrol_points")
	add_child_autofree(point)
	assert_eq(tracker.zone_of(get_tree(), Vector3(12.0, 0.0, 9.0)), "p10_10")
	tracker.zone_resolver = func(_at: Vector3) -> String: return "custom"
	assert_eq(tracker.zone_of(get_tree(), Vector3.ZERO), "custom")


# ---- the Director ---------------------------------------------------------------------------

func test_a_chase_that_gives_up_while_the_target_lives_is_an_escape() -> void:
	_zorka.selector.current = 1
	_zorka._enter(Zorka.State.CHASE, 0.0)
	_zorka._lost_for = _zorka.lose_seconds
	await wait_physics_frames(3)
	var zone: String = _director.escalation.zone_of(get_tree(), _player.global_position)
	assert_eq(_director.escalation.escapes_in(zone), 1)


func test_a_death_is_not_an_escape() -> void:
	_player.is_dead = true
	_zorka.selector.current = 1
	_zorka._enter(Zorka.State.CHASE, 0.0)
	_zorka._lost_for = _zorka.lose_seconds
	await wait_physics_frames(3)
	var zone: String = _director.escalation.zone_of(get_tree(), _player.global_position)
	assert_eq(_director.escalation.escapes_in(zone), 0)


func test_after_two_escapes_the_cow_headbutts_the_locker_she_saw_you_enter() -> void:
	var spot: HideSpot = _spot(HideSpot.Kind.LOCKER, Vector3(0.0, 0.0, -5.0))
	spot._apply_enter.rpc(1)
	await wait_physics_frames(4)
	await wait_seconds(HideController.ENTER_SECONDS + 0.1)
	assert_true(_player.hiding.was_seen_by(_zorka.get_instance_id()))
	_zorka.roll_override = 0.99
	_zorka.rotation.y = PI
	_zorka._enter(Zorka.State.SEARCH, 10.0)
	_zorka._last_known = _zorka.global_position
	await wait_physics_frames(3)
	assert_ne(_zorka.state, Zorka.State.CHECK_SPOT, "no escapes yet, and the roll misses")
	_escape(2, spot.global_position)
	await wait_physics_frames(2)
	assert_eq(_zorka.state, Zorka.State.CHECK_SPOT)
	assert_eq(_director.escalation.headbutts_used, 1)


func test_she_does_not_headbutt_a_spot_she_did_not_see_entered() -> void:
	var spot: HideSpot = _spot(HideSpot.Kind.LOCKER, Vector3(0.0, 0.0, 5.0))
	spot._apply_enter.rpc(1)
	_zorka.rotation.y = 0.0
	_zorka._enter(Zorka.State.SEARCH, 10.0)
	_escape(2, spot.global_position)
	await wait_physics_frames(3)
	assert_ne(_zorka.state, Zorka.State.CHECK_SPOT)


func test_a_chapter_change_from_the_story_resets_the_counters() -> void:
	var story: ChapterDirector = add_child_autofree(ChapterDirector.new())
	await wait_physics_frames(2)
	_escape(2, Vector3.ZERO)
	var zone: String = _director.escalation.zone_of(get_tree(), Vector3.ZERO)
	assert_eq(_director.escalation.escapes_in(zone), 2)
	story.chapter_changed.emit(5)
	assert_eq(_director.escalation.escapes_in(zone), 0)
	assert_true(MonsterDirector.rams_allowed())
	assert_false(MonsterDirector.weak_barriers_breakable())


func test_a_farmer_checks_one_weakly_cued_spot_per_search_after_escalation() -> void:
	var farmer: Farmer = Farmer.new()
	farmer.position = Vector3(0.0, 0.05, 0.0)
	add_child_autofree(farmer)
	await wait_physics_frames(2)
	farmer.roll_override = 0.0
	var spot: HideSpot = _spot(HideSpot.Kind.OTHER, Vector3(0.0, 0.0, 5.0))
	spot._apply_enter.rpc(1)
	await wait_seconds(HideController.ENTER_SECONDS + 0.1)
	_player.hiding.weak_cue = true
	farmer.rotation.y = 0.0
	farmer._enter(Zorka.State.SEARCH, 10.0)
	farmer._last_known = farmer.global_position
	await wait_physics_frames(3)
	assert_ne(farmer.state, Zorka.State.CHECK_SPOT, "a weak cue alone is not enough")
	_escape(2, spot.global_position)
	farmer._rolled_at.clear()
	farmer._enter(Zorka.State.SEARCH, 10.0)
	await wait_physics_frames(3)
	assert_eq(farmer.state, Zorka.State.CHECK_SPOT)
	assert_eq(_director.escalation.weak_checks_used, 1)
	assert_eq(_director.escalation.weak_cue_checks_left(), 2)
