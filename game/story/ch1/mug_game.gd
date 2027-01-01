class_name MugGame
extends Node
## Arman's mug: whoever has it is it; don't want it, hang it on somebody else (docs/CHAPTER1_ALIVE.md 3.3, the rough trial).
## It hangs on the handlebar of a player or of Arman, never of a bike: the bikes change at every cut.
##  - by the river: tag in the saddle; Shift stands up on the pedals, the left button hangs it on a rider beside one;
##  - at the cut to the night it is hung on whoever is nearest to him, in the middle of his sentence;
##  - before the station he listens with his back to them, and they come up softly to hang it on him;
##  - on the old road he is behind them: tick, tick, silence, and it is on their handlebar.
## By the river it is counted who hung it how often, and whoever did it most has won: a card says so, and no more comes of it.
## What it is, what to do with it and who has it is said on cards (HudNotice), in the notebook and by the sign on the HUD (MugSign).
## Nobody is ever stopped by it: whoever does not play is left alone, and the ride goes on at the same speed.
## The host holds one state and decides; every peer draws the mug where that says it is.

## The whole game: false leaves the chapter as it was without it.
const MUG_GAME: bool = true

## CARRIED: it only hangs there. TAG: by the river. LISTENING: the last of the road to the station. BEHIND: the old road.
enum Stage { CARRIED, TAG, LISTENING, BEHIND }
## What Arman does in the tag.
enum Mood { REST, HUNT, TRICK, FLEE, OFFER, TAKE }
## What he does where he listens, and on the old road.
enum Ear { RIDES, GOES_ON, LISTENS, HEARD, ROLLS }
enum Creep { COMES, TICKS, SILENT, POUNCES }

const ARMAN: int = 0
const NOBODY: int = -1

## So near two bikes are when it goes from one handlebar to the other (metres), and how much further apart the host may see
## them, whose picture of a guest is a little old.
const REACH: float = 1.9
const REACH_LATE: float = 1.3
## Whoever has got it cannot give it back to the same one for so long (seconds). A request is answered no more often than this.
const LOCK: float = 2.0
const ASK_EVERY: float = 0.2
## Riding faster than this it is heard (m/s): softly pedalled it is silent. The cow hears a bike from the same speed on.
const QUIET: float = FieldHunt.QUIET

## The tag begins at this metre of his way and ends so far before the cut, where he takes it to himself.
const TAG_FROM: float = 7.0
const TAG_ENDS_BEFORE: float = 40.0
## A rider this fast stands on the pedals, that is, plays (m/s); so long after that, or after they had last reached for
## somebody, they are not playing any more (seconds). He offers himself then, or after so long with it anyway.
const PLAYS_FROM: float = 7.3
const PLAYS_FOR: float = 5.0
const HAD_AT_MOST: float = 24.0
## With the clink he is off: so long he has the legs for it (seconds).
const OFF_FOR: float = 2.6
## He holds still for so long, then takes it himself; and does so from where he is after so long.
const OFFERS_FOR: float = 5.0
const TAKES_WITHIN: float = 3.0
## He hunts somebody no longer than this, then he rests. The first time that he has not got them after so long, he cheats:
## so long he waits for them to look at their tyre, so far behind them, and then he bursts forward.
const HUNTS_AT_MOST: float = 14.0
const RESTS_FOR: float = 5.0
## Before every hunt he falls back this far behind them for so long (metres, seconds): whoever wants to flee has a start.
const START_BEHIND: float = 6.0
const START_FOR: float = 2.4
const TRICK_AFTER: float = 5.5
const TRICK_WAITS: float = 2.2
const TRICK_BEHIND: float = 3.6
## In the last of it he hunts nobody: hung on them now he would have to take it back at once (metres).
const LAST_HUNT: float = 16.0
## The one calm stretch of it lasts as long as they talk, at the most this long (seconds).
const BREATH_AT_MOST: float = 15.0
## Somebody this far behind him has to come first (metres): no tag without them.
const LOST: float = 24.0

## He begins to listen so far before the end of the night road, and stands so far before it. Everybody has so long to get
## slow (seconds).
const QUIET_FROM: float = 45.0
const STANDS_AT: float = 20.0
const GRACE: float = 3.2
const GRACE_AGAIN: float = 2.0
## He hears a wheel that is this near (metres). Somebody else's bell or voice holds his ear for so long (seconds).
const HEARS: float = 34.0
const BAITED: float = 3.5
## Heard: he looks at them for so long, then rolls on so far, but never nearer to the end than this.
const LOOKS: float = 0.9
const ROLLS: float = 6.0
const LAST_STAND: float = 5.0
const NIGHT_TOP: float = 8.0
## At the most so long he listens; whoever is this near to the end has not come to play.
const LISTENS_AT_MOST: float = 25.0
const HEARD_SAID_EVERY: float = 6.0

## On the old road: the places where it may happen (shares of his way), how fast he comes after them, how far behind he
## stays while it ticks, how often it does, and the silence before he is there.
const PLACES: Array[float] = [0.42, 0.55, 0.68]
const CREEP_TOP: float = 13.0
const CREEPS_AT: float = 6.0
const TICKS: int = 3
const TICK_EVERY: float = 0.65
const SILENT_FOR: float = 0.9
const POUNCES_AT_MOST: float = 3.0

