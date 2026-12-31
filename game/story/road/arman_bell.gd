class_name ArmanBell
extends Node
## "Two rings means: I'm here." Whoever rings the bell of their bike gets two rings back from wherever Arman is, by day and
## by night, each of them once a ring. The host decides; every peer hears it from him (`RoadFriend.ring_bell`).
## A scene that wants another answer, or none, puts `answers` in its place and listens to `rung`.

## Host: somebody has rung (their peer id, how), whether he answers or not.
signal rung(peer: int, voice: BikeBell.Voice)
## Host: he has answered them.
signal answered(peer: int)

## He answers so long after the ring; two of them who ring together are answered one after the other (seconds).
const AFTER: float = 0.6
const APART: float = 1.1
## One player is answered no more often than this.
const EACH_EVERY: float = 1.6

## False: he is not there to answer.
var answers: bool = true
## False: he does not ring first any more (ThirdBell).
var calls_first: bool = true

var _friend: RoadFriend
## Who waits for an answer, in the order they rang, and how long the first of them has to wait yet.
var _asked: Array[int] = []
var _wait: float = 0.0
## Peer -> seconds until they are answered again.
var _rests: Dictionary[int, float] = {}


static func create(level: Node, friend: RoadFriend) -> ArmanBell:
	var bell: ArmanBell = ArmanBell.new()
	bell.name = "ArmanBell"
	bell._friend = friend
	level.add_child(bell)
	return bell


func _ready() -> void:
	add_to_group(BikeBell.HEARERS)


## Host: he rings of his own accord, for whoever stays behind.
func call_them() -> void:
	if multiplayer.is_server() and answers and calls_first:
		_friend.ring_bell()


## From the bike (`BikeBell.tell`), on the host's own machine only.
func heard_bell(bike: Vehicle, peer: int, voice: BikeBell.Voice) -> void:
	if not multiplayer.is_server() or bike.multiplayer != multiplayer:
		return
	rung.emit(peer, voice)
	if not answers or _asked.has(peer) or _rests.get(peer, 0.0) > 0.0:
		return
	if _asked.is_empty():
		_wait = maxf(_wait, AFTER)
	_asked.append(peer)
	_rests[peer] = EACH_EVERY


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	for peer: int in _rests:
		_rests[peer] = _rests[peer] - delta
	_wait = maxf(_wait - delta, 0.0)
	if _asked.is_empty() or _wait > 0.0:
		return
	var peer: int = _asked.pop_front()
	_wait = APART
	if answers and _friend.has_bell():
		_friend.ring_bell()
		answered.emit(peer)
