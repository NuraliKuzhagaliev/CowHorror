class_name TuesdayTalk
extends RefCounted
## "On Tuesday I-" (docs/CHAPTER1_ALIVE.md 3.7). In the steppe Arman drops back beside one of them, for once without a joke, and
## begins to tell what he has told nobody: he has been here before, alone, and ran. The crickets are so loud by then that his
## letters are still typed, but nobody can read them; he does not notice. Then the old fence cracks. What he wanted to say is on
## his camera (TapeCircle).
##
## The host only. It lies inside the ride as it was: nothing waits for it, and whoever comes to the fence too soon hears less.

## He is beside them from so long after the talk about the cow on (seconds).
const COMES_AFTER: float = 0.6
## Beside them he rides in silence for so long, then says what he thinks of them, and is silent again until the crickets are loud.
## Whoever rides so fast that there is no time for it hears only the sentence itself.
const OPENS_AFTER: float = 2.2
## So little ahead of them that they have him in the corner of their eye, a little more to get across their line, and behind their shoulder where there is no room (metres).
const AHEAD: float = 1.8
const CROSSES_AHEAD: float = 3.0
const NO_ROOM_AHEAD: float = -2.6
## He changes over to another one who is nearer by this much (metres).
const KEEPS_TO: float = 5.0
## He begins at the latest so far before the fence (metres): the first words are to be read before it cracks.
const BEGINS_AT_LAST: float = 48.0

enum Step { BEFORE, BESIDE, TELLS, OVER }

var step: Step = Step.BEFORE
## Whom he tells it.
var whom: Player

var _friend: RoadFriend
var _talk: Conversation
var _narrator: StoryNarrator
var _quiet_for: float = 0.0
var _beside_for: float = 0.0
var _has_opened: bool = false


func _init(friend: RoadFriend, talk: Conversation, narrator: StoryNarrator) -> void:
	_friend = friend
	_talk = talk
	_narrator = narrator


## Host, every tick of the ride until the locusts are gone. `is_time`: what is said before it is behind them; `insects_said`:
## somebody has said how loud they are; `ahead`: metres to the fence.
func tick(delta: float, team: Array[Player], swarm: LocustSwarm, is_time: bool, insects_said: bool, ahead: float) -> void:
	if swarm.state in [LocustSwarm.State.BURST, LocustSwarm.State.GONE]:
		stop()
		return
	match step:
		Step.BEFORE:
			_quiet_for = _quiet_for + delta if is_time and _talk.is_over() else 0.0
			if _quiet_for >= COMES_AFTER:
				step = Step.BESIDE
		Step.BESIDE:
			whom = _nearest_rider(team)
			_beside_for += delta
			if whom != null and _talk.is_over():
				_say_to(whom, swarm, insects_said or ahead <= BEGINS_AT_LAST)
		Step.TELLS:
			if not is_instance_valid(whom) or whom.is_dead:
				whom = _nearest_rider(team)
	_friend.companion = whom if step in [Step.BESIDE, Step.TELLS] else null


func _say_to(rider: Player, swarm: LocustSwarm, is_now: bool) -> void:
	var words: Array = []
	if is_now:
		step = Step.TELLS
		words = [["ARM", sentence()]]
	elif not _has_opened and _beside_for >= OPENS_AFTER and swarm.state == LocustSwarm.State.WAITING:
		_has_opened = true
		words = opening_for(rider.character)
	if not words.is_empty():
		_talk.play(words, _friend.global_position, rider.get_multiplayer_authority())


## The fence cracks, in the middle of his word.
func stop() -> void:
	if step == Step.OVER:
		return
	if step == Step.TELLS:
		_talk.stop()
		_narrator.cut_speech()
	step = Step.OVER
	whom = null
	_friend.companion = null


## A checkpoint behind it.
func skip() -> void:
	step = Step.OVER


## Where RideLead has him beside them (metres along `route`, as `RideLead.pace` takes it), or NAN: he leads.
func beside(route: PackedVector3Array, gap: float) -> float:
	if step not in [Step.BESIDE, Step.TELLS] or not is_instance_valid(_friend.companion):
		return NAN
	var off: float = CROSSES_AHEAD if _friend.is_crossing_over() else NO_ROOM_AHEAD if _friend.has_no_room else AHEAD
	return RideLead.progress(route, _friend.companion.global_position) + off - gap


## What he thinks of this hero.
static func opening_for(hero: int) -> Array:
	return ChapterOneTalks.YOU_ALWAYS_ANSWER if WhoAnswers.answers_always(hero) else ChapterOneTalks.YOU_ARE_QUIET


## How far he gets this evening.
static func sentence() -> String:
	return ChapterOneTalks.ON_TUESDAY[EveningCount.telling() - 1]


func _nearest_rider(team: Array[Player]) -> Player:
	var best: Player = null
	var nearest: float = INF
	for player: Player in team:
		if Vehicle.of_peer(player.get_multiplayer_authority(), player.get_tree()) == null:
			continue
		var far: float = player.global_position.distance_to(_friend.global_position) - (KEEPS_TO if player == whom else 0.0)
		if far < nearest:
			best = player
			nearest = far
	return best
