class_name YourLetter
extends Ambush
## The hangar: whoever stands before the iron lockers sees their doors go by themselves, one after another, nearer and nearer; the last one is jerked from
## inside and stays shut. They look at it, and the postman stands behind them. He does not scream, he smiles. In the last locker lies an
## envelope, and on it there is no address but a number: the one the farmer will wire to the victim's wrist. On the board: 0405.

const ID: String = "your_letter"
const NUMBER: String = "0405"
const LOCKERS: String = "hangar_lockers"
## Before the lockers, and how near one has to be; they face north.
const BEFORE: Vector3 = Vector3(114.5, 0.1, -7.8)
const NEAR: Vector2 = Vector2(1.9, 1.5)
const LOOKS: float = 0.8
const STEPS: Array[float] = [0.0, 0.9, 1.65]
const RATTLES_AT: float = 2.4
const RATTLES: float = 0.62
const RATTLE_BY: float = 0.055
## He is there, and is heard, so long after that; he waits for them to turn, and no longer than that.
const THERE_AT: float = 3.3
const WAITS: float = 5.0
## The joint of his feet is so far behind the eyes he leans over.
const BEHIND: float = 0.98
## His face comes into the picture when it is this near to its middle (cosine).
const IN_VIEW: float = 0.3
const COMES: float = 0.2
const HOLDS: float = 0.72
const LAMPS: float = 0.5
const OPENS_AFTER: float = 1.7
const OPENS_IN: float = 2.2
const ENDS_AFTER: float = 3.0

var furniture: Openables
var postman: Struck
var _left_here: Node3D
var _order: Array[Openables.Part] = []
var _done: int = 0
var _is_there: bool = false
var _met_at: float = INF
var _from_side: bool = false
var _is_over: bool = false
var _has_opened: bool = false
var _looked: Dictionary[int, float] = {}


func _init() -> void:
	super()
	id = ID
	way = ScareRhythm.Way.BEHIND
	sort = &"smile"
	longest = 15.0
	# As far as the poltergeist's own row of these lockers is seen from: that one is for an evening on which they have been shut again.
	stills = 11.0
	sounds = ["locker", "locker_rattle", "breath_behind", "grin", "tag_falls"]


func lies_at() -> Vector3:
	return BEFORE


func figures() -> Array[Node3D]:
	return [postman]


func furnish(level: Node3D) -> void:
	postman = Struck.make(Struck.Who.POST)
	postman.loop(&"post_leans")
	level.add_child(postman)


func whom(team: Array[Player], delta: float) -> Player:
	for player: Player in team:
		var off: Vector3 = (player.global_position - BEFORE).abs()
		var is_here: bool = off.x < NEAR.x and off.z < NEAR.y and off.y < 1.0 and player.has_free_hands()
		var faces: bool = (-player.view_transform().basis.z).z > 0.55
		var peer: int = player.get_multiplayer_authority()
		_looked[peer] = _looked.get(peer, 0.0) + delta if is_here and faces else 0.0
		if _looked[peer] >= LOOKS:
			return player
	return null


func forget() -> void:
	_looked.clear()


## The locker that stays shut, and the victim's number, for those who come later.
func pick_place(run: ScareRun) -> Transform3D:
	var order: Array[Openables.Part] = order_for(run.victim())
	return Transform3D(Basis(Vector3.UP, float(run.victim().character if run.victim() != null else 0)), _middle_of(order[order.size() - 1]))


## From the furthest to the one before them; that one has to be shut.
func order_for(victim: Player) -> Array[Openables.Part]:
	var order: Array[Openables.Part] = furniture.parts_of(LOCKERS).duplicate()
	var from: Vector3 = victim.global_position if victim != null else BEFORE
	order.sort_custom(func(one: Openables.Part, other: Openables.Part) -> bool:
		if (one.state == Openables.State.OPEN) != (other.state == Openables.State.OPEN):
			return one.state == Openables.State.OPEN
		return absf(_middle_of(one).x - from.x) > absf(_middle_of(other).x - from.x))
	return order


static func _middle_of(part: Openables.Part) -> Vector3:
	var box: AABB = (part.node.get_parent() as Node3D).global_transform * part.rest * part.node.mesh.get_aabb()
	return box.get_center()


func begin(run: ScareRun) -> void:
	_done = 0
	_is_there = false
	_met_at = INF
	_is_over = false
	_has_opened = false
	_from_side = false
	_order = order_for(run.victim())
	run.kit.hush(0.3, longest, 5.0)


func tick(run: ScareRun, _delta: float) -> bool:
	var victim: Player = run.victim()
	if victim == null:
		return true
	while _done < STEPS.size() and run.clock >= STEPS[_done]:
		_go(run, _order[mini(_done, _order.size() - 2)], _done)
		_done += 1
	_rattle(run)
	if run.clock < THERE_AT:
		return false
	if not _is_there:
		_is_there = true
		postman.appear(Transform3D.IDENTITY, &"post_leans")
		_stand_behind(victim)
		StruckSounds.hit(run.kit, "breath_behind", postman.face_point(), 0.0, 14.0)
	if is_inf(_met_at):
		_stand_behind(victim)
		_from_side = run.clock > THERE_AT + WAITS
		if _from_side or _is_seen(victim):
			_met_at = run.clock
			postman.play(&"post_greets", 0.04)
			postman.face.put(ScareFace.MOUTH, 1.0)
			_greet(run, victim, 0.0)
			strike(run, "grin", postman.face_point())
		return false
	return _meet(run, victim, run.clock - _met_at)


