class_name ArmanKnock
extends Node
## Arman can be knocked off his bike as the players knock each other off theirs (the owner, 2027-01-01): somebody rides into him, he goes
## over the handlebar, says a word about it, gets up by himself, picks his bike up and rides on. The falls of an evening are counted for
## the whole party together. The first ones annoy him, the later ones make him quiet.
##
## The tenth, once an evening (docs/SCARES.md): he lies still for too long, comes up as straight as a board, without his hands, and says
## that he did warn them. The crickets stop, his lamp goes out, and he has the one who did it by the neck, his face before their eyes:
## once more and they will regret it. Then he is himself and rides on, and nobody ever speaks of it. After that he only looks at them.
##
## The rider's own machine feels the hit; the host checks it, counts, says whether the story can spare him (`may_fall`) and when he is
## himself again. While `is_on()` the story stands still: seconds, never longer. Every peer plays it by the seconds since he fell, and
## whoever joins in the middle of it gets only the end.

enum Step { RIDES, LIES, GETS_UP, WARNS, COMES, HOLDS, LETS_GO, PICKS_UP }

const NODE_NAME: String = "ArmanKnock"
const ID: String = "arman_tenth"
const TENTH: int = 10
const SAID: Array[String] = ["KNOCK_1", "KNOCK_2", "KNOCK_3", "KNOCK_4", "KNOCK_5", "KNOCK_6", "KNOCK_7", "KNOCK_8", "KNOCK_9"]
const WARNED: String = "KNOCK_WARNED"
const SCREAMED: String = "KNOCK_SCREAM"
const AS_IF_NOTHING: String = "KNOCK_AFTER"
const SCREAM: String = "arman_scream"

## Two bikes touch when he is this near beside and before or behind one (metres).
const ASIDE: float = 0.62
const ALONG: float = 1.55
const HIGH: float = 1.2
## They have to come together at least this fast (m/s); in his game of tag, where everybody rides up to him, it takes a real ram.
const HITS_FROM: float = 1.7
const RAMS_FROM: float = 3.4
## What the host still believes: a little further and a little faster than it sees, for the time word of it travels.
const LATE: float = 1.6
const LATE_SPEED: float = 1.5
## Nobody knocks him down again so soon after he is back in the saddle (seconds).
const AGAIN_AFTER: float = 2.5
const ASK_EVERY: float = 0.5
## The rider who hit him keeps so much of their speed.
const KEEPS: float = 0.35

const LIES_FOR: float = 1.0
const SPEAKS_AT: float = 0.75
const PICKS_FOR: float = 0.55
## After the tenth he says nothing: he looks at whoever it was for so long before he picks up his bike.
const LOOKS_FOR: float = 1.5

const LIES_STILL: float = 3.3
const HUSH_AT: float = 0.9
const RISES_FOR: float = 1.9
const WARNS_FOR: float = 2.9
const WARNS_AT: float = 1.35
## First the head comes round, then all of him turns on the spot without a step (seconds).
const HEAD_ROUND: float = 0.6
const TURNS_AT: float = 0.35
const TURNS_FOR: float = 0.9
const COMES_IN: float = 0.34
const HOLDS_FOR: float = 1.45
const STANDS_FOR: float = 2.1
const SAYS_AFTER: float = 1.15
## So far he runs to them; whoever has ridden on further finds him before them all the same (metres).
const RUNS: float = 7.0
## Where his face is before their eyes, and how far off he stands when he has let go.
const FACE: float = 0.47
## As big as a face: it fills the picture when he has pulled them up to it (ScareKit.face_distance).
const FACE_HIGH: float = 0.2
const PULLS_FROM: float = 0.3
const PULLS_FOR: float = 0.95
## From outside he keeps them at the length of his arms: face against face would look like something else.
const FACE_ASIDE: float = 0.6
## His head is on one side, as no one's is who talks to you (radians).
const TILT: float = 0.2
## Somebody in the saddle has him beside the handlebar, not in the front wheel (radians from where the bike points).
const BESIDE_THE_BIKE: float = 1.0
const LETS_GO_TO: float = 1.25
## His eyes over his soles, and the middle of his face under them and before the middle of his head (metres, scale 1).
const EYES: float = 1.625
const FACE_AHEAD: float = 0.085
const FACE_LOW: float = 0.03
const MOUTH_LOW: float = 0.02
## The throat under somebody's eyes, and how far before them it is held.
const THROAT: Vector2 = Vector2(0.17, 0.06)
const THUMBS: float = 0.05
const SHAKES: float = 0.011
const FACE_LIGHT: Color = Color(0.86, 0.93, 1.0)
const FACE_LIT: float = 0.42
const FAR_FACE: float = 2.0

