extends Node3D
## Capture helper for Zorka's decay and regeneration (not shipped). Run with Movie Maker:
## `godot --path . res://tools/capture_zorka_combat.tscn --write-movie <dir>/f.png --fixed-fps 30 --quit-after N -- MODE [STAGE]`
## MODE: cycle (decay from 0.3 s, regeneration from 8.0 s, the camera of the artist's preview) | chase (first person,
## she runs at the camera in the dark) | side (the run from the side) | skull (a close-up of her head from the view of the
## artist's s2_skull.png; from S0 it plays the decay, from S2 it holds the artist's own S2 head) | giant (stage 3.5: the
## decay, then her flesh legs grow to `Zorka.GIANT_LEGS` and she runs on the spot, seen from the side).  STAGE: 0, 1 or 2.

const DECAY_AT: float = 0.3
const REGEN_AT: float = 8.0

var _mode: String = "cycle"
var _t: float = 0.0
var _camera: Camera3D
var _holder: Node3D
var _form: ZorkaForm
var _face: ZorkaHead
var _decayed: bool = false
var _regenerated: bool = false


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		_mode = args[0]
	var stage: int = int(args[1]) if args.size() > 1 else ZorkaClips.Stage.S0
	var dark: bool = _mode == "chase"
	_light(dark)
	Graybox.box(self, Vector3(120.0, 1.0, 120.0), Vector3(0.0, -0.5, 0.0), Color(0.42, 0.42, 0.42) if not dark else Color(0.2, 0.22, 0.17))
	_holder = Node3D.new()
	add_child(_holder)
	_form = ZorkaForm.new()
	_holder.add_child(_form)
	_form.setup(stage)
	_form.set_intent(ZorkaClips.Intent.STARE)
	_form.face_fell.connect(_on_face_fell)
	_camera = Camera3D.new()
	_camera.far = 200.0
	_camera.fov = 40.0
	add_child(_camera)
	_camera.make_current()
	match _mode:
		"cycle":
			# The preview's view: her left side, head to the left of the picture, a little from the front and above.
			_camera.position = Vector3(-7.6, 2.3, -3.2)
			_camera.look_at(Vector3(0.0, 1.1, -0.1))
		"skull":
			_camera.fov = 38.0
			_camera.position = Vector3(-1.35, 1.7, -2.45)
			_camera.look_at(Vector3(0.0, 1.2, -1.2))
			var face: MeshInstance3D = _form.face_mesh()
			print("FACE_AABB ", face.mesh.get_aabb())
			for part_name: String in ["zorka_skull_s2", "zorka_socket_s2", "zorka_face_rim_s2", "zorka_flap_face_s2", "zorka_hide_glint"]:
				var part: MeshInstance3D = _form.part(part_name)
				if part != null:
					print("PART ", part_name, " ", part.mesh.get_aabb())
		"chase":
			_form.set_decay(ZorkaCombat.TOTAL, 0)
			_form.set_intent(ZorkaClips.Intent.MOVE)
			_holder.position = Vector3(0.0, 0.0, -26.0)
			_holder.rotation.y = PI
			_camera.fov = 70.0
			_camera.position = Vector3(0.0, 1.6, 0.0)
			_camera.look_at(Vector3(0.0, 1.1, -10.0))
			var torch: SpotLight3D = SpotLight3D.new()
			torch.spot_range = 30.0
			torch.spot_angle = 24.0
			torch.light_energy = 4.0
			torch.shadow_enabled = true
			_camera.add_child(torch)
		"side":
			_form.set_decay(ZorkaCombat.TOTAL, 0)
			_form.set_intent(ZorkaClips.Intent.MOVE)
			_holder.position = Vector3(0.0, 0.0, 10.0)
			_camera.fov = 55.0
		"giant":
			_camera.fov = 50.0
			_camera.position = Vector3(-13.0, 3.0, -4.0)
			_camera.look_at(Vector3(0.0, 2.0, 0.0))


func _light(dark: bool) -> void:
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, -35.0, 0.0)
	sun.light_energy = 0.15 if dark else 1.0
	sun.shadow_enabled = true
	add_child(sun)
	var env: WorldEnvironment = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.02, 0.025, 0.035) if dark else Color(0.74, 0.74, 0.74)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.12, 0.12, 0.15) if dark else Color(0.6, 0.6, 0.6)
	env.environment.fog_enabled = dark
	env.environment.fog_light_color = Color(0.03, 0.035, 0.045)
	env.environment.fog_density = 0.04
	add_child(env)


func _on_face_fell() -> void:
	if is_instance_valid(_face):
		_face.queue_free()
	var face: MeshInstance3D = _form.face_mesh()
	_face = ZorkaHead.make(face.mesh, face.get_surface_override_material(0) as ShaderMaterial, _form.face_rest_to_world(), true)
	add_child(_face)


func _process(delta: float) -> void:
	_t += delta
	match _mode:
		"cycle", "skull":
			if _mode == "skull" and _form.stage != ZorkaClips.Stage.S0:
				return
			if not _decayed and _t >= DECAY_AT:
				_decayed = true
				_form.start_decay()
			if not _regenerated and _t >= REGEN_AT:
				_regenerated = true
				_form.start_regen()
			if is_instance_valid(_face) and _form.is_regenerating():
				_face.set_melt(1.0 - ZorkaCombat.head_melt(_form.decay_time))
				if _face.melt() >= 1.0:
					_face.queue_free()
		"giant":
			if not _decayed and _t >= DECAY_AT:
				_decayed = true
				_form.start_decay()
			if _form.is_in_tentacle_form() and _form.leg_length <= 0.0:
				_form.set_leg_length(Zorka.GIANT_LEGS)
			if _t >= ZorkaCombat.TOTAL + 2.5:
				_form.set_intent(ZorkaClips.Intent.MOVE)
		"chase":
			_holder.position.z = minf(_holder.position.z + Zorka.CHASE_SPEED * delta, -2.2)
		"side":
			_holder.position.z -= Zorka.CHASE_SPEED * delta
			_camera.position = Vector3(5.5, 1.4, _holder.position.z)
			_camera.look_at(Vector3(0.0, 0.9, _holder.position.z))
