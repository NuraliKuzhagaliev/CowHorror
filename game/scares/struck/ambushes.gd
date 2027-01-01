class_name Ambushes
extends Node
## Keeps the ambushes of a level (docs/SCARES.md, section 8). The host asks each of them whether somebody has come, and lets the
## director play it: never within a minute of another hit, never beside a hunt, a scene, a talk or another scare. What may not come now
## stays where it is for the next time. That each comes once is the evening's own memory (`ScareDirector.evening`), which the saves keep.

## Every peer: it hits now (the bench films round it).
signal struck(id: String)

const NODE_NAME: String = "Ambushes"
const LOOK_EVERY: float = 0.1
const AFTER_HIT: float = 60.0
## Whoever hunts is no nearer to the place than this (metres).
const HE_IS_OFF: float = 14.0
## The first road at night has been quiet for so long (seconds).
const ROAD_IS_QUIET: float = 7.0

var director: ScareDirector
var cards: Array[Ambush] = []
## `func(at: Vector3) -> bool`: nothing of the level is against it (its phase, its farmer). Invalid: nothing ever is.
var allows: Callable = Callable()

## The level has to have stood for so long (seconds).
var settles: float = 3.0
## Host: of these only this one comes this evening ("" all of them); which, is drawn by lot.
var only: String = ""

var _level: Node3D
var _look_in: float = LOOK_EVERY
var _age: float = 0.0
var _warm: Array[Resource] = []


## On every peer, in the same order, when the level is built.
static func create(level: Node3D, scares: ScareDirector, lying: Array[Ambush], may: Callable = Callable()) -> Ambushes:
	var made: Ambushes = Ambushes.new()
	# Named before it is added: it has RPCs.
	made.name = NODE_NAME
	made._level = level
	made.director = scares
	made.cards = lying
	made.allows = may
	level.add_child(made)
	return made


## One of them by lot, another evening perhaps another.
func draw_one() -> void:
	only = (cards.pick_random() as Ambush).id


static func of(level: Node) -> Ambushes:
	return level.get_node_or_null(NODE_NAME) as Ambushes


func _ready() -> void:
	# After every pair of eyes.
	process_priority = 100
	for card: Ambush in cards:
		card.post = self
		director.add(card)
		card.furnish(_level)
		_warm.append_array(StruckSounds.warm(card.sounds))
		for figure: Node3D in card.figures():
			ScareWarmUp.show_once(_level, figure)


func _process(delta: float) -> void:
	var team: Array[Player] = director.team()
	for card: Ambush in cards:
		if director.playing() == card.id:
			card.follow(director.run_now())
		elif not director.has_left(card.id):
			card.idle(team, delta)


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	_age += delta
	_look_in -= delta
	if _look_in > 0.0:
		return
	_look_in = LOOK_EVERY
	var team: Array[Player] = director.team()
	for card: Ambush in cards:
		if ScareDirector.has_been(card.id):
			if card.leaves_something() and not director.has_left(card.id) and director.playing() != card.id:
				director.leave(card.id, Transform3D(Basis.IDENTITY, card.lies_at()))
			continue
		if not may(card):
			card.forget()
			continue
		var victim: Player = card.whom(team, LOOK_EVERY)
		if victim != null:
			director.start(card.id, victim.get_multiplayer_authority())
			return


func may(card: Ambush) -> bool:
	return (only.is_empty() or only == card.id) and _age >= settles and director.is_free() and ScareDirector.rhythm.since_hit() >= AFTER_HIT and (not allows.is_valid() or bool(allows.call(card.lies_at())))


## Host: this one gets ready, or goes back to where it was, before everybody.
func prepare(card: Ambush, at: Transform3D, on: bool) -> void:
	_apply_ready.rpc(cards.find(card), at, on)


## Host: the world holds its breath for everybody near; nothing else tells that something is coming.
func hush(card: Ambush, seconds: float = 4.0) -> void:
	_apply_hush.rpc(cards.find(card), seconds)


@rpc("authority", "call_local", "reliable")
func _apply_ready(index: int, at: Transform3D, on: bool) -> void:
	if index >= 0 and index < cards.size():
		cards[index].get_ready(at, on)


@rpc("authority", "call_local", "reliable")
func _apply_hush(index: int, seconds: float) -> void:
	var own: Player = director.kit.own()
	if index >= 0 and index < cards.size() and own != null and own.global_position.distance_to(cards[index].lies_at()) < 15.0:
		director.kit.hush(0.35, seconds)
