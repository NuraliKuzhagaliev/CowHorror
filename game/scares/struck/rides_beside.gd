class_name RidesBeside
extends Ambush
## The first road at night, on the evenings when `GuessWho` does not come: wheels, wind, nothing. On the side where nobody rides somebody comes level with them on a bicycle without a lamp.
## He looks ahead, like everybody. When they look at him he turns his head to them, further than a head goes, and where a face belongs the
## skin tears open. Then he falls back into the dark, and his freewheel ticks behind them for a while. One bicycle too many.

const ID: String = "rides_beside"
const FASTER_THAN: float = 2.6
const RIDES_FOR: float = 0.8
## From where he comes, and where he rides: behind (-) or ahead of them, and aside (metres).
const COMES_FROM: float = -8.0
const LEVEL: float = 1.5
const ASIDE: float = 1.45
## With his face torn open he leans over to them: as near as this (metres aside, ahead).
const AT_THEM: Vector2 = Vector2(0.72, 1.3)
const LEANS_IN: float = 0.16
const COMES_IN: float = 3.6
## Seen: so near to the middle of their view (cosine); unseen he looks at them all the same after so long.
const SEEN: float = 0.72
const LOOKS_AFTER: float = 4.5
const TURNS_IN: float = 0.5
const HOLDS: float = 0.75
const FALLS_BACK: float = 0.9
const FAR_BACK: float = 13.0
const ENDS_AFTER: float = 2.2
## From the ground to the saddle, and from the middle of the bike to it.
const SADDLE: Vector3 = Vector3(0.0, 0.9, 0.2)
const GLIMMER: float = 0.55
const TICKS_DB: float = -5.0
const LIT: Color = Color(1.0, 0.92, 0.8)
const COLOUR: HeroBike.Colour = HeroBike.Colour.GREEN

var he: Struck
var bike: HeroBike
var _pair: Node3D
var _glimmer: OmniLight3D
var _ticks: AudioStreamPlayer3D
var _side: float = 1.0
## Aside from them, and ahead (metres).
var _at: Vector2 = Vector2.ZERO
var _looks_at: float = INF
var _has_hit: bool = false
var _falls_back: bool = false
var _rode: Dictionary[int, float] = {}


func _init() -> void:
	super()
	id = ID
	way = ScareRhythm.Way.LEFT
	sort = &"rider"
	longest = 14.0
	sounds = ["nobody_scream"]


func figures() -> Array[Node3D]:
	return [he]


func furnish(level: Node3D) -> void:
	_pair = Node3D.new()
	_pair.name = "OneBikeTooMany"
	_pair.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	level.add_child(_pair)
	bike = HeroBike.spawn(COLOUR)
	_pair.add_child(bike)
	he = Struck.make(Struck.Who.NOBODY)
	he.name = "RidesBeside"
	he.loop(&"nobody_rides")
	he.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	level.add_child(he)
	FigureLight.mark(he)
	FigureLight.mark(bike)
	_glimmer = OmniLight3D.new()
	FigureLight.limit(_glimmer)
	_glimmer.light_color = Color(0.62, 0.74, 0.95)
	_glimmer.omni_range = 4.0
	_glimmer.light_volumetric_fog_energy = 0.0
	_pair.add_child(_glimmer)
	_ticks = StruckSounds.speaker(load(VehicleRideSound.FREEWHEEL_PATH) as AudioStream, TICKS_DB, 30.0)
	_pair.add_child(_ticks)
	_pair.visible = false


func whom(team: Array[Player], delta: float) -> Player:
	for player: Player in team:
		var peer: int = player.get_multiplayer_authority()
		var ride: Vehicle = player.ride()
		var rides: bool = ride != null and ride.driver() == peer and ride.speed >= FASTER_THAN and free_side(player, team) != 0.0
		_rode[peer] = _rode.get(peer, 0.0) + delta if rides else 0.0
		if _rode[peer] >= RIDES_FOR:
			return player
	return null


## The side with nobody on it: 1 their right, -1 their left, 0 none.
static func free_side(player: Player, team: Array[Player]) -> float:
	var frame: Basis = player.ride().global_basis
	for side: float in [-1.0, 1.0]:
		if team.all(func(other: Player) -> bool:
			var to: Vector3 = other.global_position - player.global_position
			return other == player or to.length() > 9.0 or to.dot(frame.x) * side < 0.0):
			return side
	return 0.0


