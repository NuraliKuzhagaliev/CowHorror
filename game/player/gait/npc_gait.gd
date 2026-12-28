class_name NpcGait
extends Node
## Somebody nobody plays (Arman) goes on his own feet the way the players do: the legs and the shoes that are heard come
## from the ground he really covers (GaitClock, GaitPose), on every peer from what it sees of him. In the dry grass he is
## heard long after the fog has taken him, fainter and fainter, and then the steps stop.

## Heard as far as this (metres); up to NEAR as loud as any friend's steps, further off quieter by the distance.
const REACH: float = 70.0
const NEAR: float = 5.0
## Further than this in one tick he was put somewhere.
const PLACED: float = 1.0
const GROUND_REACH: float = 0.6

var clock: GaitClock = GaitClock.new()
var pose: GaitPose
## Whose legs: what moves over the ground.
var body: Node3D
## Set by whoever moves him: his legs are his own now (not in a saddle, not in a scene's clip); his arms swing too.
var on_foot: bool = false
var swings_arms: bool = true
## The body's own collider, which is not the ground.
var solid: CollisionObject3D
## Steps heard so far, and what the last was on (tests).
var heard: int = 0
var last_floor: StringName = &""

var _speaker: AudioStreamPlayer3D
var _last: Vector3 = Vector3.INF
var _variant: int = 0


static func add_to(of_body: Node3D, skeleton: Skeleton3D, hands: InteractionPose, style: int = GaitPose.STYLES.size() - 1) -> NpcGait:
	var made: NpcGait = NpcGait.new()
	made.name = "Gait"
	made.body = of_body
	made.pose = GaitPose.new()
	made.pose.name = "GaitPose"
	made.pose.rig = hands.rig
	made.pose.style = GaitPose.STYLES[style]
	made.pose.clock = made.clock
	made.pose.crawl.arms = hands
	made.clock.cadence = made.pose.style.w
	skeleton.add_child(made.pose)
	skeleton.move_child(made.pose, hands.get_index())
	of_body.add_child(made)
	return made


func _ready() -> void:
	_speaker = AudioStreamPlayer3D.new()
	_speaker.unit_size = NEAR
	_speaker.max_distance = REACH
	_speaker.max_db = FootstepBank.GAIT_DB[FootstepEmitter.Gait.WALK]
	_speaker.bus = Settings.BUS_SFX
	add_child(_speaker)
	clock.foot_down.connect(_on_foot_down)


func _physics_process(delta: float) -> void:
	var here: Vector3 = body.global_position
	var moved: Vector3 = here - _last if _last.is_finite() else Vector3.INF
	_last = here
	pose.on_foot = on_foot
	pose.arms_go = swings_arms
	if not on_foot or not moved.is_finite() or moved.length() > PLACED:
		clock.rest()
		return
	clock.advance(moved, delta)
	var ahead: Vector3 = pose.get_skeleton().global_basis * pose.rig.to_skeleton(Vector3.FORWARD)
	pose.way = angle_difference(atan2(-clock.heading.x, -clock.heading.z), atan2(-ahead.x, -ahead.z))


func _on_foot_down(_side: int, is_soft: bool) -> void:
	if is_soft or not body.is_visible_in_tree():
		return
	var from: Vector3 = body.global_position + Vector3.UP * GROUND_REACH
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * GROUND_REACH * 2.0, 1)
	if solid != null:
		ray.exclude = [solid.get_rid()]
	var ground: Dictionary = body.get_world_3d().direct_space_state.intersect_ray(ray)
	if ground.is_empty():
		return
	last_floor = StepSurface.under(ground)
	var surface: StringName = StepSurface.sound(last_floor)
	_variant = FootstepBank.pick(FootstepBank.VARIANTS, _variant, randf())
	var gait: FootstepEmitter.Gait = FootstepEmitter.Gait.SPRINT if clock.speed > RoadFriend.RUN_FROM else FootstepEmitter.Gait.WALK
	_speaker.stream = FootstepBank.stream(surface, _variant)
	_speaker.pitch_scale = StepSurface.pitch(last_floor) * FootstepBank.pitch(randf_range(-1.0, 1.0))
	_speaker.volume_db = FootstepBank.volume_db(gait, false, randf_range(-1.0, 1.0))
	_speaker.global_position = body.global_position
	_speaker.play()
	heard += 1