## The mug on a handlebar (the steering part's own space), on a player's belt, in metres.
const ON_BAR: Vector3 = Vector3(-0.36, 0.25, 0.07)
const ON_BELT: Vector3 = Vector3(0.2, 0.95, 0.05)
## Where his palm lies over it (metres above the knot).
const HAND_OVER: Vector3 = Vector3(0.0, 0.03, 0.0)
## At his wrist over the edge of the bridge it swings as on a bike at this speed (m/s).
const HANGS_LIKE: float = 3.4

## What the cards say: when the tag begins; to whoever has got it, and to the others when a player has; at its end; the same at
## night, where he listens. Each once for each player.
const CARD_RULE: String = "MUG_CARD_RULE"
const CARD_MINE: String = "MUG_CARD_MINE"
const CARD_THEIRS: String = "MUG_CARD_THEIRS"
const CARD_WON: String = "MUG_CARD_WON"
const CARD_LOST: String = "MUG_CARD_LOST"
const CARD_DRAW: String = "MUG_CARD_DRAW"
const CARD_OVER: String = "MUG_CARD_OVER"
const CARD_NIGHT: String = "MUG_CARD_NIGHT"
const CARD_NIGHT_THEIRS: String = "MUG_CARD_NIGHT_THEIRS"
const CARD_BACK: String = "MUG_CARD_BACK"
## Its page in the notebook, and the line of each who played under it.
const PAGE_ID: String = "mug"
const PAGE_TITLE: String = "MUG_NOTE_TITLE"
const PAGE_TEXT: String = "MUG_NOTE_TEXT"
const PAGE_LINE: String = "MUG_NOTE_LINE"
const ARMAN_NAME: String = "C1_SPK_ARMAN"

## The game of the level that stands, for the HUD; null without one.
static var current: MugGame

## Every peer: who has it (a peer id, or ARMAN) and what goes on.
signal hung(from: int, to: int)
## Host: it was hung on somebody, and heard; whose doing it was.
signal rang(peer: int)
var holder: int = ARMAN
var stage: Stage = Stage.CARRIED
var look: MugLook
var badge: MugBadge
## Host: how often each (a peer id, or ARMAN) has hung it on somebody by the river, and how often it was hung on them.
var gave: Dictionary[int, int] = {}
var got: Dictionary[int, int] = {}

## Host: whether the tag may begin now (the story: nobody speaks, no other key is being shown).
var may_begin: Callable = func() -> bool: return true
## Whether the team's talk goes on now (it stands still while they pass the two on the bench).
var may_speak: Callable = func() -> bool: return true

var _talk: Conversation
var _friend: RoadFriend
var _tag: TagRider = TagRider.new()
var _mood: Mood = Mood.REST
var _mood_for: float = 0.0
var _ear: Ear = Ear.RIDES
var _creep: Creep = Creep.COMES
var _step_for: float = 0.0
## Host: who gave it last, and for how long they cannot get it back.
var _giver: int = NOBODY
var _lock_left: float = 0.0
## Every peer: from whom it came last, and for how long they cannot be given it back.
var _came_from: int = NOBODY
var _back_left: float = 0.0
var _had_for: float = 0.0
## Host: whom he hunts; since when each player has not played, and who is left alone.
var _hunted: int = NOBODY
var _hunted_for: float = 0.0
var _idle: Dictionary[int, float] = {}
var _left_alone: Dictionary[int, bool] = {}
var _asked_at: Dictionary[int, int] = {}
var _has_tricked: bool = false
var _is_give_said: bool = false
var _has_breathed: bool = false
var _is_breathing: bool = false
var _is_covered: bool = false
var _mood_before: Mood = Mood.REST
var _told: Dictionary[String, bool] = {}
## Host, at night: when he began to listen, until when nobody is heard, whose sound holds his ear and until when.
var _listened: float = 0.0
var _grace: float = 0.0
var _stand_at: float = 0.0
var _baited: float = 0.0
var _said_heard: float = 0.0
var _ticks: int = 0
var _place: float = 0.0
var _has_pounced: bool = false
## Numbers of the evening (the bots read them): what happened, and at which second of its stage.
var diary: Array[String] = []
var _clock: float = 0.0
## Host: past the two on the bench nobody plays (BenchHush).
var _keeps_quiet: bool = false


static func create(level: Node, friend: RoadFriend, talk: Conversation = null) -> MugGame:
	var game: MugGame = MugGame.new()
	game.name = "MugGame"
	game._talk = talk
	game._friend = friend
	game.look = MugLook.new()
	game.look.name = "Mug"
	game.badge = MugBadge.new()
	game.badge.name = "Badge"
	game.add_child(game.badge)
	level.add_child(game.look)
	level.add_child(game)
	return game


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


func _ready() -> void:
	multiplayer.peer_connected.connect(_send_state)
	if NoiseSystem.current != null:
		NoiseSystem.current.noise_made.connect(_on_noise)


