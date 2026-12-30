class_name BridgeGate
extends Node3D
## The builders' fence across the entrance of the broken bridge: chain-link panels from railing to railing. Nobody gets
## past it before Arman has come back from the station; then the players heave one panel out of its feet (hold E, two are
## faster), or he drags it aside himself when nobody has touched it for a while (`work`). The host decides; every peer moves
## the same panel, and whoever joins later is told how it stands.

const MODEL: PackedScene = preload("res://assets/riverside/models/env_fence_chainlink_2_5m.glb")
const MODEL_LENGTH: float = 2.5
const HEIGHT: float = 2.0
const THICK: float = 0.12
## The posts of the railings the fence runs between, just before the concrete blocks (model coordinates).
const LEFT: Vector3 = Vector3(1501.4, 9.32, -57.3)
const RIGHT: Vector3 = Vector3(1511.75, 9.32, -56.95)
const PANELS: int = 4
## The panel in the way of the gap between the blocks. It stands this much nearer to the road than the others, so that it
## slides along before them.
const GATE_PANEL: int = 1
const GATE_OUT: float = 0.16
## He drags it aside in this time, standing this far from the fence, his hand at this height.
const SLIDE_SECONDS: float = 2.6
const STAND_OFF: float = 0.62
const HAND_HEIGHT: float = 1.05
const GRIP_SECONDS: float = 0.8
const WALK: float = 1.4
## The players heave at it for so long (alone), it comes so far up and along meanwhile (metres), and then slides away.
const HEAVE_SECONDS: float = 3.0
const HEAVE_UP: float = 0.16
const HEAVE_ALONG: float = 0.14
const LET_GO_SECONDS: float = 1.1
const HEAVES: int = 3
## Nobody has had a hand on it for so long: he does it (seconds).
const IDLE_LIMIT: float = 8.0
const PROMPT: String = "PROMPT_MOVE_FENCE"

enum Step { WAITING, WALKING_UP, GRIPPING, DRAGGING, WALKING_BACK, DONE }

var is_open: bool = false
## The players' work on it.
var point: RepairPoint

var _panel: AnimatableBody3D
var _shut_at: Vector3
var _along: Vector3
var _step: Step = Step.WAITING
var _clock: float = 0.0
var _slide: Tween
var _back_at: Vector3
var _idle_for: float = 0.0


static func create(level: Node) -> BridgeGate:
	var gate: BridgeGate = BridgeGate.new()
	gate.name = "BridgeGate"
	level.add_child(gate)
	return gate


func _ready() -> void:
	var from: Vector3 = RiversideKit.to_world(LEFT)
	var whole: Vector3 = RiversideKit.to_world(RIGHT) - from
	_along = whole / PANELS
	for index: int in PANELS:
		var body: AnimatableBody3D = build_panel(_along)
		body.name = "Panel%d" % index
		add_child(body)
		body.position = from + _along * index
		if index == GATE_PANEL:
			_panel = body
			body.position -= _to_bridge() * GATE_OUT
			_shut_at = body.position
			_build_point()
	multiplayer.peer_connected.connect(func(peer: int) -> void:
		if multiplayer.is_server() and is_open:
			_apply_open.rpc_id(peer, 0.0))


## The whole panel can be taken hold of, by the edge that is nearer to the gap.
func _build_point() -> void:
	point = RepairPoint.new()
	point.name = "Heave"
	point.size = Vector3(_along.length(), HEIGHT, THICK * 4.0)
	point.seconds = HEAVE_SECONDS
	point.assisted = true
	point.prompt_key = PROMPT
	point.noise_radius = 8.0
	point.transform = Transform3D(
		Basis(_along.normalized(), Vector3.UP, _along.normalized().cross(Vector3.UP)), _along * 0.5 + Vector3.UP * HEIGHT * 0.5)
	_panel.add_child(point)
	point.collision_layer = 0
	point.moves(_heave, JobMotion.rhythm("veh:bike_rattle_1", HEAVES, 0.05, 0.72, 2.0))
	point.completed.connect(func(_player: Player) -> void:
		if not is_open:
			_step = Step.DONE
			_apply_open.rpc(LET_GO_SECONDS))
	multiplayer.peer_connected.connect(func(peer: int) -> void:
		if multiplayer.is_server() and may_be_moved() and not is_open:
			_apply_free.rpc_id(peer, true))


## Every peer: how it hangs in their hands at a share of the work: up in heaves, a little along.
func _heave(share: float) -> void:
	if is_open:
		return
	var done: float = JobMotion.stroked(share, HEAVES)
	_panel.position = _shut_at + Vector3.UP * HEAVE_UP * done + _along.normalized() * HEAVE_ALONG * done


func may_be_moved() -> bool:
	return point.collision_layer != 0


## Host: from now on the players may move it (Arman is here), or not any more.
func let_them(on: bool) -> void:
	if multiplayer.is_server() and on != may_be_moved() and not (on and is_open):
		_apply_free.rpc(on)