## The falls of the evening, of the whole party, over every level (host).
static var falls: int = 0

var step: Step = Step.RIDES
var clock: float = 0.0
## Which fall this one is, and whose doing.
var number: int = 0
var by: int = 0
var is_tenth: bool = false
## Host: whether the story can spare him now.
var may_fall: Callable = func() -> bool: return true
## Every peer: whether everybody rides up to him anyway (his game of tag).
var is_rough: Callable = func() -> bool: return false

var _friend: RoadFriend
## His words in it: what they were talking about waits until he is up.
var _talk: Conversation
var _narrator: StoryNarrator
var _kit: ScareKit
var _pose: HangPose
var _ground: Transform3D
var _bike_from: Transform3D
var _bike_lies: Transform3D
var _stood: Transform3D
var _came_from: Transform3D
var _is_far: bool = false
## Which way from their eyes he is.
var _way: Vector3 = Vector3.FORWARD
## Nobody turns this player's head for them (the soft mode): he is wherever they look.
var _follows_eyes: bool = false
var _spoke: bool = false
var _has_feet: bool = false
var _rested: float = 0.0
var _ask_in: float = 0.0
var _asked_at: Dictionary[int, int] = {}
var _was_lit: bool = true
## Host: he was on his way when it happened, and goes on along it afterwards.
var _was_moving: bool = false


static func create(level: Node, friend: RoadFriend, narrator: StoryNarrator) -> ArmanKnock:
	var made: ArmanKnock = ArmanKnock.new()
	# Named before it is added: it has RPCs.
	made.name = NODE_NAME
	made._friend = friend
	made._narrator = narrator
	made._talk = Conversation.new(narrator)
	made._kit = ScareKit.of(level)
	level.add_child(made)
	return made


static func forget() -> void:
	falls = 0


static func state() -> int:
	return falls


## Ten in the whole game: a death and the checkpoint after it take none of them back. Only a new game does (`forget`).
static func restore(saved: Variant) -> void:
	if saved is int or saved is float:
		falls = maxi(falls, clampi(int(saved), 0, 9999))


func _ready() -> void:
	# After his own steps and everybody's eyes.
	process_priority = 50
	multiplayer.peer_connected.connect(_on_peer)


func _exit_tree() -> void:
	_let_the_feet_go()


func _on_peer(peer: int) -> void:
	if multiplayer.is_server() and is_on():
		_apply_over.rpc_id(peer)


func is_on() -> bool:
	return step != Step.RIDES


# ---- the rider's own machine: the hit --------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_ask_in = maxf(_ask_in - delta, 0.0)
	if not is_on():
		_rested += delta
		if _ask_in <= 0.0 and _friend.is_riding and not _friend.is_taken:
			_feel()
		return
	_hold_the_bike()
	if multiplayer.is_server():
		_host_tick()


