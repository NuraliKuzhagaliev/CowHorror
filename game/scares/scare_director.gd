class_name ScareDirector
extends Node
## The rhythm of all scares and the few that are not the story's own (docs/SCARES.md, sections 3, 4 and 6). The host decides: when, which one, for
## whom and where; one message, and every peer plays it from the same seed. A level makes one with `create`, adds its cards on every
## peer, and its story tells it about its own big scares (`story_scare`, `story_scare_over`). Late guests get what is left
## of those that leave something, never the scare; one whose victim leaves is cut short.
##
## The story of the level may answer `scares_wait() -> bool`: true while something is said, chased or shown that no scare may disturb. Its
## `phase` is watched as well: near a change of it nothing comes.

const NODE_NAME: String = "ScareDirector"
## How often the host looks round (seconds), and how long after the level stands nothing comes.
const LOOK_EVERY: float = 0.5
const SETTLES_FOR: float = 25.0
## The guests are asked so long after the level stands or they have come.
const ASK_AFTER: float = 5.0

## The scares the stories have of their own: story -> its phase -> [what it is, how strong]. They are counted and pushed nowhere,
## so that nothing is put close behind them; a hunt, a catch and the locusts are seen by themselves (`_watch_the_world`).
const OF_THE_STORY: Dictionary[String, Dictionary] = {
	"RiversideStory": {"COMING_OUT": ["toilet_limbs", ScareRhythm.Kind.MEDIUM], "CROSSING": ["bridge", ScareRhythm.Kind.MEDIUM]},
	"SteppeStory": {"REVEAL": ["cow_under_the_lamp", ScareRhythm.Kind.BIG]},
}

## What the stories tell it with `tell`: a save may name these besides the cards.
const TOLD: Array[String] = ["bus_stop", "bell_behind_far", "bell_behind_near", "photo_at_the_tree", "phone_in_the_corn", ArmanKnock.ID]

## The evening's, over every level.
static var rhythm: ScareRhythm = ScareRhythm.new()
## What has come this evening: never twice.
static var evening: PackedStringArray = []

var kit: ScareKit
var memory: ScareMemory
## Host: what the guests have seen before (peer -> ids).
var guests: Dictionary[int, PackedStringArray] = {}

var _level: Node3D
var _story: Node
var _cards: Dictionary[String, ScareCard] = {}
var _run: ScareRun
var _card: ScareCard
## Host: chosen, and waiting for its moment: [card, victim, seconds].
var _chosen: ScareCard
var _chosen_for: int = 0
var _comes_in: float = 0.0
var _look_in: float = LOOK_EVERY
var _phase: Variant = null
var _story_has_it: bool = false
var _was_hunted: bool = false
var _was_held: bool = false
var _was_swarm: bool = false
var _ask_in: float = ASK_AFTER
## What stays in the world: id -> where.
var _left: Dictionary[String, Transform3D] = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


static func create(level: Node3D, story: Node) -> ScareDirector:
	var made: ScareDirector = ScareDirector.new()
	made.name = NODE_NAME
	made._level = level
	made._story = story
	level.add_child(made)
	return made


static func of(level: Node) -> ScareDirector:
	return level.get_node_or_null(NODE_NAME) as ScareDirector


## A new evening: nothing has been yet.
static func forget_the_evening() -> void:
	rhythm.start_anew()
	ScareLog.start_anew()
	evening.clear()
	ScareKit.forget_seized()


func _ready() -> void:
	kit = ScareKit.of(_level)
	memory = ScareMemory.new()
	add_to_group(&"stateful")
	rhythm.story_beat()
	multiplayer.peer_connected.connect(_on_peer)
	multiplayer.peer_disconnected.connect(func(peer_id: int) -> void: guests.erase(peer_id))


func _exit_tree() -> void:
	if _card != null:
		_card.end(_run)
		_card = null


## Every peer: this level has this card.
func add(card: ScareCard) -> void:
	if card.id == "" or not card.id.is_valid_ascii_identifier() or _cards.has(card.id):
		push_error("ScareDirector: a card needs an id of its own (%s)" % card.id)
		return
	_cards[card.id] = card


func is_playing() -> bool:
	return _card != null or _story_has_it


