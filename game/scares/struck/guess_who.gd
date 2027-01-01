class_name GuessWho
extends Ambush
## The first road at night, before anything at all has happened. The rack behind whoever rides last gives under a weight. Then from both sides two long
## hands come round their head and lie over their eyes, as children do it: guess who. Something breathes in at their ear, and the bicycle is light
## again. Their friends see who sits on the rack. A minute later the cashier counts them: "There are more of you".

const ID: String = "guess_who"
const FASTER_THAN: float = 2.4
const RIDES_FOR: float = 1.0
## Nobody rides behind them nearer than this (metres).
const LAST_BY: float = 14.0
## The hands set off so long after the rack has given; then the seconds of the clip: they lie over the eyes, they press, they are gone.
const HANDS_AT: float = 1.5
const PRESS_AT: float = 3.0
const GONE_AT: float = 3.5
const DARK: float = 0.55
const ENDS_AFTER: float = 1.8
## The rider's eyes as the clip has them (struck_clips.EYES_UP, EYES_ON), in the figure's own space.
const EYES: Vector3 = Vector3(0.0, 0.72, -0.56)
const SKIN_LIGHT: float = 0.22
## They let no light through: as they close (seconds of the clip) everything behind them goes dark, so dark.
const SHUTS: Vector2 = Vector2(1.2, 2.4)
const SHUT: float = 0.97
const DARK_BEHIND: float = 0.5

var he: Struck
var _lamp: OmniLight3D
var _dark: MeshInstance3D
var _pressed: bool = false
var _is_gone: bool = false
var _rode: Dictionary[int, float] = {}


func _init() -> void:
	super()
	id = ID
	way = ScareRhythm.Way.BEHIND
	sort = &"touch"
	longest = 8.0
	sounds = ["rack_creak", "gasp"]


func figures() -> Array[Node3D]:
	return [he]


func furnish(level: Node3D) -> void:
	he = Struck.make(Struck.Who.NOBODY)
	he.name = "GuessWho"
	he.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	level.add_child(he)
	FigureLight.mark(he)
	_lamp = OmniLight3D.new()
	FigureLight.limit(_lamp)
	_lamp.light_color = Color(0.8, 0.86, 1.0)
	_lamp.omni_range = 1.3
	_lamp.light_volumetric_fog_energy = 0.0
	_lamp.position = EYES + Vector3(0.0, 0.16, 0.06)
	_lamp.light_energy = SKIN_LIGHT
	he.add_child(_lamp)
	_dark = ScareKit.black_sheet()
	_dark.position = EYES + Vector3.FORWARD * DARK_BEHIND
	he.add_child(_dark)


func whom(team: Array[Player], delta: float) -> Player:
	for player: Player in team:
		var peer: int = player.get_multiplayer_authority()
		var bike: Vehicle = player.ride()
		var rides: bool = bike != null and bike.driver() == peer and absf(bike.speed) >= FASTER_THAN and _is_last(player, team)
		_rode[peer] = _rode.get(peer, 0.0) + delta if rides else 0.0
		if _rode[peer] >= RIDES_FOR:
			return player
	return null


static func _is_last(player: Player, team: Array[Player]) -> bool:
	var ahead: Vector3 = -player.ride().global_basis.z
	return team.all(func(other: Player) -> bool:
		var to: Vector3 = other.global_position - player.global_position
		return other == player or to.length() > LAST_BY or to.dot(ahead) > 0.0)


func forget() -> void:
	_rode.clear()


func begin(run: ScareRun) -> void:
	_pressed = false
	_is_gone = false
	run.kit.hush(1.0, longest, 5.0)
	var victim: Player = run.victim()
	if victim == null:
		return
	StruckSounds.hit(run.kit, "rack_creak", victim.global_position + Vector3.UP * 0.8, 0.0, 16.0)
	he.appear(Transform3D.IDENTITY, &"nobody_covers", 0.0, 0.0)
	_dark.visible = false
	_sit(run, victim)


## Who is held sees only hands, and those go with their eyes; who looks on sees him on the rack.
func _sit(run: ScareRun, victim: Player) -> void:
	var eyes: Transform3D = victim.view_transform()
	var frame: Basis = eyes.basis.orthonormalized()
	if run.is_mine():
		eyes = run.kit.eye().global_transform if run.kit.eye() != null else eyes
		frame = eyes.basis.orthonormalized()
	elif victim.is_riding():
		frame = Basis.looking_at((-victim.ride().global_basis.z * Vector3(1.0, 0.0, 1.0)).normalized())
	he.global_transform = Transform3D(frame, eyes.origin - frame * EYES)


func tick(run: ScareRun, _delta: float) -> bool:
	var victim: Player = run.victim()
	if victim == null or not victim.is_riding() and not _is_gone:
		return true
	var since: float = run.clock - HANDS_AT
	if since >= GONE_AT:
		if not _is_gone:
			_is_gone = true
			he.vanish()
			run.kit.lamps_out(DARK, victim.global_position, 9.0)
			if run.is_mine():
				run.kit.aftermath(4.0)
		return since >= GONE_AT + ENDS_AFTER
	if since >= 0.0:
		he.play(&"nobody_covers", since, 0.0)
		_dark.visible = run.is_mine()
		((_dark.mesh as QuadMesh).material as StandardMaterial3D).albedo_color.a = SHUT * smoothstep(SHUTS.x, SHUTS.y, since)
	if since >= PRESS_AT and not _pressed:
		_pressed = true
		strike(run, "gasp", he.face_point())
	return false


func follow(run: ScareRun) -> void:
	if he.visible and run.victim() != null:
		_sit(run, run.victim())


func end(run: ScareRun) -> void:
	he.vanish()
	run.kit.dark()


func leaves_something() -> bool:
	return false
