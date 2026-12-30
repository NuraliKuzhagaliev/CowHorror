class_name ThirdBell
extends Node
## An oddity of the ride through the steppe (docs/SCARES.md S4). Somebody rings of their own accord, Arman answers with his two; and
## two seconds later two rings come out of the empty dark behind them, lower than any bell of theirs and out of tune. The next time they
## ring it is nearer. She repeats what she has heard (docs/COW_VOICE.md); her own cowbell it never is, and nothing is to
## be seen. Arman says nothing. He rides faster, and never again rings first.
##
## The host decides; everybody hears it from the same place.

const NODE_NAME: String = "ThirdBell"
const AFTER: float = 2.0
## Which of the two, how far behind the last of them (metres), and aside of the road.
const TIMES: Array[String] = ["bell_behind_far", "bell_behind_near"]
const BEHIND: Array[float] = [52.0, 17.0]
const ASIDE: float = 5.0
## Within this distance it is as loud as it was made.
const UNIT: Array[float] = [48.0, 14.0]
const REACH: float = 160.0
## He rides so much faster from the first on.
const HURRIES: float = 1.16
## It is in his face for so long (seconds).
const FRIGHT: float = 9.0

## Host: whether she may be behind them now (the story says it).
var may_come: Callable = func() -> bool: return true

var _bell: ArmanBell
var _friend: RoadFriend
var _in: float = 0.0


static func create(level: Node, bell: ArmanBell, friend: RoadFriend) -> ThirdBell:
	var made: ThirdBell = ThirdBell.new()
	# Named before it is added: it has RPCs.
	made.name = NODE_NAME
	made._bell = bell
	made._friend = friend
	level.add_child(made)
	bell.answered.connect(made._on_answered)
	return made


## How often it has come this evening.
static func heard() -> int:
	return TIMES.filter(func(id: String) -> bool: return ScareDirector.has_been(id)).size()


## What his speed is multiplied with now.
static func hurry() -> float:
	return HURRIES if heard() > 0 else 1.0


func _on_answered(_peer: int) -> void:
	if multiplayer.is_server() and _in <= 0.0 and heard() < TIMES.size() and may_come.call():
		_in = AFTER


func _physics_process(delta: float) -> void:
	if _in <= 0.0 or not multiplayer.is_server():
		return
	_in -= delta
	if _in > 0.0 or not may_come.call():
		return
	var team: Array[Player] = Graybox.players(get_tree())
	var time: int = heard()
	if team.is_empty() or time >= TIMES.size():
		return
	_bell.calls_first = false
	# The two of them are one thing of the evening.
	ScareDirector.tell(get_parent(), TIMES[time], ScareRhythm.Kind.ODD, 0, time == 0)
	_apply_ring.rpc(time, place_behind(team, BEHIND[time]))


## On the way they have come, beside the road where no lamp stands.
static func place_behind(team: Array[Player], metres: float) -> Vector3:
	var last: Player = team[0]
	for player: Player in team:
		if player.global_position.x < last.global_position.x:
			last = player
	return last.global_position + Vector3(-metres, 1.2, -ASIDE)


@rpc("authority", "call_local", "reliable")
func _apply_ring(time: int, at: Vector3) -> void:
	if time < 0 or time >= TIMES.size() or not at.is_finite():
		return
	ScareKit.of(get_parent()).hit(TIMES[time], at, 0.0, REACH, UNIT[time])
	_friend.frighten(FRIGHT)
