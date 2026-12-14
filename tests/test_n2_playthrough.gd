extends GutTest
## Chapter 2 on the real level with one player: repair, start, the kill, the chase end and the stall.
## Needs from WP-C/D at merge: nothing for this path (own ignition, own puppet cow); see docs/chapters/n2_mechanics.md.

const LEVEL: PackedScene = preload("res://levels/n2_farm/n2_farm.tscn")

var _level: Node3D
var _player: Player
var _scenes_before: bool = false


func before_each() -> void:
	SeedService.seed_value = 4242
	_scenes_before = CutscenePlayer.enabled
	CutscenePlayer.enabled = false
	add_child_autofree(NoiseSystem.new())
	add_child_autofree(DeathDirector.new())
	add_child_autofree(Notebook.new())
	_level = add_child_autofree(LEVEL.instantiate())
	await wait_physics_frames(2)
	_player = add_child_autofree(preload("res://game/player/player.tscn").instantiate())
	_player.global_position = N2Rules.SHED_SPAWN
	await wait_physics_frames(2)


func after_each() -> void:
	CutscenePlayer.enabled = _scenes_before


func _repair_everything() -> void:
	for step: int in 8:
		_level.repair._apply_step(step)
	_level.repair.vehicle.fuel.litres = N2Rules.PETROL_LITRES


func _crank() -> void:
	_level.repair.vehicle._begin_crank()
	await wait_seconds(VehicleRules.CRANK_SECONDS + 0.3)


func test_the_whole_story_from_repair_to_the_stall() -> void:
	var story: N2Story = _level.story
	_repair_everything()
	await wait_physics_frames(3)
	assert_eq(story.phase, N2Story.Phase.START, "all parts in -> START")
	await _crank()
	assert_eq(story.phase, N2Story.Phase.START, "the first crank only coughs")
	await _crank()
	assert_eq(story.phase, N2Story.Phase.ESCAPE)
	# The kill: the cow appears within 20 s and kills the farmer at K.
	var waited: float = 0.0
	while not _level.escape.is_done() and waited < 60.0:
		await wait_physics_frames(30)
		waited += 0.5
	assert_true(_level.escape.is_done(), "the kill happened (%s s)" % waited)
	# Everybody aboard starts the chase.
	_player.global_position = _level.repair.vehicle.global_position
	_level.repair.vehicle.occupants[0] = _player.get_multiplayer_authority()
	_player.vehicle = _level.repair.vehicle
	await wait_physics_frames(5)
	assert_eq(story.phase, N2Story.Phase.CHASE)
	# The tank runs dry at the sign: the stall ends the chapter.
	story.begin_stall()
	await wait_seconds(VehicleRules.SPUTTER_SECONDS + 0.5)
	assert_eq(story.phase, N2Story.Phase.DONE)
