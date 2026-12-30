class_name CashierNpc
extends StaticBody3D
## The senior man of the station's shift, behind the counter (assets/models/characters/cashier). E on him: he says
## his next line with his hands; after the last one he rings the till. The host decides, every peer plays.
## The till, the board and the lamp belong to his place at the counter; the man himself (`figure`) can leave it
## (CashierScare moves him) and come back. Away from it he goes on his own feet (NpcGait): the steps are those of the way
## he really covers.

const SPEAKER: String = "SPK_CASHIER"
## What he says in the talks of the story: he moves his hands to it.
const HIS_LINES: Array[String] = ["S4_HEY", "S4_COUNTER", "S4_HOME", "S5_NOTHING_LEFT", "S5_OLD_PAPER", "S5_GET_OUT"]
const COLOUR: Color = Color(0.72, 0.78, 0.55)
const CLIP_IDLE: StringName = &"cashier_idle"
const CLIP_TALK: StringName = &"cashier_talk"
const CLIP_COUNTER: StringName = &"cashier_counter"
const BLEND: float = 0.2
## He turns to another way so fast (radians a second), and at once when he was put more than this away (metres).
const TURN_RATE: float = 5.0
const PUT_ELSEWHERE: float = 1.0
## Seconds into the counter clip when the finger is on the key.
const PRESS_AT: float = 1.2
## Where his right hand presses, from his feet, in his own space (measured on the clip; he faces +Z).
const PRESS_POINT: Vector3 = Vector3(-0.22, 1.035, 0.61)
## He stands on a board, so that his finger comes to the keys of the till on the counter.
const STEP: float = 0.165
## Where the till stands in the map's model, and how far past the finger its middle goes. Its drawer is a thing apart.
## The artist's stands with its screen to the customer: it is turned about, the keys and the drawer to the man.
const TILL_AT: AABB = AABB(Vector3(1581.68, 10.15, -100.66), Vector3(0.56, 0.45, 0.7))
## The keys, above the counter.
const TILL_KEYS: float = 0.2
const TILL_DRAWER: String = "open_drawer_azs_cash*"
const TILL_PAST: float = 0.2
const DRAWER_WAY: float = 0.2
## How far his finger goes when he points (metres from the shoulder).
const POINTS: float = 0.62
const PRESS_LEAN: float = 0.13
## An invisible wall over the counter keeps everybody on their own side of it, and the ray of the eyes as well: E on him
## is taken before it, over the till (his own space).
const TALK_AT: AABB = AABB(Vector3(-0.45, 1.0, 0.7), Vector3(0.9, 0.9, 0.1))

var animation: AnimationPlayer
var next_line: int = 0
## The man without his place.
var figure: Node3D
## Host: the bill is open: no small talk.
var is_waiting_for_money: bool = false
## Host: the talk of the story. He answers questions only while nobody else in it has something to say.
var talk: Conversation:
	set(value):
		talk = value
		talk.said.connect(_on_said)
var is_at_counter: bool = true
var register: MeshInstance3D
## The money drawer under it.
var drawer: Node3D
var _drawer_shut: Vector3

## His legs and his steps away from the counter.
var gait: NpcGait
var face: CashierFace
var stare: CashierStare
var hands: InteractionPose

var _narrator: StoryNarrator
var _shape: CollisionShape3D
var _talk_shape: CollisionShape3D
## He is solid where he stands and walks too.
var _solid: CollisionShape3D


