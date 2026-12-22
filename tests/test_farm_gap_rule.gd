extends GutTest
## Chapter 2, the crawl gap (owner, 2026-12-22): the cow does not chase the team at the gap, but whoever is still outside
## the fence exactly 60 s after they came is hers; who is inside, or gets in meanwhile, is let be.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const FRIEND: int = 7

var _level: Node3D
var _scenes_before: bool
var _rule: FarmGapRule
var _gap: Vector3


func before_each() -> void:
	_scenes_before = CutscenePlayer.enabled
	CutscenePlayer.enabled = false
	add_child_autofree(NoiseSystem.new())
	add_child_autofree(DeathDirector.new())
	add_child_autofree(Notebook.new())
	_level = add_child_autofree(LEVEL.instantiate())
	await wait_physics_frames(4)
	_level.story.set_physics_process(false)
	_rule = _level.get_node(^"GapRule") as FarmGapRule
	_rule.set_physics_process(false)
	_gap = _level.gap_point + Vector3(0.0, 0.1, 4.0)


func after_each() -> void:
	CutscenePlayer.enabled = _scenes_before


func _player(at: Vector3, peer: int = 1) -> Player:
	var player: Player = PLAYER.instantiate()
	player.name = str(peer)
	player.set_multiplayer_authority(peer)
	add_child_autofree(player)
	player.global_position = at
	return player


func _run(seconds: float) -> void:
	for step: int in int(seconds * 20.0):
		_rule.tick(0.05, Graybox.players(get_tree()))


func test_the_level_has_the_rule() -> void:
	assert_not_null(_rule)
	assert_eq(_rule.hunters, _level.hunters)


func test_nothing_happens_before_the_minute_is_over() -> void:
	_player(_gap + Vector3(0.0, 0.3, 0.0))
	await wait_physics_frames(2)
	_run(FarmGapRule.LIMIT - 0.5)
	assert_false(_rule.fired)
	assert_false(_level.hunters.is_hunting(), "she does not chase them at the gap")


func test_whoever_is_still_outside_after_a_minute_is_hers_and_whoever_is_in_is_not() -> void:
	var late: Player = _player(_gap + Vector3(0.0, 0.3, 0.0))
	var inside: Player = _player(Vector3(60.0, 0.4, -60.0), FRIEND)
	await wait_physics_frames(2)
	_run(FarmGapRule.LIMIT + 0.1)
	assert_true(_rule.fired)
	assert_eq(_rule.victims, [late] as Array[Player], "only the one outside")
	assert_true(_level.hunters.is_hunting(), "she comes")
	assert_true(_level.hunters.cow.visible)
	_level.hunters.tick(0.05, Graybox.players(get_tree()), func(_p: Player) -> bool: return false)
	assert_eq(_level.hunters.cow.mode, N1Zorka.Mode.DRIVE, "she runs at them")
	assert_lt(_level.hunters.cow.drive_goal.distance_to(late.global_position), 0.5)
	assert_not_null(inside)


func test_one_who_gets_through_meanwhile_is_let_be() -> void:
	var late: Player = _player(_gap + Vector3(0.0, 0.3, 0.0))
	await wait_physics_frames(2)
	_run(FarmGapRule.LIMIT + 0.1)
	late.global_position = Vector3(60.0, 0.4, -60.0)
	_run(0.1)
	assert_true(_rule.victims.is_empty())


## The ride through the corn does not count: the minute begins at the fence.
func test_the_minute_does_not_run_on_the_way_through_the_corn() -> void:
	var rider: Player = _player(_level.spawn_point)
	await wait_physics_frames(2)
	_run(20.0)
	assert_eq(_rule.clock, 0.0)
	rider.global_position = _gap
	_run(1.0)
	assert_almost_eq(_rule.clock, 1.0, 0.1)


func test_without_an_outside_the_rule_never_fires() -> void:
	_rule.outside = Callable()
	_player(_gap + Vector3(0.0, 0.3, 0.0))
	await wait_physics_frames(2)
	_run(FarmGapRule.LIMIT + 1.0)
	assert_false(_rule.fired)


## A later checkpoint starts the level with the team inside, by the truck: no minute runs.
func test_a_start_with_everybody_inside_switches_the_rule_off() -> void:
	var inside: Player = _player(Vector3(60.0, 0.4, -60.0))
	await wait_physics_frames(2)
	_run(0.1)
	assert_true(_rule.is_off)
	inside.global_position = _gap + Vector3(0.0, 0.3, 0.0)
	_run(FarmGapRule.LIMIT + 1.0)
	assert_false(_rule.fired, "going out later starts nothing")


## A checkpoint loaded in place (after a death at the gap) starts the minute again.
func test_a_checkpoint_starts_the_minute_again() -> void:
	_player(_gap + Vector3(0.0, 0.3, 0.0))
	await wait_physics_frames(2)
	_run(FarmGapRule.LIMIT + 0.1)
	assert_true(_rule.fired)
	_rule.set_state({})
	assert_false(_rule.fired)
	assert_eq(_rule.clock, 0.0)
	assert_false(_level.hunters.is_hunting(), "she was called off")
	_run(FarmGapRule.LIMIT + 0.1)
	assert_true(_rule.fired, "and the minute runs out again")


## She runs after one who crawls through meanwhile: she lets go.
func test_she_lets_go_of_one_who_gets_through() -> void:
	var late: Player = _player(_gap + Vector3(0.0, 0.3, 0.0))
	await wait_physics_frames(2)
	_run(FarmGapRule.LIMIT + 0.1)
	assert_eq(_level.hunters.prey(), late)
	late.global_position = Vector3(60.0, 0.4, -60.0)
	_run(0.1)
	assert_false(_level.hunters.is_hunting())
