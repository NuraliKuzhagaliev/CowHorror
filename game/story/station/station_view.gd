class_name StationView
extends RefCounted
## What the two extra cameras of the shop (the door as a mirror, the monitor over the till) have in common.


## An air of their own, without the fog and the glow of the night: cheap, and never darker than they can bear.
static func plain_air(colour: Color, energy: float) -> Environment:
	var air: Environment = Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color(0.004, 0.005, 0.007)
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = colour
	air.ambient_light_energy = energy
	air.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	return air


static func make(parent: Node, size: Vector2i, air: Environment, layers: int) -> SubViewport:
	var view: SubViewport = SubViewport.new()
	view.name = "View"
	view.size = size
	view.msaa_3d = Viewport.MSAA_DISABLED
	view.positional_shadow_atlas_size = 0
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	parent.add_child(view)
	var camera: Camera3D = Camera3D.new()
	camera.name = "Camera"
	camera.cull_mask = layers
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.environment = air
	view.add_child(camera)
	camera.make_current()
	return view
