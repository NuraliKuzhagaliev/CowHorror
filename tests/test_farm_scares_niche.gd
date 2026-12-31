extends GutTest
## The hand from the hollow in the passage (docs/SCARES.md, S13): the first time by it is empty, the second time she takes a wrist, once an evening; the
## bar she gives is a real one, she holds nobody, and a passage that is refused its scare is only a passage.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _level: Node3D
var _player: Player
var _scares: FarmsteadScares
var _hollow: Node3D
var _scenes_before: bool = false


func before_each() -> void:
	_scenes_before = CutscenePlayer.enabled
	CutscenePlayer.enabled = false
	ScareDirector.forget_the_evening()
	add_child_autofree(NoiseSystem.new())
	add_child_autofree(DeathDirector.new())
	add_child_autofree(Notebook.new())
	_level = add_child_autofree(LEVEL.instantiate())
	_scares = _level.scares
	_player = add_child_autofree(PLAYER.instantiate())
	_player.set_physics_process(false)
	_hollow = _scares._niche.hollows["hide_ug_niche_hangar"]
	await wait_physics_frames(3)
	_level.story.set_physics_process(false)
	_level.story.phase = FarmsteadStory.Phase.KEY
	_scares.one_of_two = AselNiche.ID
	_level.hunters.farmer.set_physics_process(false)
	_level.hunters.farmer.global_position = Vector3(20.0, 0.1, -60.0)
	_scares.set_physics_process(false)
	await wait_physics_frames(2)
	ScareDirector.rhythm.advance(1200.0)


func after_each() -> void:
	CutscenePlayer.enabled = _scenes_before
	ScareDirector.forget_the_evening()


## In the passage, so far along it, the eyes on the way past the hollow.
func _crawl_to(x: float) -> void:
	_player.global_position = _hollow.global_transform * Vector3(x, 0.05, AselNiche.PASSAGE_AT)
	var ahead: Vector3 = -_hollow.global_basis.x
	_player.rotation.y = atan2(-ahead.x, -ahead.z)
	await wait_process_frames(3)
	_scares._watch_the_hollows()


func test_the_first_time_by_it_is_empty_and_the_second_time_is_not() -> void:
	for x: float in [2.0, 0.9, 0.0, -1.0, -5.0]:
		await _crawl_to(x)
		assert_false(_scares.director.is_playing(), "at %.1f" % x)
	assert_eq(_scares._gone_by["hide_ug_niche_hangar"], 1)
	await _crawl_to(2.0)
	assert_false(_scares.director.is_playing())
	await _crawl_to(0.9)
	assert_eq(_scares.director.playing(), AselNiche.ID)
	assert_true(_scares.asel.visible)
	await wait_seconds(AselNiche.GIVES_AT + 0.3)
	var bar: WorldItem = _scares._niche.bar
	assert_eq(bar.state, WorldItem.State.HELD, "it is in his palm")
	assert_eq(bar.holder_id, 1)
	assert_true(bar.visible)
	await wait_until(func() -> bool: return not _scares.director.is_playing(), 6.0)
	assert_false(_scares.asel.visible)
	assert_false(_player.is_dead)
	ScareDirector.rhythm.advance(1200.0)
	await _crawl_to(-5.0)
	await _crawl_to(0.9)
	assert_false(_scares.director.is_playing(), "once an evening")


func test_whoever_tears_himself_free_is_let_go() -> void:
	_scares._gone_by["hide_ug_niche_hangar"] = 1
	await _crawl_to(0.9)
	assert_eq(_scares.director.playing(), AselNiche.ID)
	await wait_seconds(0.5)
	_player.global_position += _hollow.global_basis.x * 2.5
	await wait_until(func() -> bool: return not _scares.director.is_playing(), 3.0)
	assert_false(_scares.director.is_playing())
	assert_eq(_scares._niche.bar.state, WorldItem.State.IN_WORLD)


func test_it_is_refused_when_he_is_near_or_she_has_a_neighbour() -> void:
	assert_true(_scares.may_niche(_hollow))
	_level.hunters.farmer.global_position = _hollow.global_position + Vector3(6.0, 0.0, 0.0)
	assert_false(_scares.may_niche(_hollow))
	_level.hunters.farmer.global_position = Vector3(20.0, 0.1, -60.0)
	_player.global_position = _hollow.global_position
	assert_false(_scares.may_niche(_hollow), "somebody sits in it")
	_player.global_position = Vector3(60.0, 0.1, -20.0)
	_level.story.phase = FarmsteadStory.Phase.BASEMENT
	assert_false(_scares.may_niche(_hollow), "nothing near Arman's scene")


func test_what_was_passed_is_saved_and_the_bar_is_there_for_whoever_comes_later() -> void:
	_scares._gone_by["hide_ug_niche_west"] = 2
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_scares.get_state())) as Dictionary
	_scares.set_state({"gone_by": {"hide_ug_niche_west": "x"}})
	assert_eq(_scares._gone_by["hide_ug_niche_west"], 0)
	_scares.set_state(saved)
	assert_eq(_scares._gone_by["hide_ug_niche_west"], 2)
	assert_true(_scares._niche.bar.dormant)
	_scares._niche.settle(null)
	assert_false(_scares._niche.bar.dormant)