func _feel() -> void:
	var bike: Vehicle = Vehicle.of_peer(multiplayer.get_unique_id(), get_tree())
	if bike == null or bike.multiplayer != multiplayer or bike.driver() != multiplayer.get_unique_id():
		return
	var closing: float = closing_of(bike, _friend)
	if not is_touching(bike.global_transform, _friend.global_position) or closing < (RAMS_FROM if is_rough.call() else HITS_FROM):
		return
	_ask_in = ASK_EVERY
	if multiplayer.is_server():
		_ask(multiplayer.get_unique_id(), closing)
	else:
		_request_hit.rpc_id(1, closing)


## Whether he is under the wheels of this bike, `late` metres more or less.
static func is_touching(bike: Transform3D, him: Vector3, late: float = 0.0) -> bool:
	var off: Vector3 = bike.affine_inverse() * him
	return absf(off.x) <= ASIDE + late and absf(off.z) <= ALONG + late and absf(off.y) <= HIGH + late


## How fast a bike and he come together (m/s).
static func closing_of(bike: Vehicle, friend: RoadFriend) -> float:
	var to: Vector3 = (friend.global_position - bike.global_position) * Vector3(1.0, 0.0, 1.0)
	var moving: Vector3 = -bike.global_basis.z * bike.speed + friend.global_basis.z * friend.pace()
	return moving.dot(to.normalized()) if to.length() > 0.05 else moving.length()


# ---- the host --------------------------------------------------------------------------------------------------------

@rpc("any_peer", "call_remote", "reliable")
func _request_hit(closing: float) -> void:
	if multiplayer.is_server() and is_finite(closing):
		_ask(multiplayer.get_remote_sender_id(), closing)


## Somebody says they have ridden into him: checked against what the host sees.
func _ask(peer: int, closing: float) -> void:
	var now: int = GameClock.msec()
	if now - int(_asked_at.get(peer, -100000)) < int(ASK_EVERY * 800.0):
		return
	_asked_at[peer] = now
	if is_on() or _rested < AGAIN_AFTER or not _friend.is_riding or _friend.is_taken or not may_fall.call():
		return
	var bike: Vehicle = Vehicle.of_peer(peer, get_tree())
	var is_own: bool = peer == multiplayer.get_unique_id()
	if bike == null or bike.driver() != peer or not is_touching(bike.global_transform, _friend.global_position, 0.05 if is_own else LATE):
		return
	if minf(closing, absf(bike.speed) + _friend.pace() + LATE_SPEED) < (RAMS_FROM if is_rough.call() else HITS_FROM):
		return
	_knock(peer)


func _knock(peer: int) -> void:
	falls += 1
	_was_moving = _friend.is_moving
	_friend.halt()
	_talk.stop()
	_narrator.cut_speech()
	var is_it: bool = falls >= TENTH and not ScareDirector.has_been(ID) and _is_clear()
	_apply_fall.rpc(_friend.global_transform, falls, peer, is_it)
	if not is_it:
		return
	var director: ScareDirector = ScareDirector.of(get_parent())
	if director != null:
		director.story_scare(ID, peer, ScareRhythm.Way.AHEAD, &"face")
	if not ScareDirector.has_been(ID):
		ScareDirector.evening.append(ID)


func _is_clear() -> bool:
	var director: ScareDirector = ScareDirector.of(get_parent())
	return director == null or director.is_clear()


## Host: what he says, over whatever is being said.
func _say(key: String) -> void:
	_spoke = true
	_narrator.cut_speech()
	_talk.play([["ARM", key]], _friend.global_position)


func _host_tick() -> void:
	_talk.tick(get_physics_process_delta_time(), _friend.global_position)
	match step:
		Step.LIES:
			if not is_tenth and not _spoke and number <= SAID.size() and clock >= SPEAKS_AT:
				_say(SAID[number - 1])
		Step.WARNS:
			if is_tenth and not _spoke and clock >= WARNS_AT:
				_say(WARNED)
			if is_tenth and _victim() == null:
				_apply_step.rpc(int(Step.LETS_GO))
		Step.HOLDS:
			if not _spoke:
				_say(SCREAMED)
			if _victim() == null:
				_apply_step.rpc(int(Step.LETS_GO))
		Step.LETS_GO:
			if not _spoke and clock >= SAYS_AFTER:
				_say(AS_IF_NOTHING)
	if clock >= _lasts():
		_next()


