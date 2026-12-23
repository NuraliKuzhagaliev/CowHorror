extends RefCounted
## Measures how a body's arms are posed, frame by frame, from the final pose of its skeleton: how far each hand is ahead
## of the chest plane, how the elbow is bent and how far the hand moves against the body between two frames. Used by the
## tests and by tools/hands/pose_strip.gd.

const SIDES: Array[String] = ["L", "R"]

var pose: InteractionPose
## For each side: metres the hand and the elbow are ahead of the chest plane (the least over the frames), the tightest and
## the straightest elbow (degrees) and the longest way of the hand in one physics step (metres, in the body's space): a
## loaded machine draws one frame for several steps, and its way is shared out among them.
var hand_ahead: Array[float] = [INF, INF]
var elbow_ahead: Array[float] = [INF, INF]
var tightest: Array[float] = [180.0, 180.0]
var straightest: Array[float] = [0.0, 0.0]
var jump: Array[float] = [0.0, 0.0]
var elbow_jump: Array[float] = [0.0, 0.0]
var frames: int = 0
## Frames to let pass before anything counts (a pose blending in).
var skip: int = 0

var _last_step: int = 0
var _last_hand: Array[Vector3] = [Vector3.INF, Vector3.INF]
var _last_elbow: Array[Vector3] = [Vector3.INF, Vector3.INF]


func _init(watched: InteractionPose, warm_up: int = 0) -> void:
	pose = watched
	skip = warm_up
	pose.get_skeleton().skeleton_updated.connect(_measure)


func stop() -> void:
	pose.get_skeleton().skeleton_updated.disconnect(_measure)


func _measure() -> void:
	if skip > 0:
		skip -= 1
		return
	frames += 1
	var steps: int = maxi(Engine.get_physics_frames() - _last_step, 1)
	_last_step = Engine.get_physics_frames()
	var rig: RigMeasure = pose.rig
	var skeleton: Skeleton3D = pose.get_skeleton()
	var moved: Transform3D = skeleton.get_bone_global_pose(rig.torso) * rig.torso_rest.affine_inverse()
	var chest: Vector3 = rig.to_canon(moved * rig.to_skeleton((rig.shoulder_rest[0] + rig.shoulder_rest[1]) * 0.5))
	var ahead: Vector3 = rig.to_canon(moved.basis * rig.to_skeleton(Vector3.FORWARD))
	ahead = Vector3(ahead.x, 0.0, ahead.z).normalized()
	for side: int in 2:
		var shoulder: Vector3 = rig.to_canon(skeleton.get_bone_global_pose(rig.upper_arm[side]).origin)
		var elbow: Vector3 = rig.to_canon(skeleton.get_bone_global_pose(rig.forearm[side]).origin)
		var hand: Vector3 = rig.to_canon(skeleton.get_bone_global_pose(rig.hand_item[side]).origin)
		hand_ahead[side] = minf(hand_ahead[side], (hand - chest).dot(ahead))
		elbow_ahead[side] = minf(elbow_ahead[side], (elbow - chest).dot(ahead))
		var bend: float = rad_to_deg((shoulder - elbow).angle_to(hand - elbow))
		tightest[side] = minf(tightest[side], bend)
		straightest[side] = maxf(straightest[side], bend)
		if _last_hand[side].is_finite():
			jump[side] = maxf(jump[side], hand.distance_to(_last_hand[side]) / steps)
			elbow_jump[side] = maxf(elbow_jump[side], elbow.distance_to(_last_elbow[side]) / steps)
		_last_hand[side] = hand
		_last_elbow[side] = elbow


func line() -> String:
	var out: String = ""
	for side: int in 2:
		out += "  %s ahead %+.2f elbow %+.2f bend %3.0f-%3.0f jump %4.1f cm (elbow %4.1f)" % [
			SIDES[side], hand_ahead[side], elbow_ahead[side], tightest[side], straightest[side], jump[side] * 100.0, elbow_jump[side] * 100.0]
	return out