## `floor_point` is where the floor under him is, in `parent`'s space; `yaw` turns his +Z to the customer.
static func create(parent: Node3D, narrator: StoryNarrator, floor_point: Vector3, yaw: float) -> CashierNpc:
	var made: CashierNpc = CashierNpc.new()
	made.name = "Cashier"
	made._narrator = narrator
	made.position = floor_point + Vector3.UP * STEP
	made.rotation.y = yaw
	parent.add_child(made)
	return made


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = 0.28
	capsule.height = 1.75
	shape.shape = capsule
	shape.position.y = capsule.height / 2.0
	add_child(shape)
	_shape = shape
	figure = Node3D.new()
	figure.name = "Figure"
	add_child(figure)
	var body: AnimatableBody3D = AnimatableBody3D.new()
	body.name = "Solid"
	body.sync_to_physics = false
	body.collision_mask = 0
	_solid = CollisionShape3D.new()
	_solid.shape = capsule
	_solid.position.y = capsule.height / 2.0
	_solid.disabled = true
	body.add_child(_solid)
	figure.add_child(body)
	var model: Node3D = CashierFace.model().instantiate() as Node3D
	model.name = "Model"
	figure.add_child(model)
	PsxMaterial.apply_to(model)
	animation = model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	animation.get_animation(CLIP_IDLE).loop_mode = Animation.LOOP_LINEAR
	animation.get_animation(CLIP_TALK).loop_mode = Animation.LOOP_NONE
	animation.get_animation(CLIP_COUNTER).loop_mode = Animation.LOOP_NONE
	animation.animation_finished.connect(func(_clip: StringName) -> void: animation.play(CLIP_IDLE, BLEND))
	animation.play(CLIP_IDLE)
	var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	hands = InteractionPose.new()
	hands.name = "InteractionPose"
	hands.rig = RigMeasure.from_skeleton(skeleton)
	skeleton.add_child(hands)
	gait = NpcGait.add_to(figure, skeleton, hands)
	gait.solid = body
	face = CashierFace.add_to(figure, skeleton)
	stare = CashierStare.add_to(figure, skeleton)
	_add_board()
	_add_lamp()
	_add_talk_zone()


## Every peer: he is not at the counter (shown somewhere else, or nowhere).
func leave_counter(shown: bool) -> void:
	is_at_counter = false
	figure.visible = shown
	gait.on_foot = false
	_shape.set_deferred(&"disabled", true)
	_talk_shape.set_deferred(&"disabled", true)
	_solid.set_deferred(&"disabled", true)


## Every peer, each tick: he is on the floor at a place in the world and turns his face along `facing`.
func place_figure(at: Vector3, facing: Vector3, is_running: bool) -> void:
	var yaw: float = atan2(facing.x, facing.z)
	var now: float = figure.global_rotation.y
	if gait.on_foot and figure.global_position.distance_to(at) < PUT_ELSEWHERE and not is_running:
		yaw = rotate_toward(now, yaw, TURN_RATE * get_physics_process_delta_time())
	gait.on_foot = true
	figure.global_transform = Transform3D(Basis(Vector3.UP, yaw), at)
	if animation.current_animation not in [CLIP_IDLE, CLIP_TALK]:
		animation.play(CLIP_IDLE, BLEND)
	# He talks with his hands, not with a swing of the arms.
	gait.swings_arms = animation.current_animation != CLIP_TALK
	# At a run he would throw whoever stands in his way across the hall.
	var blocks: bool = not is_running
	if _solid.disabled == blocks:
		_solid.set_deferred(&"disabled", not blocks)


## Every peer: he is back on his board behind the counter.
func return_to_counter() -> void:
	is_at_counter = true
	figure.visible = true
	figure.transform = Transform3D.IDENTITY
	gait.on_foot = false
	animation.play(CLIP_IDLE, BLEND)
	_shape.set_deferred(&"disabled", false)
	_talk_shape.set_deferred(&"disabled", false)
	_solid.set_deferred(&"disabled", true)


## Every peer: he is not to be spoken to just now, though he stands there.
func hush_him(on: bool) -> void:
	_talk_shape.set_deferred(&"disabled", on)


