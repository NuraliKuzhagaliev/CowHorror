class_name DreadDirector
extends Node
## Sounds of something out there in the dark while nobody is being hunted (chapter 1 at night, riverside maps):
## the cow calling far across the fields, a gust of cold wind through the dry grass, something heavy pushing through
## the corn close by. The owner's brief: the cow is often not seen and not hunting, and these sounds still keep the
## night grim. The host picks when, what and where, and sends one cue, so every peer hears the same thing.
##
## Never during the hunt (the cow is shown), after the chase, the silence behind the tree, or the camcorder tape.

enum Kind { FAR_CALL, WIND, STALKER }

## Seconds between two sounds (random in this range) and before the first one once night has fallen.
const GAP: Vector2 = Vector2(45.0, 110.0)
const FIRST_GAP: float = 30.0
## How likely each sound is (the stalker only where corn grows, past the bridge; its share then goes to the call).
const WEIGHTS: Dictionary[Kind, float] = {Kind.FAR_CALL: 0.45, Kind.WIND: 0.3, Kind.STALKER: 0.25}
## Distance from the team (metres), level (dB on the speaker), reach (m) and the set to play.
const SPECS: Dictionary[Kind, Dictionary] = {
	Kind.FAR_CALL: {"near": 90.0, "far": 160.0, "db": 10.0, "reach": 260.0, "set": "ai:cow_far", "height": 1.5},
	Kind.WIND: {"near": 20.0, "far": 35.0, "db": 8.0, "reach": 80.0, "set": "ai:wind_gust", "height": 2.0},
	Kind.STALKER: {"near": 16.0, "far": 28.0, "db": 6.0, "reach": 60.0, "set": "ai:corn_stalker", "height": 0.8},
}
## Story phases with no dread sounds: the scripted silence and the tape.
const QUIET_PHASES: Array[RiversideStory.Phase] = [
	RiversideStory.Phase.BEHIND_TREE, RiversideStory.Phase.SILENCE, RiversideStory.Phase.TAPE,
]

var _level: Node
var _story: RiversideStory
var _clock: float = FIRST_GAP
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Every kind played so far (tests and the debug view).
var played: Array[Kind] = []


static func create(level: Node, story: RiversideStory) -> DreadDirector:
	var made: DreadDirector = DreadDirector.new()
	made.name = "DreadDirector"
	made._level = level
	made._story = story
	level.add_child(made)
	return made


## True when a dread sound may play: night, the cow not out hunting, and no scripted quiet.
static func is_allowed(night: bool, cow_shown: bool, phase: RiversideStory.Phase) -> bool:
	return night and not cow_shown and not QUIET_PHASES.has(phase)


## The stalker belongs to the corn: from the walk to the lone tree on (the far bank of the river).
static func corn_near(phase: RiversideStory.Phase) -> bool:
	return phase >= RiversideStory.Phase.TO_TREE


## Which sound for a roll in [0, 1).
static func pick(roll: float, with_stalker: bool) -> Kind:
	var total: float = 0.0
	for kind: Kind in WEIGHTS:
		if kind != Kind.STALKER or with_stalker:
			total += WEIGHTS[kind]
	var at: float = clampf(roll, 0.0, 0.999999) * total
	for kind: Kind in WEIGHTS:
		if kind == Kind.STALKER and not with_stalker:
			continue
		at -= WEIGHTS[kind]
		if at < 0.0:
			return kind
	return Kind.FAR_CALL


## Seconds until the next sound for a roll in [0, 1].
static func next_gap(roll: float) -> float:
	return lerpf(GAP.x, GAP.y, clampf(roll, 0.0, 1.0))


## Where a sound of `kind` comes from, relative to the team's centre: a direction (`angle`, radians) and a distance
## roll in [0, 1] between the kind's near and far.
static func offset(kind: Kind, angle: float, distance_roll: float) -> Vector3:
	var spec: Dictionary = SPECS[kind]
	var distance: float = lerpf(float(spec["near"]), float(spec["far"]), clampf(distance_roll, 0.0, 1.0))
	return Vector3(cos(angle) * distance, float(spec["height"]), sin(angle) * distance)


func _ready() -> void:
	_rng.randomize()
	set_physics_process(multiplayer.is_server())


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_story):
		return
	var chase: RoadChase = _story.chase
	# The cow out on the road, or the chase already over (the end card, a catch): no dread sounds.
	var busy: bool = chase != null and (
		(chase.cow != null and chase.cow.visible) or chase.stage in [RoadChase.Stage.ENDED, RoadChase.Stage.CAUGHT]
	)
	if not is_allowed(bool(_level.get(&"is_night")), busy, _story.phase):
		_clock = maxf(_clock, FIRST_GAP * 0.5)
		return
	_clock -= delta
	if _clock > 0.0:
		return
	_clock = next_gap(_rng.randf())
	var team: Array[Player] = Graybox.players(get_tree())
	if team.is_empty():
		return
	var centre: Vector3 = Vector3.ZERO
	for player: Player in team:
		centre += player.global_position
	centre /= float(team.size())
	var kind: Kind = pick(_rng.randf(), corn_near(_story.phase))
	var spec: Dictionary = SPECS[kind]
	var at: Vector3 = centre + offset(kind, _rng.randf_range(0.0, TAU), _rng.randf())
	played.append(kind)
	_story.narrator.cue(String(spec["set"]), at, float(spec["db"]), 1.0, float(spec["reach"]))
