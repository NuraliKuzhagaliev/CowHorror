class_name CowFarmerFight
extends Node3D
## The figures of the end of chapter 2 (`FarmsteadScenes.COW_VS_FARMER`): the cow in her spider body on four long flesh
## legs and two flesh arms, the farmer with his lantern, and what light they need. It draws the pose of
## `CowFarmerBeats` for its own clock, which starts when the scene spawns it, so every peer shows the same second.
## Only to be looked at: no collision, nothing that touches a player. The CutscenePlayer frees it.

const PROP: StringName = &"cow_farmer_fight"
const SWALLOW_SHADER: Shader = preload("res://game/story/farmstead/swallow_cut.gdshader")
const FILL_COLOUR: Color = Color(0.55, 0.62, 0.9)
const MAW_COLOUR: Color = Color(1.0, 0.2, 0.12)
const LEGS_MESH: String = "zorka_spider_legs_s3"
## Gulps: her body swells a little at each.
const GULPS: Array[float] = [18.4, 19.6, 20.8]
## One-shot moves of her body: [time, intent].
const CUES: Array = [[6.4, ZorkaClips.Intent.SCREAM], [12.15, ZorkaClips.Intent.ATTACK], [CowFarmerBeats.LIFT + 0.2, ZorkaClips.Intent.SCREAM]]
## Where the lantern ends up after he is hit (the stage's space).
const LANTERN_LANDS: Vector3 = Vector3(1.6, 0.14, 0.2)

## Seconds since the scene put it down.
var clock: float = 0.0
var form: ZorkaForm
var rig: GiantRig
var legs: Array[FleshTentacle] = []
var arms: Array[FleshTentacle] = []

var _cow: Node3D
var _pitch: Node3D
var _farmer: Node3D
var _tilt: Node3D
var _lantern: Node3D
var _lantern_from: Vector3 = Vector3.ZERO
var _maw: OmniLight3D
var _fill: OmniLight3D
var _moon: OmniLight3D
var _cut: Array[ShaderMaterial] = []
var _last_feet: Vector3 = Vector3.INF
var _cued: int = 0
var _changed: bool = false


## The prop kind for `CutsceneProps` (registered by `FarmsteadScenes.register`).
static func make(_extra: Dictionary) -> Node3D:
	var fight: CowFarmerFight = CowFarmerFight.new()
	fight.name = "CowFarmerFight"
	return fight


func _ready() -> void:
	# Posed every frame in `_process`: interpolating it between physics ticks would leave the body behind its limbs.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_fill = OmniLight3D.new()
	_fill.name = "Fill"
	_fill.light_color = FILL_COLOUR
	_fill.light_energy = 0.9
	_fill.omni_range = 45.0
	_fill.omni_attenuation = 0.6
	_fill.position = Vector3(2.0, 16.0, 4.0)
	add_child(_fill)
	_moon = OmniLight3D.new()
	_moon.name = "Moon"
	_moon.light_color = FILL_COLOUR
	_moon.light_energy = 1.6
	_moon.omni_range = 18.0
	add_child(_moon)
	_build_cow()
	_build_farmer()
	for index: int in CowFarmerBeats.FEET.size():
		legs.append(_limb(CowFarmerBeats.LEG_LENGTH, "Leg%d" % index))
	for index: int in CowFarmerBeats.ARM_ROOTS.size():
		arms.append(_limb(CowFarmerBeats.ARM_LENGTH, "Arm%d" % index))


func _limb(length: float, limb_name: String) -> FleshTentacle:
	var limb: FleshTentacle = FleshTentacle.create(length)
	limb.name = limb_name
	add_child(limb)
	return limb


