class_name FourthCarcass
extends Ambush
## The slaughterhouse: among the carcasses on the rail hangs one too many, its back to whoever looks. They go by it to the jack on the bench; on the
## way back it is turned to them, head down, its face before theirs and its arms about their head. Then the chain drags it along
## the rail and up through the hole in the roof. On the board: 0404, the vet, who "forgot his hat".

const ID: String = "fourth_carcass"
const NUMBER: String = "0404"
## On the rail, by the way from the door to the bench.
const RAIL: Vector3 = Vector3(87.93, 3.0, -92.5)
const FLOOR: float = 0.08
## His tied foot (the figure's own space, upright), and how far under the rail it hangs until the chain is pulled tight.
const FOOT: Vector3 = Vector3(-0.072, 0.06, -0.115)
const SLACK: float = 0.24
const HOLE: Vector3 = Vector3(84.3, 3.8, -91.6)
## Whoever has been as deep in the room as this has gone by it.
const DEEP: float = -93.9
const HUSH_AT: float = 2.9
const HITS_AT: float = 0.95
## Whoever stands and looks at it for so long, so near, has it as well.
const STARES_AT: float = 1.25
const STARES: float = 1.5
## It turns its back to the nearest of them: how fast (1/s).
const TURNS: float = 0.9
const HOLDS: float = 0.66
const DRAGGED: float = 0.3
const LIFTED: float = 0.3
const ON_ROOF: float = 0.12
const FALLS_AT: float = 1.75
const FALLS: float = 0.8
const ENDS_AT: float = 3.4
## Out of the middle of the view to this side every other instant: it swings.
const SWINGS: float = 0.014

var vet: Struck
var _chain: MeshInstance3D
var _tag: Node3D
var _yaw: float = PI
var _from: Transform3D
var _is_gone: bool = false
var _is_on_roof: bool = false
var _was_deep: Dictionary[int, bool] = {}
var _stared: Dictionary[int, float] = {}
var _hushed: bool = false


func _init() -> void:
	super()
	id = ID
	way = ScareRhythm.Way.ABOVE
	sort = &"upside_down"
	longest = 6.0
	sounds = ["vet_scream", "chain_creak", "chain_drag", "roof_run", "tag_falls"]


func lies_at() -> Vector3:
	return Vector3(RAIL.x, FLOOR, RAIL.z)


func figures() -> Array[Node3D]:
	return []


func furnish(level: Node3D) -> void:
	vet = Struck.make(Struck.Who.VET)
	level.add_child(vet)
	vet.loop(&"vet_hangs")
	_chain = FarmThings.drum(level, 0.014, 1.0, Vector3.ZERO, Color(0.11, 0.095, 0.085), 5)
	_chain.name = "VetChain"
	vet.appear(hung(_yaw, SLACK), &"vet_hangs")
	vet.face.put(ScareFace.SHUT, 1.0)
	_tie()


## Head down, the tied foot under the rail.
static func hung(yaw: float, slack: float, along: float = RAIL.x) -> Transform3D:
	var frame: Basis = Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, PI)
	return Transform3D(frame, Vector3(along, RAIL.y - slack, RAIL.z) - frame * FOOT)