func _send_state(peer: int) -> void:
	if multiplayer.is_server():
		_apply.rpc_id(peer, holder, stage, false)
		if stage == Stage.TAG:
			_card(peer, CARD_RULE, {"key": BikeDash.KEY})
		if look.is_hushed:
			_apply_hush.rpc_id(peer, true)


# ---- every peer -------------------------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply(next: int, now: int, rings: bool) -> void:
	var before: int = holder
	holder = next
	stage = clampi(now, 0, Stage.size() - 1) as Stage
	_place_it()
	for node: Node in get_tree().get_nodes_in_group(&"vehicles"):
		var bike: Vehicle = node as Vehicle
		if bike != null and bike.kind == Vehicle.Kind.BIKE and bike.multiplayer == multiplayer:
			bike.is_playing = stage in [Stage.TAG, Stage.LISTENING]
	if rings:
		look.ring_out()
		var bike: Vehicle = _bike_of(holder) if holder != ARMAN else null
		if bike != null:
			bike.wobble()
	if before != holder:
		_came_from = before
		_back_left = LOCK
		hung.emit(before, holder)


@rpc("authority", "call_local", "reliable")
func _apply_hush(on: bool) -> void:
	look.is_hushed = on


@rpc("authority", "call_local", "reliable")
func _apply_tick() -> void:
	look.tick()


@rpc("authority", "call_local", "reliable")
func _apply_card(text_key: String, actions: Dictionary, codes: Dictionary) -> void:
	if Notebook.current == null or text_key.length() > 64:
		return
	# The keys are this player's own.
	var said: Dictionary = codes.duplicate()
	for code: String in actions:
		if InputMap.has_action(actions[code]):
			said[code] = key_name(actions[code])
	Notebook.current.hint_given.emit(text_key, said)


## The key of an action in words: whoever plays their first game does not know which button "Mouse 1" is.
static func key_name(action: StringName) -> String:
	var button: InputEventMouseButton = ControlBindings.key_event(action) as InputEventMouseButton
	if button != null and button.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		return TranslationServer.translate(&"MUG_KEY_LEFT" if button.button_index == MOUSE_BUTTON_LEFT else &"MUG_KEY_RIGHT")
	return ControlBindings.label_of(action)


## Where it hangs now: on his bike, on their handlebar, on foot at their belt.
func _place_it() -> void:
	look.at = ON_BAR
	_cover_it()
	if holder == ARMAN and is_instance_valid(_friend.mug_hook):
		look.at = Vector3.ZERO
		look.anchor = _friend.mug_hook
		# It swings over the water and is heard.
		look.pace = HANGS_LIKE
		return
	if holder == ARMAN:
		var bike: HeroBike = _friend.shown_bike()
		look.anchor = bike.find_child("Front", true, false) as Node3D if bike != null else null
		look.pace = _friend.pace() if _friend.is_riding else 0.0
		return
	var ridden: Vehicle = _bike_of(holder)
	if ridden != null:
		look.anchor = ridden.handlebar()
		look.pace = ridden.speed
		return
	look.anchor = _player(holder)
	look.at = ON_BELT
	look.pace = 0.0


## Every peer: his own hand lies on it while it has to be still.
func _cover_it() -> void:
	var covers: bool = look.is_hushed and holder == ARMAN and _friend.is_riding and stage in [Stage.CARRIED, Stage.TAG]
	if covers:
		_friend.reach = look.global_position + HAND_OVER
		_friend.reach_side = PoseTargets.LEFT
	elif _is_covered:
		_friend.reach = Vector3.INF
	_is_covered = covers


func _process(delta: float) -> void:
	_place_it()
	_back_left = maxf(_back_left - delta, 0.0)
	badge.show_it(holder == multiplayer.get_unique_id() and _bike_of(holder) != null, look.swing(), delta, stage in [Stage.TAG, Stage.LISTENING])


## Everybody alive in this session.
func _team() -> Array[Player]:
	return Graybox.players(get_tree()).filter(func(player: Player) -> bool: return player.multiplayer == multiplayer)


func _bike_of(peer: int) -> Vehicle:
	for node: Node in get_tree().get_nodes_in_group(&"vehicles"):
		var bike: Vehicle = node as Vehicle
		if bike != null and bike.multiplayer == multiplayer and bike.carries(peer):
			return bike
	return null


func _player(peer: int) -> Player:
	for player: Player in _team():
		if player.get_multiplayer_authority() == peer:
			return player
	return null


## The left button in the saddle of whoever has it: it is hung on the nearest rider in reach, and nothing is thrown.
func _unhandled_input(event: InputEvent) -> void:
	if not (event.is_action_pressed(Inventory.THROW_ACTION) or event.is_action_pressed(&"use_item")) or holder != multiplayer.get_unique_id():
		return
	if stage not in [Stage.TAG, Stage.LISTENING] or NotebookPanel.blocks_interaction():
		return
	press()


## The holder's peer: they reach out.
func press() -> void:
	var me: Player = _player(multiplayer.get_unique_id())
	if me == null or _bike_of(holder) == null:
		return
	me.inventory.take_press()
	var whom: int = in_reach(me)
	if whom == NOBODY:
		look.rattle()
	if multiplayer.is_server():
		_ask(multiplayer.get_unique_id(), whom)
	else:
		_request_hang.rpc_id(1, whom)


