extends GutTest
## Kurt (map set v23): for 45 seconds the breath is quieter and is heard less far; the other snacks do not touch it.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _heard: Array[float] = []


func test_it_wears_off_after_its_time() -> void:
	var stamina: Stamina = autofree(Stamina.new())
	assert_eq(stamina.breath_factor(), 1.0)
	stamina.quieten(0.7, 45.0)
	assert_almost_eq(stamina.breath_factor(), 0.3, 0.0001)
	stamina._process(44.0)
	assert_almost_eq(stamina.breath_factor(), 0.3, 0.0001)
	stamina._process(1.1)
	assert_eq(stamina.breath_factor(), 1.0)
	stamina.quieten(0.7, 45.0)
	stamina.forget_snacks()
	assert_eq(stamina.breath_factor(), 1.0, "a new life begins without it")


func test_nonsense_changes_nothing() -> void:
	var stamina: Stamina = autofree(Stamina.new())
	for wrong: Vector2 in [Vector2(NAN, 45.0), Vector2(0.7, INF), Vector2(-1.0, 45.0), Vector2(0.7, 0.0)]:
		stamina.quieten(wrong.x, wrong.y)
		assert_eq(stamina.breath_factor(), 1.0)


func test_a_gasp_is_heard_less_far() -> void:
	var player: Player = add_child_autofree(PLAYER.instantiate()) as Player
	await wait_physics_frames(2)
	var noise: NoiseSystem = add_child_autofree(NoiseSystem.new()) as NoiseSystem
	noise.noise_made.connect(_note)
	var steps: FootstepEmitter = player.find_children("*", "FootstepEmitter", true, false)[0] as FootstepEmitter
	var stamina: Stamina = player.get_node(^"%Stamina") as Stamina
	stamina.is_exhausted = true
	steps._breathe(0.1)
	stamina.quieten(0.7, 45.0)
	stamina.is_exhausted = false
	steps._breathe(0.1)
	stamina.is_exhausted = true
	steps._breathe(0.1)
	assert_eq(_heard.size(), 2)
	assert_almost_eq(_heard[0], BreathNoise.RADIUS, 0.001)
	assert_almost_eq(_heard[1], BreathNoise.RADIUS * 0.3, 0.001)


## The other snacks do what they did: speed, stamina, and nothing for the breath.
func test_the_other_snacks_leave_the_breath_alone() -> void:
	var service: ShopService = add_child_autofree(ShopService.new()) as ShopService
	var player: Player = add_child_autofree(PLAYER.instantiate()) as Player
	await wait_physics_frames(2)
	var stamina: Stamina = player.get_node(^"%Stamina") as Stamina
	stamina.value = 10.0
	service._apply_eaten("energy_drink")
	assert_almost_eq(stamina.haste_factor(), 1.15, 0.001)
	service._apply_eaten("chocolate")
	assert_eq(stamina.value, Stamina.MAXIMUM)
	assert_almost_eq(stamina.thrift_factor(), 0.5, 0.001)
	service._apply_eaten("water")
	assert_eq(stamina.breath_factor(), 1.0)
	service._apply_eaten("kurt")
	assert_almost_eq(stamina.breath_factor(), 0.3, 0.001)
	assert_almost_eq(stamina.haste_factor(), 1.15, 0.001, "and takes nothing from the others")


func _note(_at: Vector3, radius: float, kind: NoiseSystem.Kind, _peer: int) -> void:
	if kind == NoiseSystem.Kind.GASP:
		_heard.append(radius)