@rpc("authority", "call_local", "reliable")
func _apply_free(on: bool) -> void:
	point.collision_layer = 1 << 2 if on else 0


## Host, every tick while all of them stand before it: true when nobody has had a hand on it for IDLE_LIMIT.
func is_left_alone(delta: float) -> bool:
	_idle_for = 0.0 if not point.interactable().holders().is_empty() else _idle_for + delta
	return _idle_for >= IDLE_LIMIT


## Flat, across the fence: from the road to the bridge.
func _to_bridge() -> Vector3:
	return Vector3.UP.cross(_along).normalized() * -1.0


## A panel of the fence with its feet from the origin along `span`: the picture and one box.
static func build_panel(span: Vector3) -> AnimatableBody3D:
	var body: AnimatableBody3D = AnimatableBody3D.new()
	body.sync_to_physics = false
	var look: Node3D = MODEL.instantiate() as Node3D
	PsxMaterial.apply_to(look)
	look.transform = Transform3D(Basis(span / MODEL_LENGTH, Vector3.UP, span.cross(Vector3.UP).normalized()), Vector3.ZERO)
	# The model's own collision, if it has any, is replaced by one box a panel.
	for solid: Node in look.find_children("*", "StaticBody3D", true, false):
		solid.free()
	body.add_child(look)
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(span.length(), HEIGHT, THICK)
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = box
	shape.transform = Transform3D(
		Basis(span.normalized(), Vector3.UP, span.normalized().cross(Vector3.UP)), span * 0.5 + Vector3.UP * HEIGHT * 0.5)
	body.add_child(shape)
	return body


## Host, every tick from when he has to do it himself, still on his bike: he gets off, drags the panel aside and goes back to his
## bike. True when the way is free and he is back.
func work(friend: RoadFriend, delta: float) -> bool:
	_clock += delta
	match _step:
		Step.WAITING:
			let_them(false)
			_back_at = friend.global_position
			if friend.parked_bike() == null:
				friend.dismount(friend.global_transform * Transform3D(Basis.IDENTITY, Vector3(BikePush.SIDE, 0.0, BikePush.ALONG)))
			_walk(friend, [_back_at, _hand_stand(0.0)], WALK, Step.WALKING_UP)
		Step.WALKING_UP:
			if not friend.is_moving:
				friend.reach_for(_handle(0.0))
				_next(Step.GRIPPING)
		Step.GRIPPING:
			if _clock >= GRIP_SECONDS:
				_apply_open.rpc(SLIDE_SECONDS)
				_walk(friend, [_hand_stand(0.0), _hand_stand(1.0)], _along.length() / SLIDE_SECONDS, Step.DRAGGING)
		Step.DRAGGING:
			# Ten times a second is enough for the hand to stay on it.
			if Engine.get_physics_frames() % 6 == 0:
				friend.reach_for(_handle(friend.distance / _along.length()))
			if not friend.is_moving:
				friend.reach_for(Vector3.INF)
				_walk(friend, [friend.global_position, _back_at], WALK, Step.WALKING_BACK)
		Step.WALKING_BACK:
			if not friend.is_moving:
				_next(Step.DONE)
	return _step == Step.DONE


## Host: the way is free at once (a loaded game, or the story is past it).
func open_at_once() -> void:
	if multiplayer.is_server() and _step != Step.DONE:
		_step = Step.DONE
		_apply_open.rpc(0.0)


func _next(step: Step) -> void:
	_step = step
	_clock = 0.0


func _walk(friend: RoadFriend, way: PackedVector3Array, speed: float, step: Step) -> void:
	friend.start(way, speed)
	_next(step)


## Where he stands with the panel dragged `share` of its way, and where his hand is on its edge.
func _hand_stand(share: float) -> Vector3:
	return _shut_at + _along * (share + 0.06) - _to_bridge() * STAND_OFF


func _handle(share: float) -> Vector3:
	return _shut_at + _along * (share + 0.1) + Vector3.UP * HAND_HEIGHT


## `seconds`: how long it slides (0: it stands aside at once).
@rpc("authority", "call_local", "reliable")
func _apply_open(seconds: float) -> void:
	is_open = true
	point.collision_layer = 0
	var goal: Vector3 = _shut_at + _along
	if _slide != null:
		_slide.kill()
	if seconds <= 0.0:
		_panel.position = goal
		_panel.reset_physics_interpolation()
		return
	VehSfx.play_at(self, "bike_rattle_1", _handle(0.0), 4.0, 0.7, 40.0)
	_slide = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_slide.tween_property(_panel, "position", goal, minf(seconds, SLIDE_SECONDS))
	_slide.tween_callback(func() -> void: Sfx.play_at(self, "hit_metal", _handle(1.0), -4.0, 0.8, 40.0))