## Every peer: both hands reach for somebody's shoulders (`eyes` of theirs; world), his head on one side.
func grab_at(eyes: Vector3) -> void:
	var to_canon: Transform3D = hands.rig.world_to_canon(hands.get_skeleton())
	var middle: Vector3 = to_canon * eyes
	for side: int in 2:
		var out: float = -1.0 if side == PoseTargets.LEFT else 1.0
		hands.targets.arm_weight[side] = 1.0
		hands.targets.arm_in_spine[side] = false
		hands.targets.arm_target[side] = middle + Vector3(0.24 * out, -0.2 - 0.05 * out, 0.1)
		hands.targets.arm_pole[side] = Vector3(out, -0.6, 0.0)
		hands.targets.hand_weight[side] = 1.0
		hands.targets.hand_normal[side] = Vector3(-0.35 * out, -0.35, -1.0).normalized()
		hands.targets.hand_thumb[side] = Vector3(-out, 0.0, 0.35 * -out * out).normalized()
		hands.targets.hand_shape[side] = HandRig.shape(Vector3(0.5, 0.75, 0.5), Vector3(0.2, 0.3, 0.2))


## Every peer: his right arm out, the finger at a point of the world; `weight` 0 takes it back.
func point_at(world: Vector3, weight: float) -> void:
	var rig: RigMeasure = hands.rig
	var targets: PoseTargets = hands.targets
	targets.arm_weight[PoseTargets.RIGHT] = weight
	if weight <= 0.0:
		return
	var skeleton: Skeleton3D = hands.get_skeleton()
	var shoulder: Vector3 = rig.to_canon(skeleton.get_bone_global_pose(rig.upper_arm[PoseTargets.RIGHT]).origin)
	var way: Vector3 = (rig.world_to_canon(skeleton) * world - shoulder).normalized()
	targets.arm_target[PoseTargets.RIGHT] = shoulder + way * POINTS
	targets.arm_in_spine[PoseTargets.RIGHT] = false
	targets.hand_weight[PoseTargets.RIGHT] = 1.0
	targets.hand_thumb[PoseTargets.RIGHT] = Vector3.UP.cross(way).normalized()
	targets.hand_normal[PoseTargets.RIGHT] = targets.hand_thumb[PoseTargets.RIGHT].cross(way)
	targets.hand_shape[PoseTargets.RIGHT] = HandRig.pointing()


## Every peer: he stands against a pane of glass with both palms on it (`middle` between the palms, `into` the way through
## it; world); 0 lets go.
func press_on_glass(middle: Vector3, into: Vector3, weight: float) -> void:
	var rig: RigMeasure = hands.rig
	var targets: PoseTargets = hands.targets
	var to_canon: Transform3D = rig.world_to_canon(hands.get_skeleton())
	var way: Vector3 = (to_canon.basis * into).normalized()
	var aside: Vector3 = way.cross(Vector3.UP).normalized()
	targets.lean_pitch = PRESS_LEAN * weight
	for side: int in 2:
		var out: float = -1.0 if side == PoseTargets.LEFT else 1.0
		targets.arm_weight[side] = weight
		targets.arm_in_spine[side] = false
		targets.arm_target[side] = to_canon * middle + aside * out * 0.27
		targets.hand_weight[side] = 1.0
		targets.hand_normal[side] = way
		targets.hand_thumb[side] = -aside * out
		targets.hand_shape[side] = HandRig.open_palm()


## Every peer: his arms are his own again.
func rest_arms() -> void:
	hands.targets = PoseTargets.new()


## Every peer: the monitor over the till has him (TillMonitor), or it has everything but him.
func hide_from_monitor(on: bool) -> void:
	for node: Node in figure.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).layers = TillMonitor.HIS_LAYER if on else 1


## The floor where he stands at the counter (world).
func counter_floor() -> Vector3:
	return to_global(Vector3.DOWN * STEP)


## Host: he moves his hands as he speaks, wherever he is.
func say(key: String) -> void:
	_narrator.say(SPEAKER, key, COLOUR)
	_apply_clip.rpc(CLIP_TALK)


func is_busy() -> bool:
	return not is_at_counter or animation.current_animation != CLIP_IDLE