func _build_cow() -> void:
	_cow = Node3D.new()
	_cow.name = "Cow"
	add_child(_cow)
	_pitch = Node3D.new()
	_pitch.name = "Pitch"
	_pitch.position = CowFarmerBeats.PIVOT * CowFarmerBeats.COW_SCALE
	_cow.add_child(_pitch)
	form = ZorkaForm.new()
	form.name = "Form"
	form.position = -CowFarmerBeats.PIVOT * CowFarmerBeats.COW_SCALE
	form.scale = Vector3.ONE * CowFarmerBeats.COW_SCALE
	_pitch.add_child(form)
	form.setup(ZorkaClips.Stage.S3)
	# Her own short spider legs are now the long flesh ones.
	var own_legs: MeshInstance3D = form.part(LEGS_MESH)
	if own_legs != null:
		own_legs.visible = false
	_maw = OmniLight3D.new()
	_maw.name = "Maw"
	_maw.light_color = MAW_COLOUR
	_maw.light_energy = 0.0
	_maw.omni_range = 9.0
	add_child(_maw)


func _build_farmer() -> void:
	_farmer = Node3D.new()
	_farmer.name = "Farmer"
	add_child(_farmer)
	_tilt = Node3D.new()
	_tilt.name = "Tilt"
	_farmer.add_child(_tilt)
	rig = FarmsteadFarmer.dress(_tilt)
	_lantern = rig.lantern


func _process(delta: float) -> void:
	clock += delta
	pose(clock, delta)


## Puts everything where it is at second `t` of the scene.
func pose(t: float, delta: float) -> void:
	_pose_cow(t)
	_pose_farmer(t, delta)
	var feet: Vector3 = _farmer.global_position
	for index: int in legs.size():
		_pose_leg(index, t)
	for index: int in arms.size():
		_pose_arm(index, t, feet)
	_pose_lantern(t)
	_pose_light(t)


# ---- her ------------------------------------------------------------------------------------------------

func _pose_cow(t: float) -> void:
	var frame: Transform3D = CowFarmerBeats.cow_frame(t)
	_cow.transform = Transform3D(frame.basis, frame.origin + Vector3.UP * CowFarmerBeats.number(CowFarmerBeats.COW_LIFT, t))
	_pitch.rotation.x = CowFarmerBeats.number(CowFarmerBeats.COW_PITCH, t)
	# The change shakes her from inside before the new body comes out.
	var shudder: float = smoothstep(CowFarmerBeats.CHANGE, CowFarmerBeats.NEW_BODY - 0.4, t) * (1.0 - smoothstep(CowFarmerBeats.NEW_BODY - 0.1, CowFarmerBeats.NEW_BODY, t))
	_pitch.position = CowFarmerBeats.PIVOT * CowFarmerBeats.COW_SCALE + Vector3(sin(t * 47.0), sin(t * 31.0) * 0.5, cos(t * 53.0)) * 0.12 * shudder
	var swell: float = 0.0
	for gulp: float in GULPS:
		swell += exp(-pow((t - gulp - 0.15) / 0.18, 2.0))
	var size: float = CowFarmerBeats.S4_SCALE if _changed else CowFarmerBeats.COW_SCALE
	form.scale = Vector3(1.0 + 0.07 * swell, 1.0 + 0.04 * swell, 1.0 + 0.05 * swell) * size
	while _cued < CUES.size() and t >= float(CUES[_cued][0]):
		form.cue(CUES[_cued][1] as ZorkaClips.Intent)
		_cued += 1
	if not _changed and t >= CowFarmerBeats.NEW_BODY:
		_changed = true
		form.scale = Vector3.ONE * CowFarmerBeats.S4_SCALE
		form.set_stage(ZorkaClips.Stage.S4, true)


## The middle of her mouth in the world.
func mouth() -> Vector3:
	return form.global_transform * CowFarmerBeats.MOUTH