func forget() -> void:
	_rode.clear()


func pick_place(run: ScareRun) -> Transform3D:
	var victim: Player = run.victim()
	return Transform3D(Basis.IDENTITY, Vector3(free_side(victim, run.team()) if victim != null and victim.is_riding() else -1.0, 0.0, 0.0))


func begin(run: ScareRun) -> void:
	_side = -1.0 if run.place.origin.x < 0.0 else 1.0
	_looks_at = INF
	_has_hit = false
	_falls_back = false
	run.kit.hush(0.8, longest, 5.0)
	_pair.visible = true
	_ticks.play()
	he.appear(Transform3D.IDENTITY, &"nobody_rides")
	_glimmer.position = Vector3(-_side * 1.4, 1.9, -1.2)
	var victim: Player = run.victim()
	if victim != null and victim.is_riding():
		_at = Vector2(ASIDE, COMES_FROM)
		follow(run)


func tick(run: ScareRun, _delta: float) -> bool:
	var victim: Player = run.victim()
	if victim == null or not victim.is_riding():
		return true
	if is_inf(_looks_at):
		var come: float = smoothstep(0.0, 1.0, run.clock / COMES_IN)
		_glimmer.light_energy = GLIMMER * come
		_at.y = lerpf(COMES_FROM, LEVEL, come)
		bike.turn_crank(run.clock * TAU / 0.95)
		if run.clock >= COMES_IN and (_is_looked_at(victim) or run.clock >= COMES_IN + LOOKS_AFTER):
			_looks_at = run.clock
			he.play(&"nobody_looks_right" if _side < 0.0 else &"nobody_looks_left")
		return false
	return _look_back(run, victim, run.clock - _looks_at)


func _look_back(run: ScareRun, victim: Player, since: float) -> bool:
	if since < TURNS_IN + HOLDS:
		var over: float = smoothstep(0.0, 1.0, (since - TURNS_IN) / LEANS_IN)
		_at = Vector2(ASIDE, LEVEL).lerp(AT_THEM, over)
		if since >= TURNS_IN and not _has_hit:
			_has_hit = true
			strike(run, "nobody_scream", he.face_point())
		if _has_hit:
			he.face.put(ScareFace.MOUTH, 1.0)
			# Out in the open there is no wall behind him for the black card: its edges would be seen against the sky.
			run.kit.light_face(he.face_point(), victim.view_transform().origin, 0.7, LIT, true)
		return false
	var back: float = (since - TURNS_IN - HOLDS) / FALLS_BACK
	if not _falls_back:
		_falls_back = true
		run.kit.dark()
		if run.is_mine():
			run.kit.aftermath(5.0)
	if back < 1.0:
		_at = Vector2(lerpf(AT_THEM.x, ASIDE, minf(back * 2.0, 1.0)), lerpf(AT_THEM.y, -FAR_BACK, back * back))
		_glimmer.light_energy = GLIMMER * (1.0 - back)
		return false
	_go_away()
	return since >= TURNS_IN + HOLDS + FALLS_BACK + ENDS_AFTER


## Beside them on the ground, where `_at` says.
func follow(run: ScareRun) -> void:
	var victim: Player = run.victim()
	if victim == null or not victim.is_riding() or not he.visible:
		return
	var ride: Transform3D = victim.ride().get_global_transform_interpolated()
	var way: Vector3 = (-ride.basis.z * Vector3(1.0, 0.0, 1.0)).normalized()
	var right: Vector3 = way.cross(Vector3.UP)
	var at: Vector3 = ride.origin + way * _at.y + right * _at.x * _side
	var frame: Basis = Basis.looking_at(way)
	_pair.global_transform = Transform3D(frame, StruckMarks.ground(_pair, at, 1.0, 2.5))
	he.global_transform = _pair.global_transform * Transform3D(Basis.IDENTITY, SADDLE)


func _is_looked_at(victim: Player) -> bool:
	var eyes: Transform3D = victim.view_transform()
	return (-eyes.basis.z).dot((he.face_point() - eyes.origin).normalized()) > SEEN


func _go_away() -> void:
	he.vanish()
	_pair.visible = false
	_ticks.stop()


func end(run: ScareRun) -> void:
	_go_away()
	run.kit.dark()


func leaves_something() -> bool:
	return false
