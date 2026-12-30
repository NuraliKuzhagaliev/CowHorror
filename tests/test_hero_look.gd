extends GutTest
## The heroes are clean in the menu and in chapter 1 and dirty from the farm on, whichever way one gets there; whatever is
## made of them (the dead, torn pieces, figures in dreams, the own body) wears the same (HeroLook).

const MAIN: PackedScene = preload("res://core/main.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const LEVELS: String = "res://levels/%s/%s.tscn"
const TEST_PROFILE: String = "user://test_hero_look_profile.cfg"


func after_each() -> void:
	HeroLook.is_dirty = false
	DirAccess.remove_absolute(TEST_PROFILE)
	SaveData.remove(SaveData.PATH)


func _enter(folder: String) -> void:
	HeroLook.enter(LEVELS % [folder, folder], get_tree())


## The file names of all pictures of heroes on this model.
func _worn(model: Node) -> PackedStringArray:
	var found: PackedStringArray = []
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		for surface: int in mesh.mesh.get_surface_count():
			found.append_array(_picture(mesh.get_active_material(surface)))
	return found


func _picture(material: Material) -> PackedStringArray:
	var paint: ShaderMaterial = material as ShaderMaterial
	var picture: Texture2D = paint.get_shader_parameter(&"albedo_tex") as Texture2D if paint != null else null
	if picture == null or not picture.resource_path.begins_with(HeroLook.HOME):
		return []
	return [picture.resource_path.trim_prefix(HeroLook.HOME)]


func _assert_wears(model: Node, dirty: bool, who: String) -> void:
	var worn: PackedStringArray = _worn(model)
	assert_gt(worn.size(), 1, "%s wears pictures" % who)
	var wanted: Array = HeroLook.PICTURES.values() if dirty else HeroLook.PICTURES.keys()
	for picture: String in worn:
		assert_has(wanted, picture, "%s, %s" % [who, "dirty" if dirty else "clean"])


func test_which_chapter_wears_what() -> void:
	var levels: Array = (load("res://core/main.gd") as GDScript).get_script_constant_map()["LEVELS"]
	for chapter: int in range(1, Chapters.count() + 1):
		assert_eq(HeroLook.is_dirty_in(levels[Chapters.level_index(chapter)]), chapter > 1, "chapter %d" % chapter)
	assert_false(HeroLook.is_dirty_in(levels[0]), "behind the menu")
	assert_false(HeroLook.is_dirty_in(LEVELS % ["steppe_road", "steppe_road"]), "the second half of chapter 1")


func test_both_pictures_of_a_pair_fit_the_same_model() -> void:
	for clean: String in HeroLook.PICTURES:
		var first: Texture2D = load(HeroLook.HOME + clean) as Texture2D
		var second: Texture2D = load(HeroLook.HOME + HeroLook.PICTURES[clean]) as Texture2D
		assert_eq(first.get_size(), second.get_size(), clean)
		assert_eq(int(first.get_size().x) % 4, 0, "%s: an odd width is padded by the card and shifts the picture" % clean)
		assert_false(first.get_image().has_mipmaps() or second.get_image().has_mipmaps(), "the shader never reads them: %s" % clean)


func test_the_dead_the_torn_and_the_dreamt_wear_the_same_set() -> void:
	for folder: String in ["riverside_road", "farmstead", "steppe_road"]:
		_enter(folder)
		var dirty: bool = folder == "farmstead"
		for hero: int in Player.BODY_MODELS.size():
			var body: KillBody = autofree(KillBody.create(hero))
			_assert_wears(body, dirty, "the body of %d" % hero)
			for side: int in 2:
				var arm: ArrayMesh = KillPieces.arm_of(body, side)[0]
				var seen: int = 0
				for surface: int in arm.get_surface_count():
					for picture: String in _picture(arm.surface_get_material(surface)):
						seen += 1
						assert_has(HeroLook.PICTURES.values() if dirty else HeroLook.PICTURES.keys(), picture, "arm %d of %d" % [side, hero])
				assert_gt(seen, 0)
			_assert_wears(autofree(DeathScene.fallen({"character": hero})), dirty, "the fallen %d" % hero)
			_assert_wears(autofree(DreamFigure.friend(hero)), dirty, "the dreamt %d" % hero)


func test_arman_and_the_couple_stay_as_they_are() -> void:
	_enter("farmstead")
	for picture: String in _worn(autofree(DreamFigure.friend(-1))):
		assert_true(picture.begins_with("p5/"), picture)
	for picture: String in _worn(autofree(KillBody.create_from(ArmanNpc.MODEL, -5))):
		assert_true(picture.begins_with("p5/"), picture)


func test_who_is_there_already_changes_with_the_level_own_body_and_friend() -> void:
	_enter("steppe_road")
	var team: Array[Player] = []
	for hero: int in 4:
		var player: Player = PLAYER.instantiate() as Player
		player.name = str(hero + 1)
		player.character = hero
		# The first is this peer's own (its body has a shader of its own), the others are seen from outside.
		player.set_multiplayer_authority(hero + 1)
		player.position = Vector3(hero * 2.0, 0.0, 0.0)
		add_child_autofree(player)
		team.append(player)
	await wait_physics_frames(2)
	for folder: String in ["steppe_road", "farmstead", "riverside_road"]:
		_enter(folder)
		for player: Player in team:
			_assert_wears(player.get_node(^"%Body"), folder == "farmstead", "player %s in %s" % [player.name, folder])


func test_the_own_hands_of_timur_change_too() -> void:
	_enter("farmstead")
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	add_child_autofree(player)
	await wait_physics_frames(2)
	assert_has(_worn(player.get_node(^"%Body")), "timur_skater/tex_timur_hand_dirty.png")
	_enter("sandbox")
	assert_has(_worn(player.get_node(^"%Body")), "timur_skater/timur_skater_tex_hand.png")


# ---- the ways into a chapter in the real game ---------------------------------------------------------------------------

func _game() -> Node:
	var main: Node = MAIN.instantiate()
	main.set("play_scenes", false)
	add_child_autofree(main)
	await get_tree().process_frame
	ChapterDirector.current.profile_path = TEST_PROFILE
	ChapterDirector.current.cooldown_msec = 0
	return main


func _arrive(main: Node, folder: String) -> void:
	await wait_until(func() -> bool:
		var level: Node = main.get_node_or_null(^"Screen/SubViewport/Level")
		return level != null and level.scene_file_path == LEVELS % [folder, folder] and level.is_node_ready(), 20.0)
	await wait_physics_frames(3)


func _assert_team(main: Node, dirty: bool, way: String) -> void:
	var players: Array[Node] = main.get_node(^"%Players").get_children()
	assert_gt(players.size(), 0, way)
	for player: Node in players:
		_assert_wears(player.get_node(^"%Body"), dirty, way)


func test_by_the_story_the_list_a_checkpoint_and_back_to_the_menu() -> void:
	var main: Node = await _game()
	_assert_team(main, false, "the menu")
	main.call(&"_start_story")
	await _arrive(main, "riverside_road")
	_assert_team(main, false, "a new story")
	ChapterDirector.current.complete_chapter()
	await _arrive(main, "farmstead")
	_assert_team(main, true, "the story goes on")
	await wait_until(func() -> bool: return not CheckpointService.current.last.is_empty(), 5.0)
	var save: Dictionary = CheckpointService.current.last.duplicate(true)
	assert_false(save.is_empty(), "the farm has written a checkpoint")
	main.call(&"_start_chapter", 1)
	await _arrive(main, "riverside_road")
	_assert_team(main, false, "chapter 1 from the list")
	main.call(&"_enter_saved_game", save)
	await _arrive(main, "farmstead")
	_assert_team(main, true, "a checkpoint of the farm")
	main.call(&"_back_to_main_menu")
	await _arrive(main, "sandbox")
	_assert_team(main, false, "the menu again")
	main.call(&"_start_chapter", 2)
	await _arrive(main, "farmstead")
	_assert_team(main, true, "chapter 2 from the list")


func test_by_joining_a_game_that_is_at_the_farm() -> void:
	var main: Node = await _game()
	# What the host tells a newcomer (JoinHandshake): the level and the story; nothing about clothes.
	main.call(&"_build_running_game", {"serial": 3, "level": Chapters.level_index(2), "story": ChapterDirector.current.share()})
	await _arrive(main, "farmstead")
	assert_true(HeroLook.is_dirty)
	_assert_team(main, true, "a late joiner")