## How long this step is.
func _lasts() -> float:
	match step:
		Step.LIES:
			return LIES_STILL if is_tenth else LIES_FOR
		Step.GETS_UP:
			return RISES_FOR if is_tenth else HangPose.UP_SECONDS
		Step.WARNS:
			return WARNS_FOR if is_tenth else LOOKS_FOR
		Step.COMES:
			return COMES_IN
		Step.HOLDS:
			return HOLDS_FOR
		Step.LETS_GO:
			return STANDS_FOR
	return PICKS_FOR


func _next() -> void:
	match step:
		Step.LIES:
			_apply_step.rpc(int(Step.GETS_UP))
		Step.GETS_UP:
			_apply_step.rpc(int(Step.WARNS if is_tenth or number > SAID.size() else Step.PICKS_UP))
		Step.WARNS:
			_apply_step.rpc(int(Step.COMES if is_tenth else Step.PICKS_UP))
		Step.COMES:
			_apply_step.rpc(int(Step.HOLDS))
		Step.HOLDS:
			_apply_step.rpc(int(Step.LETS_GO))
		Step.LETS_GO:
			_apply_step.rpc(int(Step.PICKS_UP))
		Step.PICKS_UP:
			stop()


## Host: he is in the saddle again where he fell, and the story goes on. Also in the middle of it, for whatever cannot wait.
func stop() -> void:
	if not is_on() or not multiplayer.is_server():
		return
	_friend.distance += maxf((_stood.origin - _pose.from.origin).dot(-_pose.from.basis.z), 0.0)
	_apply_over.rpc()
	_friend.mount()
	_friend.is_moving = _was_moving
	if is_tenth:
		var director: ScareDirector = ScareDirector.of(get_parent())
		if director != null:
			director.story_scare_over()


# ---- every peer ------------------------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_fall(from: Transform3D, which: int, whose: int, scares: bool) -> void:
	number = which
	by = whose
	is_tenth = scares
	_spoke = false
	_is_far = false
	# His front is -Z; the pose's +Z goes on over the ground.
	var ahead: Vector3 = (-from.basis.z * Vector3(1.0, 0.0, 1.0)).normalized()
	_ground = Transform3D(Basis.looking_at(-ahead), from.origin + ahead * ArmanSpill.AHEAD)
	var bike: HeroBike = _friend.shown_bike()
	_bike_from = bike.global_transform if bike != null else from
	_bike_lies = _ground * Transform3D(Basis(Vector3.UP, PI + ArmanSpill.BIKE_TURN) * Basis(Vector3.BACK, 1.38), ArmanSpill.BIKE_AT)
	_friend.global_transform = from
	_friend.let_go_of_bike(_bike_from)
	_friend.give_to_scene()
	_pose = HangPose.new(_ground, _friend.rig(), from)
	_pose.is_on_road = true
	var root: Transform3D = _pose.root_at(LIES_STILL, HangPose.UP_SECONDS)
	_stood = Transform3D(Basis(Vector3.UP, root.basis.get_euler().y), root.origin)
	_to(Step.LIES)
	VehSfx.play_at(self, "bike_rattle_1", _bike_lies.origin, 3.0, 0.95, 40.0)
	WorldSfx.play_at(self, "body_thud", _ground.origin, 0.0, 1.1, 24.0)
	var ridden: Vehicle = Vehicle.of_peer(multiplayer.get_unique_id(), get_tree())
	if whose == multiplayer.get_unique_id() and ridden != null and ridden.multiplayer == multiplayer:
		# The tenth stops them dead: they stand there and see that he does not get up.
		ridden.speed *= 0.0 if is_tenth else KEEPS
		ridden.wobble()


