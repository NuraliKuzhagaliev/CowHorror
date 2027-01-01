class_name TreeTaken
extends Node3D
## What only his camera saw behind the lone tree (docs/story/SCRIPT_CH1_2026-12-25.md, scene 9: the bikes being mended, a whistle
## right behind the camera, his scream, the camera falls, quick steps). It is turned on himself when he screams; then it lies in the
## grass with its lamp on, and he lies before it and reaches for it, and is dragged off by his feet, out of the light and into the
## bushes. What drags him is not in the picture and never is.
##
## Only the host has this, for the film (ArmanFootage); he is made of a body of his own on the layer of the camera, which no
## player's eyes draw: in the fog by the bikes nobody sees anything, as before (TreeLoss).

## He films them past the trunk, from one side of it or the other: so far from his place behind it at the least and at the most, in
## such steps, and so high. Nobody he films is behind the trunk, and no further out than that: what he sees goes past the middle of it
## at this distance, so that its edge is in the picture and one sees where he hides.
const PEEKS: Vector2 = Vector2(0.5, 2.0)
const PEEKS_STEP: float = 0.05
const PEEKS_FROM: float = 1.5
const PAST_THE_TRUNK: float = 0.7
## At the height of his eyes the tree leans so far to the side (TreeLoss.beside).
const LEANS: float = -0.29
## The picture is wider at first by so much, with the trunk in it, and then goes near to them (seconds).
const WIDER: float = 2.0
const WIDEST: float = 58.0
const ZOOMS_FOR: float = 1.0
## Turned on himself: held before his face (metres).
const ARM: float = 0.62
const FACE_HEIGHT: float = 1.56
const FACE_FOV: float = 52.0
## He looks over his shoulder, then into the camera; then he screams (seconds from the scream as it is heard).
const LOOKS_BACK_UNTIL: float = 0.45
const SHOUTS_FROM: float = 0.7
## In the grass: how high the lens is, how far round the picture is tipped, and how wide.
const LIES_AT: float = 0.2
const TIPPED: float = 0.2
const GRASS_FOV: float = 58.0
## Before it lies his head, so far off, and from there to his feet.
const HEAD_OFF: float = 1.15
const TALL: float = 1.72
const BELLY: float = 0.13
## He lies across the picture by so much (radians): behind his shoulders one sees his back and his legs.
const ACROSS: float = -0.5
## From the fall of the camera (seconds): he lifts his head and reaches; a first pull; he holds on; and he is gone.
const REACHES: Vector2 = Vector2(0.7, 1.5)
const FIRST_PULL: Vector2 = Vector2(1.8, 2.15)
const HOLDS_ON_UNTIL: float = 3.5
const GONE_AT: float = 5.7
const PULLED: float = 0.45
const DRAGGED: float = 6.0
## The ground under him is a slope, measured at his head and so far on: in the bushes the ray would find the bushes.
const SLOPE: float = 2.5

## What is left of him there (RoadClues): not in the film before he is gone.
var remains: Array[Node] = []

var _loss: TreeLoss
var _aside: float = 0.0
var _rig: Node3D
var _skeleton: Skeleton3D
var _head: MeshInstance3D
var _jaw: ScareFace
var _own_face: Texture2D


static func create(loss: TreeLoss) -> TreeTaken:
	var made: TreeTaken = TreeTaken.new()
	made.name = "TreeTaken"
	made._loss = loss
	loss.add_child(made)
	return made


func _ready() -> void:
	# He is put into every frame anew.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_rig = ArmanNpc.MODEL.instantiate() as Node3D
	_rig.rotation.y = HumanRig.MODEL_YAW
	add_child(_rig)
	HumanRig.prepare(_rig)
	PsxMaterial.apply_to(_rig)
	_skeleton = _rig.find_child("Skeleton3D", true, false) as Skeleton3D
	_head = _rig.find_child(ArmanNpc.HEAD_MESH, true, false) as MeshInstance3D
	_jaw = ScareFace.of(_rig)
	for node: Node in _rig.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		mesh.layers = TapeLens.LAYER
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var clips: AnimationPlayer = _rig.find_child("AnimationPlayer", true, false) as AnimationPlayer
	clips.play(&"idle_scared")
	clips.seek(0.0, true)
	clips.pause()
	visible = false