func _pose_leg(index: int, t: float) -> void:
	var limb: FleshTentacle = legs[index]
	var retract: float = CowFarmerBeats.number(CowFarmerBeats.RETRACT, t)
	if retract >= 0.97:
		limb.visible = false
		return
	var hip: Vector3 = form.global_transform * CowFarmerBeats.HIPS[index]
	var foot: Vector3 = to_global(CowFarmerBeats.foot(index, t))
	if index == 0:
		# The front left leg is the one he gets hold of and drags.
		var held: float = smoothstep(CowFarmerBeats.GRAB + 0.4, CowFarmerBeats.GRAB + 0.8, t) * (1.0 - smoothstep(CowFarmerBeats.WHIP, CowFarmerBeats.WHIP + 0.35, t))
		foot = foot.lerp(_grip(), held)
	var centre: Vector3 = _cow.global_position
	var out: Vector3 = ((hip - centre) * Vector3(1.0, 0.0, 1.0)).normalized()
	var knee: Vector3 = hip + out * 2.4 + Vector3.UP * 1.6
	var ankle: Vector3 = foot + out * 0.6 + Vector3.UP * minf(2.2, maxf(hip.y - foot.y - 0.5, 0.3))
	var line: PackedVector3Array = CowFarmerBeats.smooth(PackedVector3Array([hip, knee, ankle, foot]))
	limb.clock = t
	limb.lay(_drawn_in(line, hip, retract))


## Where his hands close on the claw.
func _grip() -> Vector3:
	return _farmer.global_position + _farmer.global_basis * Vector3(0.0, 1.5, -1.1)


## The limb going back into her: every point drawn towards the root.
static func _drawn_in(line: PackedVector3Array, root: Vector3, share: float) -> PackedVector3Array:
	if share <= 0.0:
		return line
	var out: PackedVector3Array = []
	for at: Vector3 in line:
		out.append(at.lerp(root, share))
	return out


func _pose_arm(index: int, t: float, feet: Vector3) -> void:
	var limb: FleshTentacle = arms[index]
	var retract: float = CowFarmerBeats.number(CowFarmerBeats.RETRACT, t)
	if retract >= 0.97:
		limb.visible = false
		return
	var root: Vector3 = form.global_transform * CowFarmerBeats.ARM_ROOTS[index]
	var side: float = -1.0 if index == 0 else 1.0
	var sway: Vector3 = Vector3(side * 3.6 + sin(t * 1.3 + index) * 0.8, 4.2 + sin(t * 0.9 + index * 2.0) * 0.9, -2.4 + cos(t * 1.1 + index) * 1.0)
	var tip: Vector3 = _cow.global_transform * sway
	if index == 0:
		tip = _whip(t, root, tip)
	var bend: Vector3 = root + Vector3.UP * 3.0 + (tip - root) * Vector3(0.35, 0.0, 0.35)
	var line: PackedVector3Array = CowFarmerBeats.smooth(PackedVector3Array([root, bend, tip]))
	var coil: float = CowFarmerBeats.number(CowFarmerBeats.COIL, t)
	if index == 1:
		# The arm round his legs lets go when his feet are in her mouth; the other one holds him to the end.
		coil *= 1.0 - smoothstep(CowFarmerBeats.SWALLOW - 0.4, CowFarmerBeats.SWALLOW + 0.2, t)
	if coil > 0.02:
		line = _coiled(index, root, feet, coil, t)
	limb.clock = t
	limb.lay(_drawn_in(line, root, retract))


## The first arm draws back high and comes down on him.
func _whip(t: float, root: Vector3, rest: Vector3) -> Vector3:
	var up: Vector3 = root + Vector3.UP * 8.0 + _cow.global_basis * Vector3(-2.0, 0.0, 2.5)
	var hit: Vector3 = _farmer.global_position + Vector3.UP * 2.3
	if t < 11.7 or t > 13.0:
		return rest
	if t < 12.25:
		return rest.lerp(up, smoothstep(11.7, 12.25, t))
	if t < CowFarmerBeats.WHIP:
		return up.lerp(hit, smoothstep(12.25, CowFarmerBeats.WHIP, t))
	return hit.lerp(rest, smoothstep(CowFarmerBeats.WHIP, 13.0, t))


