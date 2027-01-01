class_name BenchHush
extends Node
## Past the two on the bench they ride quietly: Arman says so once, puts his hand over his mug and answers no bell. Nobody
## has to be slow for it. Whoever rings all the same makes both heads turn after them. The host decides, every peer sees it.

enum Step { BEFORE, QUIET, OVER }

## He says it so far before the bench, just before the two are heard (BenchCouple.HEARD_FROM), and it is over when the last of them is so far past it (metres of the way), or after
## so long (seconds): nobody who stays behind keeps his hand on the mug.
const FROM: float = 92.0
const PAST: float = 16.0
## The game with the mug stands still only from here: it is short as it is.
const MUG_FROM: float = 46.0
const AT_MOST: float = 30.0
## A bell is heard by them this far, and so long they look after whoever rang (metres, seconds).
const HEARD: float = 45.0
const LOOKS_FOR: float = 6.0

var step: Step = Step.BEFORE
## Host: how often somebody rang there.
var rung: int = 0

var _couple: BenchCouple
var _friend: RoadFriend
var _bell: ArmanBell
var _mug: MugGame
var _talk: Conversation
var _since: float = 0.0
var _is_mug_still: bool = false


static func create(level: Node, couple: BenchCouple, friend: RoadFriend, bell: ArmanBell, mug: MugGame, talk: Conversation) -> BenchHush:
	var made: BenchHush = BenchHush.new()
	# Named before it is added: it has RPCs.
	made.name = "BenchHush"
	made._couple = couple
	made._friend = friend
	made._bell = bell
	made._mug = mug
	made._talk = talk
	level.add_child(made)
	bell.rung.connect(func(peer: int, _voice: BikeBell.Voice) -> void: made.noise(peer))
	if mug != null:
		mug.rang.connect(made.noise)
	return made


## Host: nobody of them rings or plays now.
func is_quiet() -> bool:
	return step == Step.QUIET


## Host, every step of the first ride.
func tick(team: Array[Player], delta: float) -> void:
	if step == Step.OVER:
		return
	var bench: float = _couple.global_position.z
	var first: float = _friend.global_position.z
	var last: float = first
	for player: Player in team:
		first = minf(first, player.global_position.z)
		last = maxf(last, player.global_position.z)
	if step == Step.BEFORE:
		# They ride towards smaller z.
		if first - bench > FROM:
			return
		step = Step.QUIET
		_since = 0.0
		_talk.put_in(ChapterOneTalks.BENCH_HUSH)
		_bell.answers = false
		return
	_since += delta
	if _mug != null and not _is_mug_still and first - bench <= MUG_FROM:
		_is_mug_still = true
		_mug.keep_quiet(true)
	if bench - last >= PAST or _since >= AT_MOST:
		stop()


## Host: the evening goes on as before (the picture is cut, or they are past).
func stop() -> void:
	if step == Step.QUIET:
		_bell.answers = true
		if _is_mug_still:
			_is_mug_still = false
			_mug.keep_quiet(false)
	step = Step.OVER


## Host: this one was loud: a bell, or the mug that was hung on somebody.
func noise(peer: int) -> void:
	if step != Step.QUIET or not multiplayer.is_server():
		return
	var who: Player = _player(peer)
	if who != null and who.global_position.distance_to(_couple.global_position) <= HEARD:
		rung += 1
		_apply_turn.rpc(peer)


@rpc("authority", "call_local", "reliable")
func _apply_turn(peer: int) -> void:
	var who: Player = _player(peer)
	if who != null:
		_couple.look_after(who, LOOKS_FOR)


func _player(peer: int) -> Player:
	for player: Player in Graybox.players(get_tree()):
		if player.multiplayer == multiplayer and player.get_multiplayer_authority() == peer:
			return player
	return null
