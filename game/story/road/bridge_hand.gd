class_name BridgeHand
extends Node
## The end of the bridge (docs/CHAPTER1_ALIVE.md 3.5): Arman comes over last, and the edge goes from under his feet right behind
## the others. He falls on his belly on the concrete and slides: "YOUR HAND!". Whoever is near holds E: their right hand closes
## on his right wrist, their eyes are drawn down to him, and behind his face the whole span folds into the river. A second one
## takes hold of the first by the jacket, and the hand stops shaking. When the water is quiet he climbs out.
##
## He cannot die: with no hand he hangs on by his own two and climbs out by himself; whoever lets go leaves him to those.
##
## Nothing here has a clock of its own: every peer goes by the seconds of the fall (BridgeCollapse.clock), so he falls, hangs
## and climbs alike everywhere, and somebody who joins in the middle sees it from there. The host only says who holds
## (`main`) and who holds them (`second`); the two hands are made from one frame on every screen (WristClasp).

## Every peer: he lies on his belly, somebody has to give him a hand.
signal called
## Host: he is out and stands.
signal climbed_out(was_helped: bool)

enum Step { BEFORE, HANGING, CLIMBING, AFTER }

const NODE_NAME: String = "BridgeHand"
const PROMPT_HAND: String = "PROMPT_GIVE_HAND"
const PROMPT_JACKET: String = "PROMPT_HOLD_JACKET"
## The edge of the far part where he hangs, in the space of the whole deck (metres; +Z on to the far bank), and how high it is.
const EDGE_AT: Vector3 = Vector3(3.8, -2.6, 42.0)
## Whoever is this near to the edge may give him a hand: they run to him (metres).
const REACH: float = 14.0
## Both can be asked for from anywhere in it: the host drops a hold on something that is further off than an arm.
const CALLS: Vector3 = Vector3(18.0, 5.0, 18.0)
## Where they get down for it, and the one who holds them (x aside, z in from the edge).
const MAIN_AT: Vector3 = Vector3(-0.3, 0.0, 0.52)
const SECOND_AT: Vector3 = Vector3(-0.72, 0.0, 1.2)
## So fast they get there (m/s), with this much time for the hand to close (seconds).
const GOES: float = 6.5
const CLOSES: float = 0.22
const OPENS: float = 0.25
## The first word may not be heard at once: nobody has a hand for him before this (seconds after the ground went).
const FROM: float = 0.35
## He climbs so long after the span has struck the water (seconds): in the quiet.
const QUIET: float = 0.55
## Nobody has given him a hand by now: he takes hold of the edge with both, and all eyes go to the bridge (seconds).
const LEFT_ALONE: float = 1.9
## Where the two wrists meet over the edge, and where the hand is let go on the way out.
const MEET: Vector3 = Vector3(-0.19, 0.12, 0.04)
## Where the one who holds him leans on the concrete with the other hand.
const LEANS_AT: Vector3 = Vector3(-0.56, 0.01, 0.34)
## With a light in that hand it lies under the fist: so thick it is (metres), and there it points.
const LIGHT_THICK: float = 0.045
const LIGHT_POINTS: Vector3 = Vector3(0.6, 0.0, -0.8)
const MEET_UP: Vector3 = Vector3(-0.12, 0.3, 0.3)
const LETS_GO_AT: float = 0.95
## The cloth between the shoulder blades of somebody on all fours is so high (metres).
const JACKET_HIGH: float = 0.43
## Alone the hand shakes (metres), and so do the eyes (the share of a shock).
const SHAKES: float = 0.011
const SHAKES_EYES: float = 0.13
## What the one who holds sees: from his face so far towards the span (0 his face, 1 the middle of the deck), and how narrow.
const LOOKS: float = 0.38
## So far he turns his face to whoever has his hand (radians).
const LOOKS_ASIDE: float = -0.4
## What his face does over the seconds: he shouts for the hand, sees who is there, looks down once, shouts again as the span breaks.
const FACES: Array[Array] = [
	[0.0, ArmanNpc.Face.AFRAID], [0.16, ArmanNpc.Face.SHOUTS], [1.05, ArmanNpc.Face.AFRAID],
	[LOOKS_DOWN.x, ArmanNpc.Face.LOOKS_DOWN], [LOOKS_DOWN.y, ArmanNpc.Face.AFRAID],
]
const LOOKS_DOWN: Vector2 = Vector2(1.35, 1.9)
## His head goes down with it so far (the share of what he looks up), and shivers (radians).
const HEAD_DOWN: float = 0.45
const SHIVERS: float = 0.018
## The span breaks behind him: he shouts again for so long (seconds). Up on the road the fright stays with him.
const SHOUTS_FOR: float = 0.8
const SHAKEN_FOR: float = 5.0
const LOOK_ON: Vector3 = Vector3(0.0, -4.5, -22.0)
## A strained sleeve is heard this often (seconds).
const CREAKS_EVERY: Vector2 = Vector2(0.7, 1.3)
## His bike comes to lie here, thrown over before him, in so many seconds.
const BIKE_AT: Vector3 = Vector3(-2.1, 0.13, 1.55)
const BIKE_SECONDS: float = 0.55
## Its lamp still burns, and shines along the edge on him (radians).
const BIKE_TURN: float = -0.78
## His mug has slid down his left arm to where it hangs clear of the concrete.
const MUG_AT: Vector3 = Vector3(0.46, 0.0, -0.28)
const SLEEVE: String = "jacket_stretch"
const GRAB: String = "jacket_catch"
const THUD: String = "body_thud"