## The nearest rider this one could hang it on now; NOBODY.
func in_reach(me: Player) -> int:
	var best: int = NOBODY
	var nearest: float = REACH
	if _friend.is_riding and _flat(_friend.global_position, me.global_position) <= nearest:
		nearest = _flat(_friend.global_position, me.global_position)
		best = ARMAN
	for player: Player in _team():
		var far: float = _flat(player.global_position, me.global_position)
		if player != me and far <= nearest and _bike_of(player.get_multiplayer_authority()) != null:
			nearest = far
			best = player.get_multiplayer_authority()
	return best


## For the HUD: who is so near that a press would hang it on them, or NOBODY.
func offers() -> int:
	var me: Player = _player(multiplayer.get_unique_id())
	if me == null or holder != multiplayer.get_unique_id() or stage not in [Stage.TAG, Stage.LISTENING] or _bike_of(holder) == null:
		return NOBODY
	return in_reach(me)


## For the HUD: whoever has just hung it on them does not get it back yet.
func is_too_soon(whom: int) -> bool:
	return whom == _came_from and _back_left > 0.0


## For the HUD: whether whoever has it here can be heard now.
func clinks() -> bool:
	var bike: Vehicle = _bike_of(holder)
	return bike != null and absf(bike.speed) > QUIET


## The name of whoever has it, as a key.
func name_key(peer: int) -> String:
	if peer == ARMAN:
		return ARMAN_NAME
	var player: Player = _player(peer)
	return PlayerRegistry.CHARACTERS[player.character] if player != null else ""


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# ---- the host: who has it ---------------------------------------------------------------------------------------------

@rpc("any_peer", "call_remote", "reliable")
func _request_hang(whom: int) -> void:
	if multiplayer.is_server():
		_ask(multiplayer.get_remote_sender_id(), whom)


## Somebody wants to hang it on `whom` (NOBODY: they only reached out: they play). Checked against what the host sees.
func _ask(peer: int, whom: int) -> void:
	var now: int = GameClock.msec()
	if peer != holder or stage not in [Stage.TAG, Stage.LISTENING] or now - int(_asked_at.get(peer, -100000)) < int(ASK_EVERY * 1000.0):
		return
	_asked_at[peer] = now
	_played(peer)
	var me: Player = _player(peer)
	if whom == NOBODY or me == null or _bike_of(peer) == null or whom == _giver and _lock_left > 0.0:
		return
	var at: Vector3 = _friend.global_position
	if whom == ARMAN:
		if not _friend.is_riding:
			return
	else:
		var other: Player = _player(whom)
		if other == null or whom == peer or _bike_of(whom) == null:
			return
		at = other.global_position
	if _flat(at, me.global_position) <= REACH + (0.1 if peer == multiplayer.get_unique_id() else REACH_LATE):
		if stage == Stage.TAG:
			_count(peer, whom)
		_give(whom)


func _give(to: int, rings: bool = true, now: Stage = stage) -> void:
	_note("%s -> %s" % [_name_of(holder), _name_of(to)])
	_giver = holder
	_mood_before = _mood
	_lock_left = LOCK
	_had_for = 0.0
	_apply.rpc(to, now, rings)
	if rings:
		rang.emit(_giver)
	if now == Stage.TAG:
		_after_a_hang(to)
	elif now == Stage.LISTENING and to == ARMAN:
		_end_of_the_listening()


func _count(from: int, to: int) -> void:
	gave[from] = gave.get(from, 0) + 1
	got[to] = got.get(to, 0) + 1


func _to_stage(next: Stage) -> void:
	if next != stage:
		_apply.rpc(holder, next, false)


func _hush(on: bool) -> void:
	if on != look.is_hushed:
		_apply_hush.rpc(on)


## Host: past the two on the bench he keeps his hand on it, and nobody is hunted. The game stands still, not over.
func keep_quiet(on: bool) -> void:
	_keeps_quiet = on
	_hush(on)


## Host: a card on the screen of one player, once. `actions`: the keys it names, each by what it does.
func _card(peer: int, text_key: String, actions: Dictionary = {}, codes: Dictionary = {}) -> void:
	var once: String = "%s%d" % [text_key, peer]
	if _told.has(once):
		return
	_told[once] = true
	if peer == multiplayer.get_unique_id():
		_apply_card(text_key, actions, codes)
	elif multiplayer.get_peers().has(peer):
		_apply_card.rpc_id(peer, text_key, actions, codes)


func _card_for_all(text_key: String, actions: Dictionary = {}, codes: Dictionary = {}) -> void:
	for player: Player in _team():
		_card(player.get_multiplayer_authority(), text_key, actions, codes)


## Host: whoever has it is told what to do with it, and everybody else who it is.
func _tell_who_has_it(mine: String, theirs: String) -> void:
	if holder == ARMAN:
		return
	var keys: Dictionary = {"key": Inventory.THROW_ACTION, "soft": &"crouch"}
	for player: Player in _team():
		var peer: int = player.get_multiplayer_authority()
		_card(peer, mine if peer == holder else theirs, keys, {"who": name_key(holder)})


