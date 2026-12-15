class_name HumanRig
extends RefCounted
## The shared skeleton `rig_human` of the characters made after the first one (assets/models/characters/p2, p3, p4):
## 30 bones (32 for p4, which adds two for the hair), 24 clips, a bone for the camera, for each hand's item and for
## the bike's seat. These models face +Z like the cow's, and are drawn single-sided so the PS1 shader can take them.
## The older rig (11 bones, `RigMeasure`, the interaction layer) is a different thing; `is_human` tells them apart.

const CAMERA_BONE: StringName = &"camera"
const HAND_ITEM_RIGHT: StringName = &"hand_item.R"
const HAND_ITEM_LEFT: StringName = &"hand_item.L"
const BIKE_SEAT_BONE: StringName = &"bike_seat"
const HEAD_BONE: StringName = &"head"
## The models face +Z (Blender -Y); the game looks down -Z.
const MODEL_YAW: float = PI
## Where the hips of a seated model sit over the saddle top (the bone is a hand's width below it) and over a car seat's feet.
const SADDLE_SINK: float = 0.057
const CAR_SEAT_HEIGHT: float = 0.42

## The clips, as the art notes give them: the seconds of one cycle (the imported clip carries one key more) and whether it loops.
const CLIPS: Dictionary[StringName, Dictionary] = {
	&"idle": {"seconds": 7.0, "loop": true},
	&"idle_scared": {"seconds": 3.0, "loop": true},
	&"walk": {"seconds": 1.0, "loop": true},
	&"run": {"seconds": 0.667, "loop": true},
	&"crouch_idle": {"seconds": 3.5, "loop": true},
	&"crouch_walk": {"seconds": 1.2, "loop": true},
	&"jump": {"seconds": 1.133, "loop": false},
	&"climb_ledge": {"seconds": 1.8, "loop": false},
	&"climb_ladder": {"seconds": 1.0, "loop": true},
	&"bike_idle": {"seconds": 3.5, "loop": true},
	&"bike_ride": {"seconds": 1.0, "loop": true},
	&"bike_ride_talk": {"seconds": 1.0, "loop": true},
	&"bike_mount": {"seconds": 1.9, "loop": false},
	&"bike_dismount": {"seconds": 1.9, "loop": false},
	&"talk": {"seconds": 4.0, "loop": true},
	&"hold_flashlight": {"seconds": 3.5, "loop": true},
	&"hold_phone": {"seconds": 3.5, "loop": true},
	&"phone_check": {"seconds": 2.6, "loop": false},
	&"interact": {"seconds": 1.467, "loop": false},
	&"locker_enter": {"seconds": 1.4, "loop": false},
	&"locker_exit": {"seconds": 1.4, "loop": false},
	&"locker_idle": {"seconds": 3.0, "loop": true},
	&"hay_hide": {"seconds": 3.0, "loop": true},
	&"caught": {"seconds": 1.8, "loop": false},
}
## The ground speed each locomotion clip was drawn for (m/s).
const DRAWN_SPEED: Dictionary[StringName, float] = {&"walk": 1.4, &"run": 4.5, &"crouch_walk": 0.8, &"bike_ride": 5.0}
## Between these a clip is sped up or slowed down to match the body (the game walks faster than the walk was drawn for).
const MIN_PACE: float = 0.5
const MAX_PACE: float = 1.8
## At or above this speed the run is used (m/s); between the walk's own speed and this the walk is sped up.
const RUN_FROM: float = 2.3


## Whether a skeleton is `rig_human`: it has the camera, both item and the seat bones.
static func is_human(skeleton: Skeleton3D) -> bool:
	return (
		skeleton != null and skeleton.find_bone(CAMERA_BONE) >= 0 and skeleton.find_bone(HAND_ITEM_RIGHT) >= 0
		and skeleton.find_bone(HAND_ITEM_LEFT) >= 0 and skeleton.find_bone(BIKE_SEAT_BONE) >= 0
	)


## A mesh that is a head (`p2_head`, `p3_head`, `p4_head`, or the older `Head`): what the owner's camera sits inside.
static func is_head_mesh(mesh_name: String) -> bool:
	return mesh_name == "Head" or mesh_name.ends_with("_head")


## Before the PS1 material is put on: every instance owns its materials, single-sided (the exporter writes them double-sided)
## and with the pixels left as they are.
static func prepare(model: Node) -> void:
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh.mesh == null:
			continue
		for surface: int in mesh.mesh.get_surface_count():
			var source: StandardMaterial3D = mesh.get_active_material(surface) as StandardMaterial3D
			if source == null:
				continue
			var own: StandardMaterial3D = source.duplicate() as StandardMaterial3D
			own.cull_mode = BaseMaterial3D.CULL_BACK
			own.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			mesh.set_surface_override_material(surface, own)


## The loops and lengths of the table put on the imported clips (they all arrive as one-shots with one key too many).
static func set_loops(player: AnimationPlayer) -> void:
	for clip: StringName in CLIPS:
		if not player.has_animation(clip):
			continue
		var animation: Animation = player.get_animation(clip)
		var info: Dictionary = CLIPS[clip]
		if bool(info["loop"]):
			animation.length = minf(animation.length, float(info["seconds"]))
			animation.loop_mode = Animation.LOOP_LINEAR
		else:
			animation.loop_mode = Animation.LOOP_NONE


## The clip of a body on foot: the walk, the run or the crouch, by speed.
static func pick(speed: float, crouched: bool, airborne: bool) -> StringName:
	if crouched:
		return &"crouch_walk" if speed > 0.4 else &"crouch_idle"
	if airborne:
		return &"jump"
	if speed > RUN_FROM:
		return &"run"
	return &"walk" if speed > 0.4 else &"idle"


## How fast to play a locomotion clip for a speed.
static func pace(clip: StringName, speed: float) -> float:
	if not DRAWN_SPEED.has(clip):
		return 1.0
	return clampf(speed / DRAWN_SPEED[clip], MIN_PACE, MAX_PACE)