var step: Step = Step.BEFORE
## The peers who hold him and hold them; 0: nobody.
var main: int = 0
var second: int = 0
## Host: somebody had him when the span went into the water.
var was_helped: bool = false

var _collapse: BridgeCollapse
var _friend: RoadFriend
var _look: LookLock
var _pose: HangPose
var _edge: Transform3D
## What the hands of the players are asked at: his wrist, the back of the one who has it.
var _hand: Interactable
var _jacket: Interactable
var _hook: Node3D
var _bike_from: Transform3D
## The peer who has or had him last, and how far their hand is closed; the same for the jacket.
var _shown: Array[int] = [0, 0]
var _closed: Array[float] = [0.0, 0.0]
var _asks: float = 1.0
var _creak_in: float = 0.0
var _has_called: bool = false
## This peer's own player is held by the scene.
var _is_own_held: bool = false


static func create(level: Node, collapse: BridgeCollapse, friend: RoadFriend, look: LookLock) -> BridgeHand:
	var made: BridgeHand = BridgeHand.new()
	made.name = NODE_NAME
	made._collapse = collapse
	made._friend = friend
	made._look = look
	level.add_child(made)
	return made


func _ready() -> void:
	# After the bridge and the players have moved.
	process_physics_priority = 10
	process_priority = 10
	_edge = _collapse.edge_at(EDGE_AT)
	_hand = _build_call("Hand", _edge * Vector3(0.0, 0.1, 0.3), PROMPT_HAND)
	_jacket = _build_call("Jacket", _edge * Vector3(-0.3, 0.55, 0.85), PROMPT_JACKET)
	_jacket.kneels = true
	_hook = Node3D.new()
	_hook.name = "Wrist"
	add_child(_hook)
	multiplayer.peer_connected.connect(_on_peer)


## Something to hold E for that nobody has to aim at (`Interactor.called_to`): it is where the hand goes, its box says from how
## near.
func _build_call(called_so: String, at: Vector3, prompt: String) -> Interactable:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = called_so
	body.collision_layer = 0
	body.collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = CALLS
	shape.shape = box
	body.add_child(shape)
	var call_: Interactable = Interactable.new()
	call_.name = "Interactable"
	call_.kind = Interactable.Kind.HOLD
	# It is held for as long as he hangs, not until a ring is full; the hand is the scene's.
	call_.hold_seconds = INF
	call_.is_done_with_the_thing = true
	call_.prompt_key = prompt
	body.add_child(call_)
	add_child(body)
	body.global_transform = Transform3D(_edge.basis, at)
	shape.global_transform = _edge * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 7.0))
	return call_


# ---- questions --------------------------------------------------------------------------------------------------------

## Seconds since the ground went from under him (below 0: not yet).
func seconds() -> float:
	return _collapse.clock - BridgeCollapse.strip_falls_at(0) if _collapse.is_way_back_gone() else -1.0


## When he begins to climb, in those seconds, and when he stands.
static func climbs_at() -> float:
	return BridgeCollapse.strikes_at() - BridgeCollapse.strip_falls_at(0) + QUIET


static func over_at() -> float:
	return climbs_at() + HangPose.CLIMB_SECONDS


func is_on() -> bool:
	return step in [Step.HANGING, Step.CLIMBING]


## The edge he hangs from (the world; HangPose).
func edge() -> Transform3D:
	return _edge


