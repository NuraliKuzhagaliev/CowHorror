class_name LightTalk
extends Node
## The far light answers (docs/CHAPTER1_ALIVE.md 3.6). Somebody blinks at it with whatever light they have; a second of nothing;
## it blinks back. It answers each of them once. When it has been quiet for a while it does it by itself, slowly, once for every
## person down here, Arman too. If nobody ever blinks it counts them all the same: somebody out there has seen them. Then, when they
## have said what they think of it and it has been quiet, once more: whoever counts them in this game gets one too many. Nobody says
## a word about that, nothing is heard and no head is turned to it.
##
## On a second evening (EveningCount) it is the first to blink: they come within sight of it, nobody has asked it anything, and it
## counts them.
##
## The host watches the lights and decides; every peer shows the blinks (FarLight). What it has done already goes on into the next
## level (`_done`), so it neither answers nor counts twice on one evening.

const NODE_NAME: String = "LightTalk"
## A blink is a light that has gone off and on, or on and off, within so many seconds, by somebody who faces it so nearly.
const WITHIN: float = 2.5
const FACING: float = 0.76
const FLIPS: int = 2
## It answers after so long, with so many blinks (seconds).
const ANSWERS_AFTER: float = 1.1
const ANSWERS: int = 2
## The words come so long after the last of its blinks.
const WORDS_AFTER: float = 0.5
## It begins to count after so long without a blink; when nobody has blinked at all, after so long of being looked at.
const COUNTS_AFTER: float = 3.5
## Somebody says first that it has answered: it counts so soon after that is begun, and waits for the words no longer than this.
const COUNTS_AFTER_WORDS: float = 2.0
const WAITS_FOR_WORDS: float = 4.0
const ANSWERED_LINE: String = "FL_ANSWERED"
const COUNTS_ANYWAY: float = 18.0
## On a second evening it begins so soon after they can see it.
const BLINKS_FIRST_AFTER: float = 1.6
## The one too many comes after so many quiet seconds, if nobody blinks meanwhile: they begin when the words about the count are
## over (each line, and how long it is read). When other talk leaves no room for any of them, so long after the count.
const ONE_TOO_MANY_AFTER: float = 3.0
const WORDS: Dictionary[String, float] = {"FL_ONE_EACH": 3.4, "FL_HM": 0.8}
const UNSAID_AFTER: float = 14.0
## How to do it is said once, after so long.
const HINT_AFTER: float = 3.0
const HINT: String = "FL_HINT"

enum Next { NOTHING, ANSWER, ANSWERED, COUNTED }

## What it has done this evening on this host: the peers it has answered, and whether it has counted.
static var _done: Dictionary[int, bool] = {}
static var _has_counted: bool = false
## How long nobody has blinked, and how long it could be seen (seconds).
static var _quiet: float = 0.0
static var _seen_for: float = 0.0
## How long until it blinks the once too often; 0: it is not due, or it has.
static var _one_too_many_in: float = 0.0

var light: FarLight
## It has met them on an evening before.
var blinks_first: bool = false

var _talk: Conversation
var _next: Next = Next.NOTHING
var _next_in: float = 0.0
var _to: int = 0
var _is_hinted: bool = false
var _clock: float = 0.0
## Of each peer: whether their light burnt last, and when it last changed.
var _burnt: Dictionary[int, bool] = {}
var _flips: Dictionary[int, PackedFloat32Array] = {}


static func create(level: Node, of_light: FarLight, talk: Conversation) -> LightTalk:
	var made: LightTalk = LightTalk.new()
	# Named before it is added: it has RPCs.
	made.name = NODE_NAME
	made.light = of_light
	made._talk = talk
	made.blinks_first = EveningCount.number() >= EveningCount.SECOND
	talk.said.connect(made._on_said)
	level.add_child(made)
	return made


## A new evening.
static func forget() -> void:
	_done.clear()
	_has_counted = false
	_quiet = 0.0
	_seen_for = 0.0
	_one_too_many_in = 0.0


static func has_counted() -> bool:
	return _has_counted


