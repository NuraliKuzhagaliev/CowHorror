extends GutTest
## The wardrobe that is taken (docs/SCARES.md, S9): when Asel may be beside whoever hides from the farmer, that she gives nobody away and makes no
## noise he could hear, that she is not there when he tears the doors open, and that nobody is any less free to leave.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _level: Node3D
var _player: Player
var _scares: FarmsteadScares
var _farmer: FarmsteadFarmer
var _noise: NoiseSystem
var _scenes_before: bool = false


func before_each() -> void:
	_scenes_before = CutscenePlayer.enabled
	CutscenePlayer.enabled = false
	ScareDirector.forget_the_evening()
	ScareKit.forget_seized()
	_noise = add_child_autofree(NoiseSystem.new())
	add_child_autofree(DeathDirector.new())
	add_child_autofree(Notebook.new())
	_level = add_child_autofree(LEVEL.instantiate())
	_scares = _level.scares
	_farmer = _level.hunters.farmer
	_player = add_child_autofree(PLAYER.instantiate())
	_player.global_position = Vector3(60.0, 0.1, -20.0)
	_player.set_physics_process(false)
	await wait_physics_frames(3)
	_level.story.set_physics_process(false)
	_level.story.phase = FarmsteadStory.Phase.SEARCH
	_farmer.set_physics_process(false)
	_farmer.is_active = true
	_scares.set_physics_process(false)
	await wait_physics_frames(2)
	ScareDirector.rhythm.advance(1200.0)


func after_each() -> void:
	CutscenePlayer.enabled = _scenes_before
	ScareDirector.forget_the_evening()
	ScareKit.forget_seized()


func _spot(called: String) -> HideSpot:
	return _level.get_node(called) as HideSpot


func _hide(called: String, he_is_off: float = 12.0) -> void:
	_spot(called)._apply_enter(1)
	_farmer.global_position = _spot(called).global_position + Vector3(0.0, 0.0, he_is_off)
	await wait_seconds(1.0)


func _watch(seconds: float) -> void:
	_scares._watch_the_wardrobes(0.01)
	_scares._watch_the_wardrobes(seconds)


func test_when_she_may_be_there() -> void:
	assert_true(FarmScareRules.may_wardrobe(2, 2, 200.0, 12.0), "the second time after the fridge")
	assert_false(FarmScareRules.may_wardrobe(1, -1, 200.0, 12.0), "not the first time anybody hides")
	assert_false(FarmScareRules.may_wardrobe(1, 1, 200.0, 12.0), "nor with the fridge before it")
	assert_false(FarmScareRules.may_wardrobe(2, -1, 200.0, 12.0), "without the fridge they hide once more")
	assert_true(FarmScareRules.may_wardrobe(3, -1, 200.0, 12.0), "but the fridge is not needed")
	assert_true(FarmScareRules.may_wardrobe(5, 1, 200.0, 12.0), "nor does it put her off")
	assert_false(FarmScareRules.may_wardrobe(4, 3, 60.0, 12.0), "too soon after a catch")
	assert_false(FarmScareRules.may_wardrobe(4, 3, 200.0, 60.0), "he is nowhere near: nobody hides from him")


func test_she_comes_the_second_time_after_the_fridge_and_goes_when_he_is_gone() -> void:
	var called: String = "HideBedroomWardrobe"
	_scares.hidings_at_fridge = 0
	_scares._since_hit = 1000.0
	await _hide(called)
	_watch(4.0)
	assert_false(_scares.director.is_playing(), "the first time is his own")
	_spot(called)._apply_leave(1)
	await wait_seconds(1.0)
	_scares._watch_the_wardrobes(0.1)
	await _hide(called)
	watch_signals(_noise)
	_watch(4.0)
	assert_eq(_scares.director.playing(), AselWardrobe.ID)
	assert_true(_scares.asel.visible)
	await wait_seconds(AselWardrobe.EYES_AT + AselWardrobe.STAYS_LEAST + 0.5)
	assert_true(_player.hiding.is_hidden())
	await wait_until(func() -> bool: return not _scares.asel.visible, 8.0)
	assert_false(_scares.asel.visible, "she has gone")
	assert_true(_player.hiding.is_hidden(), "and he is as hidden as before")
	assert_false(_player.hiding.has_cue)
	assert_signal_not_emitted(_noise, "noise_made")
	await wait_until(func() -> bool: return not _scares.director.is_playing(), 6.0)
	await wait_seconds(0.8)
	for part: Openables.Part in _level.furniture.parts_of("house_bedroom_wardrobe"):
		assert_eq(part.state, Openables.State.AJAR, "the doors are drawn to again")
	assert_true(_player.hiding.can_leave())


func test_when_he_tears_the_doors_open_nobody_is_beside_him() -> void:
	var called: String = "HideNwWardrobe"
	await _hide(called, 3.0)
	_scares._wardrobe.next_spot = _spot(called)
	_scares.director.start(AselWardrobe.ID, 1)
	await wait_seconds(0.3)
	assert_true(_scares.asel.visible)
	_farmer.visit_show.tell(HideVisit.Step.LISTEN, 2.0, _spot(called))
	await wait_seconds(0.3)
	assert_true(_scares.asel.visible, "while he listens she sits as still as he does")
	_farmer.visit_show.tell(HideVisit.Step.OPEN, HideVisit.OPEN_SECONDS, _spot(called))
	await wait_process_frames(3)
	assert_false(_scares.asel.visible)
	assert_false(_scares.director.is_playing())


func test_whom_he_saw_go_in_or_who_looks_there_has_nobody_beside_them() -> void:
	_scares.hidings = 5
	_scares.hidings_at_fridge = 0
	_scares._since_hit = 1000.0
	await _hide("HideBedroomWardrobe")
	assert_true(_scares.may_wardrobe(_player))
	_player.rotation.y -= 1.0
	await wait_process_frames(3)
	assert_false(_scares.may_wardrobe(_player), "nobody sees her come")
	_player.rotation.y += 1.0
	await wait_process_frames(3)
	_player.hiding.mark_seen_by(_farmer.get_instance_id())
	assert_false(_scares.may_wardrobe(_player))


func test_whoever_climbs_out_leaves_an_empty_wardrobe() -> void:
	await _hide("HideLandingWardrobe")
	_scares._wardrobe.next_spot = _spot("HideLandingWardrobe")
	_scares.director.start(AselWardrobe.ID, 1)
	await wait_seconds(0.5)
	assert_true(_player.hiding.can_leave())
	_spot("HideLandingWardrobe")._apply_leave(1)
	await wait_process_frames(3)
	assert_false(_scares.asel.visible)


func test_her_ways_lead_over_free_floor_from_every_wardrobe() -> void:
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	for called: String in AselWardrobe.WAYS:
		assert_true(_level.furniture.is_shelter(_spot(called)), called)
		var points: Array[Vector3] = [_spot(called).exit_position()]
		points.assign([_spot(called).exit_position()] + AselWardrobe.WAYS[called])
		for index: int in range(1, points.size()):
			var from: Vector3 = points[index - 1] * Vector3(1.0, 0.0, 1.0) + Vector3.UP * (points[index].y + 0.35)
			var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(from, points[index] + Vector3.UP * 0.35, 1))
			assert_true(hit.is_empty(), "%s leg %d meets %s" % [called, index, hit.get("position")])
			var under: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(points[index] + Vector3.UP * 0.3, points[index] + Vector3.DOWN * 0.3, 1))
			assert_false(under.is_empty(), "%s: no floor at %v" % [called, points[index]])