## What stays of it is in the world already.
func has_left(id: String) -> bool:
	return _left.has(id)


## Host: only what is left of it, for everybody: it came before this level was built, and the save knows nothing of it.
func leave(id: String, place: Transform3D) -> void:
	if multiplayer.is_server() and _cards.has(id):
		_apply_settled.rpc(id, place)


## Host: one is chosen and waits for its moment.
func is_about_to() -> bool:
	return _chosen != null


func playing() -> String:
	return _card.id if _card != null else ""


func run_now() -> ScareRun:
	return _run


# ---- the story's own ---------------------------------------------------------------------------------------------------

## Host: one has come.
func _note(id: String, kind: ScareRhythm.Kind, victim_peer: int = 0, way: ScareRhythm.Way = ScareRhythm.Way.NONE, sort: StringName = &"", uses_up: bool = true) -> void:
	_drop_the_chosen()
	rhythm.note(kind, way, sort, uses_up)
	ScareLog.note(rhythm.now, kind, id, ScareLog.slot_of(victim_peer, team()))


## Host: a big scare of the story begins now. The deck lies still until `story_scare_over`, and for minutes after it.
func story_scare(id: String, victim_peer: int = 0, way: ScareRhythm.Way = ScareRhythm.Way.NONE, sort: StringName = &"") -> void:
	if not multiplayer.is_server():
		return
	_drop_the_chosen()
	if _card != null:
		_apply_stop.rpc()
	_story_has_it = true
	_note(id, ScareRhythm.Kind.BIG, victim_peer, way, sort)
	_apply_seen.rpc(id)


## Host: a scene of the story that begins in no phase of its own has done this now (`_level` without a director: nothing).
static func tell(level: Node, id: String, kind: ScareRhythm.Kind, victim_peer: int = 0, uses_up: bool = true) -> void:
	var director: ScareDirector = of(level)
	if director != null and director.multiplayer.is_server():
		director._note(id, kind, victim_peer, ScareRhythm.Way.NONE, &"", uses_up)
		director._apply_seen.rpc(id)
	if not has_been(id):
		evening.append(id)


## Whether it has come this evening; after a checkpoint as well.
static func has_been(id: String) -> bool:
	return evening.has(id)


func story_scare_over() -> void:
	_story_has_it = false
	rhythm.story_beat()


# ---- the host ------------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if _card != null:
		_play(delta)
	if not multiplayer.is_server():
		return
	rhythm.advance(delta)
	_ask_guests(delta)
	_watch_the_story()
	_watch_the_world()
	if _card != null and not _may_go_on():
		_apply_stop.rpc()
	if _chosen != null:
		_comes_in -= delta
		if _comes_in <= 0.0:
			_start_the_chosen()
		return
	_look_in -= delta
	if _look_in > 0.0 or _card != null:
		return
	_look_in = LOOK_EVERY
	if is_free():
		_choose()


## Whether the deck may play at all now: nothing of the story, no chase, no scene, somebody alive.
func is_free() -> bool:
	return is_clear() and not (is_instance_valid(_story) and _story.has_method(&"scares_wait") and bool(_story.call(&"scares_wait")))


## Nothing else is going on: no other scare, no scene, no chase, somebody alive. What is said, and how long ago the last one was, does
## not count: for a scare that answers to somebody's own hand.
func is_clear() -> bool:
	return not (is_playing() or CutscenePlayer.is_any_running() or _is_hunted() or team().is_empty())


func team() -> Array[Player]:
	return Graybox.players(get_tree())


## A scare that has begun is cut short when its victim is gone or something real begins.
func _may_go_on() -> bool:
	return _run.victim() != null and not _story_has_it and not _is_hunted() and not CutscenePlayer.is_any_running()


func _is_hunted() -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"monsters"):
		if node.has_method(&"is_hunting") and bool(node.call(&"is_hunting")):
			return true
	return false


func _watch_the_story() -> void:
	if not is_instance_valid(_story):
		return
	var phase: Variant = _story.get(&"phase")
	if phase != _phase:
		_phase = phase
		rhythm.story_beat()
		_drop_the_chosen()
		var own: Array = of_the_story(_story, int(phase))
		if not own.is_empty():
			_note(own[0], own[1])