@rpc("authority", "call_local", "reliable")
func _apply_step(next: int) -> void:
	if is_on():
		_to(clampi(next, 0, Step.size() - 1) as Step)


func _to(next: Step) -> void:
	step = next
	clock = 0.0
	if next != Step.GETS_UP:
		_spoke = false
	match next:
		Step.COMES:
			_came_from = _friend.global_transform
			var whom: Player = _victim()
			_is_far = whom == null or whom.global_position.distance_to(_came_from.origin) > RUNS
			if whom != null:
				_way = _way_to(whom)
			_follows_eyes = is_mine() and ScareKit.is_soft()
			_light(false)
			if is_mine():
				_kit.hide_screen(COMES_IN + HOLDS_FOR + 0.4)
		Step.HOLDS:
			_seize()
		Step.LETS_GO:
			_kit.dark()
			_kit.show_screen()
			_let_the_feet_go()
			_stand_off()
			_kit.aftermath()
		Step.PICKS_UP:
			_light(true)


@rpc("authority", "call_local", "reliable")
func _apply_over() -> void:
	_kit.dark()
	_let_the_feet_go()
	if step != Step.RIDES:
		step = Step.RIDES
		_rested = 0.0
		_friend.visible = true
		_friend.global_transform = Transform3D(Basis(Vector3.UP, _stood.basis.get_euler().y), _stood.origin)
		_friend.take_back()
		if is_tenth:
			_kit.breathe()


func _process(delta: float) -> void:
	if not is_on() or not _friend.is_taken:
		return
	clock += delta
	match step:
		Step.LIES:
			if is_tenth and clock >= HUSH_AT:
				_kit.hush()
			_show_down(clock, -1.0)
		Step.GETS_UP:
			if is_tenth:
				_show_rising(clampf(clock / RISES_FOR, 0.0, 1.0))
			else:
				_show_down(LIES_FOR, clock)
		Step.WARNS:
			_show_standing()
		Step.COMES:
			_show_coming(clampf(clock / COMES_IN, 0.0, 1.0))
		Step.HOLDS:
			_show_holding()
		Step.LETS_GO:
			_show_ordinary()
		Step.PICKS_UP:
			_show_picking(clampf(clock / PICKS_FOR, 0.0, 1.0))
	_show_bike()


# ---- what he looks like ----------------------------------------------------------------------------------------------

## Flat on the road (`climbing` below 0), or on his way up by hands and knees.
func _show_down(seconds: float, climbing: float) -> void:
	_friend.global_transform = _pose.root_at(seconds, climbing)
	var out: PoseTargets = PoseTargets.new()
	_pose.fill(out, _friend.rig().world_to_canon(_friend.skeleton()), _still(seconds), climbing, 0.0)
	_friend.pose_as(out)
	_friend.body.play(&"idle")
	# His face is in the dust when he lies too still.
	_friend.scene_head = Vector2(0.0, (0.1 if is_tenth else 0.7) * smoothstep(0.5, 0.9, seconds) * (1.0 - smoothstep(0.3, 1.0, climbing)))


## Nothing of him moves any more once he has come to lie, when he is not himself.
func _still(seconds: float) -> float:
	return minf(seconds, 1.5) if is_tenth else seconds


## Up from his heels like a board, his arms at his sides.
func _show_rising(share: float) -> void:
	var lies: Transform3D = _pose.root_at(LIES_STILL, -1.0)
	var up: float = smoothstep(0.0, 1.0, share)
	var turned: Basis = Basis(lies.basis.get_rotation_quaternion().slerp(_stood.basis.get_rotation_quaternion(), up))
	# The soles stay where they are and only come down onto the ground.
	_stood.origin = Vector3(lies.origin.x, _ground.origin.y, lies.origin.z)
	_friend.global_transform = Transform3D(turned, lies.origin.lerp(_stood.origin, up))
	var out: PoseTargets = PoseTargets.new()
	_pose.fill(out, _friend.rig().world_to_canon(_friend.skeleton()), 1.5, -1.0, 0.0)
	var left: float = 1.0 - smoothstep(0.0, 0.25, share)
	for side: int in 2:
		out.arm_weight[side] *= left
		out.hand_weight[side] *= left
		out.leg_weight[side] *= left
	_friend.pose_as(out)
	_friend.body.play(&"idle")
	_friend.scene_head = Vector2(0.0, lerpf(0.1, 0.0, up))


