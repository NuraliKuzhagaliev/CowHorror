extends GutTest
## Arman's face: it is frightened when he is, it shouts when he shouts, and it is his own again afterwards. Names that lie over
## each other move apart.

var _arman: ArmanNpc


func before_each() -> void:
	_arman = add_child_autofree(ArmanNpc.new())


func _painted() -> Texture2D:
	var paint: Material = _arman._head.get_active_material(0)
	return (paint as ShaderMaterial).get_shader_parameter(&"albedo_tex") as Texture2D if paint is ShaderMaterial else (paint as StandardMaterial3D).albedo_texture


func test_every_face_has_its_picture_and_the_jaw_goes_with_it() -> void:
	var own: Texture2D = _painted()
	for face: ArmanNpc.Face in [ArmanNpc.Face.AFRAID, ArmanNpc.Face.LOOKS_DOWN, ArmanNpc.Face.SHOUTS]:
		_arman.face = face
		await wait_seconds(0.2)
		assert_eq(_painted(), ArmanNpc.FACES[face])
		assert_almost_eq(_arman._jaw.amount_of(ScareFace.MOUTH), ArmanNpc.JAWS[face], 0.01)
	assert_ne(_arman._head.find_blend_shape_by_name(ScareFace.MOUTH), -1, "the head has a jaw")
	_arman.face = ArmanNpc.Face.CALM
	await wait_seconds(0.2)
	assert_eq(_painted(), own)
	assert_eq(_arman._jaw.amount_of(ScareFace.MOUTH), 0.0)


func test_running_for_his_life_he_is_afraid_and_dead_he_is_not() -> void:
	_arman.play(ArmanNpc.CLIP_PANIC)
	assert_eq(_arman.shown_face(), ArmanNpc.Face.AFRAID)
	_arman.play(&"idle")
	assert_eq(_arman.shown_face(), ArmanNpc.Face.CALM)
	_arman.face = ArmanNpc.Face.SHOUTS
	_arman.set_variant(ArmanNpc.VARIANT_DEAD)
	await wait_seconds(0.2)
	assert_eq(_painted(), ArmanNpc.DEAD_TEXTURE)


func test_over_the_river_he_shouts_looks_down_once_and_shouts_as_the_span_breaks() -> void:
	assert_eq(BridgeHand.face_at(0.3), ArmanNpc.Face.SHOUTS, "as he calls for the hand")
	var breaks: float = BridgeCollapse.breaks_at() - BridgeCollapse.strip_falls_at(0)
	assert_eq(BridgeHand.face_at(breaks + 0.1), ArmanNpc.Face.SHOUTS)
	var glances: int = 0
	var before: ArmanNpc.Face = ArmanNpc.Face.AFRAID
	for tick: int in roundi(BridgeHand.over_at() * 60.0):
		var face: ArmanNpc.Face = BridgeHand.face_at(tick / 60.0)
		assert_ne(face, ArmanNpc.Face.CALM)
		glances += int(face == ArmanNpc.Face.LOOKS_DOWN and before != face)
		before = face
	assert_eq(glances, 1)
	assert_lt(BridgeHand.LOOKS_DOWN.y, breaks, "the glance is over before the span breaks")


func test_names_move_apart_only_where_they_meet() -> void:
	var size: Vector2 = Vector2(0.1, 0.02)
	var apart: PackedFloat32Array = NameTag.lifts([NameTag.Seen.new(Vector2.ZERO, size), NameTag.Seen.new(Vector2(0.3, 0.0), size)] as Array[NameTag.Seen])
	assert_eq(Array(apart), [0.0, 0.0])
	var seen: Array[NameTag.Seen] = [
		NameTag.Seen.new(Vector2.ZERO, size), NameTag.Seen.new(Vector2(0.02, 0.01), size), NameTag.Seen.new(Vector2(-0.03, -0.01), size),
	]
	var lifts: PackedFloat32Array = NameTag.lifts(seen)
	assert_eq(lifts[0], 0.0, "the nearest stays")
	for one: int in 3:
		for other: int in one:
			assert_gt(absf(seen[one].middle.y + lifts[one] - seen[other].middle.y - lifts[other]), size.y * 2.0, "%d over %d" % [one, other])
