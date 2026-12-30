class_name BridgeIntro
extends Node
## The first scene (the owner's script of 2026-12-25, scene 1; docs/CHAPTER1_ALIVE.md 3.1): the list of files on Arman's
## camera (`CameraOpening`), the first of them plays, and it is this evening. From then on everybody walks and rides as they
## like. The friend turns his camera to everybody who is there, one after another; when somebody rides off he lets it be. The
## host runs it (`tick`).

signal finished

enum Step { DARK, MEET, OVER }

const BEEP: String = "res://assets/audio/map_v15/camera_beep_stop.wav"
## The list comes up so long after the host has begun: a saved game is put back before that (Main), and shows none of it.
## The first word is said as the file opens, and the picture is there when the list is over.
const LIST_AT: float = 0.8
const FADE_IN: float = 0.35
## Somebody this far from him has gone their own way already (metres).
const GONE_FROM: float = 12.0
## The team stands on an arc before him: so far from him, so far apart (radians).
const ARC: float = 3.1
const APART: float = 0.42
const TURN_RATE: float = 3.0
## The key for a wave is shown so long after he has turned his lens to them; whoever does not wave at all is asked for it
## once, and gets so long for it (seconds).
const SHOWS_THE_KEY: float = 2.0
const WAITS_FOR_A_WAVE: float = 2.4
## The tape he makes of it.
const CLIP_SECONDS: float = 60.0

var step: Step = Step.DARK
var talk: Conversation

var _level: Node3D
var _friend: RoadFriend
var _narrator: StoryNarrator
var _footage: ArmanFootage
var _clock: float = 0.0
var _is_dark: bool = true
var _is_on: bool = false
var _is_asked: bool = false
## Every peer: the list of files, while it is seen.
var _opening: CameraOpening
var _placed: Array[int] = []
var _to_meet: Array[String] = []
var _met_for: float = 0.0
var _has_waved: bool = false
var _asked_for: float = -1.0
## Every peer: nobody walks while this is so (in the dark, with the list before the eyes).
var _holds: bool = true


static func create(level: Node3D, friend: RoadFriend, narrator: StoryNarrator, footage: ArmanFootage) -> BridgeIntro:
	var intro: BridgeIntro = BridgeIntro.new()
	intro.name = "BridgeIntro"
	intro._level = level
	intro._friend = friend
	intro._narrator = narrator
	intro._footage = footage
	intro.talk = Conversation.new(narrator)
	level.add_child(intro)
	return intro


func _ready() -> void:
	multiplayer.peer_connected.connect(func(peer_id: int) -> void:
		if not multiplayer.is_server():
			return
		_apply.rpc_id(peer_id, _holds, _is_dark, 0.0)
		if _is_dark and _is_on:
			_show_the_list.rpc_id(peer_id, _clock - LIST_AT))


func _exit_tree() -> void:
	_hold(false)


## Every peer: its own player stands still, whenever they come into the world. It lets go once: later in this level other
## scenes hold the feet (LookLock at the bridge).
func _physics_process(_delta: float) -> void:
	if _holds:
		_hold(true)


func _hold(on: bool) -> void:
	if not is_inside_tree():
		return
	for player: Player in Graybox.players(get_tree()):
		if player.is_multiplayer_authority():
			player.feet_locked = on


## Host, every tick until it is over.
func tick(team: Array[Player], delta: float) -> void:
	if step == Step.OVER or team.is_empty():
		return
	_clock += delta
	match step:
		Step.DARK:
			_place_the_team(team)
			_in_the_dark(delta)
		Step.MEET:
			_meet(team, delta)


## Host: it is over, now or because a saved game goes on after it.
func end() -> void:
	if step == Step.OVER:
		return
	step = Step.OVER
	talk.stop()
	_friend.film_whom(0)
	_friend.stand_with(&"idle")
	_apply.rpc(false, false, 0.0)
	finished.emit()


func _in_the_dark(delta: float) -> void:
	var seen_for: float = _clock - LIST_AT
	if not _is_on and seen_for >= 0.0:
		_is_on = true
		_show_the_list.rpc(0.0)
		_friend.film(true)
	if not _is_asked and seen_for >= CameraOpening.PLAY_AT:
		_is_asked = true
		talk.play(ChapterOneTalks.DARK, _friend.global_position)
	talk.tick(delta, _friend.global_position)
	if _is_dark and seen_for >= CameraOpening.OVER_AT:
		_apply.rpc(false, false, FADE_IN)
		_footage.film_clip(ArmanReel.UNDER_THE_BRIDGE, CLIP_SECONDS)
	if not _is_dark and talk.is_over():
		step = Step.MEET
		_friend.stand_with(&"talk")
		talk.play(ChapterOneTalks.MEET_ALONE if _narrator.is_solo() else ChapterOneTalks.MEET_CREW, _friend.global_position)
		if not _narrator.is_solo():
			_to_meet.assign(ChapterOneTalks.MEET_ORDER)