## He stands where he came up; his head turns to whoever it was, and then nothing of him moves.
func _show_standing() -> void:
	_friend.global_transform = _stood
	_friend.pose_as(PoseTargets.new())
	_friend.body.play(&"idle")
	var whom: Player = _victim()
	if whom == null:
		_friend.scene_head = Vector2.ZERO
		return
	var to: Vector3 = whom.view_transform().origin - (_stood.origin + Vector3.UP * EYES)
	var round_: float = wrapf(PathWalker.yaw_of(to) - _stood.basis.get_euler().y, -PI, PI)
	if is_tenth:
		var turned: float = round_ * smoothstep(TURNS_AT, TURNS_AT + TURNS_FOR, clock)
		_friend.global_transform = _stood.rotated_local(Vector3.UP, turned)
		round_ -= turned
	var pitch: float = atan2(to.y, Vector2(to.x, to.z).length())
	_friend.scene_head = Vector2(clampf(round_, -RoadFriend.NECK, RoadFriend.NECK), clampf(pitch, -0.4, 0.4)) * smoothstep(0.0, HEAD_ROUND, clock)


## Where his soles are when his face is before their eyes.
func _before_them(whom: Player, pulled: float = 0.0) -> Transform3D:
	var eyes: Transform3D = whom.view_transform()
	var way: Vector3 = _flat(-eyes.basis.z) if _follows_eyes else _way
	var near: float = _kit.face_distance(FACE_HIGH)
	var far: float = (maxf(lerpf(maxf(FACE, near), near, pulled), near) if is_mine() else FACE_ASIDE) + FACE_AHEAD
	var tall: float = _friend.rig().scale
	return Transform3D(Basis.looking_at(-way), eyes.origin + way * far - Vector3.UP * (EYES - FACE_LOW) * tall)


## From where he comes at them: straight at somebody on foot, from the side he is on at somebody in the saddle.
func _way_to(whom: Player) -> Vector3:
	var ahead: Vector3 = _flat(-whom.view_transform().basis.z)
	var bike: Vehicle = Vehicle.of_peer(by, get_tree())
	if bike == null or bike.multiplayer != multiplayer:
		return ahead
	var to: Vector3 = _friend.global_position - bike.global_position
	var side: float = -1.0 if to.dot(bike.global_basis.x) >= 0.0 else 1.0
	return _flat(-bike.global_basis.z).rotated(Vector3.UP, BESIDE_THE_BIKE * side)


static func _flat(way: Vector3) -> Vector3:
	var flat: Vector3 = way * Vector3(1.0, 0.0, 1.0)
	return flat.normalized() if flat.length() > 0.01 else Vector3.FORWARD


func _show_coming(share: float) -> void:
	var whom: Player = _victim()
	if whom == null:
		return
	var there: Transform3D = _before_them(whom)
	if _is_far:
		# He was behind them a moment ago.
		_friend.visible = share > 0.5
		_friend.global_transform = there.translated(-there.basis.z * -FAR_FACE * (1.0 - share))
	else:
		_friend.global_transform = Transform3D(Basis(_came_from.basis.get_rotation_quaternion().slerp(there.basis.get_rotation_quaternion(), minf(share * 2.0, 1.0))), _came_from.origin.lerp(there.origin, share * share))
	_friend.scene_head = Vector2.ZERO
	_reach(whom, smoothstep(0.35, 1.0, share))


