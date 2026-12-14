extends GutTest
## MA-32 hand flares, MA-34 sight meters per player and three ray points, MA-36 scares per chapter,
## MA-37 difficulty only at a checkpoint, MA-30 lit places on the farm.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const FLARE: ItemData = preload("res://game/items/data/hand_flare.tres")
const WORLD_ITEM: PackedScene = preload("res://game/items/world_item.tscn")

var _noise: NoiseSystem
var _deaths: DeathDirector
var _cow: Zorka
var _player: Player


func before_each() -> void:
	var ground: StaticBody3D = add_child_autofree(StaticBody3D.new())
	ground.collision_layer = 1
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(200.0, 1.0, 200.0)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	_noise = add_child_autofree(NoiseSystem.new())
	_deaths = add_child_autofree(DeathDirector.new())
	_cow = Zorka.new()
	_cow.position = Vector3(0.0, 0.05, 0.0)
	add_child_autofree(_cow)
	_player = PLAYER.instantiate()
	_player.name = "1"
	_player.position = Vector3(0.0, 0.05, 40.0)
	add_child_autofree(_player)
	await wait_physics_frames(3)


func _candidate(peer: int, seen: bool, distance: float = 6.0) -> Dictionary:
	return {"id": peer, "visible": 1.0 if seen else 0.0, "in_light": 0.0, "noise": 0.0, "distance": distance, "ignored": 0.0}


func _flare_at(at: Vector3) -> WorldItem:
	var flare: WorldItem = WORLD_ITEM.instantiate() as WorldItem
	flare.data = FLARE
	flare.position = at
	add_child_autofree(flare)
	return flare


# ---- MA-34: a sight meter for every player ----------------------------------------------------

func test_two_players_glimpsed_in_turn_do_not_fill_one_shared_meter() -> void:
	var step: float = _cow.sight_fill_seconds() * 0.45
	_cow._update_sight([_candidate(1, true), _candidate(2, false)] as Array[Dictionary], step)
	_cow._update_sight([_candidate(1, false), _candidate(2, true)] as Array[Dictionary], step)
	_cow._update_sight([_candidate(1, true), _candidate(2, false)] as Array[Dictionary], step)
	assert_ne(_cow.state, Zorka.State.CHASE, "each was seen for less than the full time")
	assert_lt(_cow.sight_meter, 1.0)


func test_one_player_seen_long_enough_is_chased_even_when_another_is_not_seen() -> void:
	var step: float = _cow.sight_fill_seconds() * 0.6
	_cow._update_sight([_candidate(1, true), _candidate(2, false)] as Array[Dictionary], step)
	_cow._update_sight([_candidate(1, true), _candidate(2, false)] as Array[Dictionary], step)
	assert_eq(_cow.state, Zorka.State.CHASE)


func test_the_reading_is_the_fullest_meter_and_writing_zero_empties_all() -> void:
	_cow._update_sight([_candidate(1, true), _candidate(2, true, 3.0)] as Array[Dictionary], 0.3)
	assert_gt(_cow.sight_meter, 0.0)
	assert_eq(_cow._meters.size(), 2)
	_cow.sight_meter = 0.0
	assert_eq(_cow.sight_meter, 0.0)
	assert_true(_cow._meters.is_empty())


func test_a_player_who_hides_cools_down_and_is_forgotten() -> void:
	_cow._update_sight([_candidate(1, true)] as Array[Dictionary], 0.4)
	_cow._update_sight([] as Array[Dictionary], 10.0)
	assert_true(_cow._meters.is_empty())


# ---- MA-34: head, chest and feet ---------------------------------------------------------------

func _slab(from_y: float, to_y: float) -> void:
	var wall: StaticBody3D = StaticBody3D.new()
	wall.collision_layer = 1
	wall.position = Vector3(0.0, (from_y + to_y) / 2.0, 20.0)
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(8.0, to_y - from_y, 0.3)
	shape.shape = box
	wall.add_child(shape)
	add_child_autofree(wall)


func test_a_wall_with_a_gap_at_the_feet_does_not_hide_a_player() -> void:
	_player.global_position = Vector3(0.0, 0.05, 40.0)
	_slab(1.0, 3.0)
	await wait_physics_frames(2)
	assert_true(_cow._has_line_of_sight(_player), "the feet are in view under the slab")


