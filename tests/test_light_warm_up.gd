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


## The engine makes another shader of each switch of a plain material.
func _kind(plain: BaseMaterial3D) -> String:
	var on: Array[String] = []
	for property: Dictionary in plain.get_property_list():
		var value: Variant = plain.get(property["name"])
		if int(property["usage"]) & PROPERTY_USAGE_STORAGE and (value is bool and bool(value) or value is int and int(value) != 0):
			on.append("%s %s" % [property["name"], value])
	# (Neither goes into a shader.)
	return ", ".join(on.filter(func(one: String) -> bool: return not one.begins_with("metadata") and not one.begins_with("render_priority")))


func _plain_kinds(root: Node) -> Dictionary[String, bool]:
	var found: Dictionary[String, bool] = {}
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		for surface: int in mesh.mesh.get_surface_count() if mesh.mesh != null else 0:
			var plain: BaseMaterial3D = mesh.get_active_material(surface) as BaseMaterial3D
			if plain != null:
				found[_kind(plain)] = true
	return found


func _model(data: ItemData, as_in_a_level: bool) -> Node3D:
	var model: Node3D = add_child_autofree(data.model.instantiate()) as Node3D
	if as_in_a_level:
		PsxMaterial.apply_to(model)
	return model


func test_nothing_a_hand_can_hold_is_new_to_the_card() -> void:
	var warm: LightWarmUp = add_child_autofree(LightWarmUp.new()) as LightWarmUp
	warm.set_process(false)
	var known: Dictionary[String, bool] = _plain_kinds(warm)
	var seen: int = 0
	for file: String in DirAccess.get_files_at(ItemCatalog.DIR):
		var data: ItemData = load(ItemCatalog.DIR + file) as ItemData
		if data == null or data.model == null:
			continue
		seen += 1
		var model: Node3D = _model(data, true)
		for near: float in [HeldLook.NEAR, 1.0]:
			HeldLook.show(model, 0.0, near)
			for kind: String in _plain_kinds(model):
				assert_has(known, kind, "%s in the hand, near %.1f" % [file, near])
	assert_gt(seen, 40)


## It goes up before the face in the middle of the tree scene; it was the longest freeze of the game.
func test_the_camcorder_at_the_eye_is_new_to_the_card_in_nothing() -> void:
	var warm: LightWarmUp = add_child_autofree(LightWarmUp.new()) as LightWarmUp
	warm.set_process(false)
	var known: Dictionary[String, bool] = _plain_kinds(warm)
	for as_in_a_level: bool in [false, true]:
		var model: Node3D = _model(ItemCatalog.data(ItemCatalog.CAMERA), as_in_a_level)
		for look: Vector2 in [Vector2(0.0, HeldLook.NEAR), Vector2(40.0, 1.0), Vector2(40.0, HeldLook.NEAR), Vector2(0.0, 1.0)]:
			HeldLook.show(model, look.x, look.y)
			for kind: String in _plain_kinds(model):
				assert_has(known, kind, "angle %.0f, near %.1f" % [look.x, look.y])


func test_what_is_held_looks_as_it_did() -> void:
	var model: Node3D = _model(ItemCatalog.data(&"bottle"), true)
	var mesh: MeshInstance3D = model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	HeldLook.show(model, 0.0, 1.0)
	var plain: BaseMaterial3D = mesh.get_active_material(0) as BaseMaterial3D
	assert_eq(plain.z_clip_scale, 1.0, "at its real depth")
	assert_eq(plain.emission, Color.BLACK)
	assert_null(plain.emission_texture)
	HeldLook.show(model, 0.0, HeldLook.NEAR)
	assert_almost_eq(plain.z_clip_scale, HeldLook.NEAR, 0.001)


func test_the_wet_hand_of_the_fridge_was_drawn() -> void:
	var warm: LightWarmUp = add_child_autofree(LightWarmUp.new()) as LightWarmUp
	warm.set_process(false)
	assert_true(warm.find_children("*", "MeshInstance3D", true, false).any(func(node: Node) -> bool:
		var paint: ShaderMaterial = (node as MeshInstance3D).material_override as ShaderMaterial
		return paint != null and paint.shader == WetPalm.SHADER))


func test_it_is_over_before_the_loading_picture_opens() -> void:
	assert_lt(LightWarmUp.FRAMES, LevelLoader.COVERED_FRAMES)
