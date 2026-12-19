class_name KillVfx
extends Node3D
## Blood for the kill scene in the game's crude PS1 look (docs/KILL_SCENE.md): flat unlit dark-red specks thrown on
## ballistic arcs (a burst at a wound, a pulsing jet from a stump) and a hard-edged pool decal on the floor. Measured, not
## a fountain: a few dozen specks per wound. Each effect takes a seed from the kill event, so the specks fly the same way on
## every peer (only cosmetic: nothing here is sent or decides anything). The node removes itself when its last speck lands.

const COLORS: Array[Color] = [Color(0.42, 0.015, 0.02), Color(0.3, 0.01, 0.015), Color(0.55, 0.04, 0.03)]
const SPECK_SIZE: float = 0.045
const GRAVITY: float = 9.8
## A speck that has not landed after this long is dropped.
const SPECK_LIFE: float = 1.6
## Pool texture size (pixels) and the threshold of its hard edge.
const POOL_PIXELS: int = 32
const POOL_EDGE: float = 0.5
## Height of the pool's projection box (metres): floor only.
const DEPTH: float = 0.16

static var _mesh: BoxMesh
static var _materials: Array[StandardMaterial3D] = []

## Where specks stop (the floor under the scene).
var ground_y: float = 0.0

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _specks: Array[MeshInstance3D] = []
var _velocities: PackedVector3Array = PackedVector3Array()
var _ages: PackedFloat32Array = PackedFloat32Array()
## A jet: emits from `_source` along its local `_jet_dir` until `_jet_left` runs out.
var _source: Node3D
var _jet_dir: Vector3 = Vector3.UP
var _jet_left: float = 0.0
var _jet_rate: float = 0.0
var _jet_speed: float = 0.0
var _jet_clock: float = 0.0
var _jet_carry: float = 0.0


## A one-shot burst of `count` specks at `at`, thrown about `direction` (world) at up to `speed` m/s.
static func splash(parent: Node, at: Vector3, direction: Vector3, seed_value: int, count: int, speed: float, floor_y: float) -> KillVfx:
	var fx: KillVfx = _make(parent, seed_value, floor_y)
	if fx == null:
		return null
	for index: int in count:
		fx._spawn(at, fx._spread(direction, 0.55) * speed * fx._rng.randf_range(0.35, 1.0))
	return fx


## A pulsing jet from `source` (follows it) along its local `local_direction` for `seconds`, `rate` specks per second.
static func jet(parent: Node, source: Node3D, local_direction: Vector3, seed_value: int, seconds: float, rate: float, speed: float, floor_y: float) -> KillVfx:
	var fx: KillVfx = _make(parent, seed_value, floor_y)
	if fx == null:
		return null
	fx._source = source
	fx._jet_dir = local_direction.normalized() if local_direction.length() > 0.001 else Vector3.UP
	fx._jet_left = seconds
	fx._jet_rate = rate
	fx._jet_speed = speed
	return fx


## A pool decal on the floor: `at` in `parent`'s space, growing to `radius` over `grow` seconds (0 = at once).
static func pool(parent: Node3D, at: Vector3, radius: float, grow: float, seed_value: int) -> Decal:
	var decal: Decal = Decal.new()
	decal.name = "Pool"
	decal.texture_albedo = _pool_texture(seed_value)
	# Dark, almost black-red: old blood on dirt, not paint. A thin box, so it marks the floor and not the body on it.
	decal.modulate = Color(0.34, 0.02, 0.02)
	decal.albedo_mix = 0.92
	decal.upper_fade = 0.3
	decal.lower_fade = 0.3
	decal.cull_mask = 1
	decal.position = at + Vector3.UP * 0.04
	decal.rotation.y = float(posmod(seed_value, 360)) * PI / 180.0
	var full: Vector3 = Vector3(radius * 2.0, DEPTH, radius * 2.0)
	parent.add_child(decal)
	if grow <= 0.0:
		decal.size = full
	else:
		decal.size = Vector3(0.05, DEPTH, 0.05)
		var tween: Tween = decal.create_tween()
		tween.tween_property(decal, ^"size", full, grow).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	return decal


static func _make(parent: Node, seed_value: int, floor_y: float) -> KillVfx:
	if parent == null or not parent.is_inside_tree():
		return null
	var fx: KillVfx = KillVfx.new()
	fx.name = "Blood"
	fx._rng.seed = seed_value
	fx.ground_y = floor_y
	parent.add_child(fx)
	fx.top_level = true
	fx.global_transform = Transform3D.IDENTITY
	return fx


