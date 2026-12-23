class_name DreadDirector
extends Node
## Sounds of something out there in the dark while nobody is being hunted (chapter 1 at night, riverside maps):
## the cow calling far across the fields, a gust of cold wind through the dry grass, something heavy pushing through
## the corn close by. The owner's brief: the cow is often not seen and not hunting, and these sounds still keep the
## night grim. The host picks when, what and where, and sends one cue, so every peer hears the same thing.
##
## Never while the cow is shown (then she has a voice of her own, `CowVoice`) or while the story keeps a scripted quiet (the camcorder tape, a scare).
## The story it serves (RiversideStory, SteppeStory) answers three questions: `dread_cow_shown()`, `dread_quiet()` and
## `dread_corn()` (does corn grow near, so something can push through it). One that also has `dread_cow_unheard()` and
## answers true gets the wind only: nothing of the cow is heard before the story lets her in.

enum Kind { FAR_CALL, WIND, STALKER }

## Seconds between two sounds (random in this range) and before the first one once night has fallen.
const GAP: Vector2 = Vector2(35.0, 80.0)
const FIRST_GAP: float = 20.0
## So many sounds that are not her call in a row at the most: the far call is what the night is about.
const OTHERS_IN_A_ROW: int = 1
## How likely each sound is (the stalker only where corn grows, past the bridge; its share then goes to the call).
const WEIGHTS: Dictionary[Kind, float] = {Kind.FAR_CALL: 0.5, Kind.WIND: 0.25, Kind.STALKER: 0.25}
## Distance from the team (metres), level (dB on the speaker), reach (m) and the set to play. The narrator's speakers are at
## full level at 4 m only, hence the high levels: at the ear each of these stands over the night bed (docs/COW_VOICE.md).
const SPECS: Dictionary[Kind, Dictionary] = {
	Kind.FAR_CALL: {"near": 90.0, "far": 160.0, "db": 25.0, "reach": 500.0, "set": "ai:cow_far", "height": 1.5},
	Kind.WIND: {"near": 20.0, "far": 35.0, "db": 18.0, "reach": 160.0, "set": "ai:wind_gust", "height": 2.0},
	Kind.STALKER: {"near": 16.0, "far": 28.0, "db": 17.0, "reach": 120.0, "set": "ai:corn_stalker", "height": 0.8},
}

var _level: Node
var _story: Node
var _clock: float = FIRST_GAP
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Every kind played so far (tests and the debug view).
var played: Array[Kind] = []


static func create(level: Node, story: Node) -> DreadDirector:
	var made: DreadDirector = DreadDirector.new()
	made.name = "DreadDirector"
	made._level = level
	made._story = story
	level.add_child(made)
	return made


## True when a dread sound may play: night, the cow not out hunting, and no scripted quiet.
static func is_allowed(night: bool, cow_shown: bool, quiet: bool) -> bool:
	return night and not cow_shown and not quiet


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
	var quiet: bool = bool(_story.call(&"dread_quiet"))
	_hush_the_cow(quiet)
	if not is_allowed(bool(_level.get(&"is_night")), bool(_story.call(&"dread_cow_shown")), quiet):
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
	var unheard: bool = _story.has_method(&"dread_cow_unheard") and bool(_story.call(&"dread_cow_unheard"))
	var kind: Kind = Kind.WIND if unheard else next_kind(_rng.randf(), bool(_story.call(&"dread_corn")))
	var spec: Dictionary = SPECS[kind]
	var angle: float = _rng.randf_range(0.0, TAU)
	var cow_at: Vector3 = _unseen_cow()
	if kind == Kind.FAR_CALL and cow_at.is_finite():
		# There is one cow: the call comes from the side she walks on.
		angle = atan2(cow_at.z - centre.z, cow_at.x - centre.x)
	var at: Vector3 = centre + offset(kind, angle, _rng.randf())
	played.append(kind)
	(_story.get(&"narrator") as StoryNarrator).cue(String(spec["set"]), at, float(spec["db"]), 1.0, float(spec["reach"]))


## The next sound for a roll, with her call after `OTHERS_IN_A_ROW` other sounds at the latest.
func next_kind(roll: float, with_stalker: bool) -> Kind:
	var others: int = 0
	for index: int in range(played.size() - 1, -1, -1):
		if played[index] == Kind.FAR_CALL:
			break
		others += 1
	return Kind.FAR_CALL if others >= OTHERS_IN_A_ROW else pick(roll, with_stalker)


func _hush_the_cow(quiet: bool) -> void:
	for node: Node in get_tree().get_nodes_in_group(&"monsters"):
		var cow: Zorka = node as Zorka
		if cow != null and cow.voice != null:
			cow.voice.is_hushed = quiet


## Where a cow walks unseen on this level (`CowVoice.ghost`), INF when nowhere.
func _unseen_cow() -> Vector3:
	for node: Node in get_tree().get_nodes_in_group(&"monsters"):
		var cow: Zorka = node as Zorka
		if cow != null and cow.voice != null and cow.voice.ghost.is_finite():
			return cow.voice.ghost
	return Vector3.INF