## How the next frame of this part is taken, `seconds` after its first one (the time of the tape itself); `feet`: where the others stand.
func shot(part: ArmanFootage.Part, seconds: float, feet: Array[Vector3]) -> TapeShot:
	if part == ArmanFootage.Part.TAKEN:
		return from_the_grass(seconds)
	return of_himself(_loss.clock) if _loss.is_running else of_the_others(feet, seconds)


## From where he films the others, `seconds` after he has begun: past the trunk, wide at first and then near.
func of_the_others(feet: Array[Vector3], seconds: float) -> TapeShot:
	visible = false
	if feet.is_empty():
		feet = [_loss.spot - _loss.on * 20.0]
	_aside = _clear_side(feet)
	var eye: Vector3 = _eye_at(_aside)
	var shot: TapeShot = TapeShot.of_people(eye, feet, TapeShot.Light.NIGHT_SHOT)
	shot.hidden = [_loss.friend, _loss.camcorder]
	shot.fov = lerpf(maxf(minf(shot.fov * WIDER, WIDEST), shot.fov), shot.fov, smoothstep(0.0, ZOOMS_FOR, seconds))
	return shot


func _eye_at(aside: float) -> Vector3:
	return _loss.beside(aside, 0.0) + Vector3.UP * PEEKS_FROM


## The place nearest to the trunk from which all of them are seen: the one he is at, as long as they are.
func _clear_side(feet: Array[Vector3]) -> float:
	if _aside != 0.0 and _room_at(_aside, feet) >= PAST_THE_TRUNK:
		return _aside
	for step: int in ceili((PEEKS.y - PEEKS.x) / PEEKS_STEP) + 1:
		var aside: float = PEEKS.x + step * PEEKS_STEP
		for side: float in [-aside, aside]:
			if _room_at(side, feet) >= PAST_THE_TRUNK:
				return side
	return -PEEKS.y


## How far from the middle of the trunk his eye goes past it to the one who is nearest to being hidden (metres).
func _room_at(aside: float, feet: Array[Vector3]) -> float:
	var eye: Vector3 = _eye_at(aside)
	var middle: Vector3 = _loss.spot - _loss.on * SteppeStory.HIDES + _loss.on.cross(Vector3.UP) * LEANS
	var trunk: Vector2 = Vector2(middle.x, middle.z)
	var room: float = INF
	for at: Vector3 in feet:
		room = minf(room, Geometry2D.get_closest_point_to_segment(trunk, Vector2(eye.x, eye.z), Vector2(at.x, at.z)).distance_to(trunk))
	return room