## The scare a story has in this phase of its own, as in OF_THE_STORY; none: empty.
static func of_the_story(story: Node, phase: int) -> Array:
	var script: Script = story.get_script() as Script
	var phases: Variant = script.get_script_constant_map().get("Phase") if script != null else null
	if not phases is Dictionary or not OF_THE_STORY.has(String(script.get_global_name())):
		return []
	return OF_THE_STORY[String(script.get_global_name())].get((phases as Dictionary).find_key(phase), [])


## A hunt that begins, somebody who is caught, the locusts in the air: each is a hit once, when it begins.
func _watch_the_world() -> void:
	var caught: Array[Player] = team().filter(func(player: Player) -> bool: return player.carrier != null)
	var swarm: LocustSwarm = _level.get_node_or_null(LocustSwarm.NODE_NAME) as LocustSwarm
	note_world(_is_hunted(), caught[0].get_multiplayer_authority() if not caught.is_empty() else 0,
		swarm != null and swarm.state in [LocustSwarm.State.COMING, LocustSwarm.State.BURST])


## How often one is hunted and caught is up to the players: that pushes the next scare back but uses up nothing of the evening.
func note_world(hunted: bool, caught_peer: int, swarm_flies: bool) -> void:
	if hunted and not _was_hunted:
		_note("hunt", ScareRhythm.Kind.BIG, 0, ScareRhythm.Way.NONE, &"", false)
	if caught_peer != 0 and not _was_held:
		_note("caught", ScareRhythm.Kind.BIG, caught_peer, ScareRhythm.Way.NONE, &"", false)
	if swarm_flies and not _was_swarm:
		_note("locusts", ScareRhythm.Kind.MEDIUM)
	_was_hunted = hunted
	_was_held = caught_peer != 0
	_was_swarm = swarm_flies


## The one the team has seen least, of those that may come now; between equals by lot.
func _choose() -> void:
	var run: ScareRun = _new_run(0, Transform3D.IDENTITY, 1)
	var best: Array[ScareCard] = []
	var least: int = 1 << 30
	for id: String in _cards:
		var card: ScareCard = _cards[id]
		if evening.has(id) or not rhythm.may(card.kind) or not rhythm.is_new(card.way, card.sort) or not card.is_ready(run):
			continue
		var age: int = _age_of(id)
		if age < least:
			least = age
			best.clear()
		if age == least:
			best.append(card)
	if best.is_empty():
		return
	var card: ScareCard = best[_rng.randi() % best.size()]
	var victim: Player = card.pick_victim(run)
	if victim == null:
		return
	_chosen = card
	_chosen_for = victim.get_multiplayer_authority()
	_comes_in = _rng.randf_range(card.delay.x, card.delay.y)


func _drop_the_chosen() -> void:
	_chosen = null


func _start_the_chosen() -> void:
	var card: ScareCard = _chosen
	_drop_the_chosen()
	var run: ScareRun = _new_run(_chosen_for, Transform3D.IDENTITY, 1)
	if not is_free() or not rhythm.may(card.kind) or run.victim() == null or not card.is_ready(run):
		return
	start(card.id, _chosen_for)


## Host: this one, for this player, now (the bench and the tests call it too). An empty hush takes the place of a third of them.
func start(id: String, victim_peer: int) -> void:
	if not multiplayer.is_server() or not _cards.has(id) or is_playing():
		return
	var card: ScareCard = _cards[id]
	if card.has_hush and card.kind != ScareRhythm.Kind.FALSE and rhythm.next_hush_is_empty() and _cards.has(EmptyHush.ID):
		card = _cards[EmptyHush.ID]
	var run: ScareRun = _new_run(victim_peer, Transform3D.IDENTITY, 1)
	run.place = card.pick_place(run)
	_note(card.id, card.kind, victim_peer, card.way, card.sort, card.uses_up)
	if card.id != EmptyHush.ID:
		evening.append(card.id)
	_apply_run.rpc(card.id, victim_peer, run.place, _rng.randi())