## Whether this player has a hand for him now.
func may_help(player: Player) -> bool:
	return player.has_free_hands() and not player.is_riding() and player.down_left <= 0.0 \
		and Vector2(player.global_position.x - _edge.origin.x, player.global_position.z - _edge.origin.z).length() <= REACH \
		and absf(player.global_position.y - _edge.origin.y) < 3.0


# ---- the host ---------------------------------------------------------------------------------------------------------

func _on_peer(peer: int) -> void:
	if multiplayer.is_server() and main != 0:
		_apply_hold.rpc_id(peer, main, second)


## Host: who has him. Whoever pressed first keeps him; of two in one tick the nearer. When the first lets go, falls or leaves the
## game, the one behind them goes on.
func _choose() -> void:
	if step != Step.HANGING or seconds() < FROM:
		return
	var wants: Array[Player] = []
	for player: Player in _hand.holders() + _jacket.holders():
		if not wants.has(player) and may_help(player):
			wants.append(player)
	# Once the span is in the river nobody lets go any more, whatever the key does: he is as good as out.
	if seconds() >= climbs_at() - QUIET:
		for peer: int in [main, second]:
			var stays: Player = _player_of(peer)
			if stays != null and not wants.has(stays) and may_help(stays):
				wants.append(stays)
	wants.sort_custom(func(a: Player, b: Player) -> bool: return _far(a) < _far(b))
	var first: int = _kept(main, wants)
	if first == 0:
		first = _kept(second, wants)
	if first == 0 and not wants.is_empty():
		first = wants[0].get_multiplayer_authority()
	var others: Array[Player] = wants.filter(func(player: Player) -> bool: return player.get_multiplayer_authority() != first)
	var next: int = _kept(second, others)
	if next == 0 and not others.is_empty():
		next = others[0].get_multiplayer_authority()
	if first != main or next != second:
		for peer: int in [first, next]:
			_take_from_the_bike(peer)
		_apply_hold.rpc(first, next)


static func _kept(peer: int, among: Array[Player]) -> int:
	return peer if peer != 0 and among.any(func(player: Player) -> bool: return player.get_multiplayer_authority() == peer) else 0


func _far(player: Player) -> float:
	return player.global_position.distance_to(_edge.origin)


## Host: both hands off the bike they were walking: it stands where it was. Beside the edge it would stand in the way.
func _take_from_the_bike(peer: int) -> void:
	var push: BikePush = BikePush.of_peer(peer, get_tree()) if peer != 0 else null
	if push == null:
		return
	push.release()
	var at: Vector3 = _edge.affine_inverse() * push.bike.global_position
	if at.z < 2.2 and absf(at.x) < 1.4:
		push.bike.return_to(_edge * Vector3(-2.0, 0.3, maxf(at.z, 1.0)))


# ---- every peer -------------------------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_hold(first: int, next: int) -> void:
	if first != main and first != 0:
		WorldSfx.play_at(self, GRAB, _edge * MEET, 0.0, 1.0, 20.0)
	if next != second and next != 0:
		WorldSfx.play_at(self, "body_cloth", _edge * (SECOND_AT + Vector3.UP * 0.6), -4.0, 0.9, 14.0)
	main = first
	second = next


func _physics_process(delta: float) -> void:
	var now: float = seconds()
	if _collapse.state == BridgeCollapse.State.FALLING and _collapse.clock > BridgeCollapse.DREAD:
		_friend.frighten(1.0)
	if now >= 0.0 and step == Step.BEFORE and now < over_at():
		_begin()
	elif now < 0.0 and step != Step.BEFORE:
		_forget()
	if step == Step.HANGING and now >= climbs_at():
		step = Step.CLIMBING
		was_helped = main != 0
	elif step == Step.CLIMBING and now >= over_at():
		_end()
	if multiplayer.is_server() and not has_meta(&"capture"):
		_choose()
	if not is_on():
		return
	if not _has_called and now >= HangPose.FALLS[0][0]:
		_has_called = true
		WorldSfx.play_at(self, THUD, _edge.origin, 3.0, 0.9, 30.0)
		called.emit()
	_close_the_hands(now, delta)
	_offer_to_own(now)
	_hold_own(now, delta)
	_ask_hands(now)
	_be_heard(now, delta)


func _process(_delta: float) -> void:
	if is_on():
		_show_him(maxf(seconds(), 0.0))


