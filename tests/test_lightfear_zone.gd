extends GutTest
## The light of the tower as a safe place (docs/story/NEW_MECHANICS.md M17): she never enters an active zone, runs out of
## one that comes on round her, drops a chase whose target runs inside, and the power states switch the zone.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const CENTRE: Vector3 = Vector3(0.0, 0.0, 0.0)

var _noise: NoiseSystem
var _deaths: DeathDirector
var _zorka: Zorka
var _player: Player
var _zone: LightFearZone


class Recorder:
	extends Node
	var target: Node3D
	var nearest: float = INF
	var inside_ticks: int = 0

	func _physics_process(_delta: float) -> void:
		var flat: float = Vector2(target.global_position.x, target.global_position.z).length()
		nearest = minf(nearest, flat)
		if flat < 26.0 - 0.05:
			inside_ticks += 1


func before_each() -> void:
	var ground: StaticBody3D = add_child_autofree(StaticBody3D.new())
	ground.collision_layer = 1
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(300.0, 1.0, 300.0)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	_noise = add_child_autofree(NoiseSystem.new())
	_deaths = add_child_autofree(DeathDirector.new())
	_zone = add_child_autofree(LightFearZone.new())
	_zone.position = CENTRE
	_zorka = Zorka.new()
	_zorka.position = Vector3(45.0, 0.05, 0.0)
	add_child_autofree(_zorka)
	_player = PLAYER.instantiate()
	_player.name = "1"
	_player.position = Vector3(8.0, 0.05, 0.0)
	add_child_autofree(_player)
	await wait_physics_frames(3)


func after_each() -> void:
	Engine.time_scale = 1.0


func _patrol_points() -> void:
	for at: Vector2 in [Vector2(0.0, 0.0), Vector2(10.0, 5.0), Vector2(60.0, 60.0), Vector2(-60.0, 40.0), Vector2(5.0, -12.0)]:
		var point: Marker3D = Marker3D.new()
		point.position = Vector3(at.x, 0.0, at.y)
		point.add_to_group(&"patrol_points")
		add_child_autofree(point)


func test_she_never_enters_an_active_zone__over_a_long_simulated_stretch() -> void:
	_zone.active = true
	_patrol_points()
	var recorder: Recorder = add_child_autofree(Recorder.new())
	recorder.target = _zorka
	Engine.time_scale = 12.0
	var simulated: float = 0.0
	var next_noise: float = 0.0
	var next_cue: float = 0.0
	# Noises and a hider inside the light are the whole menu of reasons to come in.
	while simulated < 90.0:
		await wait_physics_frames(60)
		simulated += 1.0
		if simulated >= next_noise:
			next_noise = simulated + 4.0
			_noise.emit(Vector3(randf_range(-6.0, 6.0), 0.0, randf_range(-6.0, 6.0)), 40.0, NoiseSystem.Kind.ITEM, 1)
		if simulated >= next_cue:
			next_cue = simulated + 50.0
			_zorka.investigate(Vector3(2.0, 0.0, 2.0))
	assert_eq(recorder.inside_ticks, 0, "never inside; nearest %.2f m" % recorder.nearest)
	assert_gt(recorder.nearest, 25.0)
	assert_false(_player.is_dead, "the player in the light was never touched")


func test_a_cow_inside_runs_out_to_forty_metres_when_the_light_comes_on() -> void:
	_zorka.global_position = Vector3(10.0, 0.05, 0.0)
	await wait_physics_frames(2)
	_zone.active = true
	await wait_physics_frames(3)
	assert_eq(_zorka.state, Zorka.State.FLEE)
	await wait_seconds(12.0)
	var distance: float = Vector2(_zorka.global_position.x, _zorka.global_position.z).length()
	assert_gt(distance, 26.0, "out of the light")
	assert_between(distance, 26.0, 46.0)
	assert_ne(_zorka.state, Zorka.State.FLEE, "she calms down once she is out")
	assert_eq(_zorka._immune_until, 0.0, "the light is no flare: no immunity from it")


func test_she_drops_a_chase_whose_target_runs_into_the_light() -> void:
	_zone.active = true
	_player.global_position = Vector3(30.0, 0.05, 0.0)
	_zorka.global_position = Vector3(45.0, 0.05, 0.0)
	await wait_physics_frames(2)
	_zorka.selector.current = 1
	_zorka._enter(Zorka.State.CHASE, 0.0)
	watch_signals(_zorka)
	_player.global_position = Vector3(12.0, 0.05, 0.0)
	await wait_physics_frames(3)
	assert_ne(_zorka.state, Zorka.State.CHASE, "the chase is over")
	assert_signal_emitted(_zorka, "chase_lost")


func test_a_player_in_the_light_cannot_be_caught_even_beside_her() -> void:
	_zone.active = true
	_player.global_position = Vector3(25.0, 0.05, 0.0)
	_zorka.global_position = Vector3(26.5, 0.05, 0.0)
	await wait_physics_frames(2)
	assert_false(_zorka._can_reach(_player))
	_player.global_position = Vector3(28.0, 0.05, 0.0)
	await wait_physics_frames(1)
	assert_true(_zorka._can_reach(_player), "outside the light she is a normal hunter")


func test_a_goal_inside_is_moved_to_the_edge() -> void:
	_zone.active = true
	_zorka._goal = Vector3(3.0, 0.0, 0.0)
	assert_almost_eq(Vector2(_zorka._goal.x, _zorka._goal.z).length(), 28.0, 0.01)
	_zorka._last_known = Vector3(-4.0, 0.0, 0.0)
	assert_almost_eq(Vector2(_zorka._last_known.x, _zorka._last_known.z).length(), 28.0, 0.01)


func test_an_inactive_zone_changes_nothing() -> void:
	_zone.active = false
	_zorka._goal = Vector3(3.0, 0.0, 0.0)
	assert_eq(_zorka._goal, Vector3(3.0, 0.0, 0.0))
	_zorka.global_position = Vector3(5.0, 0.05, 0.0)
	await wait_physics_frames(3)
	assert_ne(_zorka.state, Zorka.State.FLEE)


func test_the_tower_power_switches_the_zone_and_restored_power_stays() -> void:
	var power: TowerPower = add_child_autofree(TowerPower.new())
	power.add_zone(_zone)
	assert_true(_zone.active, "the power is on at the start")
	power.cut()
	assert_false(_zone.active)
	_zorka.global_position = Vector3(10.0, 0.05, 0.0)
	await wait_physics_frames(3)
	assert_ne(_zorka.state, Zorka.State.FLEE, "in the dark she may enter")
	power.restore()
	assert_true(_zone.active)
	power.cut()
	assert_true(_zone.active, "restored power never fails again")
	await wait_physics_frames(3)
	assert_eq(_zorka.state, Zorka.State.FLEE, "the light came back round her")


func test_the_edge_patrol_stays_outside_the_zone() -> void:
	_zone.active = true
	_zorka.global_position = Vector3(31.0, 0.05, 0.0)
	_zorka.patrol_ring(CENTRE, 31.0)
	_zorka._enter(Zorka.State.PATROL, 0.0)
	var recorder: Recorder = add_child_autofree(Recorder.new())
	recorder.target = _zorka
	Engine.time_scale = 10.0
	await wait_physics_frames(60 * 40)
	assert_eq(recorder.inside_ticks, 0)
	assert_gt(recorder.nearest, 26.0)