## Host: the page of the game in the notebook, with what each has done in it.
func _write_page() -> void:
	if Notebook.current == null:
		return
	var lines: Array[Dictionary] = []
	for peer: int in gave:
		if name_key(peer) != "":
			lines.append({"text": PAGE_LINE, "codes": {"who": name_key(peer), "count": gave[peer]}})
	Notebook.current.set_page(PAGE_ID, PAGE_TITLE, PAGE_TEXT, {}, lines)


## Host: the tag is over. Whoever hung it most often has won; where no player hung it there was no game to win.
func _tell_who_won() -> void:
	_write_page()
	var is_played: bool = _team().any(func(player: Player) -> bool: return gave.get(player.get_multiplayer_authority(), 0) > 0)
	if not is_played:
		_card_for_all(CARD_OVER)
		return
	var winner: int = winner_of(gave)
	for player: Player in _team():
		var peer: int = player.get_multiplayer_authority()
		var words: String = CARD_DRAW if winner == NOBODY else CARD_WON if winner == peer else CARD_LOST
		_card(peer, words, {}, {"who": name_key(winner) if winner != NOBODY else "", "gave": gave.get(peer, 0), "got": got.get(peer, 0)})


## Whoever has the most of them; NOBODY when two have as many.
static func winner_of(counts: Dictionary[int, int]) -> int:
	var most: int = counts.values().max() if not counts.is_empty() else 0
	var best: Array[int] = []
	best.assign(counts.keys().filter(func(peer: int) -> bool: return counts[peer] == most))
	return best[0] if best.size() == 1 else NOBODY


func _note(what: String) -> void:
	diary.append("%s %.1f %s" % [Stage.find_key(stage), _clock, what])
	if OS.is_debug_build():
		print("MUG %s" % diary[-1])


static func _name_of(peer: int) -> String:
	return "Arman" if peer == ARMAN else "player %d" % peer


## Host, every tick of the story, before he is moved.
func tick(delta: float) -> void:
	_clock += delta
	_lock_left = maxf(_lock_left - delta, 0.0)
	_had_for += delta
	_said_heard = maxf(_said_heard - delta, 0.0)
	_baited = maxf(_baited - delta, 0.0)
	for peer: int in _idle:
		_idle[peer] += delta
	if holder != ARMAN and (_player(holder) == null or _player(holder).is_dead):
		# Whoever dies or leaves gives it to him.
		_give(ARMAN, false)


## Host: once in the tag he rides beside them for a while, his mug in peace, and they talk as they always did.
func _take_a_breath() -> void:
	if _has_breathed:
		return
	_has_breathed = true
	_is_breathing = true
	_mood_for = 0.0
	_note("a breath")
	if _talk != null:
		_talk.add(ChapterOneTalks.BREATHER)


## Host: a line of his, if nobody is speaking; `at_once`: right after what is being said.
func _say(beats: Array, at_once: bool = false) -> bool:
	if _talk == null:
		return true
	if _talk.is_over():
		_talk.play(beats, _friend.global_position)
		return true
	if at_once:
		_talk.put_in(beats)
	return at_once


# ---- riders -----------------------------------------------------------------------------------------------------------

## A rider as `TagRider` sees them: metres along his way, to the right of it, and their speed along it.
func _seen(player: Player, way: PackedVector3Array) -> Vector3:
	var along: float = RideLead.progress(way, player.global_position)
	var heading: Vector3 = PathWalker.heading_at(way, along)
	var bike: Vehicle = _bike_of(player.get_multiplayer_authority())
	var side: float = (player.global_position - PathWalker.point_at(way, along)).dot(heading.cross(Vector3.UP))
	return Vector3(along, side, bike.speed * (-bike.global_basis.z).dot(heading) if bike != null else 0.0)


func _his() -> Vector3:
	return Vector3(_friend.distance, _friend.aside(), _friend.speed)


func _riders(team: Array[Player]) -> Array[Player]:
	return team.filter(func(player: Player) -> bool:
		return not player.is_dead and _bike_of(player.get_multiplayer_authority()) != null)


func _drive() -> void:
	_friend.speed = _tag.speed
	_friend.steers_to = _tag.side
	_friend.steer_speed = _tag.side_speed


## He rides as the story lets him again.
func _let_go() -> void:
	_friend.steers_to = NAN


func _played(peer: int) -> void:
	_idle[peer] = 0.0
	_left_alone.erase(peer)


# ---- by the river -----------------------------------------------------------------------------------------------------

