class_name KeyShown
extends Node
## The first one who opens their eyes in the basement sees him at the bars of their cage: thin now, with his lantern up,
## looking in. He has the ring of keys in his hand, hangs it at the back of his belt (the bell on it rings once), turns and
## walks away, and the ring swings at his back all the way to the steel door. Nobody says what has to be done: they have
## seen where the key is. Once a game; the host leads him, every peer lifts his hands.

enum Step { NONE, WAITS, COMES, LOOKS, LEAVES, DONE }

## He stands here among the cages while they all sleep.
const WAIT_AT: Vector3 = Vector3(84.0, -2.95, -91.5)
const WAITS_FOR: float = 6.0
## The friends in the other cages are woken for it, one after the other (seconds).
const WAKE_EVERY: float = 0.5
## No way to the cage for so long: he goes.
const COMES_WITHIN: float = 9.0
## At the bars: when he hangs the ring on his belt, and when he turns away (seconds).
const HANGS: float = 1.7
const TURNS: float = 2.8
const SAID_AFTER: float = 1.1
const CLEARS_AFTER: float = 3.2
const LEAVES_WITHIN: float = 16.0
## Out of the slaughterhouse, across the yard.
const GOES_TO: Vector3 = Vector3(100.0, 0.0, -92.0)
const LIGHT_SPEED: float = 2.2
## The hand with the ring is held up to the bars, out to his left so that the ring hangs before the dark and not before
## him (from where he stands).
const HOLDS: Vector3 = Vector3(-0.34, 1.62, -0.95)

var step: Step = Step.NONE

var _story: FarmsteadStory
var _farmer: FarmsteadFarmer
var _cages: FarmCages
var _belt: BeltKey
var _clock: float = 0.0
var _hung: bool = false
var _said: bool = false
var _sleepers: Array[int] = []
var _wake_in: float = 0.0
var _comes_to: Vector3 = Vector3.INF
var _light: float = 0.0


static func create(parent: Node, story: FarmsteadStory, farmer: FarmsteadFarmer, cages: FarmCages, belt: BeltKey) -> KeyShown:
	var made: KeyShown = KeyShown.new()
	made.name = "KeyShown"
	made._story = story
	made._farmer = farmer
	made._cages = cages
	made._belt = belt
	parent.add_child(made)
	cages.key_scene = made
	cages.woke.connect(made._on_woke)
	return made


func _ready() -> void:
	multiplayer.peer_connected.connect(_send_state)


## Host: whoever joins while he is at it sees the ring where it is.
func _send_state(peer: int) -> void:
	if multiplayer.is_server() and step != Step.NONE:
		_apply_step.rpc_id(peer, step, _hung)


## Host: a checkpoint: nobody sleeps there now, or everybody is taken again.
func reset() -> void:
	step = Step.NONE
	_farmer.has_eyes_for_one = false
	_sleepers.clear()
	_apply_step.rpc(Step.NONE, false)


func is_over() -> bool:
	return step == Step.DONE


## Host: he has turned away from the bars and is some steps off: what hangs behind him can be seen. After a checkpoint
## nobody sleeps and he does not come at all: there is nothing to wait for.
func has_turned_away() -> bool:
	return is_over() or (step == Step.NONE and _cages.dreams.sleepers().is_empty()) or (step == Step.LEAVES and _clock >= CLEARS_AFTER)