## How lately somebody of the team has seen it (0 never).
func _age_of(id: String) -> int:
	var age: int = memory.age_of(id)
	for peer: int in guests:
		age = maxi(age, guests[peer].find(id) + 1)
	return age


# ---- what everybody has seen --------------------------------------------------------------------------------------------

func _on_peer(peer_id: int) -> void:
	if not multiplayer.is_server():
		return
	_ask_in = ASK_AFTER
	for id: String in _left:
		_apply_settled.rpc_id(peer_id, id, _left[id])


func _ask_guests(delta: float) -> void:
	if _ask_in <= 0.0:
		return
	_ask_in -= delta
	if _ask_in <= 0.0 and not multiplayer.get_peers().is_empty():
		_ask_seen.rpc()


@rpc("authority", "call_remote", "reliable")
func _ask_seen() -> void:
	_tell_seen.rpc_id(1, memory.seen())


## A guest's own list is only ever used to spare them what they know.
@rpc("any_peer", "call_remote", "reliable")
func _tell_seen(list: PackedStringArray) -> void:
	var from: int = multiplayer.get_remote_sender_id()
	if multiplayer.is_server() and from > 1 and list.size() <= ScareMemory.MOST:
		guests[from] = ScareMemory.clean(list)


@rpc("authority", "call_local", "reliable")
func _apply_seen(id: String) -> void:
	memory.record(id)


# ---- every peer -----------------------------------------------------------------------------------------------------------

func _new_run(victim_peer: int, place: Transform3D, seed_number: int) -> ScareRun:
	var run: ScareRun = ScareRun.new()
	run.level = _level
	run.kit = kit
	run.director = self
	run.victim_id = victim_peer
	run.place = place
	run.rng.seed = seed_number
	return run


@rpc("authority", "call_local", "reliable")
func _apply_run(id: String, victim_peer: int, place: Transform3D, seed_number: int) -> void:
	if not _cards.has(id):
		return
	_finish()
	_card = _cards[id]
	_run = _new_run(victim_peer, place, seed_number)
	memory.record(id)
	if _card.leaves_something():
		_left[id] = place
	_card.begin(_run)


@rpc("authority", "call_local", "reliable")
func _apply_stop() -> void:
	_finish()


@rpc("authority", "call_local", "reliable")
func _apply_settled(id: String, place: Transform3D) -> void:
	if not _cards.has(id) or (_card != null and _card.id == id):
		return
	_left[id] = place
	_cards[id].settle(_new_run(0, place, 1))


func _play(delta: float) -> void:
	_run.clock += delta
	if _run.clock >= _card.longest or _card.tick(_run, delta):
		_finish()


func _finish() -> void:
	if _card == null:
		return
	var card: ScareCard = _card
	_card = null
	card.end(_run)
	kit.dark()
	kit.breathe()


# ---- a saved game -----------------------------------------------------------------------------------------------------------

func get_state() -> Dictionary:
	var left: Dictionary = {}
	for id: String in _left:
		var at: Transform3D = _left[id]
		left[id] = [at.origin.x, at.origin.y, at.origin.z, at.basis.get_euler().y]
	return {"left": left, "evening": Array(evening)}


## Host: what has been is not played again; what is left of it is there.
func set_state(state: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	rhythm.story_beat()
	var left: Variant = state.get("left")
	if left is Dictionary:
		for id: Variant in left as Dictionary:
			var place: Transform3D = _place_of((left as Dictionary)[id])
			if id is String and _cards.has(id) and place.is_finite():
				_apply_settled.rpc(id, place)
	var been: Variant = state.get("evening")
	if been is Array:
		for id: Variant in been as Array:
			if id is String and (_cards.has(id) or TOLD.has(id)) and not evening.has(id):
				evening.append(id)


## A place out of a save: three numbers and the way it faces; anything else is no place.
static func _place_of(stored: Variant) -> Transform3D:
	var numbers: Array = stored as Array if stored is Array else []
	if numbers.size() != 4 or not numbers.all(func(one: Variant) -> bool: return one is float or one is int):
		return Transform3D(Basis.IDENTITY, Vector3.INF)
	return Transform3D(Basis(Vector3.UP, float(numbers[3])), Vector3(float(numbers[0]), float(numbers[1]), float(numbers[2])))