## Host, every tick of the ride by the river. True: he plays, and the story does not move him now.
func play_by_the_river(team: Array[Player], way: PackedVector3Array, cut_at: float, delta: float) -> bool:
	if stage == Stage.CARRIED and _friend.distance >= TAG_FROM and _friend.distance < cut_at - TAG_ENDS_BEFORE and not _has_begun() and may_begin.call():
		_clock = 0.0
		_note("begins")
		_to_stage(Stage.TAG)
		_to_mood(Mood.REST)
		_mood_for = RESTS_FOR
		_say(ChapterOneTalks.MUG_RULE)
		_card_for_all(CARD_RULE, {"key": BikeDash.KEY})
		_write_page()
	if stage != Stage.TAG:
		_let_go()
		return false
	var riders: Array[Player] = _riders(team)
	for rider: Player in riders:
		if _seen(rider, way).z >= PLAYS_FROM:
			_played(rider.get_multiplayer_authority())
	var is_over: bool = _friend.distance >= cut_at - TAG_ENDS_BEFORE
	if _keeps_quiet and not is_over:
		_had_for -= delta
		_idle[holder] = 0.0
		_tag.speed = _friend.speed
		_let_go()
		return false
	if is_over and holder == ARMAN:
		_note("ends")
		_tell_who_won()
		_to_stage(Stage.CARRIED)
		_let_go()
		return false
	var rear: float = riders.reduce(func(least: float, player: Player) -> float: return minf(least, _seen(player, way).x), INF)
	if riders.is_empty() or _friend.distance - rear > LOST:
		_tag.speed = _friend.speed
		_let_go()
		return false
	if _tag.speed <= 0.0:
		_tag.reset(_friend.speed)
	_mood_for += delta
	var plays: bool = false
	if holder != ARMAN:
		plays = _with_it(riders, way, is_over, delta)
	elif _friend.distance < cut_at - TAG_ENDS_BEFORE - LAST_HUNT:
		plays = _without_it(riders, way, delta)
	if plays:
		_drive()
	else:
		_tag.speed = _friend.speed
		_let_go()
	return plays


func _has_begun() -> bool:
	return diary.any(func(line: String) -> bool: return line.ends_with("begins"))


func _to_mood(next: Mood) -> void:
	_mood = next
	_mood_for = 0.0


## He has it: he rests a moment beside them, then he goes after whoever is nearest.
func _without_it(riders: Array[Player], way: PackedVector3Array, delta: float) -> bool:
	var his: Vector3 = _his()
	if _mood not in [Mood.REST, Mood.HUNT, Mood.TRICK]:
		_to_mood(Mood.REST)
	if _is_breathing:
		if not may_speak.call():
			_mood_for -= delta
		_is_breathing = _mood_for < BREATH_AT_MOST and (_talk == null or not _talk.is_over())
		if not _is_breathing and _talk != null:
			# What was not said by then is not said: they play again.
			_talk.stop()
		return false
	if _mood == Mood.REST:
		var whom: Player = _whom_to_hunt(riders)
		if _mood_for < RESTS_FOR or whom == null:
			return false
		_hunted = whom.get_multiplayer_authority()
		_hunted_for = 0.0
		_tag.reset(_friend.speed)
		_to_mood(Mood.HUNT)
	var prey: Player = _player(_hunted)
	if prey == null or not riders.has(prey):
		_to_mood(Mood.REST)
		return false
	var there: Vector3 = _seen(prey, way)
	_hunted_for += delta
	if _mood == Mood.TRICK:
		if _mood_for < TRICK_WAITS:
			_tag.hunt(his, there - Vector3(TRICK_BEHIND, 0.0, 0.0), delta)
		elif _tag.hunt(his, there, delta, true):
			_note("the trick worked")
			_count(ARMAN, _hunted)
			_give(_hunted)
			_say(ChapterOneTalks.MUG_GOTCHA, true)
		elif _mood_for > HUNTS_AT_MOST:
			_to_mood(Mood.REST)
		return true
	if _hunted_for < START_FOR:
		_tag.hunt(his, there - Vector3(START_BEHIND, 0.0, 0.0), delta)
		return true
	if _tag.hunt(his, there, delta) and not (_hunted == _giver and _lock_left > 0.0):
		_note("caught them after %.1f" % _hunted_for)
		_count(ARMAN, _hunted)
		_give(_hunted)
	elif not _has_tricked and _hunted_for >= TRICK_AFTER and _say(ChapterOneTalks.MUG_TRICK):
		_has_tricked = true
		_note("your tire's flat")
		_to_mood(Mood.TRICK)
	elif _hunted_for >= HUNTS_AT_MOST:
		_note("they got away")
		_to_mood(Mood.REST)
	return true


## The nearest one who plays, or whom he has not tried yet.
func _whom_to_hunt(riders: Array[Player]) -> Player:
	var best: Player = null
	for player: Player in riders:
		if _left_alone.has(player.get_multiplayer_authority()):
			continue
		if best == null or player.global_position.distance_squared_to(_friend.global_position) < best.global_position.distance_squared_to(_friend.global_position):
			best = player
	return best


func _after_a_hang(to: int) -> void:
	if to == ARMAN:
		# He gives them their start; after the first time they get their breath back together.
		_to_mood(Mood.REST)
		_mood_for = RESTS_FOR
		if _mood_before in [Mood.FLEE, Mood.OFFER]:
			_take_a_breath()
		return
	_tag.reset(_friend.speed)
	_to_mood(Mood.FLEE)
	_idle[to] = 0.0
	if not _is_give_said:
		_is_give_said = _say(ChapterOneTalks.MUG_GIVE)
	_tell_who_has_it(CARD_MINE, CARD_THEIRS)


