extends GutTest
## MA-11: hiding spot kinds, per-monster rules, the 0.8 s entering window, cue lifetime,
## dropped-item cues and concealment in tall plants.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const WORLD_ITEM: PackedScene = preload("res://game/items/world_item.tscn")

var _noise: NoiseSystem
var _deaths: DeathDirector
var _zorka: Zorka
var _player: Player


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


func _search(monster: Zorka) -> void:
	monster.rotation.y = 0.0
	monster._last_known = monster.global_position
	monster._enter(Zorka.State.SEARCH, 10.0)


# ---- the rules table ------------------------------------------------------------------------

func test_a_locker_beats_the_cow_unless_she_saw_you_go_in() -> void:
	assert_false(HidingRules.may_check(HideSpot.Kind.LOCKER, false, false, true), "noise alone does not open a locker")
	assert_true(HidingRules.may_check(HideSpot.Kind.LOCKER, false, true, false))
	assert_true(HidingRules.may_check(HideSpot.Kind.LOCKER, true, false, true), "the farmer opens lockers")


func test_tall_grass_beats_the_farmers_eyes_not_the_cows_ears() -> void:
	assert_false(HidingRules.may_check(HideSpot.Kind.TALL_GRASS, true, true, true))
	assert_true(HidingRules.may_check(HideSpot.Kind.TALL_GRASS, false, false, true))


func test_the_farmer_cannot_reach_under_a_bed_and_nothing_checks_without_a_cue() -> void:
	assert_false(HidingRules.reachable_by(HideSpot.Kind.UNDER_BED, true))
	assert_true(HidingRules.reachable_by(HideSpot.Kind.UNDER_BED, false))
	for kind: HideSpot.Kind in HideSpot.Kind.values():
		assert_false(HidingRules.may_check(kind, false, false, false))
		assert_false(HidingRules.may_check(kind, true, false, false))


# ---- the checks in play ---------------------------------------------------------------------

func test_a_cow_ignores_a_noisy_locker_she_did_not_see_entered() -> void:
	var spot: HideSpot = _spot(HideSpot.Kind.LOCKER, Vector3(0.0, 0.0, 5.0))
	spot._apply_enter.rpc(1)
	_player.hiding.has_cue = true
	_zorka.roll_override = 0.0
	_search(_zorka)
	await wait_physics_frames(3)
	assert_ne(_zorka.state, Zorka.State.CHECK_SPOT)


func test_a_cow_that_watched_you_enter_a_locker_checks_it() -> void:
	var spot: HideSpot = _spot(HideSpot.Kind.LOCKER, Vector3(0.0, 0.0, -5.0))
	_zorka.rotation.y = 0.0
	spot._apply_enter.rpc(1)
	await wait_physics_frames(4)
	assert_true(_player.hiding.was_seen_by(_zorka.get_instance_id()), "she saw the way in")
	await wait_seconds(HideController.ENTER_SECONDS + 0.1)
	assert_true(_player.hiding.is_hidden())
	_zorka.roll_override = 0.0
	_search(_zorka)
	await wait_physics_frames(3)
	assert_eq(_zorka.state, Zorka.State.CHECK_SPOT)


func test_the_farmer_never_checks_tall_grass_but_checks_a_hay_pile() -> void:
	var farmer: Farmer = Farmer.new()
	farmer.position = Vector3(0.0, 0.05, 0.0)
	add_child_autofree(farmer)
	farmer.roll_override = 0.0
	var grass: HideSpot = _spot(HideSpot.Kind.TALL_GRASS, Vector3(0.0, 0.0, 5.0))
	grass._apply_enter.rpc(1)
	_player.hiding.has_cue = true
	_search(farmer)
	await wait_physics_frames(3)
	assert_ne(farmer.state, Farmer.State.CHECK_SPOT)
	grass._apply_leave.rpc(1)
	_player.hiding.reset()
	var hay: HideSpot = _spot(HideSpot.Kind.HAY, Vector3(0.0, 0.0, 6.0))
	hay._apply_enter.rpc(1)
	_player.hiding.has_cue = true
	_search(farmer)
	await wait_physics_frames(3)
	assert_eq(farmer.state, Farmer.State.CHECK_SPOT)


# ---- entering takes 0.8 s -------------------------------------------------------------------

func test_going_in_is_not_hiding_yet_and_she_can_catch_you() -> void:
	var spot: HideSpot = _spot(HideSpot.Kind.LOCKER, Vector3(0.0, 0.0, -1.0))
	spot._apply_enter.rpc(1)
	assert_true(_player.hiding.is_entering())
	assert_true(_player.hiding.is_in_spot())
	assert_false(_player.hiding.is_hidden())
	assert_true(_zorka._can_reach(_player), "0.5 m from the cow: still catchable")
	await wait_seconds(HideController.ENTER_SECONDS + 0.1)
	assert_true(_player.hiding.is_hidden())
	assert_false(_player.hiding.is_entering())
	assert_false(_zorka._can_reach(_player))


