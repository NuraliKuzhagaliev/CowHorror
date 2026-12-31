class_name ArmanSpill
extends Node
## Arman comes off his bike once, by himself, a few metres before the fence at the bridge: over the handlebar, flat on the road.
## Somebody presses E and pulls him up by the wrist, the same grip as at the end of the bridge (WristClasp), so that hand is
## known there already; or he gets up by himself after a moment. Nobody waits for it: the fence can be moved meanwhile.
##
## The host says when he falls, who pulls him up and when he gets up; every peer draws it from its own clock.

enum Step { BEFORE, LIES, GETS_UP, OVER }

const NODE_NAME: String = "ArmanSpill"
const PROMPT: String = "PROMPT_HELP_UP"
## Nobody comes: he gets up after so long (seconds).
const LIES_FOR: float = 4.0
## Where he will lie: so far before him (metres).
const AHEAD: float = 0.8
## Whoever helps stands no further than this from him, and is drawn so near.
const REACH: float = 2.6
const STANDS_OFF: float = 0.8
const STEPS_UP: float = 3.0
## The hand closes, then he comes up by it, and it lets go when he is on his feet.
const CLOSES: float = 0.2
const LETS_GO_AT: float = 0.85
## The grip: beside his head as he lies, and how it goes up with his chest.
const GRIP: Vector3 = Vector3(-0.27, 0.36, 0.72)
## His bike slides on past him and lies on its side.
const BIKE_AT: Vector3 = Vector3(1.0, 0.13, 0.6)
const BIKE_TURN: float = 0.5
const BIKE_SECONDS: float = 0.5

## Host: he has fallen once (a story that goes on from after it says so at once).
var has_been: bool = false
var step: Step = Step.BEFORE
var clock: float = 0.0
## The peer who pulls him up; 0: nobody.
var helper: int = 0

## Draws the eyes of the one who helps up with him; none in a test that has him alone.
var look: LookLock

var _friend: RoadFriend
var _pose: HangPose
var _ground: Transform3D
var _bike_from: Transform3D
var _body: StaticBody3D
var _closed: float = 0.0


static func create(level: Node, friend: RoadFriend) -> ArmanSpill:
	var made: ArmanSpill = ArmanSpill.new()
	# Named before it is added: it has RPCs.
	made.name = NODE_NAME
	made._friend = friend
	level.add_child(made)
	return made


func _ready() -> void:
	process_priority = 10
	process_physics_priority = 10
	_body = StaticBody3D.new()
	_body.name = "Lying"
	_body.collision_layer = 0
	_body.collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(0.9, 0.7, 1.7)
	shape.shape = box
	_body.add_child(shape)
	var point: Interactable = Interactable.new()
	point.name = "Interactable"
	point.prompt_key = PROMPT
	point.kneels = true
	_body.add_child(point)
	add_child(_body)
	point.interacted.connect(_on_helped)
	multiplayer.peer_connected.connect(_on_peer)


func is_on() -> bool:
	return step in [Step.LIES, Step.GETS_UP]


## Host: over he goes.
func begin() -> void:
	if has_been:
		return
	has_been = true
	_friend.halt()
	_apply_fall.rpc(_friend.global_transform)


func _on_helped(player: Player) -> void:
	if multiplayer.is_server() and step == Step.LIES and clock > (HangPose.SPILLS[1] as Array)[0] \
			and player.global_position.distance_to(_ground.origin) < REACH:
		_apply_up.rpc(player.get_multiplayer_authority())


func _on_peer(peer: int) -> void:
	# Whoever comes in the middle of it sees him stand: `send_state` of his own has put him there.
	if multiplayer.is_server() and is_on():
		_apply_over.rpc_id(peer)


@rpc("authority", "call_local", "reliable")
func _apply_fall(from: Transform3D) -> void:
	has_been = true
	step = Step.LIES
	clock = 0.0
	helper = 0
	_closed = 0.0
	# His front is -Z; the pose's +Z goes on over the ground.
	var ahead: Vector3 = -from.basis.z
	ahead.y = 0.0
	_ground = Transform3D(Basis.looking_at(-ahead.normalized()), from.origin + ahead.normalized() * AHEAD)
	var bike: HeroBike = _friend.shown_bike()
	_bike_from = bike.global_transform if bike != null else from
	_friend.global_transform = from
	_friend.let_go_of_bike(_bike_from)
	_friend.give_to_scene()
	_pose = HangPose.new(_ground, _friend.rig(), from)
	_pose.is_on_road = true
	_body.global_transform = _ground * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.25, 0.0))
	_body.collision_layer = 1 << 2
	VehSfx.play_at(self, "bike_rattle_1", _ground * BIKE_AT, 3.0, 0.95, 40.0)
	WorldSfx.play_at(self, "body_thud", _ground.origin, 0.0, 1.1, 24.0)