## He is at it, and nothing else is asked of him.
func is_on() -> bool:
	return step != Step.NONE and step != Step.DONE


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	_wake_the_others(delta)
	if _story.phase != FarmsteadStory.Phase.BASEMENT:
		if is_on():
			_go_on(Step.DONE)
		return
	_clock += delta
	match step:
		Step.NONE:
			if not _cages.dreams.sleepers().is_empty():
				step = Step.WAITS
		Step.WAITS:
			_farmer.check_cage(WAIT_AT, WAITS_FOR)
		Step.COMES:
			# Something may have taken him elsewhere just before they woke.
			_farmer.check_cage(_comes_to, TURNS + 1.0)
			if _farmer.is_checking():
				_go_on(Step.LOOKS)
			elif _clock > COMES_WITHIN:
				_leave()
		Step.LOOKS:
			if not _hung and _clock >= HANGS:
				_apply_step.rpc(step, true)
			if _clock >= TURNS:
				_leave()
		Step.LEAVES:
			# All the way up: what else sends him about (the Director, a round of his own) waits until he is out.
			_farmer.check_cage(GOES_TO, 1.0)
			if not _said and _clock >= SAID_AFTER and _hung:
				_said = true
				_story.say(FarmTalks.KEY_BELT, _farmer.global_position)
			if _farmer.global_position.y > UndergroundRules.BELOW or _clock > LEAVES_WITHIN:
				_go_on(Step.DONE)


func _go_on(next: Step) -> void:
	_clock = 0.0
	_farmer.has_eyes_for_one = next in [Step.COMES, Step.LOOKS, Step.LEAVES]
	if next == Step.DONE:
		_farmer.drop_errand()
		_farmer.patrol_towards(GOES_TO)
	_apply_step.rpc(next, _hung if next != Step.LOOKS else false)


func _leave() -> void:
	_farmer.drop_errand()
	_go_on(Step.LEAVES)


## Host: the first of them is awake in a cage below: he comes to that one, and the others are to see it too.
func _on_woke(player: Player) -> void:
	if not multiplayer.is_server() or step != Step.WAITS or not _cages.has_below(player.get_multiplayer_authority()):
		return
	_farmer.drop_errand()
	_comes_to = _cages.door_at(_cages.inside[player.get_multiplayer_authority()]) + FarmCarry.BEFORE_DOOR
	_farmer.check_cage(_comes_to, TURNS + 1.0)
	_go_on(Step.COMES)
	_said = false
	_sleepers = _cages.dreams.sleepers().duplicate()
	_wake_in = WAKE_EVERY


func _wake_the_others(delta: float) -> void:
	if _sleepers.is_empty():
		return
	_wake_in -= delta
	if _wake_in <= 0.0:
		_wake_in = WAKE_EVERY
		_cages.dreams.wake(_sleepers.pop_front())


## Every peer: what he is at, and whether the ring hangs at his belt by now. It glints from the bars until he is out.
@rpc("authority", "call_local", "reliable")
func _apply_step(next: Step, hung: bool) -> void:
	var is_heard: bool = next == Step.LOOKS and (step != next or hung != _hung)
	step = next
	_hung = hung
	_belt.set_glint(step in [Step.LOOKS, Step.LEAVES])
	if not is_heard:
		return
	var at: Vector3 = _farmer.to_global(_farmer.rig().hips())
	Sfx.play_at(self, "keys", at, 0.0 if hung else -3.0, 0.9, 16.0)
	if hung:
		AiSfx.play_at(self, "cow_bell", at, -9.0, 14.0)


## Every peer: the lantern comes up, the other hand holds the ring before the bars, then both sink.
func _process(delta: float) -> void:
	var is_up: bool = step == Step.LOOKS
	if not is_up and _light <= 0.0 and _belt.in_hand <= 0.0:
		return
	_light = move_toward(_light, 1.0 if is_up else 0.0, delta * LIGHT_SPEED)
	_belt.in_hand = move_toward(_belt.in_hand, 1.0 if is_up and not _hung else 0.0, delta * LIGHT_SPEED * 1.4)
	var rig: GiantRig = _farmer.rig()
	rig.show_light = smoothstep(0.0, 1.0, _light)
	rig.one_hand = _belt.in_hand > 0.0
	rig.reach = smoothstep(0.0, 1.0, _belt.in_hand)
	rig.reach_to = _farmer.global_transform * HOLDS