## The camera turned on himself, `seconds` after his cry has begun.
func of_himself(seconds: float) -> TapeShot:
	visible = true
	# Something has him by the shoulders already: backwards, away from the tree.
	var pulled: float = maxf(seconds - SHOUTS_FROM, 0.0)
	var at: Vector3 = _loss.spot + _loss.on * pulled * 0.35
	global_transform = Transform3D(Basis(Vector3.UP, PathWalker.yaw_of(-_loss.on)), _loss.grounded(at))
	_skeleton.reset_bone_poses()
	_arms_hang()
	var back: float = 1.0 - smoothstep(LOOKS_BACK_UNTIL, SHOUTS_FROM, seconds)
	_turn(&"neck", Vector3(0.0, back * 0.3, 0.0))
	_turn(&"head", Vector3(-0.12, back * 0.5, 0.1 * (1.0 - back)))
	# The hand with the camera comes out of the corner of the picture; the other flies up.
	var lens: Vector3 = at - _loss.on * ARM + Vector3.UP * FACE_HEIGHT
	_point(&"upper_arm.R", &"forearm.R", -_loss.on + Vector3.DOWN * 0.45)
	_point(&"forearm.R", &"hand.R", lens - _bone(&"forearm.R") + Vector3.DOWN * 0.15)
	if back < 1.0:
		_point(&"upper_arm.L", &"forearm.L", -_loss.on * 0.25 - _side() + Vector3.DOWN * 0.1)
		_point(&"forearm.L", &"hand.L", -_loss.on * 0.35 - _side() * 0.35 + Vector3.UP)
	_wear(ArmanNpc.Face.SHOUTS if seconds >= SHOUTS_FROM else ArmanNpc.Face.AFRAID)
	var face: Vector3 = _bone(HumanRig.HEAD_BONE) + Vector3.UP * 0.06
	var shake: float = sin(seconds * 31.0) * 0.05
	var eye: Transform3D = Transform3D(Basis.IDENTITY, lens).looking_at(face + _side() * shake, Vector3.UP)
	eye.basis = eye.basis * Basis(Vector3.FORWARD, 0.12 + pulled * 0.35)
	var shot: TapeShot = TapeShot.make(eye, FACE_FOV, TapeShot.Light.NIGHT_SHOT)
	shot.hidden = [_loss.friend, _loss.camcorder]
	shot.far = ARM
	return shot


## The camera in the grass, `seconds` after it fell.
func from_the_grass(seconds: float) -> TapeShot:
	if seconds < TreeLoss.FALL_SECONDS - 0.1:
		visible = false
		var flies: TapeShot = TapeShot.make(_loss.camcorder.lens(), TapeShot.WIDEST, TapeShot.Light.LAMP)
		flies.hidden = [_loss.camcorder]
		flies.hidden.append_array(remains)
		return flies
	var rest: Vector3 = _loss.camera_rest().origin
	var away: Vector3 = ((_loss.spot + _loss.on * TreeLoss.CAMERA_LOOKS_ON - rest) * Vector3(1.0, 0.0, 1.0)).normalized()
	_lie(rest, away, seconds)
	var eye: Vector3 = rest + Vector3.UP * LIES_AT
	var facing: Transform3D = Transform3D(Basis.IDENTITY, eye).looking_at(eye + away * 4.0 + Vector3.UP * 0.35, Vector3.UP)
	facing.basis = facing.basis * Basis(Vector3.FORWARD, TIPPED)
	var shot: TapeShot = TapeShot.make(facing, GRASS_FOV, TapeShot.Light.LAMP)
	shot.hidden = [_loss.camcorder]
	if visible:
		shot.hidden.append_array(remains)
	return shot