## Host, as long as it can be seen and there is time for it. `count`: how many people are down here; `left`: how many seconds until
## the picture changes (it does not begin to count when it could not end).
func tick(team: Array[Player], count: int, delta: float, left: float = INF) -> void:
	_clock += delta
	_seen_for += delta
	_quiet += delta
	_say_how(team)
	for player: Player in team:
		if _has_blinked(player):
			_blinked(player.get_multiplayer_authority())
	if _next != Next.NOTHING:
		_next_in -= delta
		if _next_in <= 0.0:
			_go_on(team)
		return
	if _one_too_many_in > 0.0:
		_one_too_many_in -= delta
		if _one_too_many_in <= 0.0:
			_blink(1, FarLight.SLOW, Next.NOTHING)
		return
	var waits: float = COUNTS_AFTER if not _done.is_empty() else COUNTS_ANYWAY
	var is_first: bool = blinks_first and _done.is_empty() and _seen_for >= BLINKS_FIRST_AFTER
	var lasts: float = (FarLight.SLOW.x + FarLight.SLOW.y) * count + WORDS_AFTER
	if not _has_counted and (_quiet >= waits or is_first) and lasts <= left:
		_has_counted = true
		_blink(count, FarLight.SLOW, Next.COUNTED)


func _say_how(team: Array[Player]) -> void:
	if _is_hinted or _seen_for < HINT_AFTER:
		return
	_is_hinted = true
	if _done.is_empty() and not _has_counted:
		for player: Player in team:
			var peer: int = player.get_multiplayer_authority()
			if peer == multiplayer.get_unique_id() or multiplayer.get_peers().has(peer):
				_apply_hint.rpc_id(peer)


## Whether this player's light has just gone off and on (or on and off) while they look that way.
func _has_blinked(player: Player) -> bool:
	var peer: int = player.get_multiplayer_authority()
	var burns: bool = RoadEvents.has_light(player)
	if not _burnt.has(peer):
		_burnt[peer] = burns
	if burns == _burnt[peer]:
		return false
	_burnt[peer] = burns
	var eye: Transform3D = player.view_transform()
	var way: Vector3 = light.way_from(eye.origin)
	var looks: Vector2 = Vector2(-eye.basis.z.x, -eye.basis.z.z).normalized()
	if looks.dot(Vector2(way.x, way.z).normalized()) < FACING:
		_flips.erase(peer)
		return false
	var before: PackedFloat32Array = _flips.get(peer, PackedFloat32Array())
	before.append(_clock)
	while before[0] < _clock - WITHIN:
		before.remove_at(0)
	_flips[peer] = before
	if before.size() < FLIPS:
		return false
	_flips.erase(peer)
	return true


func _blinked(peer: int) -> void:
	_quiet = 0.0
	# Not to be taken for an answer.
	if _one_too_many_in > 0.0:
		_one_too_many_in = ONE_TOO_MANY_AFTER
	if _done.has(peer) or _next != Next.NOTHING:
		return
	_to = peer
	_next = Next.ANSWER
	_next_in = ANSWERS_AFTER


func _go_on(team: Array[Player]) -> void:
	_quiet = 0.0
	match _next:
		Next.ANSWER:
			_done[_to] = true
			_blink(ANSWERS, FarLight.QUICK, Next.ANSWERED)
		Next.ANSWERED:
			_next = Next.NOTHING
			# Said once: the others see it for themselves.
			if _done.size() == 1:
				_quiet = -WAITS_FOR_WORDS
				_talk.put_in(ChapterOneTalks.about_the_light(ChapterOneTalks.IT_ANSWERED, _tag_of(_to, team)))
		Next.COUNTED:
			_next = Next.NOTHING
			_one_too_many_in = UNSAID_AFTER
			var who: Player = team.pick_random() if not team.is_empty() else null
			_talk.put_in(ChapterOneTalks.about_the_light(ChapterOneTalks.ONE_FOR_EACH, Conversation.tag_of(who) if who != null else "TIM"))


func _on_said(line: String) -> void:
	if line.begins_with(ANSWERED_LINE):
		_quiet = COUNTS_AFTER - COUNTS_AFTER_WORDS
	for key: String in WORDS:
		if _one_too_many_in > 0.0 and line.begins_with(key):
			_one_too_many_in = WORDS[key] + ONE_TOO_MANY_AFTER


static func _tag_of(peer: int, team: Array[Player]) -> String:
	for player: Player in team:
		if player.get_multiplayer_authority() == peer:
			return Conversation.tag_of(player)
	return "TIM"


func _blink(times: int, beat: Vector2, then: Next) -> void:
	_apply_blink.rpc(times, beat == FarLight.SLOW)
	_next = then
	_next_in = (beat.x + beat.y) * times + WORDS_AFTER


@rpc("authority", "call_local", "reliable")
func _apply_blink(times: int, is_slow: bool) -> void:
	light.blink(times, FarLight.SLOW if is_slow else FarLight.QUICK)


@rpc("authority", "call_local", "reliable")
func _apply_hint() -> void:
	for player: Player in Graybox.players(get_tree()):
		if player.is_multiplayer_authority() and player.multiplayer == multiplayer:
			player.message_requested.emit(tr(HINT).format({"torch": ControlBindings.label_of(&"flashlight")}))
