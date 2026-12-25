extends GutTest
## The painted sky of map set v23: one environment and one light a level, a change ends where it was asked to end.


func _rig(kind: SkyRig.Kind) -> SkyRig:
	var level: Node3D = add_child_autofree(Node3D.new())
	return SkyRig.create(level, kind)


func test_every_sky_has_its_picture_and_builds_one_environment() -> void:
	for kind: SkyRig.Kind in [SkyRig.Kind.SUNSET, SkyRig.Kind.NIGHT_STARS, SkyRig.Kind.NIGHT_CLOUDS, SkyRig.Kind.DAWN, SkyRig.Kind.RED_MOON, SkyRig.Kind.ECLIPSE]:
		assert_true(ResourceLoader.exists(SkyRig.PICTURES % SkyRig.looks(kind).picture))
	var rig: SkyRig = _rig(SkyRig.Kind.SUNSET)
	assert_eq(rig.get_parent().find_children("*", "WorldEnvironment", true, false).size(), 1)
	assert_not_null(rig.get_parent().get_node_or_null(^"Moon"))


func test_a_change_ends_at_the_sky_asked_for() -> void:
	var rig: SkyRig = _rig(SkyRig.Kind.NIGHT_STARS)
	rig.change_to(SkyRig.Kind.NIGHT_CLOUDS, 0.2)
	await wait_seconds(0.4)
	assert_eq(rig.kind, SkyRig.Kind.NIGHT_CLOUDS)
	assert_eq(rig.environment.fog_light_color, SkyRig.looks(SkyRig.Kind.NIGHT_CLOUDS).fog)


func test_a_vision_goes_by_and_leaves_the_sky_as_it_was() -> void:
	var rig: SkyRig = _rig(SkyRig.Kind.NIGHT_CLOUDS)
	rig.vision(SkyRig.Kind.RED_MOON, 0.05, 0.1)
	await wait_seconds(0.5)
	assert_eq(rig.kind, SkyRig.Kind.NIGHT_CLOUDS)
	assert_almost_eq(rig.light.light_energy, SkyRig.looks(SkyRig.Kind.NIGHT_CLOUDS).sun_energy, 0.001)
