class_name ArmanGoodbye
extends RefCounted
## The last time they see Arman: he says his line standing and looking at them, then he goes. At the edge of the fog he
## stops, turns round, and his light finds them once more: "Wave at me! Last shot of the day!" Whoever waves is on the
## tape they all bend over a little later. The host runs it (`tick`); what is seen goes the usual ways.

enum Step { BEFORE, TELLS, WALKS, TURNS, FILMS, OVER }

## He turns round so far along his way (metres), and needs so long until his lens has found them (seconds).
const TURNS_AFTER: float = 9.0
const TURN_SECONDS: float = 1.5
## The shot: at least so long, at the most so long, and so long after the last hand went up (seconds).
const LEAST: float = 2.8
const MOST: float = 4.6
const AFTER_A_WAVE: float = 1.3
## He zooms in on them (degrees): somebody who waves nine metres off is somebody on the tape.
const ZOOM: float = 27.0

var step: Step = Step.BEFORE
var clock: float = 0.0
## Who waved at him (peers).
var waved: Array[int] = []

var _friend: RoadFriend
var _talk: Conversation
var _footage: ArmanFootage
var _loss: TreeLoss
var _speed: float
var _tells_for: float = 0.0
var _last_wave: float = 0.0


func _init(friend: RoadFriend, talk: Conversation, footage: ArmanFootage, loss: TreeLoss, speed: float) -> void:
	_friend = friend
	_talk = talk
	_footage = footage
	_loss = loss
	_speed = speed


## He says that he goes; the line is on the screen for `seconds`.
func begin(seconds: float) -> void:
	step = Step.TELLS
	clock = 0.0
	_tells_for = seconds


## He may set off now (the first tick after his line).
func is_leaving() -> bool:
	return step == Step.TELLS and clock >= _tells_for


## Host. `team` is those who can wave. True in the tick in which the key for it has to be shown.
func tick(delta: float, team: Array[Player]) -> bool:
	clock += delta
	match step:
		Step.WALKS:
			if _friend.distance >= TURNS_AFTER:
				_friend.speed = 0.0
				_loss.glare(true)
				_go_to(Step.TURNS)
		Step.TURNS:
			if clock >= TURN_SECONDS and _talk.is_over():
				_go_to(Step.FILMS)
				_last_wave = 0.0
				_talk.play(ChapterOneTalks.LAST_SHOT, _friend.global_position)
				_footage.zoom = ZOOM
				_footage.start(ArmanFootage.Part.RIDE)
				return true
		Step.FILMS:
			_film(team)
	return false


func set_off() -> void:
	_go_to(Step.WALKS)


func _film(team: Array[Player]) -> void:
	for player: Player in team:
		if player.signals.is_waving() and not waved.has(player.get_multiplayer_authority()):
			waved.append(player.get_multiplayer_authority())
			_last_wave = clock
	if clock < LEAST or (clock < MOST and (waved.is_empty() or clock < _last_wave + AFTER_A_WAVE)):
		return
	_footage.close(ArmanFootage.Part.RIDE)
	_footage.zoom = ArmanFootage.FOV
	_loss.glare(false)
	_talk.play(ChapterOneTalks.WAVED_BACK if not waved.is_empty() else ChapterOneTalks.TOUGH_CROWD, _friend.global_position)
	_friend.speed = _speed
	_go_to(Step.OVER)


func _go_to(next: Step) -> void:
	step = next
	clock = 0.0