func test_a_reset_ends_the_entering_window() -> void:
	var spot: HideSpot = _spot(HideSpot.Kind.OTHER, Vector3(0.0, 0.0, 20.0))
	spot._apply_enter.rpc(1)
	_player.hiding.reset()
	assert_false(_player.hiding.is_entering())
	assert_false(_player.hiding.is_in_spot())


# ---- cues -----------------------------------------------------------------------------------

func test_a_noise_cue_fades_after_a_quiet_period_and_leaves_a_weak_cue() -> void:
	var spot: HideSpot = _spot(HideSpot.Kind.OTHER, Vector3(0.0, 0.0, 20.0))
	spot._apply_enter.rpc(1)
	_player.hiding.has_cue = true
	assert_true(_player.hiding.has_cue)
	_player.hiding._age_cue(HideController.CUE_QUIET_SECONDS - 1.0)
	assert_true(_player.hiding.has_cue, "not yet")
	_player.hiding._age_cue(1.5)
	assert_false(_player.hiding.has_cue)
	assert_true(_player.hiding.weak_cue)


func test_a_new_noise_restarts_the_quiet_period() -> void:
	var spot: HideSpot = _spot(HideSpot.Kind.OTHER, Vector3(0.0, 0.0, 20.0))
	spot._apply_enter.rpc(1)
	_player.hiding.has_cue = true
	_player.hiding._age_cue(HideController.CUE_QUIET_SECONDS - 1.0)
	_player.hiding.has_cue = true
	_player.hiding._age_cue(HideController.CUE_QUIET_SECONDS - 1.0)
	assert_true(_player.hiding.has_cue)
	assert_false(_player.hiding.weak_cue)


func test_a_habit_cue_does_not_fade() -> void:
	var spot: HideSpot = _spot(HideSpot.Kind.OTHER, Vector3(0.0, 0.0, 20.0))
	for round: int in 3:
		_player.hiding.begin(spot, 0)
	assert_true(_player.hiding.has_cue)
	_player.hiding._age_cue(100.0)
	assert_true(_player.hiding.has_cue)


func _drop_noise_source(dropped_in_spot: bool) -> int:
	var spot: HideSpot = _spot(HideSpot.Kind.OTHER, Vector3(0.0, 0.0, 20.0))
	_player.hiding.spot = spot
	var item: WorldItem = WORLD_ITEM.instantiate() as WorldItem
	item.data = load("res://game/items/data/wrench.tres") as ItemData
	add_child_autofree(item)
	item.global_position = spot.global_position + (Vector3.ZERO if dropped_in_spot else Vector3(0.0, 0.0, -10.0))
	item.last_holder_id = 1
	watch_signals(_noise)
	item._report_noise(8.0)
	return int(get_signal_parameters(_noise, "noise_made")[3])


func test_an_item_dropped_inside_the_spot_is_a_cue_attributed_to_the_holder() -> void:
	assert_eq(_drop_noise_source(true), 1)


func test_an_item_landing_elsewhere_is_nobodys_cue() -> void:
	assert_eq(_drop_noise_source(false), 0)


# ---- tall plants hide from eyes -------------------------------------------------------------

func _plants_around(at: Vector3) -> void:
	var volume: ConcealVolume = ConcealVolume.new()
	volume.size = Vector3(20.0, 3.0, 20.0)
	volume.position = at
	add_child_autofree(volume)


func test_a_crouching_player_in_tall_plants_is_hidden_from_cow_and_farmer_eyes() -> void:
	_plants_around(Vector3(0.0, 0.0, -8.0))
	_player.global_position = Vector3(0.0, 0.05, -8.0)
	var farmer: Farmer = Farmer.new()
	add_child_autofree(farmer)
	var stance: Stance = _player.get_node(^"%Stance") as Stance
	stance.is_crouched = true
	assert_false(_zorka._has_line_of_sight(_player))
	assert_false(farmer._has_line_of_sight(_player))
	stance.is_crouched = false
	assert_true(_zorka._has_line_of_sight(_player), "standing in the plants is seen")


func test_plants_do_not_hide_noise() -> void:
	_plants_around(Vector3(0.0, 0.0, -8.0))
	_player.global_position = Vector3(0.0, 0.05, -8.0)
	(_player.get_node(^"%Stance") as Stance).is_crouched = true
	NoiseSystem.report(_player.global_position, 20.0, NoiseSystem.Kind.FOOTSTEP, 1)
	assert_eq(_zorka.state, Zorka.State.ALERT, "her ears still work")