func test_a_full_wall_hides_a_player_and_the_cow_has_three_points() -> void:
	_slab(0.0, 3.0)
	await wait_physics_frames(2)
	assert_false(_cow._has_line_of_sight(_player))
	assert_eq(_cow.sight_heights(_player).size(), 3)


func test_a_crouched_player_is_lower_to_look_at() -> void:
	var standing: Array[float] = _cow.sight_heights(_player)
	(_player.get_node(^"%Stance") as Stance).is_crouched = true
	var crouched: Array[float] = _cow.sight_heights(_player)
	assert_lt(crouched[0], standing[0])


# ---- MA-32: hand flares ------------------------------------------------------------------------

func test_the_cow_is_pushed_out_of_a_circle_around_a_burning_flare() -> void:
	var velocity: Vector3 = HandFlares.repelled_velocity(Vector3(0.0, 0.0, -2.0), Vector3(0.0, 0.0, -1.0), Vector3.ZERO, 1.8)
	assert_lt(velocity.z, 0.0, "pushed away from the flare (it is at +Z of her), not through it")
	var outside: Vector3 = HandFlares.repelled_velocity(Vector3(0.0, 0.0, -2.0), Vector3(0.0, 0.0, -5.0), Vector3.ZERO, 1.8)
	assert_eq(outside, Vector3(0.0, 0.0, -2.0), "beyond 3 m nothing changes")
	var grazing: Vector3 = HandFlares.repelled_velocity(Vector3(0.0, 0.0, -2.0), Vector3(0.0, 0.0, 2.9), Vector3.ZERO, 1.8)
	assert_gte(grazing.z, 0.0, "the inward part of the walk is cancelled at the rim")


func test_a_thrown_hand_flare_burns_then_goes_out() -> void:
	var flare: WorldItem = _flare_at(Vector3(5.0, 0.3, 5.0))
	assert_false(flare.is_burning())
	flare.throw(flare.global_position, Vector3.ZERO)
	assert_true(flare.is_burning())
	assert_true(flare.is_in_group(WorldItem.BURNING_GROUP))
	assert_eq(HandFlares.nearest(get_tree(), Vector3.ZERO, 20.0), flare)
	assert_null(HandFlares.nearest(get_tree(), Vector3.ZERO, 2.0), "out of range")
	flare._burn_left = 0.02
	await wait_physics_frames(3)
	assert_false(flare.is_in_group(WorldItem.BURNING_GROUP))
	assert_eq(flare.state, WorldItem.State.CONSUMED)


func test_a_checkpoint_restore_puts_a_burning_flare_out() -> void:
	var flare: WorldItem = _flare_at(Vector3(5.0, 0.3, 5.0))
	flare.ignite()
	flare.set_state({"state": WorldItem.State.IN_WORLD, "pos": [5.0, 0.3, 5.0]})
	assert_false(flare.is_burning())


func test_the_cow_keeps_three_metres_from_a_burning_flare() -> void:
	var flare: WorldItem = _flare_at(Vector3(0.0, 0.3, -1.5))
	flare.freeze = true
	flare.ignite()
	_cow.rotation.y = 0.0
	_cow._goal = flare.global_position
	_cow._patrol_until = 0.0
	await wait_seconds(1.5)
	assert_gt(_cow.global_position.distance_to(Vector3(0.0, 0.05, -1.5)), 2.6, "she backed off instead of walking into it")


func test_the_farmer_walks_to_a_burning_flare_once() -> void:
	var farmer: Farmer = Farmer.new()
	farmer.position = Vector3(30.0, 0.05, 0.0)
	add_child_autofree(farmer)
	var flare: WorldItem = _flare_at(Vector3(10.0, 0.3, 0.0))
	flare.freeze = true
	flare.ignite()
	await wait_physics_frames(3)
	assert_eq(farmer.state, Zorka.State.INVESTIGATE)
	assert_lt(farmer._goal.distance_to(flare.global_position), 0.5)
	farmer._enter(Zorka.State.PATROL, 0.0)
	await wait_physics_frames(3)
	assert_eq(farmer.state, Zorka.State.PATROL, "the same flare does not call him twice")


# ---- MA-37: difficulty changes at the next checkpoint --------------------------------------------