## A player has it: he keeps away from them, until they do not want to play.
func _with_it(riders: Array[Player], way: PackedVector3Array, is_over: bool, delta: float) -> bool:
	var it: Player = _player(holder)
	if not riders.has(it):
		# They got off: he waits as ever, and has it back when they are long about it.
		if _had_for > OFFERS_FOR + PLAYS_FOR:
			_give(ARMAN)
		return false
	var his: Vector3 = _his()
	var there: Vector3 = _seen(it, way)
	if is_over and _mood != Mood.TAKE:
		_to_mood(Mood.TAKE)
	match _mood:
		Mood.OFFER:
			_tag.offer(his, there, delta)
			if _mood_for >= OFFERS_FOR:
				_to_mood(Mood.TAKE)
		Mood.TAKE:
			_tag.offer(his, there, delta, 0.0)
			if _flat(_friend.global_position, it.global_position) <= REACH or _mood_for >= TAKES_WITHIN:
				if _idle.get(holder, 0.0) > PLAYS_FOR:
					_left_alone[holder] = true
				_note("takes it back")
				_give(ARMAN)
				_say(ChapterOneTalks.MUG_CARRY, true)
				_mood_for = 0.0
				if not is_over:
					_take_a_breath()
		_:
			_mood = Mood.FLEE
			_tag.flee(his, there, delta, _had_for < OFF_FOR)
			if _idle.get(holder, 0.0) >= PLAYS_FOR or _had_for >= HAD_AT_MOST:
				_note("gives in")
				_say(ChapterOneTalks.MUG_GIVES_IN)
				_to_mood(Mood.OFFER)
	return true


# ---- the cut and the night --------------------------------------------------------------------------------------------

## Host, at the cut: in the middle of his word it is on the handlebar of whoever is nearest to him. True: it was.
func hang_at_the_cut() -> bool:
	var riders: Array[Player] = _riders(_team())
	if riders.is_empty():
		return false
	var nearest: Player = riders[0]
	for player: Player in riders:
		if player.global_position.distance_squared_to(_friend.global_position) < nearest.global_position.distance_squared_to(_friend.global_position):
			nearest = player
	_let_go()
	_give(nearest.get_multiplayer_authority(), true, Stage.CARRIED)
	return true


## Host: the night road begins. After a saved game nobody has it yet: the first of them does.
func begin_the_night() -> void:
	_let_go()
	_ear = Ear.RIDES
	_clock = 0.0
	if holder == ARMAN:
		var team: Array[Player] = _team()
		if not team.is_empty():
			_give(team[0].get_multiplayer_authority(), false, Stage.CARRIED)
	_apply.rpc(holder, Stage.CARRIED, false)


## Host, every tick of the night road. True: he goes on alone to listen, and the story does not move him.
func listen(team: Array[Player], way: PackedVector3Array, delta: float) -> bool:
	if holder == ARMAN:
		return false
	var end: float = PathWalker.length(way)
	if _ear == Ear.RIDES:
		if _friend.distance < end - QUIET_FROM:
			return false
		var ahead: Player = _player(holder)
		if ahead != null and _seen(ahead, way).x >= end - STANDS_AT:
			# They are nearly there already: no use asking for quiet.
			_note("too late to listen")
			_give(ARMAN)
			return false
		_note("listens")
		_to_stage(Stage.LISTENING)
		# Whatever they still had to say, he wants to listen: a company of four has more of it than the road is long.
		_talk.leave_off()
		_say(ChapterOneTalks.MUG_QUIET, true)
		_tell_who_has_it(CARD_NIGHT, CARD_NIGHT_THEIRS)
		_tag.reset(_friend.speed)
		_stand_at = end - STANDS_AT
		_grace = GRACE
		_listened = 0.0
		_to_ear(Ear.GOES_ON)
	_step_for += delta
	_grace = maxf(_grace - delta, 0.0)
	_listened += delta
	var riders: Array[Player] = _riders(team)
	# Only whoever has it plays: the others may be there long before him. Somebody who is ahead of him before he has stopped is
	# overtaken once more, as long as they are not past his place.
	var it: Player = _player(holder)
	var theirs: float = _seen(it, way).x if it != null else 0.0
	var is_past: bool = theirs > _friend.distance + REACH and (_ear != Ear.GOES_ON or theirs >= _stand_at)
	if not riders.has(it) and _step_for > TAKES_WITHIN or _listened >= LISTENS_AT_MOST or theirs >= end - LAST_STAND or is_past:
		_note("gives in after %.1f" % _listened)
		_give(ARMAN)
		return false
	match _ear:
		Ear.GOES_ON, Ear.ROLLS:
			var left: float = _stand_at - _friend.distance
			_friend.speed = move_toward(_friend.speed, clampf(sqrt(2.0 * RideLead.BRAKING * 0.6 * maxf(left, 0.0)), 0.0, NIGHT_TOP), RideLead.BRAKING * delta)
			if left <= 0.15 or _friend.speed <= 0.05:
				_friend.speed = 0.0
				_to_ear(Ear.LISTENS)
		Ear.LISTENS:
			_friend.speed = 0.0
			if _baited <= 0.0:
				_friend.heed(Vector3.INF)
				var loud: Player = _loudest(riders)
				if loud != null and _grace <= 0.0:
					_hear(loud)
		Ear.HEARD:
			_friend.speed = 0.0
			if _step_for >= LOOKS:
				_friend.heed(Vector3.INF)
				_grace = GRACE_AGAIN
				_stand_at = minf(_friend.distance + ROLLS, maxf(end - LAST_STAND, _friend.distance))
				_to_ear(Ear.ROLLS)
	return true