func _show_holding() -> void:
	var whom: Player = _victim()
	if whom == null:
		return
	_friend.visible = true
	var shakes: float = 0.0 if ScareKit.is_soft() else SHAKES
	var there: Transform3D = _before_them(whom, smoothstep(PULLS_FROM, PULLS_FOR, clock))
	# With the whole of him behind it: he pulls them nearer while he screams.
	there.origin += Vector3(sin(clock * 61.0), sin(clock * 47.0) * 0.6, cos(clock * 53.0)) * shakes
	# Round the middle of his face: it stays before their eyes.
	var upright: Vector3 = _face_of(there)
	there.basis = there.basis * Basis(Vector3.BACK, TILT * smoothstep(0.0, 0.5, clock))
	there.origin += upright - _face_of(there)
	_friend.global_transform = there
	_friend.scene_head = Vector2.ZERO
	_friend.scene_face = ArmanNpc.Face.RAGE
	_reach(whom, 1.0)
	if is_mine():
		var face: Vector3 = _face_of(there)
		# Further off, the sheet behind him would cut the ground in two: then there is none.
		_kit.light_face(face, whom.view_transform().origin, FACE_LIT, FACE_LIGHT, ScareKit.is_soft())
		_kit.keep_eyes_on(face)


func _face_of(root: Transform3D) -> Vector3:
	return root * Vector3(0.0, (EYES - FACE_LOW - MOUTH_LOW) * _friend.rig().scale, -FACE_AHEAD)


## Both his hands at their throat, and theirs on his wrists.
func _reach(whom: Player, share: float) -> void:
	var eyes: Vector3 = whom.view_transform().origin
	var him: Vector3 = _flat(_friend.global_position - eyes)
	var aside: Vector3 = him.cross(Vector3.UP)
	var throat: Vector3 = eyes - Vector3.UP * THROAT.x + him * THROAT.y
	var out: PoseTargets = PoseTargets.new()
	var to_canon: Transform3D = _friend.rig().world_to_canon(_friend.skeleton())
	var shape: PackedFloat32Array = HandRig.blend(HandRig.open_palm(), HandRig.shape(WristClasp.FINGERS, WristClasp.THUMB, WristClasp.THUMB_SWING), share)
	for side: int in 2:
		# His left hand is on the side of their right.
		var way: float = 1.0 if side == RigMeasure.RIGHT else -1.0
		var palm: Vector3 = throat + aside * THUMBS * way
		HandHold.make(side, palm, (-him - aside * 0.7 * way).normalized(), (-aside * way + Vector3.UP * 0.6).normalized(), shape, share).put(out, to_canon)
	_friend.pose_as(out)
	_friend.body.play(&"idle")
	if whom.is_riding() or share < 1.0 or step != Step.HOLDS:
		return
	var hands: Array[HandHold] = []
	for side: int in 2:
		var way: float = 1.0 if side == RigMeasure.RIGHT else -1.0
		var wrist: Vector3 = throat + him * 0.16 - Vector3.UP * 0.03 - aside * (THUMBS + 0.03) * way
		hands.append(HandHold.make(side, wrist, (aside * way + Vector3.DOWN * 0.3).normalized(), (him * 0.4 + Vector3.UP).normalized(), shape, smoothstep(0.1, 0.4, clock)))
	whom.animator.lay_by()
	whom.animator.hold_out(hands)


## A step away, an ordinary boy.
func _stand_off() -> void:
	_friend.visible = true
	_friend.scene_face = ArmanNpc.Face.CALM
	var whom: Player = _victim()
	if whom == null or _is_far:
		_friend.global_transform = _stood
		return
	var way: Vector3 = _flat(-whom.view_transform().basis.z) if _follows_eyes else _way
	var at: Vector3 = Vector3(whom.global_position.x, _ground.origin.y, whom.global_position.z) + way * LETS_GO_TO
	_friend.global_transform = Transform3D(Basis.looking_at(-way), Vector3(at.x, _floor_at(at), at.z))