func _begin() -> void:
	step = Step.HANGING
	main = 0
	second = 0
	was_helped = false
	_has_called = false
	_closed = [0.0, 0.0]
	_shown = [0, 0]
	_asks = 1.0
	_friend.halt()
	var bike: HeroBike = _friend.shown_bike()
	_bike_from = bike.global_transform if bike != null else _edge * Transform3D(Basis.IDENTITY, Vector3(-0.4, 0.0, -0.4))
	_friend.let_go_of_bike(_bike_from)
	_friend.give_to_scene()
	_friend.mug_hook = _hook
	_pose = HangPose.new(_edge, _friend.rig(), _friend.global_transform)
	VehSfx.play_at(self, "bike_rattle_1", _edge * BIKE_AT, 2.0, 0.9, 40.0)


func _end() -> void:
	step = Step.AFTER
	_let_own_go()
	var root: Transform3D = _pose.root_at(over_at(), HangPose.CLIMB_SECONDS)
	_friend.global_transform = Transform3D(Basis(Vector3.UP, root.basis.get_euler().y), root.origin)
	_friend.mug_hook = null
	_friend.take_back()
	_friend.frighten(SHAKEN_FOR)
	main = 0
	second = 0
	if multiplayer.is_server():
		_friend.place(_friend.position, _friend.rotation.y)
		climbed_out.emit(was_helped)


## The bridge stands again (a checkpoint).
func _forget() -> void:
	if is_on():
		_let_own_go()
		_friend.mug_hook = null
		_friend.take_back()
	step = Step.BEFORE
	main = 0
	second = 0


func _exit_tree() -> void:
	_let_own_go()


## Everybody alive in this session.
func _team() -> Array[Player]:
	return Graybox.players(get_tree()).filter(func(player: Player) -> bool: return player.multiplayer == multiplayer)


## The player of this peer, or null. Also a dead one: whoever dies with his hand in theirs is let go like anybody else, or they would come
## back on their knees.
func _own() -> Player:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player != null and player.multiplayer == multiplayer and player.is_multiplayer_authority():
			return player
	return null


func _player_of(peer: int) -> Player:
	if peer == 0:
		return null
	for player: Player in _team():
		if player.get_multiplayer_authority() == peer:
			return player
	return null


## The hands close and open again; whoever has let go is remembered until their hand is back.
func _close_the_hands(now: float, delta: float) -> void:
	var holds: Array[int] = [main, second]
	for index: int in 2:
		var wanted: int = holds[index] if step == Step.HANGING or now < climbs_at() + LETS_GO_AT else 0
		if wanted != 0 and wanted != _shown[index] and _closed[index] <= 0.0:
			_shown[index] = wanted
		var player: Player = _player_of(_shown[index])
		var is_there: bool = player != null and wanted == _shown[index] and wanted != 0 and _flat_far(player, _place(index, now)) < 0.35
		# The hand that closes is an empty one: a roll of tape would be drawn round his wrist.
		is_there = is_there and (_closed[index] > 0.0 or player.animator.right_hand_is_empty())
		_closed[index] = move_toward(_closed[index], 1.0 if is_there else 0.0, delta / (CLOSES if is_there else OPENS))
	_asks = move_toward(_asks, 1.0 if step == Step.HANGING and (now < LEFT_ALONE or main != 0) else 0.0, delta / 0.3)


static func _flat_far(player: Player, at: Vector3) -> float:
	return Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length()


## Where the one who holds him kneels, and the one behind: they draw back as he comes out.
func _place(index: int, now: float) -> Vector3:
	var back: float = smoothstep(climbs_at() + 0.1, climbs_at() + LETS_GO_AT, now) * 0.45
	return _edge * ((MAIN_AT if index == 0 else SECOND_AT) + Vector3(-0.4 * back, 0.0, back))


## The middle of the grip now. It shakes while one alone holds him, the same on every screen.
func clasp(now: float) -> Transform3D:
	var up: float = smoothstep(climbs_at(), climbs_at() + LETS_GO_AT, now)
	var middle: Vector3 = MEET + MEET_UP * up
	var alone: float = (1.0 - _closed[1]) * (1.0 - up)
	middle += Vector3(sin(now * 47.0), sin(now * 39.0 + 1.0), sin(now * 53.0 + 2.0)) * SHAKES * alone * (0.6 + 0.4 * sin(now * 5.0))
	return WristClasp.frame(_edge * middle, _edge.basis * Vector3(0.42, 0.68, 0.6), _edge.basis.x)