func _to_ear(next: Ear) -> void:
	_ear = next
	_step_for = 0.0


## The nearest of them whose wheels are heard now; whoever it hangs on clinks as well, but he hears anybody.
func _loudest(riders: Array[Player]) -> Player:
	var best: Player = null
	var nearest: float = HEARS
	for player: Player in riders:
		var far: float = _flat(player.global_position, _friend.global_position)
		if absf(_bike_of(player.get_multiplayer_authority()).speed) > QUIET and far < nearest:
			nearest = far
			best = player
	return best


func _hear(whom: Player) -> void:
	_note("heard %d at %.0f m" % [whom.get_multiplayer_authority(), _flat(whom.global_position, _friend.global_position)])
	_friend.heed(whom.global_position)
	_to_ear(Ear.HEARD)
	if _said_heard <= 0.0:
		_said_heard = HEARD_SAID_EVERY
		_say(ChapterOneTalks.MUG_HEARD)


## A bell in the dark: he turns to it. The one who has it gives themselves away; anybody else draws his ear from them.
func on_rung(peer: int, _voice: BikeBell.Voice) -> void:
	_sounds(peer)


func _on_noise(_at: Vector3, _radius: float, kind: NoiseSystem.Kind, peer: int) -> void:
	if kind == NoiseSystem.Kind.VOICE:
		_sounds(peer)


func _sounds(peer: int) -> void:
	var whom: Player = _player(peer)
	if stage != Stage.LISTENING or _ear != Ear.LISTENS or whom == null:
		return
	if peer == holder:
		if _grace <= 0.0:
			_hear(whom)
		return
	_note("baited by %d" % peer)
	_baited = BAITED
	_friend.heed(whom.global_position)


func _end_of_the_listening() -> void:
	_ear = Ear.RIDES
	_friend.heed(Vector3.INF)
	_apply.rpc(ARMAN, Stage.CARRIED, false)
	_card_for_all(CARD_BACK)
	_say(ChapterOneTalks.MUG_HERE, true)


# ---- the old road -----------------------------------------------------------------------------------------------------

## Host: he is somewhere behind them now.
func begin_behind() -> void:
	if holder != ARMAN or _has_pounced:
		return
	_clock = 0.0
	_ticks = 0
	_place = PLACES.pick_random()
	_creep = Creep.COMES
	_step_for = 0.0
	_to_stage(Stage.BEHIND)
	# Its rattle is his hand's: he holds it.
	_hush(true)
	_tag.reset(_friend.speed)
	_note("behind them")


func is_behind() -> bool:
	return stage == Stage.BEHIND


## Host, every tick of the old road. True: he comes after them by himself.
func creep_up(team: Array[Player], way: PackedVector3Array, delta: float) -> bool:
	if stage != Stage.BEHIND:
		return false
	var riders: Array[Player] = _riders(team)
	if riders.is_empty() or holder != ARMAN:
		return false
	var last: Player = riders[0]
	for player: Player in riders:
		if _seen(player, way).x < _seen(last, way).x:
			last = player
	var there: Vector3 = _seen(last, way)
	var his: Vector3 = _his()
	_step_for += delta
	var gap: float = there.x - his.x
	match _creep:
		Creep.COMES:
			_come_after(his, there, CREEPS_AT + 1.0, delta)
			var is_place: bool = there.x >= PathWalker.length(way) * _place
			if gap <= CREEPS_AT + 2.5 and is_place:
				_to_creep(Creep.TICKS)
		Creep.TICKS:
			_come_after(his, there, CREEPS_AT, delta)
			if _step_for >= TICK_EVERY * (_ticks + 1):
				_ticks += 1
				_apply_tick.rpc()
				if _ticks >= TICKS:
					_to_creep(Creep.SILENT)
		Creep.SILENT:
			_come_after(his, there, 2.6, delta)
			if _step_for >= SILENT_FOR:
				_to_creep(Creep.POUNCES)
		Creep.POUNCES:
			_come_after(his, there, -0.2, delta)
			_tag.come_beside(his, there)
			if _flat(_friend.global_position, last.global_position) <= REACH or _step_for >= POUNCES_AT_MOST:
				_has_pounced = true
				_note("pounced at %.0f of %.0f m" % [there.x, PathWalker.length(way)])
				_hush(false)
				_give(last.get_multiplayer_authority(), true, Stage.CARRIED)
				if _talk != null:
					_talk.burst_in(ChapterOneTalks.MUG_ALWAYS, _friend.global_position)
				_let_go()
				return false
	_drive()
	return true


func _to_creep(next: Creep) -> void:
	_creep = next
	_step_for = 0.0


func _come_after(his: Vector3, there: Vector3, behind: float, delta: float) -> void:
	var wanted: float = clampf(there.z + 1.2 * (there.x - behind - his.x), 0.0, CREEP_TOP)
	_tag.speed = move_toward(_tag.speed, wanted, 6.0 * delta)
	_tag.side = 0.0
	_tag.side_speed = TagRider.DRIFT_SPEED