func _floor_at(at: Vector3) -> float:
	var found: float = RoadFriend.floor_height(_friend.get_world_3d(), at, 1.0, 1.5)
	return at.y if is_nan(found) else found


func _show_ordinary() -> void:
	_friend.pose_as(PoseTargets.new())
	_friend.body.play(&"idle")
	_friend.scene_head = Vector2(0.0, 0.0)


## Back to his bike, which comes up off the ground with him.
func _show_picking(share: float) -> void:
	_friend.visible = true
	_friend.global_transform = _friend.global_transform.interpolate_with(_stood, 1.0 - exp(-9.0 * get_process_delta_time()))
	_friend.scene_head = Vector2(-0.5, -0.35) * (1.0 - share)
	var out: PoseTargets = PoseTargets.new()
	var bar: Vector3 = _bike_at(share) * Vector3(0.0, 0.95, -0.45)
	HandHold.flat_on(RigMeasure.RIGHT, bar, -_stood.basis.z, smoothstep(0.0, 0.3, share)).put(out, _friend.rig().world_to_canon(_friend.skeleton()))
	_friend.pose_as(out)
	_friend.body.play(&"idle")


func _bike_at(share: float) -> Transform3D:
	var stands: Transform3D = _stood.translated_local(Vector3(0.42, 0.0, 0.0))
	return _bike_lies.interpolate_with(stands, smoothstep(0.0, 1.0, share))


func _show_bike() -> void:
	var bike: HeroBike = _friend.parked_bike()
	if bike == null:
		return
	if step == Step.LIES:
		bike.global_transform = _bike_from.interpolate_with(_bike_lies, ease(clampf(clock / ArmanSpill.BIKE_SECONDS, 0.0, 1.0), 0.6))
	elif step == Step.PICKS_UP:
		bike.global_transform = _bike_at(clampf(clock / PICKS_FOR, 0.0, 1.0))
	else:
		bike.global_transform = _bike_lies
	if _friend.camcorder != null:
		_friend.camcorder.visible = true
		_friend.camcorder.global_transform = bike.global_transform * RoadFriend.REAR_MOUNT


func _light(on: bool) -> void:
	var bike: HeroBike = _friend.parked_bike()
	var lamp: BikeLamp = bike.find_child(String(BikeLamp.NODE_NAME), true, false) as BikeLamp if bike != null else null
	if lamp != null:
		lamp.set_lit(on)


# ---- the one who did it ----------------------------------------------------------------------------------------------

func _victim() -> Player:
	for player: Player in Graybox.players(get_tree()):
		if player.multiplayer == multiplayer and player.get_multiplayer_authority() == by:
			return player
	return null


func is_mine() -> bool:
	return by != 0 and by == multiplayer.get_unique_id()


func _seize() -> void:
	var whom: Player = _victim()
	if whom == null:
		return
	var face: Vector3 = _face_of(_before_them(whom))
	if not is_mine():
		_kit.hit(SCREAM, face)
		return
	_kit.hit("hand_on_shoulder")
	_kit.hit(SCREAM)
	_follows_eyes = not _kit.seize(ID, face, HOLDS_FOR)
	_kit.tear()
	_kit.jolt(0.7)
	if whom.vehicle == null and not whom.feet_locked:
		whom.feet_locked = true
		_has_feet = true


## Held by the neck nobody rides on.
func _hold_the_bike() -> void:
	if step != Step.HOLDS or not is_mine():
		return
	var bike: Vehicle = Vehicle.of_peer(by, get_tree())
	if bike != null and bike.multiplayer == multiplayer and bike.driver() == by:
		bike.speed = 0.0
		bike.velocity = Vector3.ZERO


func _let_the_feet_go() -> void:
	if _has_feet and is_instance_valid(_kit) and _kit.is_inside_tree() and _kit.own() != null:
		_kit.own().feet_locked = false
	_has_feet = false