## An arm wound round him: down from her to the top of the coil, then round him, as far as it has got. What is already
## inside her is left out, so the coil comes off him as he goes in.
func _coiled(index: int, root: Vector3, feet: Vector3, coil: float, t: float) -> PackedVector3Array:
	var top: float = 2.7 if index == 0 else 1.5
	var bottom: float = 1.4 if index == 0 else 0.25
	var turns: float = 1.6
	var wound: PackedVector3Array = CowFarmerBeats.coil(feet, top, bottom, turns, 0.62, t * 0.3 + float(index) * PI)
	var cut: float = mouth().y + 0.25 if t >= CowFarmerBeats.SWALLOW else -INF
	var line: PackedVector3Array = PackedVector3Array([root, root + Vector3.UP * 2.0 + (feet - root) * Vector3(0.4, 0.0, 0.4), feet + Vector3.UP * (top + 1.6)])
	line = CowFarmerBeats.smooth(line, 3)
	var count: int = maxi(ceili(coil * float(wound.size())), 1)
	for index_on: int in count:
		if wound[index_on].y < cut:
			break
		line.append(wound[index_on])
	return line


# ---- him ------------------------------------------------------------------------------------------------

func _pose_farmer(t: float, delta: float) -> void:
	if t >= CowFarmerBeats.GONE:
		_farmer.visible = false
		return
	var ground: Vector3 = to_global(CowFarmerBeats.farmer_ground(t))
	var lift: float = CowFarmerBeats.number(CowFarmerBeats.FARMER_LIFT, t)
	var held: Vector3 = mouth() + Vector3.UP * 0.35
	var feet: Vector3 = ground.lerp(held, lift) + Vector3.UP * sin(PI * lift) * 2.5
	var sink: float = CowFarmerBeats.number(CowFarmerBeats.FARMER_SINK, t)
	if t >= CowFarmerBeats.SWALLOW:
		feet = held - Vector3.UP * sink
		_cut_at(mouth().y + 0.05)
	_farmer.global_position = feet
	_farmer.rotation.y = CowFarmerBeats.farmer_yaw(t)
	var dangle: float = sin(t * 7.0) * 0.12 * clampf(lift, 0.0, 1.0)
	_tilt.rotation.x = CowFarmerBeats.number(CowFarmerBeats.FARMER_TILT, t) + dangle
	var speed: float = 0.0
	if _last_feet.is_finite() and delta > 0.0 and lift < 0.01:
		speed = ((feet - _last_feet) * Vector3(1.0, 0.0, 1.0)).length() / delta
	_last_feet = feet
	rig.show_light = 1.0 - smoothstep(CowFarmerBeats.APPROACH - 0.5, CowFarmerBeats.APPROACH + 0.5, t)
	rig.upright = 1.0 if t < CowFarmerBeats.APPROACH or t > CowFarmerBeats.FACE_OFF - 0.5 else 0.4
	rig.look_at = to_global(CowFarmerBeats.farmer_look(t)) if t < CowFarmerBeats.LIFT else mouth() + Vector3.UP * 2.0
	_pose_hands(t)
	rig.drive(delta, minf(speed, 9.0), INF)


func _pose_hands(t: float) -> void:
	rig.reach = 0.0
	rig.effort = 0.0
	if t >= CowFarmerBeats.GRAB + 0.5 and t < CowFarmerBeats.WHIP:
		rig.reach = 1.0
		rig.reach_to = _grip()
		rig.effort = 1.0
	elif t >= CowFarmerBeats.WRAP:
		# Held, he fights it: the hands claw at the arms above him.
		rig.reach = 1.0
		rig.effort = 1.0
		rig.reach_to = _farmer.global_position + Vector3(sin(t * 9.0) * 0.5, 3.6 + sin(t * 13.0) * 0.4, cos(t * 7.0) * 0.4)