## The chain from the rail to his foot.
func _tie(top: Vector3 = RAIL) -> void:
	var foot: Vector3 = vet.global_transform * FOOT
	var long: Vector3 = Vector3(clampf(foot.x, 80.0, 90.0), top.y, top.z) - foot
	_chain.visible = vet.visible and long.length() > 0.03
	if _chain.visible:
		var up: Vector3 = long.normalized()
		var side: Vector3 = up.cross(Vector3.BACK if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
		_chain.global_transform = Transform3D(Basis(side, up * long.length(), side.cross(up)), foot + long * 0.5)


## Slowly, as a thing on a chain turns: nobody has ever seen its front.
func idle(team: Array[Player], delta: float) -> void:
	var nearest: Player = null
	for player: Player in team:
		if nearest == null or player.global_position.distance_to(lies_at()) < nearest.global_position.distance_to(lies_at()):
			nearest = player
	if nearest == null or nearest.global_position.distance_to(lies_at()) > 25.0:
		return
	var away: Vector3 = lies_at() - nearest.global_position
	_yaw = lerp_angle(_yaw, atan2(-away.x, -away.z), 1.0 - exp(-TURNS * delta))
	vet.global_transform = hung(_yaw, SLACK)
	_tie()


func whom(team: Array[Player], delta: float) -> Player:
	var is_near: bool = false
	for player: Player in team:
		var peer: int = player.get_multiplayer_authority()
		var feet: Vector3 = player.global_position
		var off: float = Vector2(feet.x - RAIL.x, feet.z - RAIL.z).length()
		if off > 12.0 or feet.y > 2.0 or not player.has_free_hands():
			_was_deep.erase(peer)
			continue
		if feet.z <= DEEP:
			_was_deep[peer] = true
		var comes_back: bool = _was_deep.get(peer, false) and feet.z > DEEP
		is_near = is_near or comes_back and off < HUSH_AT
		_stared[peer] = _stared.get(peer, 0.0) + delta if off < STARES_AT else 0.0
		if comes_back and off < HUSH_AT and not _hushed:
			_hushed = true
			post.hush(self)
		if comes_back and (off < HITS_AT or feet.z > RAIL.z - 0.35 and off < 1.9) or _stared[peer] >= STARES:
			return player
	if not is_near:
		_hushed = false
	return null


func forget() -> void:
	_stared.clear()
	_hushed = false


func pick_place(_run: ScareRun) -> Transform3D:
	return Transform3D(Basis.IDENTITY, lies_at())


func begin(run: ScareRun) -> void:
	_is_gone = false
	_is_on_roof = false
	var victim: Player = run.victim()
	if victim == null:
		return
	run.kit.hush(0.05, 3.0, 5.0)
	vet.play(&"vet_grabs", 0.05)
	vet.face.scream(1.0)
	_hold(run, victim)
	strike(run, "vet_scream", vet.face_point())


func tick(run: ScareRun, _delta: float) -> bool:
	var since: float = run.clock
	var victim: Player = run.victim()
	if since < HOLDS and victim != null:
		_hold(run, victim)
		return false
	if not _is_gone:
		_is_gone = true
		_from = vet.global_transform
		run.kit.dark()
		vet.face.put(ScareFace.MOUTH, 0.4)
		StruckSounds.hit(run.kit, "chain_drag", vet.global_position, 0.0, 50.0)
		if run.is_mine():
			run.kit.aftermath(5.0)
	_drag(since - HOLDS)
	if not _is_on_roof and since > HOLDS + DRAGGED + LIFTED + ON_ROOF:
		_is_on_roof = true
		StruckSounds.hit(run.kit, "roof_run", HOLE + Vector3.UP * 0.4, 0.0, 40.0)
	if since >= HOLDS + FALLS_AT:
		_drop_tag(run.level, clampf((since - HOLDS - FALLS_AT) / FALLS, 0.0, 1.0), run.kit)
	return since >= HOLDS + ENDS_AT


## Before the eyes, hanging from as near over them as the chain lets him.
func _hold(run: ScareRun, victim: Player) -> void:
	var eyes: Transform3D = victim.view_transform()
	var to: Vector3 = (eyes.origin - vet.global_position) * Vector3(1.0, 0.0, 1.0)
	_yaw = atan2(-to.x, -to.z)
	vet.global_transform = hung(_yaw, 0.0)
	hold_face(run, vet, victim, 1.35 - 0.3 * clampf(run.clock / HOLDS, 0.0, 1.0), SWINGS * signf(sin(run.clock * 62.0)), -0.02)
	_tie()


## Along the rail, and up through the hole.
func _drag(since: float) -> void:
	if since > DRAGGED + LIFTED:
		vet.vanish()
		_tie()
		return
	var along: float = clampf(since / DRAGGED, 0.0, 1.0)
	var under: Transform3D = hung(_yaw, 0.0, HOLE.x)
	under.origin.z += HOLE.z - RAIL.z
	vet.global_transform = Transform3D(_from.basis, _from.origin.lerp(under.origin, along * along))
	var up: float = clampf((since - DRAGGED) / LIFTED, 0.0, 1.0)
	vet.global_position.y += up * up * 3.6
	_tie(Vector3(0.0, maxf(RAIL.y, vet.global_position.y + 2.0), lerpf(RAIL.z, HOLE.z, along)))


func _drop_tag(level: Node3D, share: float, kit: ScareKit = null) -> void:
	var lies: Vector3 = Vector3(HOLE.x + 0.1, FLOOR + 0.006, HOLE.z + 0.1)
	if not is_instance_valid(_tag):
		_tag = StruckMarks.tag(level, NUMBER, Transform3D(Basis.IDENTITY, lies))
	var was_up: bool = _tag.global_position.y > lies.y + 0.001
	var turn: Basis = Basis(Vector3.RIGHT, (1.0 - share) * 9.0) * Basis(Vector3.UP, 0.7)
	_tag.global_transform = Transform3D(turn, lies + Vector3.UP * (1.0 - share * share) * (HOLE.y - 0.2))
	if kit != null and share >= 1.0 and was_up:
		StruckSounds.hit(kit, "tag_falls", lies, 0.0, 30.0)


func end(run: ScareRun) -> void:
	if is_left(run):
		return
	run.kit.dark()
	settle(run)


func settle(run: ScareRun) -> void:
	vet.vanish()
	_chain.visible = false
	_drop_tag(run.level, 1.0)
