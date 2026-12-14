extends GutTest
## Chapter 3 weak barriers (GDD 9.2 "Breakables", MA-10 hook): they break only in chapter 3, only in an
## escalated zone, only under a monster's push or charge, and the breakage is saved in checkpoints.

var _noise: NoiseSystem
var _director: MonsterDirector
var _chapters: ChapterDirector
var _cow: Zorka
var _barrier: WeakBarrier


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
	_chapters = add_child_autofree(ChapterDirector.new())
	_chapters.chapter = 3
	_director = add_child_autofree(MonsterDirector.new())
	_barrier = WeakBarrier.new()
	_barrier.size = Vector3(4.0, 2.0, 0.4)
	_barrier.position = Vector3(0.0, 1.0, -6.0)
	add_child_autofree(_barrier)
	# The cow stands 2 m in front of it, looking at it (-Z is forward).
	_cow = Zorka.new()
	_cow.position = Vector3(0.0, 0.05, -3.8)
	add_child_autofree(_cow)
	await wait_physics_frames(3)
	_director.escalation.reset(3)


func _escalate_zone() -> void:
	var zone: String = _director.escalation.zone_of(get_tree(), _barrier.global_position)
	_director.escalation.record_escape(zone)
	_director.escalation.record_escape(zone)


func test_a_calm_zone_keeps_the_barrier_whole() -> void:
	_cow._enter(Zorka.State.INVESTIGATE, 20.0)
	_cow._goal = Vector3(0.0, 0.0, -20.0)
	await wait_seconds(2.5)
	assert_false(_barrier.is_broken, "no escapes yet: the planks hold")


func test_an_escalated_zone_lets_the_cow_push_it_down_in_a_second_and_a_half() -> void:
	_escalate_zone()
	_cow._enter(Zorka.State.INVESTIGATE, 20.0)
	_cow._goal = Vector3(0.0, 0.0, -20.0)
	_cow.global_position = Vector3(0.0, 0.05, -4.2)
	watch_signals(_barrier)
	await wait_seconds(0.8)
	assert_false(_barrier.is_broken, "pushing takes 1.5 s")
	await wait_seconds(1.5)
	assert_true(_barrier.is_broken)
	assert_signal_emitted(_barrier, "broken_down")
	assert_eq(_barrier.collision_layer, 0, "a broken barrier no longer blocks")


func test_a_charge_breaks_it_at_once() -> void:
	_escalate_zone()
	_cow.global_position = Vector3(0.0, 0.05, -4.2)
	_cow._charge_direction = Vector3(0.0, 0.0, -1.0)
	_cow._enter(Zorka.State.CHARGE, 2.0)
	await wait_physics_frames(3)
	assert_true(_barrier.is_broken)


func test_only_chapter_three_breaks_barriers() -> void:
	_escalate_zone()
	_chapters.chapter = 4
	_director.escalation.chapter = 4
	var zone: String = _director.escalation.zone_of(get_tree(), _barrier.global_position)
	_director.escalation._escapes[zone] = 2
	_cow.global_position = Vector3(0.0, 0.05, -4.2)
	_cow._enter(Zorka.State.CHARGE, 2.0)
	await wait_seconds(0.5)
	assert_false(_barrier.is_broken, "chapter 4 has no weak barriers")


func test_a_monster_behind_it_or_far_away_does_not_count() -> void:
	assert_false(_barrier.is_facing_and_close(Vector3(0.0, 0.0, -3.8), Vector3(0.0, 0.0, 1.0)), "looking away")
	assert_false(_barrier.is_facing_and_close(Vector3(0.0, 0.0, 6.0), Vector3(0.0, 0.0, -1.0)), "too far")
	assert_true(_barrier.is_facing_and_close(Vector3(1.0, 0.0, -3.9), Vector3(0.0, 0.0, -1.0)))


func test_breaking_makes_a_bang_the_monsters_hear() -> void:
	watch_signals(_noise)
	_barrier.break_down()
	assert_signal_emitted(_noise, "noise_made")


func test_the_breakage_is_in_the_checkpoint_and_comes_back() -> void:
	assert_true(_barrier.is_in_group(&"stateful"))
	var before: Dictionary = _barrier.get_state()
	assert_false(before["broken"])
	_barrier.break_down()
	var after: Dictionary = _barrier.get_state()
	assert_true(after["broken"])
	_barrier.set_state(before)
	assert_false(_barrier.is_broken, "a reload before the break puts the planks back")
	assert_eq(_barrier.collision_layer, 1)
	_barrier.set_state(after)
	assert_true(_barrier.is_broken, "a reload after the break keeps the gap open")
	_barrier.set_state({"broken": "junk"})
	assert_false(_barrier.is_broken, "a damaged entry is treated as whole")
