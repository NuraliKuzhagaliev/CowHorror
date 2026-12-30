class_name Vfx
extends RefCounted
## Small particle effects in the same crude style as the rest of the picture: flat, unlit
## squares that pop, fall and fade. Everything here is cosmetic: it runs on each peer from
## events they already receive, and nothing is sent over the network for it.
## Bursts and flashes go in the physics step, never between it and the drawing: whatever is deleted there makes the
## engine forget for one picture where moving things came from, and FSR 2 (WorldPicture) smears them.

const BURST_LIFETIME: float = 0.8

static var _square: QuadMesh


static func _square_mesh() -> QuadMesh:
	if _square == null:
		_square = QuadMesh.new()
		_square.size = Vector2.ONE
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.vertex_color_use_as_albedo = true
		# Sparks must not vanish into the level's fog.
		material.disable_fog = true
		material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		# Specks that float right in front of the camera would be huge squares; they fade out.
		material.distance_fade_min_distance = 0.4
		material.distance_fade_max_distance = 1.4
		_square.material = material
	return _square


## A one-shot burst: sparks, shards, dust. Each piece is a small unlit box thrown on a
## ballistic arc by a tween (billboard particles came out far too small inside the level's
## viewport). The pieces remove themselves when they fade.
static func burst(anchor: Node, where: Vector3, color: Color, count: int = 16, speed: float = 4.0, size: float = 0.06, gravity: float = 9.0, life: float = BURST_LIFETIME) -> Node3D:
	if anchor == null or not anchor.is_inside_tree():
		return null
	var holder: Node3D = Node3D.new()
	anchor.get_tree().root.add_child(holder)
	holder.global_position = where
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	material.disable_fog = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3.ONE * size
	mesh.material = material
	for index: int in maxi(count, 1):
		var piece: MeshInstance3D = MeshInstance3D.new()
		piece.mesh = mesh
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(piece)
		var direction: Vector3 = Vector3(randf_range(-1.0, 1.0), randf_range(0.2, 1.2), randf_range(-1.0, 1.0)).normalized()
		var velocity: Vector3 = direction * speed * randf_range(0.4, 1.0)
		var tween: Tween = piece.create_tween()
		tween.tween_method(func(t: float) -> void:
			piece.position = velocity * t + Vector3(0.0, -0.5 * gravity * t * t, 0.0), 0.0, life, life)
	anchor.get_tree().create_timer(life, true, true).timeout.connect(holder.queue_free)
	return holder


## A steady puff that rises, for smoke and exhaust; the caller owns it and frees it.
static func smoke(parent: Node3D, color: Color = Color(0.45, 0.45, 0.45, 0.6), rate: int = 8, size: float = 0.25) -> CPUParticles3D:
	var particles: CPUParticles3D = _make(color, rate * 2, size, 2.0)
	particles.direction = Vector3.UP
	particles.spread = 20.0
	particles.initial_velocity_min = 0.4
	particles.initial_velocity_max = 0.9
	particles.gravity = Vector3(0.0, 0.3, 0.0)
	particles.scale_amount_curve = _grow_curve()
	particles.emitting = false
	parent.add_child(particles)
	return particles


## Specks of dust hanging in the air of a room; they drift slowly and never end.
static func dust(parent: Node3D, extents: Vector3, count: int = 60) -> CPUParticles3D:
	var particles: CPUParticles3D = _make(Color(1.0, 0.95, 0.8, 0.45), count, 0.035, 9.0)
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	particles.emission_box_extents = extents
	particles.direction = Vector3.UP
	particles.spread = 180.0
	particles.initial_velocity_min = 0.02
	particles.initial_velocity_max = 0.12
	particles.gravity = Vector3.ZERO
	particles.emitting = true
	parent.add_child(particles)
	return particles


## A brief bright light, for a flash or a bang.
static func flash(anchor: Node, where: Vector3, color: Color, energy: float = 3.0, reach: float = 8.0, seconds: float = 0.2) -> OmniLight3D:
	if anchor == null or not anchor.is_inside_tree():
		return null
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.shadow_enabled = false
	anchor.get_tree().root.add_child(light)
	light.global_position = where
	var tween: Tween = light.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(light, "light_energy", 0.0, seconds)
	tween.tween_callback(light.queue_free)
	return light


static func _make(color: Color, count: int, size: float, life: float) -> CPUParticles3D:
	var particles: CPUParticles3D = CPUParticles3D.new()
	# The size is in the mesh itself: scaling a billboard particle came out far too large.
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(size, size)
	quad.material = _square_mesh().material
	particles.mesh = quad
	particles.amount = maxi(count, 1)
	particles.lifetime = life
	particles.color = color
	particles.scale_amount_min = 0.6
	particles.scale_amount_max = 1.0
	particles.color_ramp = _fade_ramp()
	particles.local_coords = false
	return particles


static func _fade_ramp() -> Gradient:
	var ramp: Gradient = Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1))
	ramp.set_color(1, Color(1, 1, 1, 0))
	return ramp


static func _grow_curve() -> Curve:
	var curve: Curve = Curve.new()
	curve.add_point(Vector2(0.0, 0.5))
	curve.add_point(Vector2(1.0, 1.6))
	return curve
