class_name UnderTheBed
extends Ambush
## The bedroom upstairs, where the keys hang: out from under the bed comes an arm and takes an ankle. Whoever stood there cannot move and looks down
## at it. It lets go finger by finger and goes back into the dark, slowly. There is no face. On the board: 0407, without a name.
## The only one of them all that touches anybody.

const ID: String = "under_the_bed"
const NUMBER: String = "0407"
const FLOOR: float = 3.6
## The bed, seen from above: x and z.
const BED: Rect2 = Rect2(62.25, -45.5, 1.75, 1.3)
const NEAR: Vector2 = Vector2(0.18, 1.0)
const STANDS: float = 1.1
## From his root to his hand when it has closed (the clip `nobody_under`), and how far from under the bed he lies with his shoulder.
const REACH: float = 0.62 * LARGE
const HAND_ASIDE: float = -0.14 * LARGE
## Larger than a hand is. It closes round the shin so far before the feet that whoever looks down sees it past their own knees.
const LARGE: float = 1.65
const BEFORE_FEET: float = 0.13
const OUT_SECONDS: float = 0.09
const ENDS_AT: float = 3.2
## The ankle is held until the last finger is off it; the jerk turns the eyes down to it for so long, then they look where they like.
const HOLDS: float = 1.3
const TURNS: float = 0.45
## They look past the hand, to where the arm comes from (metres).
const LOOKS_PAST: float = 0.1
const SCRAPES_AT: float = 1.42
## The light on it falls from over their shoulder (aside, up, back from the hand towards them): from the side it was a white edge and no hand.
const LIT: float = 1.5
const LIT_FROM: Vector3 = Vector3(0.12, 0.8, 0.3)

var arm: Struck
var _tag: Node3D
var _over: OmniLight3D
var _has_struck: bool = false
var _scrapes: bool = false
## On their own machine only: whose feet are held.
var _held: Player
var _stood: Dictionary[int, float] = {}


func _init() -> void:
	super()
	id = ID
	way = ScareRhythm.Way.BELOW
	sort = &"touch"
	longest = 5.0
	sounds = ["ankle", "nails_scrape"]


func lies_at() -> Vector3:
	return Vector3(BED.get_center().x, FLOOR, BED.get_center().y)


func figures() -> Array[Node3D]:
	return [arm]


func furnish(level: Node3D) -> void:
	arm = Struck.make(Struck.Who.NOBODY)
	arm.name = "ArmUnderBed"
	level.add_child(arm)
	arm.show_only(["arms"])
	_over = OmniLight3D.new()
	_over.name = "LightOverArm"
	FigureLight.mark(arm)
	FigureLight.limit(_over)
	_over.light_color = Color(1.0, 0.92, 0.8)
	_over.omni_range = 1.7
	_over.light_volumetric_fog_energy = 0.0
	_over.light_energy = 0.0
	level.add_child(_over)


## The nearest place of the bed's rim, and the way from it to the feet.
static func rim(feet: Vector3) -> Transform3D:
	var at: Vector2 = Vector2(clampf(feet.x, BED.position.x, BED.end.x), clampf(feet.z, BED.position.y, BED.end.y))
	var edge: Vector3 = Vector3(at.x, FLOOR, at.y)
	return Transform3D(Struck.turned_to(edge, feet), edge)


static func is_by(feet: Vector3) -> bool:
	var off: float = Vector2(feet.x, feet.z).distance_to(Vector2(rim(feet).origin.x, rim(feet).origin.z))
	return absf(feet.y - FLOOR) < 0.6 and off >= NEAR.x and off <= NEAR.y


func whom(team: Array[Player], delta: float) -> Player:
	for player: Player in team:
		var peer: int = player.get_multiplayer_authority()
		var was: float = _stood.get(peer, 0.0)
		_stood[peer] = was + delta if is_by(player.global_position) and player.has_free_hands() else 0.0
		if was < STANDS * 0.3 and _stood[peer] >= STANDS * 0.3:
			post.hush(self)
		if _stood[peer] >= STANDS:
			return player
	return null


func forget() -> void:
	_stood.clear()


## His root, so that the hand closes round the ankle; no further out than his shoulder may be seen.
func pick_place(run: ScareRun) -> Transform3D:
	var victim: Player = run.victim()
	if victim == null:
		return Transform3D(Basis.IDENTITY, lies_at())
	var edge: Transform3D = rim(victim.global_position)
	var out: float = victim.global_position.distance_to(Vector3(edge.origin.x, victim.global_position.y, edge.origin.z))
	var feet: Vector3 = edge.origin - edge.basis.z * maxf(minf(out, NEAR.y) - BEFORE_FEET, 0.03)
	return Transform3D(edge.basis, feet + edge.basis.z * REACH - edge.basis.x * HAND_ASIDE)


func begin(run: ScareRun) -> void:
	_has_struck = false
	_scrapes = false
	run.kit.hush(0.05, 3.5, 5.0)
	arm.appear(Transform3D(run.place.basis.scaled(Vector3.ONE * LARGE), run.place.origin), &"nobody_under")


func tick(run: ScareRun, delta: float) -> bool:
	if not _has_struck:
		_has_struck = true
		_take_hold(run)
	if run.is_mine() and not ScareKit.is_soft():
		if run.clock >= HOLDS:
			_let_go()
		if run.clock < TURNS:
			_look_down(run.victim(), _hand(run) + run.place.basis.z * LOOKS_PAST, 1.0 - exp(-11.0 * delta))
	if run.clock < 2.4:
		_over.global_position = _hand(run) + Vector3.UP * LIT_FROM.y - run.place.basis.z * LIT_FROM.z + run.place.basis.x * LIT_FROM.x
	_over.light_energy = LIT * clampf((2.4 - run.clock) * 2.0, 0.0, 1.0)
	if not _scrapes and run.clock >= SCRAPES_AT:
		_scrapes = true
		StruckSounds.hit(run.kit, "nails_scrape", _hand(run), 0.0, 20.0)
		if run.is_mine():
			run.kit.aftermath(5.0)
	return run.clock >= ENDS_AT


func _hand(run: ScareRun) -> Vector3:
	return run.place.origin - run.place.basis.z * REACH + run.place.basis.x * HAND_ASIDE + Vector3.UP * 0.5


func _let_go() -> void:
	if is_instance_valid(_held):
		_held.feet_locked = false
	_held = null


static func _look_down(victim: Player, hand: Vector3, share: float) -> void:
	if victim == null:
		return
	var view: Transform3D = victim.view_transform()
	var to: Vector3 = hand - view.origin
	var pitch: float = atan2(to.y, Vector2(to.x, to.z).length())
	victim.turn_view(wrapf(PathWalker.yaw_of(to) - victim.view_heading(), -PI, PI) * share, (pitch - victim.get_pitch()) * share)


func _take_hold(run: ScareRun) -> void:
	strike(run, "ankle", _hand(run), 2.4)
	var victim: Player = run.victim()
	if run.is_mine() and not ScareKit.is_soft() and victim != null and not victim.feet_locked:
		_held = victim
		_held.feet_locked = true


func end(run: ScareRun) -> void:
	# Their feet are free whatever ended it: the player outlives the level.
	_let_go()
	arm.vanish()
	if is_left(run):
		return
	_over.light_energy = 0.0
	settle(run)


func settle(run: ScareRun) -> void:
	if not is_instance_valid(_tag):
		_tag = StruckMarks.tag(run.level, NUMBER, Transform3D(Basis(Vector3.UP, 2.2), Vector3(BED.end.x - 0.5, FLOOR + 0.01, BED.end.y + 0.12)))