@rpc("authority", "call_local", "reliable")
func _apply_up(by: int) -> void:
	step = Step.GETS_UP
	clock = 0.0
	helper = by
	_body.collision_layer = 0
	if by != 0:
		WorldSfx.play_at(self, BridgeHand.GRAB, _ground * GRIP, -3.0, 1.0, 16.0)


@rpc("authority", "call_local", "reliable")
func _apply_over() -> void:
	has_been = true
	step = Step.OVER


func _physics_process(delta: float) -> void:
	if not is_on():
		return
	clock += delta
	if step == Step.LIES:
		if multiplayer.is_server() and clock >= LIES_FOR:
			_apply_up.rpc(0)
		return
	_pull(delta)
	if clock >= HangPose.UP_SECONDS + (CLOSES if helper != 0 else 0.0):
		_stand()


func _process(_delta: float) -> void:
	if is_on():
		_show_him()


## The one who helps, on every screen: a step up to him, and the right hand on his wrist.
func _pull(delta: float) -> void:
	var by: Player = null
	for player: Player in Graybox.players(get_tree()):
		if player.multiplayer == multiplayer and player.get_multiplayer_authority() == helper:
			by = player
	var holds: bool = by != null and _rises() < LETS_GO_AT
	_closed = move_toward(_closed, 1.0 if holds else 0.0, delta / CLOSES)
	if by == null or _closed <= 0.0:
		return
	if by.is_multiplayer_authority():
		var off: Vector3 = by.global_position - _ground * GRIP
		off.y = 0.0
		if off.length() > STANDS_OFF:
			by.global_position -= off.normalized() * minf(off.length() - STANDS_OFF, STEPS_UP * delta)
		if look != null and holds:
			var chest: Vector4 = _pose.chest_at(LIES_FOR, _rises())
			look.hold_own(_ground * Vector3(-0.1, chest.y + 0.25, chest.z + 0.15), 0.2)
	by.animator.lay_by()
	by.animator.hold_out([WristClasp.hand(_clasp(by), true, smoothstep(0.0, 1.0, _closed), _closed)] as Array[HandHold])


## How long he is on his way up (seconds): with a hand he begins when it has closed.
func _rises() -> float:
	return maxf(clock - (CLOSES if helper != 0 else 0.0), 0.0) if step == Step.GETS_UP else -1.0


func _clasp(by: Player) -> Transform3D:
	var chest: Vector4 = _pose.chest_at(clock, _rises())
	var middle: Vector3 = _ground * (GRIP + Vector3(0.0, (chest.y - 0.17) * 0.65, (chest.z - 0.34) * 0.5))
	var towards: Vector3 = by.global_position + Vector3.UP * 1.1 - middle
	return WristClasp.frame(middle, towards, by.global_basis.x)


func _show_him() -> void:
	var climbing: float = _rises()
	var seconds: float = clock if step == Step.LIES else LIES_FOR
	_friend.global_transform = _pose.root_at(seconds, climbing)
	var to_canon: Transform3D = _friend.rig().world_to_canon(_friend.skeleton())
	var out: PoseTargets = PoseTargets.new()
	_pose.fill(out, to_canon, seconds, climbing, smoothstep(0.8, 1.2, seconds) * float(step == Step.LIES))
	if _closed > 0.0:
		for player: Player in Graybox.players(get_tree()):
			if player.multiplayer == multiplayer and player.get_multiplayer_authority() == helper:
				WristClasp.hand(_clasp(player), false, smoothstep(0.0, 1.0, _closed), _closed).put(out, to_canon)
	_friend.pose_as(out)
	_friend.body.play(&"idle")
	_friend.scene_head = Vector2(0.0, 0.7 * smoothstep(0.5, 0.9, seconds) * (1.0 - smoothstep(0.3, 1.0, climbing)))
	var bike: HeroBike = _friend.parked_bike()
	if bike != null:
		var gone: float = 1.0 if step != Step.LIES else clampf(clock / BIKE_SECONDS, 0.0, 1.0)
		var lies: Transform3D = _ground * Transform3D(Basis(Vector3.UP, PI + BIKE_TURN) * Basis(Vector3.BACK, 1.38), BIKE_AT)
		bike.global_transform = _bike_from.interpolate_with(lies, ease(gone, 0.6))
		if _friend.camcorder != null:
			_friend.camcorder.visible = true
			_friend.camcorder.global_transform = bike.global_transform * RoadFriend.REAR_MOUNT


## He is on his feet.
func _stand() -> void:
	step = Step.OVER
	var root: Transform3D = _pose.root_at(LIES_FOR, HangPose.UP_SECONDS)
	_friend.global_transform = Transform3D(Basis(Vector3.UP, root.basis.get_euler().y), root.origin)
	_friend.take_back()
	if multiplayer.is_server():
		_friend.place(_friend.position, _friend.rotation.y)