@rpc("authority", "call_local", "reliable")
func _show_the_list(from: float) -> void:
	if is_finite(from) and _is_dark and _opening == null:
		_opening = CameraOpening.show_on(self, clampf(from, 0.0, CameraOpening.OVER_AT))


## Somebody sits in the saddle already, or has walked away: he does not hold them up with his camera.
func _is_somebody_off(team: Array[Player]) -> bool:
	return team.any(func(player: Player) -> bool:
		return (Vehicle.of_peer(player.get_multiplayer_authority(), get_tree()) != null
			or player.global_position.distance_to(_friend.global_position) > GONE_FROM))


func _meet(team: Array[Player], delta: float) -> void:
	for player: Player in team:
		if player.get_multiplayer_authority() == _friend.filmed_peer:
			_friend.turn_to(PathWalker.yaw_of(player.global_position - _friend.global_position), TURN_RATE, delta)
	_look_for_a_wave(team, delta)
	talk.tick(delta, _friend.global_position)
	if _is_somebody_off(team):
		_stop_filming()
		return
	if not talk.is_over():
		return
	while not _to_meet.is_empty():
		var tag: String = _to_meet.pop_front()
		for player: Player in team:
			if player.character == Conversation.TAGS.find(tag):
				_friend.film_whom(player.get_multiplayer_authority())
				talk.play(ChapterOneTalks.MEET[tag], player.global_position, player.get_multiplayer_authority())
				return
	if not _has_waved and _asked_for < WAITS_FOR_A_WAVE:
		# Once more: the key is learned here, where it is a joke.
		if _asked_for < 0.0:
			_asked_for = 0.0
			talk.play(ChapterOneTalks.WAVE_AT_ME, _friend.global_position)
			_show_the_key.rpc()
		_asked_for += delta
		return
	_stop_filming()


func _stop_filming() -> void:
	_narrator.cue(BEEP, _friend.global_position + Vector3.UP * 1.4, 2.0, 1.0, 30.0)
	_footage.end_clip()
	end()


func _look_for_a_wave(team: Array[Player], delta: float) -> void:
	var before: float = _met_for
	_met_for += delta
	_has_waved = _has_waved or team.any(func(player: Player) -> bool: return player.signals.is_waving())
	if before < SHOWS_THE_KEY and _met_for >= SHOWS_THE_KEY and not _has_waved:
		_show_the_key.rpc()


@rpc("authority", "call_local", "reliable")
func _show_the_key() -> void:
	for player: Player in Graybox.players(get_tree()):
		if player.is_multiplayer_authority():
			player.message_requested.emit(tr("C1_HINT_WAVE") % ControlBindings.label_of(HandSignals.ACTION))


## Host: everybody has a place on the arc before him, also somebody who comes in while it is still dark.
func _place_the_team(team: Array[Player]) -> void:
	for player: Player in team:
		var peer: int = player.get_multiplayer_authority()
		if _placed.has(peer):
			continue
		var at: Vector3 = place_of(_friend.global_position, _placed.size())
		_placed.append(peer)
		TeamPatience.bring(player, at, 0.0)
		if peer == multiplayer.get_unique_id() or multiplayer.get_peers().has(peer):
			_look_at_him.rpc_id(peer, _friend.global_position - at)
		if _placed.size() == 1:
			_friend.film_whom(peer)


## The n-th place on the arc: in the middle, then to the one and the other side.
static func place_of(his: Vector3, index: int) -> Vector3:
	var out: Vector3 = RiversideKit.SPAWN - his
	out.y = 0.0
	var side: float = ceilf(index / 2.0) * (1.0 if index % 2 == 1 else -1.0)
	return his + out.normalized().rotated(Vector3.UP, side * APART) * ARC


@rpc("authority", "call_local", "reliable")
func _look_at_him(way: Vector3) -> void:
	if not way.is_finite():
		return
	for player: Player in Graybox.players(get_tree()):
		if player.is_multiplayer_authority():
			player.rotation.y = atan2(-way.x, -way.z)
			player.set_pitch(0.0)


@rpc("authority", "call_local", "reliable")
func _apply(holds: bool, dark: bool, seconds: float) -> void:
	_holds = holds
	_is_dark = dark
	_hold(holds)
	if not dark and is_instance_valid(_opening):
		_opening.queue_free()
	if _level.has_method(&"cover"):
		_level.call(&"cover", dark, seconds)