func test_leaving_players_do_not_change_the_table_until_a_checkpoint() -> void:
	var director: MonsterDirector = add_child_autofree(MonsterDirector.new())
	var first: DifficultyTable = director.difficulty_for(3)
	assert_eq(first.search_seconds, DifficultyTable.for_players(3).search_seconds)
	var later: DifficultyTable = director.difficulty_for(1)
	assert_eq(later.search_seconds, DifficultyTable.for_players(3).search_seconds, "unchanged mid-chase")
	assert_true(director.has_pending_difficulty())
	director._on_checkpoint("cp4_1")
	assert_eq(director.difficulty.search_seconds, DifficultyTable.for_players(1).search_seconds)
	assert_false(director.has_pending_difficulty())


func test_a_restore_applies_the_pending_table_and_the_cow_follows_the_director() -> void:
	var director: MonsterDirector = add_child_autofree(MonsterDirector.new())
	_cow._sync_difficulty()
	assert_eq(_cow.difficulty.search_seconds, DifficultyTable.for_players(1).search_seconds)
	var second: Player = PLAYER.instantiate()
	second.name = "2"
	second.position = Vector3(5.0, 0.05, 40.0)
	add_child_autofree(second)
	_cow._sync_difficulty()
	assert_eq(_cow.difficulty.search_seconds, DifficultyTable.for_players(1).search_seconds, "a second head changes nothing mid-game")
	director.set_state({})
	_cow._sync_difficulty()
	assert_eq(_cow.difficulty.search_seconds, DifficultyTable.for_players(2).search_seconds)


# ---- MA-36: scare events per chapter -----------------------------------------------------------

func test_every_chapter_with_monsters_has_its_own_list_and_translated_keys() -> void:
	var seen: Array[String] = []
	for chapter: int in [3, 4]:
		var list: Array[String] = MonsterDirector.scares_of_chapter(chapter)
		assert_eq(list.size(), 3, "chapter %d" % chapter)
		for key: String in list:
			assert_false(seen.has(key), "%s is used by one chapter only" % key)
			seen.append(key)
			assert_true(MonsterDirector.is_scare_key(key))
			for locale: String in ["en", "ru"]:
				TranslationServer.set_locale(locale)
				assert_ne(TranslationServer.translate(key), key, "%s has a %s text" % [key, locale])
	TranslationServer.set_locale("en")
	assert_true(MonsterDirector.scares_of_chapter(1).is_empty(), "chapter 1 has no monsters")
	assert_true(MonsterDirector.scares_of_chapter(2).is_empty(), "chapter 2 has a scripted monster, no scare list")
	assert_true(MonsterDirector.is_scare_key("SCARE_FARM_HOOVES"), "the retired lists still count")
	assert_false(MonsterDirector.is_scare_key("NOT_A_SCARE"))


func test_the_director_plays_the_list_of_the_chapter_being_played() -> void:
	var chapters: ChapterDirector = add_child_autofree(ChapterDirector.new())
	var director: MonsterDirector = add_child_autofree(MonsterDirector.new())
	chapters.chapter = 3
	assert_eq(director.next_scare(), MonsterDirector.SCARES_BY_CHAPTER[3][0])
	chapters.chapter = 4
	director._on_chapter_changed(4)
	assert_eq(director.next_scare(), MonsterDirector.SCARES_BY_CHAPTER[4][0], "the used list starts again in a new chapter")


# ---- MA-30: lit places ---------------------------------------------------------------------------

func test_a_lit_area_counts_only_while_its_lamp_is_on() -> void:
	var lamp: OmniLight3D = add_child_autofree(OmniLight3D.new())
	lamp.visible = false
	var area: LitArea = LitArea.new()
	area.size = Vector3(10.0, 4.0, 10.0)
	area.position = Vector3(0.0, 0.0, 20.0)
	area.lamps.append(lamp)
	add_child_autofree(area)
	assert_false(LitArea.any_contains(get_tree(), Vector3(0.0, 1.0, 20.0)), "dark lamp, dark place")
	lamp.visible = true
	assert_true(LitArea.any_contains(get_tree(), Vector3(0.0, 1.0, 20.0)))
	_player.global_position = Vector3(0.0, 0.05, 20.0)
	await wait_physics_frames(2)
	var found: Array[Dictionary] = _cow._candidates()
	assert_eq(found[0]["in_light"], 1.0, "the cow treats a player in a lit place as lit")
