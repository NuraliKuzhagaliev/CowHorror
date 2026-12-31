extends GutTest
## What comes out of the pocket in the dark is drawn once behind the first loading picture (LightWarmUp): every look the player's own hand can give it, or
## the first press of the light key in a game stands still for half a second.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")


func _shader_modes(root: Node, only: String = "") -> Array[String]:
	var modes: Array[String] = []
	for node: Node in root.find_children("*" + only, "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		for surface: int in mesh.mesh.get_surface_count() if mesh.mesh != null else 0:
			var plain: BaseMaterial3D = mesh.get_active_material(surface) as BaseMaterial3D
			if plain != null:
				modes.append("%s clip %s view %s glow %s cull %d" % [mesh.name, plain.use_z_clip_scale, plain.use_fov_override, plain.emission_enabled, plain.cull_mode])
	return modes


func test_it_shows_every_look_of_a_light_in_the_own_hand_and_goes() -> void:
	var warm: LightWarmUp = LightWarmUp.new()
	add_child(warm)
	var known: Array[String] = _shader_modes(warm)
	var player: Player = add_child_autofree(PLAYER.instantiate()) as Player
	player.set_physics_process(false)
	await wait_process_frames(3)
	assert_false(is_instance_valid(warm) and not warm.is_queued_for_deletion() and warm._left < 0, "it goes while the picture is still up")
	player.pocket_light.shine(PocketLight.Kind.PHONE)
	await wait_seconds(0.8)
	var phone: Node3D = player.animator.light_model(ItemCatalog.PHONE)
	assert_not_null(phone)
	for mode: String in _shader_modes(phone):
		assert_has(known, mode, "the phone in the hand")
	player.pocket_light.read(true)
	await wait_seconds(1.0)
	for mode: String in _shader_modes(player.animator.light_model(ItemCatalog.PHONE)):
		assert_has(known, mode, "the phone before the face")
	await wait_process_frames(2)
	assert_false(is_instance_valid(warm))


func test_the_glass_of_a_burning_flashlight_is_the_one_that_was_warmed() -> void:
	var warm: LightWarmUp = add_child_autofree(LightWarmUp.new()) as LightWarmUp
	var known: Array[String] = _shader_modes(warm, "_lens")
	assert_true(known.any(func(mode: String) -> bool: return mode.contains("clip true") and mode.contains("glow true")), str(known))
	warm.set_process(false)


func test_it_is_over_before_the_loading_picture_opens() -> void:
	assert_lt(LightWarmUp.FRAMES, LevelLoader.COVERED_FRAMES)