## Host: they ask him about the village, then about the note on the door; after that he has had enough.
func _on_used(player: Player) -> void:
	if not multiplayer.is_server() or is_busy():
		return
	if is_waiting_for_money:
		say("CS_PAY")
		return
	if talk == null or not talk.is_over():
		return
	talk.play(ChapterOneTalks.ASK[mini(next_line, ChapterOneTalks.ASK.size() - 1)], player.global_position, player.get_multiplayer_authority())
	next_line += 1


func _on_said(key: String) -> void:
	if HIS_LINES.any(func(base: String) -> bool: return key.begins_with(base)):
		_apply_clip.rpc(CLIP_TALK)


## Host: his hand goes to the keys of the till (what is seen and heard of the sale is CounterShow's).
func ring_up() -> void:
	_apply_clip.rpc(CLIP_COUNTER)


## Every peer: the money drawer so far out (0 to 1), towards him.
func pull_drawer(share: float) -> void:
	if drawer != null:
		drawer.position = _drawer_shut - drawer.basis.z.normalized() * DRAWER_WAY * share


@rpc("authority", "call_local", "reliable")
func _apply_clip(clip: StringName) -> void:
	animation.play(clip, BLEND)


func _add_talk_zone() -> void:
	var zone: StaticBody3D = StaticBody3D.new()
	zone.name = "TalkZone"
	zone.collision_layer = WorldItem.LAYER
	zone.collision_mask = 0
	var box: BoxShape3D = BoxShape3D.new()
	box.size = TALK_AT.size
	_talk_shape = CollisionShape3D.new()
	_talk_shape.shape = box
	_talk_shape.position = TALK_AT.get_center()
	zone.add_child(_talk_shape)
	add_child(zone)
	Graybox.add_interactable(zone, "PROMPT_TALK").interacted.connect(_on_used)


func _add_board() -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(0.7, STEP, 0.55)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(0.22, 0.15, 0.09)
	box.material = material
	var board: MeshInstance3D = MeshInstance3D.new()
	board.name = "Board"
	board.mesh = box
	board.position.y = -STEP / 2.0
	add_child(board)


## A soft lamp over the counter, so that his face is seen in the dim shop.
func _add_lamp() -> void:
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.name = "CounterLamp"
	lamp.position = Vector3(0.35, 1.9, 0.75)
	lamp.omni_range = 2.4
	lamp.light_energy = 0.7
	lamp.light_color = Color(1.0, 0.86, 0.62)
	add_child(lamp)


## The map's own till (a box inside the mesh of the shop's things) is cut out of that mesh and set down where his
## right hand presses. `station` is the space of the map's model.
func take_register(station: Node3D) -> void:
	var props: MeshInstance3D = station.find_child("azs_interior_props*", true, false) as MeshInstance3D
	register = MeshCut.take(props, station, TILL_AT, "Register")
	if register == null:
		return
	register.reparent(self)
	var box: AABB = (station.global_transform.affine_inverse() * register.global_transform) * register.mesh.get_aabb()
	# Its bottom stays on the counter; its middle goes a little past the finger, towards the customer.
	var goal: Vector3 = station.to_local(to_global(Vector3(PRESS_POINT.x, 0.0, PRESS_POINT.z + TILL_PAST)))
	var from: Vector3 = box.get_center()
	goal.y = from.y
	var turned: Transform3D = station.global_transform * Transform3D(Basis(Vector3.UP, PI), goal) \
		* Transform3D(Basis.IDENTITY, -from) * station.global_transform.affine_inverse()
	register.global_transform = turned * register.global_transform
	drawer = station.find_child(TILL_DRAWER, true, false) as Node3D
	if drawer != null:
		drawer.global_transform = turned * drawer.global_transform
		_drawer_shut = drawer.position
	var solid: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = register.mesh.create_trimesh_shape()
	solid.add_child(shape)
	register.add_child(solid)