## From the first swallow on he is drawn with a material that leaves out what is below her mouth.
func _cut_at(height: float) -> void:
	if _cut.is_empty():
		for node: Node in _farmer.find_children("*", "MeshInstance3D", true, false):
			var mesh: MeshInstance3D = node as MeshInstance3D
			if mesh.mesh == null or mesh == _lantern or (_lantern != null and _lantern.is_ancestor_of(mesh)):
				continue
			for surface: int in mesh.mesh.get_surface_count():
				var cut: ShaderMaterial = _swallowed(mesh.get_active_material(surface))
				mesh.set_surface_override_material(surface, cut)
				_cut.append(cut)
	for material: ShaderMaterial in _cut:
		material.set_shader_parameter(&"cut_height", height)


static func _swallowed(source: Material) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SWALLOW_SHADER
	if source is BaseMaterial3D:
		var base: BaseMaterial3D = source as BaseMaterial3D
		material.set_shader_parameter(&"albedo", base.albedo_color)
		if base.albedo_texture != null:
			material.set_shader_parameter(&"albedo_tex", base.albedo_texture)
			material.set_shader_parameter(&"use_texture", true)
	elif source is ShaderMaterial:
		var shaded: ShaderMaterial = source as ShaderMaterial
		material.set_shader_parameter(&"albedo", shaded.get_shader_parameter(&"albedo"))
		var texture: Variant = shaded.get_shader_parameter(&"albedo_tex")
		if texture is Texture2D:
			material.set_shader_parameter(&"albedo_tex", texture)
			material.set_shader_parameter(&"use_texture", true)
	return material


## The lantern hangs from his hand until the blow knocks it away; it lies in the yard, still burning.
func _pose_lantern(t: float) -> void:
	if _lantern == null or t < CowFarmerBeats.WHIP:
		return
	if rig.lantern != null:
		rig.lantern = null
		_lantern_from = _lantern.global_position
		_lantern.reparent(self)
	var flight: float = clampf((t - CowFarmerBeats.WHIP) / 0.6, 0.0, 1.0)
	var lands: Vector3 = to_global(LANTERN_LANDS)
	_lantern.global_position = _lantern_from.lerp(lands, flight) + Vector3.UP * sin(PI * flight) * 2.2
	_lantern.rotation = Vector3(flight * 4.0, flight * 2.0, minf(flight * 5.0, PI / 2.0))


func _pose_light(t: float) -> void:
	# A cold light that goes with her, a little in front and above, so that she reads against the night.
	var on_him: float = smoothstep(CowFarmerBeats.LIFT, CowFarmerBeats.SWALLOW, t) * (1.0 - smoothstep(CowFarmerBeats.GONE, CowFarmerBeats.CHANGE, t))
	var near_him: Vector3 = _farmer.global_position + Vector3(0.0, 2.5, 0.0) + _cow.global_basis * Vector3(4.0, 1.0, -4.0)
	_moon.global_position = (_cow.global_transform * Vector3(4.0, 7.0, -6.0)).lerp(near_him, on_him)
	_maw.global_position = (_cow.global_position + Vector3.UP * 3.4 - _cow.global_basis.z * 1.2) if _changed else mouth() + Vector3.UP * 0.6
	var hungry: float = smoothstep(CowFarmerBeats.LIFT, CowFarmerBeats.SWALLOW, t) * (1.0 - smoothstep(CowFarmerBeats.GONE, CowFarmerBeats.CHANGE, t))
	var flare: float = exp(-pow((t - CowFarmerBeats.NEW_BODY) / 0.35, 2.0))
	var after: float = 1.6 * smoothstep(CowFarmerBeats.NEW_BODY, CowFarmerBeats.NEW_BODY + 1.0, t)
	_maw.light_energy = 2.5 * hungry + 8.0 * flare + after
	_maw.omni_range = 9.0 + 10.0 * flare