## One of the doors is thrown, shut or open, whatever it was not.
func _go(run: ScareRun, part: Openables.Part, number: int) -> void:
	if run.level.multiplayer.is_server():
		_move(run, part, part.state != Openables.State.OPEN, Poltergeist.THROWN, Poltergeist.Voice.SILENT)
	StruckSounds.hit(run.kit, "locker", _middle_of(part), -3.0 + 1.5 * number, 50.0)


## Host. By the hand that moves everything here by itself; where there is none (a bench), as the furniture moves.
func _move(run: ScareRun, part: Openables.Part, open: bool, seconds: float, voice: Poltergeist.Voice) -> void:
	var ghost: Poltergeist = Poltergeist.of(run.level)
	if ghost != null:
		ghost.move(part.id, open, seconds, voice)
	else:
		furniture.set_open(part, open)


## Two jerks from inside.
func _rattle(run: ScareRun) -> void:
	var since: float = run.clock - RATTLES_AT
	var last: Openables.Part = _order[_order.size() - 1]
	if since < 0.0 or last.state == Openables.State.OPEN:
		return
	if _done == STEPS.size():
		_done += 1
		StruckSounds.hit(run.kit, "locker_rattle", _middle_of(last), 0.0, 40.0)
	if since < RATTLES:
		last.pose(RATTLE_BY * absf(sin(since * 31.0)) * (1.0 if fmod(since, 0.34) < 0.2 else 0.0))
	elif last.share > 0.0 and last.tween == null:
		last.pose(0.0)


## Over their right shoulder, and wherever they go he goes.
func _stand_behind(victim: Player) -> void:
	var view: Transform3D = victim.view_transform()
	var ahead: Vector3 = (-view.basis.z * Vector3(1.0, 0.0, 1.0)).normalized()
	var feet: Vector3 = victim.global_position - ahead * BEHIND + ahead.cross(Vector3.UP) * 0.12
	postman.global_transform = Transform3D(Basis.looking_at(ahead), feet)


func _is_seen(victim: Player) -> bool:
	var view: Transform3D = victim.view_transform()
	# He is always behind them: what tells is that they have turned since he came.
	if not postman.has_meta(&"ahead"):
		postman.set_meta(&"ahead", -view.basis.z)
	return (-view.basis.z).dot(postman.get_meta(&"ahead") as Vector3) < IN_VIEW


func _greet(run: ScareRun, victim: Player, since: float) -> void:
	var view: Transform3D = victim.view_transform()
	var ahead: Vector3 = (-view.basis.z * Vector3(1.0, 0.0, 1.0)).normalized()
	postman.global_transform = Transform3D(Basis.looking_at(-ahead), victim.global_position + ahead * 0.9)
	var in_from: float = 1.0 - clampf(since / COMES, 0.0, 1.0) if _from_side else 0.0
	hold_face(run, postman, victim, 1.0 - 0.1 * clampf(since / HOLDS, 0.0, 1.0), 0.34 * in_from * in_from)


func _meet(run: ScareRun, victim: Player, since: float) -> bool:
	if since < HOLDS:
		_greet(run, victim, since)
		return false
	if not _is_over:
		_is_over = true
		run.kit.dark()
		run.kit.lamps_out(LAMPS, victim.global_position)
		postman.vanish()
		if run.is_mine():
			run.kit.aftermath(5.0)
	if not _has_opened and since >= HOLDS + OPENS_AFTER:
		_has_opened = true
		if run.level.multiplayer.is_server():
			_move(run, _order[_order.size() - 1], true, OPENS_IN, Poltergeist.Voice.CREAK)
		_lay(run)
	return since >= HOLDS + ENDS_AFTER


func end(run: ScareRun) -> void:
	postman.vanish()
	postman.remove_meta(&"ahead")
	if is_left(run):
		return
	run.kit.dark()
	_lay(run)


func settle(run: ScareRun) -> void:
	_lay(run)


## The envelope stands in the locker, his own tag on the floor of it.
func _lay(run: ScareRun) -> void:
	if is_instance_valid(_left_here) or run.place.origin.distance_to(BEFORE) < 0.01:
		return
	_left_here = Node3D.new()
	_left_here.name = "Letter"
	run.level.add_child(_left_here)
	_left_here.global_position = Vector3(run.place.origin.x, 0.0, run.place.origin.z)
	var who: int = clampi(roundi(run.place.basis.get_euler().y), 0, EarTag.NUMBERS.size() - 1)
	var paper: Node3D = Node3D.new()
	_left_here.add_child(paper)
	paper.position = Vector3(0.0, 1.22, 0.16)
	paper.rotation = Vector3(-0.12, 0.0, 0.06)
	FarmThings.box(paper, Vector3(0.23, 0.14, 0.006), Vector3.ZERO, Color(0.62, 0.56, 0.42))
	FarmThings.box(paper, Vector3(0.035, 0.04, 0.008), Vector3(-0.085, 0.04, 0.0), Color(0.42, 0.1, 0.08))
	var number: Label3D = Label3D.new()
	number.text = EarTag.number_of(who)
	number.font_size = 64
	number.pixel_size = 0.0008
	number.outline_size = 0
	number.modulate = EarTag.INK
	number.shaded = true
	number.position = Vector3(0.0, -0.012, -0.005)
	number.rotation.y = PI
	paper.add_child(number)
	StruckMarks.tag(_left_here, NUMBER, Transform3D(Basis(Vector3.UP, 0.4), _left_here.global_position + Vector3(0.05, 0.125, 0.12)))