func _process(delta: float) -> void:
	_emit_jet(delta)
	var index: int = _specks.size() - 1
	while index >= 0:
		var speck: MeshInstance3D = _specks[index]
		_ages[index] += delta
		_velocities[index] += Vector3.DOWN * GRAVITY * delta
		speck.position += _velocities[index] * delta
		if speck.position.y <= ground_y or _ages[index] >= SPECK_LIFE:
			speck.queue_free()
			_specks.remove_at(index)
			_velocities.remove_at(index)
			_ages.remove_at(index)
		index -= 1
	if _specks.is_empty() and _jet_left <= 0.0:
		queue_free()


func _emit_jet(delta: float) -> void:
	if _jet_left <= 0.0 or _source == null or not is_instance_valid(_source):
		_jet_left = 0.0
		return
	_jet_left -= delta
	_jet_clock += delta
	# A heart pumps it: strong, weak, strong.
	var pulse: float = 0.45 + 0.55 * maxf(sin(_jet_clock * TAU * 1.6), 0.0)
	_jet_carry += _jet_rate * delta * pulse
	var direction: Vector3 = (_source.global_basis * _jet_dir).normalized()
	while _jet_carry >= 1.0:
		_jet_carry -= 1.0
		_spawn(_source.global_position, _spread(direction, 0.25) * _jet_speed * pulse * _rng.randf_range(0.6, 1.0))


func _spread(direction: Vector3, amount: float) -> Vector3:
	var base: Vector3 = direction.normalized() if direction.length() > 0.001 else Vector3.UP
	var jitter: Vector3 = Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0)) * amount
	return (base + jitter).normalized()


func _spawn(at: Vector3, velocity: Vector3) -> void:
	var speck: MeshInstance3D = MeshInstance3D.new()
	speck.mesh = KillVfx._speck_mesh()
	speck.material_override = _materials[_rng.randi_range(0, _materials.size() - 1)]
	speck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var scale_by: float = _rng.randf_range(0.6, 1.4)
	speck.scale = Vector3.ONE * scale_by
	add_child(speck)
	speck.position = at
	_specks.append(speck)
	_velocities.append(velocity)
	_ages.append(0.0)


## One speck of each colour under `holder`, so that they are ready before the first wound.
static func warm_up(holder: Node3D) -> void:
	for index: int in COLORS.size():
		var speck: MeshInstance3D = MeshInstance3D.new()
		speck.mesh = _speck_mesh()
		speck.material_override = _materials[index]
		holder.add_child(speck)


static func _speck_mesh() -> BoxMesh:
	if _mesh == null:
		_mesh = BoxMesh.new()
		_mesh.size = Vector3.ONE * SPECK_SIZE
		for color: Color in COLORS:
			var material: StandardMaterial3D = StandardMaterial3D.new()
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			material.albedo_color = color
			material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			_materials.append(material)
	return _mesh


## A blob with a ragged edge from the seed, 32 px, hard alpha (no soft PS1-breaking fade).
static func _pool_texture(seed_value: int) -> ImageTexture:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var lobes: Array[Vector3] = []
	for index: int in 5:
		var angle: float = rng.randf() * TAU
		var reach: float = rng.randf_range(0.15, 0.4)
		lobes.append(Vector3(cos(angle) * reach, sin(angle) * reach, rng.randf_range(0.12, 0.25)))
	var image: Image = Image.create(POOL_PIXELS, POOL_PIXELS, false, Image.FORMAT_RGBA8)
	for y: int in POOL_PIXELS:
		for x: int in POOL_PIXELS:
			var u: float = (float(x) + 0.5) / POOL_PIXELS * 2.0 - 1.0
			var v: float = (float(y) + 0.5) / POOL_PIXELS * 2.0 - 1.0
			var value: float = 1.0 - Vector2(u, v).length() / 0.6
			for lobe: Vector3 in lobes:
				value = maxf(value, 1.0 - Vector2(u - lobe.x, v - lobe.y).length() / lobe.z)
			var inside: bool = value >= POOL_EDGE - 0.5 + rng.randf() * 0.1
			var shade: float = 0.75 + 0.25 * clampf(value, 0.0, 1.0)
			image.set_pixel(x, y, Color(shade, shade, shade, 1.0 if inside else 0.0))
	return ImageTexture.create_from_image(image)