func _offer_to_own(now: float) -> void:
	var own: Player = _own()
	if own == null:
		return
	var interactor: Interactor = own.get_node(^"%Interactor") as Interactor
	var me: int = own.get_multiplayer_authority()
	var call_: Interactable = null
	if step == Step.HANGING and now >= FROM and may_help(own):
		if main == 0 or main == me:
			call_ = _hand
		elif second == 0 or second == me:
			call_ = _jacket
	interactor.called_to = call_


## This peer's own player goes to the edge and stays there while the scene has them.
func _hold_own(now: float, delta: float) -> void:
	var own: Player = _own()
	if own == null:
		return
	var me: int = own.get_multiplayer_authority()
	var index: int = 0 if main == me else (1 if second == me else -1)
	if index < 0 or own.is_dead or now > climbs_at() + LETS_GO_AT + OPENS:
		_free_own(own)
		return
	var stance: Stance = own.get_node(^"%Stance") as Stance
	if not _is_own_held:
		_is_own_held = true
		own.feet_locked = true
	stance.reaches_down = index == 0
	var goal: Vector3 = _place(index, now)
	var there: Vector3 = Vector3(goal.x, own.global_position.y, goal.z)
	var next: Vector3 = own.global_position.move_toward(there, GOES * delta)
	# From further off it goes up the slope to him.
	var ground: float = RoadFriend.floor_height(own.get_world_3d(), next, 1.0, 2.0)
	if not is_nan(ground) and ground > next.y:
		next.y = ground
	own.global_position = next
	own.velocity = Vector3(0.0, own.velocity.y, 0.0)
	if index == 1 and _closed[1] < 1.0 and step == Step.HANGING:
		# Once, as they get down: then they look where they like.
		_look.hold_own(_edge * Vector3(-0.1, 0.1, 0.0), 0.2)
	if index == 0:
		_look.hold_own(_looks_at(now), 0.3)
		if second == 0 and _closed[0] > 0.5 and step == Step.HANGING:
			own.tremble(SHAKES_EYES * clampf(Settings.camera_shake, 0.0, 1.0))


## Between his face and the span that goes down behind it.
func _looks_at(now: float) -> Vector3:
	var face: Vector3 = _edge * Vector3(0.0, 0.0, -0.4)
	var span: Vector3 = _edge * LOOK_ON
	var from: Vector3 = _edge * (MAIN_AT + Vector3.UP * Stance.CRAWL_EYE)
	var share: float = LOOKS * (1.0 - smoothstep(climbs_at() - 0.2, climbs_at() + 0.4, now))
	return from + (face - from).normalized().slerp((span - from).normalized(), share) * 3.0


func _let_own_go() -> void:
	var own: Player = _own() if is_inside_tree() else null
	if own == null:
		_is_own_held = false
		return
	(own.get_node(^"%Interactor") as Interactor).called_to = null
	_free_own(own)


func _free_own(own: Player) -> void:
	if not _is_own_held:
		return
	_is_own_held = false
	own.feet_locked = false
	(own.get_node(^"%Stance") as Stance).reaches_down = false


## Every peer, each tick: the hands of the two are asked onto his wrist and onto the jacket, whoever's bodies they are.
func _ask_hands(now: float) -> void:
	var first: Player = _player_of(_shown[0])
	if first != null and (_closed[0] > 0.0 or main == _shown[0]):
		first.gait.kneels_for = 0.2
		# What was in that hand goes into the pocket on the way to him, and comes out again when he is let go.
		first.animator.lay_by()
		if _closed[0] > 0.0:
			var share: float = smoothstep(0.0, 1.0, _closed[0])
			first.animator.hold_out([WristClasp.hand(clasp(now), true, share, smoothstep(0.5, 1.0, _closed[0])), _leans(first, share)] as Array[HandHold])
	var behind: Player = _player_of(_shown[1])
	if behind != null and (_closed[1] > 0.0 or second == _shown[1]):
		behind.animator.lay_by()
		# The one before them may be dead or gone this very moment.
		if _closed[1] > 0.0 and first != null:
			behind.animator.hold_out([_on_the_jacket(first, smoothstep(0.0, 1.0, _closed[1]))] as Array[HandHold])