## On his belly with his head to the camera, his arms before him; `away` leads from the camera to the bushes.
func _lie(rest: Vector3, away: Vector3, seconds: float) -> void:
	visible = seconds < GONE_AT
	if not visible:
		return
	var reach: float = smoothstep(REACHES.x, REACHES.y, seconds)
	var slack: float = smoothstep(FIRST_PULL.x, FIRST_PULL.y, seconds)
	var dragged: float = PULLED * slack + DRAGGED * pow(clampf((seconds - HOLDS_ON_UNTIL) / (GONE_AT - HOLDS_ON_UNTIL), 0.0, 1.0), 1.7)
	var near: Vector3 = _loss.grounded(rest + away * HEAD_OFF) + Vector3.UP * BELLY
	var off: Vector3 = away.rotated(Vector3.UP, ACROSS)
	var slope: Vector3 = (_loss.grounded(rest + away * HEAD_OFF + off * SLOPE) + Vector3.UP * BELLY - near) / SLOPE
	var head: Vector3 = near + slope * dragged
	var feet: Vector3 = head + slope * TALL
	var up_the_body: Vector3 = (head - feet).normalized()
	var aside: Vector3 = up_the_body.cross(Vector3.UP).normalized()
	# Pulled, he swings from side to side.
	var swing: float = sin(seconds * 9.0) * 0.10 * slack
	global_transform = Transform3D(Basis(aside, up_the_body, aside.cross(up_the_body)).rotated(Vector3.UP, swing), feet)
	_skeleton.reset_bone_poses()
	_turn(&"chest", Vector3(0.28, 0.0, 0.0))
	# His face to the lens, whichever way he lies.
	_turn(&"neck", Vector3(0.5, 0.0, -ACROSS * 0.5))
	_turn(&"head", Vector3(0.45, 0.0, -ACROSS * 0.6 + sin(seconds * 7.0) * 0.12))
	var to_lens: Vector3 = -away
	_point(&"upper_arm.R", &"forearm.R", to_lens + aside * 0.55 + Vector3.UP * lerpf(-0.35, 0.0, reach))
	_point(&"forearm.R", &"hand.R", to_lens + aside * 0.1 + Vector3.UP * lerpf(-0.1, 0.12, reach))
	_point(&"upper_arm.L", &"forearm.L", to_lens * lerpf(0.5, 1.0, slack) - aside * 0.9 + Vector3.DOWN * 0.1)
	_point(&"forearm.L", &"hand.L", to_lens + aside * 0.3 + Vector3.DOWN * 0.25)
	# Somebody has him by the ankles.
	var feet_up: float = lerpf(0.0, 0.45, slack)
	for side: String in [".L", ".R"]:
		_point(StringName("thigh" + side), StringName("shin" + side), off + Vector3.UP * feet_up * 0.5)
		_point(StringName("shin" + side), StringName("foot" + side), off + Vector3.UP * feet_up)
	_wear(ArmanNpc.Face.SHOUTS)


# ---- his body ---------------------------------------------------------------------------------------------------------

func _arms_hang() -> void:
	for side: String in [".L", ".R"]:
		_point(StringName("upper_arm" + side), StringName("forearm" + side), Vector3.DOWN)


## To his right as he stands.
func _side() -> Vector3:
	return global_basis.x


func _bone(bone: StringName) -> Vector3:
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(_skeleton.find_bone(bone)).origin


## Turns a bone in the space of his body (radians: back and forth, round, to the side), on top of how it is.
func _turn(bone: StringName, angles: Vector3) -> void:
	var index: int = _skeleton.find_bone(bone)
	var to_body: Basis = (global_basis.inverse() * _skeleton.global_basis).orthonormalized()
	_set_world(index, to_body.inverse() * Basis.from_euler(angles) * to_body * _skeleton.get_bone_global_pose(index).basis)


## Turns a bone so that the next one stands from it in this direction of the world.
func _point(bone: StringName, next: StringName, way: Vector3) -> void:
	var index: int = _skeleton.find_bone(bone)
	var pose: Transform3D = _skeleton.get_bone_global_pose(index)
	var now: Vector3 = (_skeleton.get_bone_global_pose(_skeleton.find_bone(next)).origin - pose.origin).normalized()
	var wanted: Vector3 = (_skeleton.global_basis.orthonormalized().inverse() * way).normalized()
	_set_world(index, Basis(Quaternion(now, wanted)) * pose.basis)


## A bone's own turn from the one it is to have in the skeleton.
func _set_world(index: int, basis_: Basis) -> void:
	var parent: int = _skeleton.get_bone_parent(index)
	var above: Basis = _skeleton.get_bone_global_pose(parent).basis if parent >= 0 else Basis.IDENTITY
	_skeleton.set_bone_pose_rotation(index, (above.inverse() * basis_).orthonormalized().get_rotation_quaternion())


func _wear(face: ArmanNpc.Face) -> void:
	_jaw.put(ScareFace.MOUTH, ArmanNpc.JAWS[face])
	for surface: int in _head.mesh.get_surface_count():
		var look: ShaderMaterial = _head.get_active_material(surface) as ShaderMaterial
		if look != null:
			look.set_shader_parameter(&"albedo_tex", ArmanNpc.FACES[face])