## The other hand on the concrete: flat, or closed round the light it holds, which goes on shining on him.
func _leans(who: Player, share: float) -> HandHold:
	if not who.animator.torch_in_hand():
		return HandHold.flat_on(RigMeasure.LEFT, _edge * LEANS_AT, -_edge.basis.z, share)
	var fist: PackedFloat32Array = HandRig.shape(WristClasp.FINGERS, WristClasp.THUMB)
	return HandHold.make(RigMeasure.LEFT, _edge * (LEANS_AT + Vector3.UP * LIGHT_THICK), Vector3.DOWN, _edge.basis * LIGHT_POINTS.normalized(), fist, share)


## A fist in the cloth between the shoulder blades of the one who kneels before them.
func _on_the_jacket(first: Player, share: float) -> HandHold:
	var back: Vector3 = first.global_position + Vector3.UP * JACKET_HIGH + _edge.basis * Vector3(-0.06, 0.0, 0.1)
	var shape: PackedFloat32Array = HandRig.shape(WristClasp.FINGERS, WristClasp.THUMB)
	return HandHold.make(RigMeasure.RIGHT, back, _edge.basis * Vector3(-0.1, -0.9, -0.45).normalized(), -_edge.basis.x, shape, share)


## He himself, every frame.
func _show_him(now: float) -> void:
	var climbing: float = now - climbs_at() if step == Step.CLIMBING else -1.0
	_friend.global_transform = _pose.root_at(now, climbing)
	var skeleton: Skeleton3D = _friend.skeleton()
	var to_canon: Transform3D = _friend.rig().world_to_canon(skeleton)
	var out: PoseTargets = PoseTargets.new()
	_pose.fill(out, to_canon, now, climbing, _asks)
	if _closed[0] > 0.0:
		WristClasp.hand(clasp(now), false, smoothstep(0.0, 1.0, _closed[0]), smoothstep(0.5, 1.0, _closed[0])).put(out, to_canon)
	_friend.pose_as(out)
	_friend.body.play(&"idle")
	# His face is turned up to whoever is there.
	var up: float = smoothstep(0.1, 0.5, now) * (1.0 - smoothstep(0.7, 1.6, climbing))
	var glance: float = smoothstep(LOOKS_DOWN.x - 0.12, LOOKS_DOWN.x + 0.08, now) * (1.0 - smoothstep(LOOKS_DOWN.y - 0.05, LOOKS_DOWN.y + 0.2, now))
	_friend.scene_head = Vector2(
		LOOKS_ASIDE * up * float(_closed[0] > 0.0) * (1.0 - glance) + sin(now * 31.0) * SHIVERS * up,
		up * (lerpf(1.0, 0.62, smoothstep(0.6, 1.3, now)) - HEAD_DOWN * glance))
	_friend.scene_face = face_at(now)
	_hook.global_transform = Transform3D(_edge.basis, _edge * MUG_AT)
	_throw_the_bike(now)


## What his face says so long after the ground went.
static func face_at(now: float) -> ArmanNpc.Face:
	var since_break: float = now - (BridgeCollapse.breaks_at() - BridgeCollapse.strip_falls_at(0))
	if since_break >= 0.0 and since_break < SHOUTS_FOR:
		return ArmanNpc.Face.SHOUTS
	var shown: ArmanNpc.Face = ArmanNpc.Face.AFRAID
	for key: Array in FACES:
		if now >= float(key[0]):
			shown = key[1]
	return shown


## It flies over before him and slides to a stop on its side; the camcorder stays on its rack.
func _throw_the_bike(now: float) -> void:
	var bike: HeroBike = _friend.parked_bike()
	if bike == null:
		return
	var gone: float = clampf(now / BIKE_SECONDS, 0.0, 1.0)
	var lies: Transform3D = _edge * Transform3D(Basis(Vector3.UP, BIKE_TURN) * Basis(Vector3.BACK, 1.38), BIKE_AT)
	var place: Transform3D = _bike_from.interpolate_with(lies, ease(gone, 0.6))
	place.origin.y += sin(PI * gone) * 0.18
	bike.global_transform = place
	if _friend.camcorder != null:
		_friend.camcorder.visible = true
		_friend.camcorder.global_transform = place * RoadFriend.REAR_MOUNT


func _be_heard(now: float, delta: float) -> void:
	if _closed[0] < 1.0 or step != Step.HANGING:
		return
	_creak_in -= delta
	if _creak_in <= 0.0:
		_creak_in = randf_range(CREAKS_EVERY.x, CREAKS_EVERY.y)
		WorldSfx.play_at(self, SLEEVE, clasp(now).origin, -3.0 if second == 0 else -9.0, randf_range(0.92, 1.08), 12.0)
