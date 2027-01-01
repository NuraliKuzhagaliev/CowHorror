class_name SteppeStory
extends Node
## Chapter 1 after the time skip (docs/story/SCRIPT_2026-12-22.md, location 3; the owner's change 21 of 2026-12-23). The
## team rides along the embankment road into thicker and thicker fog, over thorns that nobody sees (`ThornStop`). They
## mend the tyres by the lone tree, and Arman leaves at once: he has to pee, behind the tree. Nobody can go after him while
## a bike is flat (`FogLeash`). When the bikes are mended he screams (`TreeLoss`); by the tree lie his hand, a piece of his
## jacket and his camera. Something comes through the field, they run for the bikes, and she stands on the road behind
## them (`CowReveal`). She runs them down the road into the corn that leads to the farm.
## Every decision is the host's; the other peers get the sounds, lines and the cow's presence by RPC.

## The numbers are saved with a checkpoint (MENDED, AFTER, REVEAL, FIELD): never renumber them.
## GATHER, TAPE and PHONE: they come together round the camera, watch it, and look for a signal. The numbers are saved.
enum Phase { SEAT, RIDE, STOP, REPAIR, MENDED, SCREAM, SEARCH, TAPE, AFTER = 9, REVEAL, WALK, FIELD, DONE, GATHER, PHONE }

## This level's index in Main.LEVELS.
## So long after the locusts it is still to be seen in Arman's face (seconds).
const HIS_FRIGHT: float = 2.0
const LEVEL_INDEX: int = 13
## Nobody rides off before the tape is seen, the phone is tried and all are back: what whoever tries is told.
const NOT_YET: Dictionary[Phase, String] = {
	Phase.MENDED: "CH1_BIKES_WAIT", Phase.SCREAM: "CH1_BIKES_ARMAN", Phase.SEARCH: "CH1_BIKES_TAPE", Phase.GATHER: "CH1_BIKES_TAPE",
	Phase.TAPE: "CH1_BIKES_TAPE", Phase.PHONE: "CH1_BIKES_PHONE", Phase.AFTER: "CH1_BIKES_ALL",
}
const SPEAKER: String = "N1_SPK_ARMAN"
const RIDE_SPEED: float = 6.0
## How often whoever is far ahead is told to slow down (s); a bike forgets it after Vehicle.HELD_SECONDS.
const HOLD_EVERY: float = 0.2
## He walks to the tree quickly, just short of a run (`RoadFriend.RUN_FROM`): he is behind it before the quickest possible
## repair is over (tests/test_tree_loss.gd measures both).
const WALK_SPEED: float = 2.55
const NEAR_TEAM: float = 18.0
## So near to where he stops nobody knocks him off his bike any more (metres).
const SPARED_UNTIL: float = 32.0
const SEAT_DELAY: float = 1.5
## Seconds after the stop until those who still sit on a bike are put on their feet.
const DISMOUNT_AFTER: float = 7.0
## The repair can begin so long after he has set off: whoever does not wave at him is down at the wheel already.
const REPAIR_AFTER: float = 0.5
## The first sound of the cow: so long after the picture is back, from so far in the fields; they talk about it a moment later.
const MOO_AT: float = 2.0
const MOO_FROM: Vector3 = Vector3(60.0, 0.0, 130.0)
const MOO_TALK_AFTER: float = 2.2
## They ride on after the swarm, and so long after it somebody notices how quiet it is: said before the bus stop.
const QUIET_AFTER_SWARM: float = 2.5
## He brakes like this before the swarm (m/s2).
const SKID: float = 5.5
## What is said in it, and when (LocustSwarm.clock).
const LOCUST_WORDS: Dictionary[LocustSwarm.State, Array] = {
	LocustSwarm.State.COMING: [[-INF, ChapterOneTalks.LOCUSTS_COME]],
	LocustSwarm.State.BURST: [[0.5, ChapterOneTalks.LOCUSTS_BURST], [4.6, ChapterOneTalks.LOCUSTS_FILMED]],
}
## So near to the end of his way (metres) the fog closes behind him, and takes so long for it.
const FOG_CLOSES_AT: float = 9.0
const FOG_CLOSES: float = 3.0
## He stands so far behind the trunk (metres), in one line with the bikes; from its side he comes round it.
const HIDES: float = 1.35
const ROUND_TRUNK: Vector3 = Vector3(180.0, 4.4, 12.2)
const TRUNK: Vector3 = Vector3(178.0, 4.4, 13.3)
## The bikes are mended and he is behind the tree: so long until he screams.
const SCREAM_AFTER: float = 2.5
## He hums behind the tree from so long after he has come there (seconds). Whatever is in the bushes draws its breath after
## he has hummed for a while; and from this share of the work on he hums no more, if he has hummed for so long. Nobody says
## so until they have called him and it has been quiet for so long.
const HUMS_AFTER: float = 0.8
const BREATH_AFTER: float = 3.0
const HUMS_AT_LEAST: float = 6.5
const HUM_ENDS_AT: float = 0.88
const MISSED_AFTER: float = 1.6
## "Two rings means: I'm here." The bikes are ready, they have called him, and somebody rings twice for him, as they have learned;
## whoever has rung already need not. By day and by night he has always answered. Then they say it, so long after the ring. (Whatever
## answered behind them on the road does not answer here either: ThirdBell comes on the ride alone.)
const RING_FOR_HIM_AFTER: float = 0.3
const NO_ANSWER_AFTER: float = 2.2
const BELL_REACH: float = 2.8
## From the scream until it is quiet and they can go and look for him.
const QUIET_AFTER: float = 6.0
const FOG_OPENS: float = 6.0
## The tape is watched: the fog thins, so slowly.
const FOG_THINS: float = 9.0
## The fallen camcorder films the grass and the fog for so long, or until somebody is so near.
const GRASS_SECONDS: float = 9.0
const GRASS_REACH: float = 6.0
## So near to what is left of him they see it.
const REMAINS_REACH: float = 5.5
## The frames of the fallen camera that join the team's tape (shares of it).
const TEAM_TAPE_AT: Array[float] = [0.1, 0.2, 0.3, 0.45]
## The last metres of the ride are on his tape.
const FILMS_FROM: float = 45.0
## Of the repair so many frames are on it; he lowers the camera when nobody has worked for so long (seconds).
const REPAIR_FRAMES: int = 16
## The first ones are always on it: past the trunk, and then near to them.
const WHERE_FRAMES: int = 8
const WORK_PAUSE: float = 0.6
## The one more in the group picture (ScareDirector's name for it); so long it is on the screen, and so long nothing comes.
const PHOTO: String = "photo_at_the_tree"
const PHOTO_SECONDS: float = 3.4
const NOTHING_SECONDS: float = 1.8
## They gather so near to the camera before the tape plays (TapeCircle).
const GATHER_REACH: float = 3.0
const TELL_EVERY: float = 4.0
## The fear of everybody after the tape (of 100): the meter shows for the first time.
const TAPE_FEAR: float = 60.0
## Nobody takes out a phone: after so long somebody does it without being asked, and the story goes on.
const PHONE_LIMIT: float = 45.0
const BUSH_LINE_EVERY: float = 9.0
## Back at the bikes: she comes only when all the living are so near to them. One who does not come is brought.
const BIKES_REACH: float = 9.0
## She waits this long for them to get on their bikes (nearer than CLOSE she waits for nothing).
const HEAD_START: float = 14.0
const CLOSE: float = 10.0
const TRIGGER_REACH: float = 3.5
const CORN_HALF_WIDTH: float = 45.0
## The field (metres along its track, `FieldRide`): her roar breaks off when all of them are in the corn, or the first is so far.
const HUNT_FROM: float = 30.0
## The farm's level takes the place of this one when she has gone after the whistle and nobody is hunted, with the first of
## them past CUT_FROM and the last past CUT_LAST; from CUT_ALONE on nobody is waited for.
const CUT_FROM: float = 220.0
const CUT_LAST: float = 100.0
const CUT_ALONE: float = 270.0
## A retry in the field: everybody in the saddle, so far into the corn and so far behind one another (metres), rolling.
const FIELD_CHECKPOINT: String = "cp1_6"
const RIDES_IN_AT: float = 9.0
const RIDES_APART: float = 2.2
const RIDES_AT: float = 3.0
## The fog has become the farm's night by then.
const FOG_GOES: float = 12.0
const RETRY_AFTER: float = 1.4
## After a death nothing hunts anybody until every peer has moved its player back.
const CALM_AFTER_RETRY: float = 1.5
## A kill scene that never reports back is given up on.
const KILL_LIMIT: float = 20.0
## After a kill in the chase that the team survives she stays over the body so long, then goes.
const CHASE_AFTER_KILL: float = 9.0
## A retry of the chase puts the bikes back in a file along the road, this far apart, starting this far ahead of the
## parking place where the team stands (never on top of anybody).
const BIKE_SPACING: float = 2.6
const BIKES_AHEAD: float = 4.0
## The line of the notebook for each part.
const OBJECTIVES: Dictionary[Phase, String] = {
	Phase.RIDE: "N1_OBJ_RIDE", Phase.REPAIR: "ROAD_OBJ_TYRES", Phase.SEARCH: "ROAD_OBJ_CHECK",
	Phase.PHONE: "CH1_OBJ_PHONE", Phase.AFTER: "ROAD_OBJ_BIKES", Phase.WALK: "FR_OBJ_ROAD", Phase.FIELD: "FR_OBJ_FIELD",
}
const HERD_YAWS: Array[float] = [0.4, 2.1, -1.3, 3.0, -0.2, 1.1]

var phase: Phase = Phase.SEAT
var phase_time: float = 0.0
var friend: RoadFriend
## He can be knocked off his bike on the ride.
var rammed: ArmanKnock
## Two rings: "I'm here", until the thorns.
var bell: ArmanBell
var third_bell: ThirdBell
var narrator: StoryNarrator
## Host: what is being said now.
var talk: Conversation
## The light out in the steppe (it is made with the level, after the story).
var light_talk: LightTalk
var bush: FearBush
var clues: RoadClues
## They look at his camera together.
var circle: TapeCircle
## What happens behind the tree, and what is left there.
var loss: TreeLoss
## Nobody goes after him while the bikes are flat.
var leash: FogLeash
## On the way there the insects of the whole steppe run over the road.
var swarm: LocustSwarm
## Beside one of them he begins to tell it, and they never hear the end.
var tuesday: TuesdayTalk
## The street lamps, and how they die on the way to the tree.
var lamps: RoadLamps
var events: RoadEvents
## The flat tyres and their repair.
var thorns: ThornStop
## She stands on the road behind them.
var reveal: CowReveal
var fog: RoadFog
## What his camcorder films on the way and at the tree: the tape they watch.
var footage: ArmanFootage
var cow: N1Zorka
## How she comes and goes: never in anybody's view.
var stage: CowStage
var herd: Array[HerdCow] = []
## The herd when she comes through it (`HerdScatter`).
var scatter: HerdScatter
## Back on the bikes after the tape: she runs them down the road, out of the herd and through the corn (`SteppeChase`).
var chase: SteppeChase
## Through the field to the farm: she hunts them by ear.
var field: FieldRide
## The camera of the tree is watched.
var tape_seen: bool = false

var _level: Node3D
var _steppe: Node3D
var _route: PackedVector3Array
var _lead: RideLead = RideLead.new()
var _held_clock: float = 0.0
var _is_moo_heard: bool = false
var _is_moo_talked: bool = false
var _is_quiet_said: bool = false
var _swarm_said: int = 0
## They have ridden on in the silence after the swarm for so long.
var _silence: float = 0.0
## How he takes his leave of them.
var goodbye: ArmanGoodbye
var _is_wave_missed: bool = false
## At the stop: he has set off (seconds), -1 until he has said that he goes.
var _gone_for: float = -1.0
var _give_me_clock: float = 0.0
var _bush_clock: float = 0.0
var _tell_clock: float = 0.0
## Who picked the camera up (a peer).
var _taker: int = 0
## He stands behind the trunk (seconds), -1 on the way there.
var _behind_for: float = -1.0
## Host: how far the repair was when last looked at, for how long nobody has worked, and whether he films them waiting.
var _share_seen: float = 0.0
var _idle_for: float = INF
var _is_wait_filmed: bool = false
var _is_missed: bool = false
## Host: somebody has rung for him behind the tree.
var _is_rung_for: bool = false
var _fog_closed: bool = false
## Host: how thick the fog has been made since the stop (RoadFog.clear_to).
var _fog_to: float = RoadFog.CLEAR_NONE
var _seen_remains: bool = false
var _warned: bool = false
var _is_phone_hinted: bool = false
## From the catch until the team stands at the retry point again.
var _restarting: bool = false
## Who held Arman's camera when the last of them was caught (0: nobody): they have it again after the retry.
var _camera_back_to: int = 0
var _calm: float = 0.0
var _kills: int = 0
var _rim: OmniLight3D
var _cracked: Node3D
var _retry_at: Vector3 = Vector3.INF
var _marks: Dictionary[String, Vector3] = {}
var _saved: Dictionary = {}
## Host: they have reached the corn: whoever dies from here on begins in it again. And they are being put into the saddle there.
var _is_in_the_field: bool = false
var _is_mounting: bool = false
var _patience: TeamPatience = TeamPatience.new()


static func create(level: Node3D) -> SteppeStory:
	var story: SteppeStory = SteppeStory.new()
	story.name = "Story"
	story._level = level
	story._steppe = level.get(&"steppe") as Node3D
	story.narrator = StoryNarrator.new()
	story.narrator.name = "Narrator"
	level.add_child(story.narrator)
	story.talk = Conversation.new(story.narrator)
	story.talk.said.connect(story._on_said)
	var start: Vector3 = SteppeKit.marker(story._steppe, "spawn_loc03") + Vector3(5.0, 0.2, 0.0)
	story.fog = level.get(&"fog") as RoadFog
	story.friend = RoadFriend.new()
	story.friend.name = "Friend"
	story.friend.position = start
	story.friend.rotation.y = -PI / 2.0
	level.add_child(story.friend)
	story.bell = ArmanBell.create(level, story.friend)
	WhoAnswers.create(level, story.bell)
	story.rammed = ArmanKnock.create(level, story.friend, story.narrator)
	story.rammed.may_fall = story.can_spare_him
	story.tuesday = TuesdayTalk.new(story.friend, story.talk, story.narrator)
	story.third_bell = ThirdBell.create(level, story.bell, story.friend)
	story.third_bell.may_come = story.is_followed
	story.bell.rung.connect(func(_peer: int, _voice: BikeBell.Voice) -> void:
		if story.phase == Phase.MENDED and story.loss.hum.is_missed() and not story._is_rung_for:
			story.phase_time = minf(story.phase_time, RING_FOR_HIM_AFTER)
			story._is_rung_for = true)
	story.cow = N1Zorka.new()
	story.cow.name = "Cow"
	story.cow.visible = false
	story.cow.collision_layer = 0
	level.add_child(story.cow)
	for label: Node in story.cow.find_children("*", "Label3D", true, false):
		(label as Label3D).visible = false
	level.add_child(story)
	return story


func _ready() -> void:
	set_physics_process(multiplayer.is_server())
	multiplayer.peer_connected.connect(_on_peer)
	multiplayer.peer_disconnected.connect(_on_peer_gone)
	RoadScenes.register()
	for point: String in [
			"spawn_loc03", "trigger_thorns", "marker_bikes_parked", "marker_friend_leaves_bike",
			"marker_group_wait", "marker_tree_evidence", "marker_field_steps_source", "trigger_cow_reveal",
			"trigger_herd_warn", "trigger_field_enter"]:
		_marks[point] = SteppeKit.marker(_steppe, point)
	# His own camcorder looks like this once it has fallen (TreeLoss); until then nobody sees it.
	_cracked = _steppe.find_child("event_tree_camera", true, false) as Node3D
	_cracked.get_parent().remove_child(_cracked)
	_cracked.visible = false
	_level.add_child(_cracked)
	clues = RoadClues.create(_level, _steppe, SteppeKit.marker(_steppe, "marker_arman_camera"))
	clues.camera_taken.connect(_on_camera_taken)
	circle = TapeCircle.create(_level)
	circle.tape_wanted.connect(func() -> void:
		if phase == Phase.GATHER:
			_play_the_tape())
	footage = ArmanFootage.create(_level)
	ArmanTapeView.attach.call_deferred(_level, footage)
	_let_her_through_the_herd()
	_build_rim()
	stage = CowStage.new(cow, func(shown: bool, at: Vector3, yaw: float) -> void: _apply_cow.rpc(shown, at, yaw))
	add_to_group(&"stateful")
	lamps = RoadLamps.create(_level, _steppe)
	events = RoadEvents.create(_level, lamps, friend, fog)
	events.says.connect(func(beats: Array) -> void: talk.play(beats, friend.global_position))
	events.hints.connect(_show_light_hint)
	events.one_more = OneMore.create(_level, _steppe, lamps)
	events.counted.connect(func() -> void: ScareDirector.tell(_level, "bus_stop", ScareRhythm.Kind.MEDIUM))
	thorns = ThornStop.create(_level, _steppe, friend)
	thorns.spare_given.connect(_on_spare_given)
	leash = FogLeash.create(_level, _marks["marker_bikes_parked"], TRUNK, _marks["marker_group_wait"])
	reveal = CowReveal.create(self, cow, stage, fog, LookLock.create(_level), narrator, _steppe, lamps)
	reveal.finished.connect(_on_revealed)
	reveal.lamp_is_back.connect(func() -> void: talk.play(ChapterOneTalks.LAMP_IS_BACK, _marks["marker_bikes_parked"]))
	reveal.stood.connect(func() -> void: talk.play(ChapterOneTalks.A_COW, _marks["marker_bikes_parked"]))
	reveal.bursts.connect(func(lamp: int) -> void: chase.burst(lamp))
	_build_loss()
	_build_herd()
	scatter = HerdScatter.create(self, cow, stage, herd)
	chase = SteppeChase.create(self, cow, stage, scatter, narrator, _steppe, lamps)
	chase.fog = fog
	chase.caught.connect(_on_chase_caught)
	chase.jumped.connect(func() -> void: talk.play(ChapterOneTalks.JUMPED, _marks["trigger_herd_warn"]))
	chase.landed.connect(func() -> void: talk.play(ChapterOneTalks.TURN_RIGHT, _marks["trigger_herd_warn"]))
	field = FieldRide.create(_level, cow, stage, FieldRoute.of(_steppe, _level.get_node(^"FarmField") as Node3D))
	field.caught.connect(_on_chase_caught)
	field.said.connect(_on_field_line)
	PhoneInHer.create(_level, field)
	_retry_at = _marks["marker_group_wait"]
	PhaseMeter.add_to(_level)


func _build_loss() -> void:
	# The ground is asked from the physics, which knows the new level only after its first step.
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	loss = TreeLoss.create(_level, friend, hiding_place(), TRUNK - _marks["marker_bikes_parked"], _cracked)
	narrator.said.connect(loss.hum.on_said)
	events.film_with(loss)
	footage.camcorder = loss.camcorder
	if multiplayer.is_server():
		footage.director = TreeTaken.create(loss)
		footage.director.remains.assign(clues.pieces() + [loss.cloth()])
	goodbye = ArmanGoodbye.new(friend, talk, footage, loss, WALK_SPEED)
	clues.place_camera(loss.camera_rest().origin, loss.camcorder)
	bush = FearBush.create(_level, loss.beside(0.0, TreeLoss.BUSHES_ON), loss.on, loss.grounded)
	swarm = LocustSwarm.create(_level, _steppe, ground_route(road_way()))
	swarm.passed.connect(func() -> void: talk.play(ChapterOneTalks.LOCUSTS_GONE, friend.global_position))
	if not _saved.is_empty():
		set_state(_saved)


## Where he stands: on the far side of the trunk, in one line with the bikes.
func hiding_place() -> Vector3:
	var on: Vector3 = ((TRUNK - _marks["marker_bikes_parked"]) * Vector3(1.0, 0.0, 1.0)).normalized()
	return ground_route([TRUNK + on * HIDES])[0]


## The herd is closed off for the players by an invisible wall; she comes through it.
func _let_her_through_the_herd() -> void:
	for node: Node in _steppe.find_children("*herd_barrier*", "PhysicsBody3D", true, false):
		cow.add_collision_exception_with(node)


## A weak cold light beside and above her, on her alone, so that her shape stands out from the dark.
func _build_rim() -> void:
	_rim = OmniLight3D.new()
	_rim.name = "Rim"
	_rim.light_color = Color(0.6, 0.72, 1.0)
	_rim.light_energy = 5.0
	FigureLight.limit(_rim)
	_rim.light_specular = 0.0
	_rim.omni_range = 9.0
	_rim.position = Vector3(2.4, 3.2, -1.6)
	cow.add_child(_rim)


## The herd of ordinary cows: they stand and chew and turn their heads after those who come near.
func _build_herd() -> void:
	var spots: PackedVector3Array = SteppeKit.markers(_steppe, "marker_herd_cow_")
	for index: int in spots.size():
		var one: HerdCow = HerdCow.new()
		one.name = "HerdCow%d" % index
		one.ear_tag = index + 1
		one.position = spots[index]
		one.rotation.y = HERD_YAWS[index % HERD_YAWS.size()]
		_level.add_child(one)
		herd.append(one)


func _on_peer(peer_id: int) -> void:
	if multiplayer.is_server():
		friend.send_state(peer_id)
		clues.send_state(peer_id)
		circle.send_state(peer_id)
		if loss != null:
			loss.send_state(peer_id)
		thorns.send_state(peer_id)
		fog.send_state(peer_id)
		reveal.send_state(peer_id)
		events.send_state(peer_id)
		_apply_cow.rpc_id(peer_id, cow.visible, cow.global_position, cow.rotation.y)
		chase.send_state(peer_id)
		if bush != null and bush.is_dreadful:
			_apply_dread.rpc_id(peer_id, true)


func _physics_process(delta: float) -> void:
	# Every peer: the locusts are in his face as well.
	if swarm != null and swarm.state in [LocustSwarm.State.COMING, LocustSwarm.State.BURST]:
		friend.frighten(HIS_FRIGHT)
	tick(delta)


## What ScareDirector asks: only on the road and when all is said. The corn is hers alone, also the few seconds of its lull.
func scares_wait() -> bool:
	return not talk.is_over() or phase not in [Phase.RIDE, Phase.WALK]


## What DreadDirector asks of a story.
func dread_cow_shown() -> bool:
	return cow.visible


func dread_quiet() -> bool:
	return field != null and field.is_on or phase in [Phase.RIDE, Phase.STOP, Phase.REPAIR, Phase.MENDED, Phase.SCREAM, Phase.SEARCH, Phase.GATHER, Phase.TAPE, Phase.PHONE, Phase.AFTER]


func dread_corn() -> bool:
	return phase == Phase.FIELD


## The story goes on with the living: the dead watch until the next checkpoint raises them, and nobody waits for them.
static func living(everybody: Array[Player]) -> Array[Player]:
	return everybody.filter(func(player: Player) -> bool: return not player.is_dead)


## Host: one step of the story. With nobody alive in the world nothing moves.
func tick(delta: float) -> void:
	var team: Array[Player] = living(Graybox.players(get_tree()))
	if not multiplayer.is_server() or team.is_empty() or loss == null:
		return
	if rammed.is_on():
		# He lies on the road: seconds, and the story stands still for them.
		return
	phase_time += delta
	stage.tick(delta, team)
	talk.tick(delta, _nearest_to(team, _marks["marker_bikes_parked"]).global_position if phase >= Phase.WALK else friend.global_position)
	_mind_the_bush(team, delta)
	for bike: Vehicle in _bikes():
		bike.not_yet = NOT_YET.get(phase, "")
	match phase:
		Phase.SEAT:
			_seat(team)
		Phase.RIDE:
			thorns.watch()
			_follow(team, delta)
			_film_the_ride()
			_ride_into_the_swarm(team, delta)
			_talk_on_the_ride(delta)
			# Until the locusts: what they leave behind is to be silent.
			if light_talk != null and _is_moo_talked and swarm.state == LocustSwarm.State.WAITING:
				light_talk.tick(team, team.size() + 1, delta)
			if swarm.is_over():
				events.tick(delta, team, talk.is_over())
			if friend.is_moving and _lead.is_waiting:
				_patience.wait_for(team, _patience.awake(team).filter(
					func(player: Player) -> bool: return _behind(player) > RideLead.GO_AT), delta, friend.global_position)
			elif friend.is_moving:
				_patience.waited = 0.0
			elif _patience.is_ready_on(team, _route, friend.distance, friend.global_position, NEAR_TEAM, delta):
				# Those behind are here; whoever rode on ahead is not waited for.
				_stop()
		Phase.STOP:
			_see_him_off(delta)
			# Some may still be rolling up the road: only the way to the tree is closed yet.
			leash.tick(team, true)
			_call_back(delta)
			_stopped(team)
		Phase.REPAIR:
			_see_him_off(delta)
			leash.tick(team)
			_call_back(delta)
			_repair(team, delta)
		Phase.MENDED:
			_see_him_off(delta)
			leash.tick(team)
			_film_the_wait()
			_hum(1.0)
			if not talk.is_over() or not loss.hum.is_missed():
				phase_time = 0.0
			if loss.hum.is_missed() and not _is_missed:
				if not _is_rung_for and phase_time >= RING_FOR_HIM_AFTER:
					_ring_for_him(team)
				if phase_time >= (NO_ANSWER_AFTER if _is_rung_for else MISSED_AFTER):
					_is_missed = true
					talk.play(ChapterOneTalks.MISSED, _marks["marker_bikes_parked"])
			elif phase_time >= SCREAM_AFTER and _behind_for >= SCREAM_AFTER:
				_scream()
		Phase.SCREAM:
			_scream_step()
		Phase.SEARCH:
			_search(team)
		Phase.GATHER:
			_gather(team, delta)
		Phase.PHONE:
			_wait_for_a_phone(team)
		Phase.AFTER:
			_after(team, delta)
		Phase.REVEAL:
			reveal.tick(delta)
		Phase.WALK:
			_walk(team, delta)
		Phase.FIELD:
			_field(team, delta)
		Phase.DONE:
			pass


func _enter(next: Phase) -> void:
	PhaseLog.note("steppe", str(Phase.find_key(next)), get_tree())
	phase = next
	phase_time = 0.0
	bell.answers = next in [Phase.SEAT, Phase.RIDE]
	_lead.reset()
	if OBJECTIVES.has(next):
		_objective(OBJECTIVES[next])


func _objective(key: String) -> void:
	if Notebook.current != null:
		Notebook.current.set_objective(key)


# ---- a saved game -------------------------------------------------------------------------------------

func get_state() -> Dictionary:
	return {"phase": int(phase), "falls": ArmanKnock.state(), "answers": WhoAnswers.state(), "march": MarchMemory.is_shared()}


## Host: the story goes on from the checkpoint (they are taken when the bikes are mended, after the recording and when she has
## shown herself), not from the start of the ride. Anything else in the save starts the ride again.
func set_state(state: Dictionary) -> void:
	if loss == null:
		# The level is still being built: as soon as it stands.
		_saved = state
		return
	var saved: Variant = state.get("phase")
	if not multiplayer.is_server() or not (saved is int or saved is float):
		return
	circle.finish()
	WhoAnswers.restore(state.get("answers"))
	ArmanKnock.restore(state.get("falls"))
	MarchMemory.restore(state.get("march"))
	if int(saved) in [Phase.MENDED, Phase.AFTER, Phase.REVEAL, Phase.FIELD]:
		thorns.skip()
		tuesday.skip()
		swarm.skip()
		events.skip(int(saved) == Phase.MENDED)
	if int(saved) == Phase.MENDED:
		friend.halt()
		friend.dismount(Transform3D(Basis(Vector3.UP, -PI / 2.0), ground_route([_marks["marker_bikes_parked"]])[0]))
		friend.film(true)
		loss.set_lamp(true)
		fog.clear_to(RoadFog.CLOSED, 0.0)
		_fog_closed = true
		_at_the_tree()
		_enter(Phase.MENDED)
	elif int(saved) in [Phase.AFTER, Phase.REVEAL, Phase.FIELD]:
		friend.halt()
		friend.dismount(Transform3D(Basis(Vector3.UP, -PI / 2.0), ground_route([_marks["marker_bikes_parked"]])[0]))
		loss.skip_to_end()
		clues.show_clues()
		clues.put_away()
		clues.free_camera()
		tape_seen = true
		_apply_dread.rpc(true)
		_apply_phones_away.rpc()
		_frighten()
		if int(saved) == Phase.AFTER:
			fog.clear_to(RoadFog.CLEAR_TAPE, 0.0)
			_enter(Phase.AFTER)
		elif int(saved) == Phase.FIELD:
			reveal.show_done()
			_enter(Phase.FIELD)
			_start_in_the_field()
		else:
			_retry_at = _marks["marker_group_wait"]
			reveal.show_done()
			_enter(Phase.WALK)


# ---- the ride and the stop ---------------------------------------------------------------------------

## Everyone is put in a saddle, one bike each, and the ride begins with a checkpoint.
func _seat(team: Array[Player]) -> void:
	if phase_time < SEAT_DELAY:
		return
	if DeathDirector.current != null and DeathDirector.current.dead_count() > 0:
		# Whoever fell with the bridge gets up now and rides with the others.
		DeathDirector.current.on_checkpoint(_marks["spawn_loc03"] + Vector3.UP * 0.4)
		team = Graybox.players(get_tree())
	_one_bike_each()
	var bikes: Array[Vehicle] = _bikes()
	var index: int = 0
	for player: Player in team:
		if index < bikes.size() and Vehicle.of_peer(player.get_multiplayer_authority(), get_tree()) == null:
			bikes[index].seat(player)
		index += 1
	_route = ground_route(road_way())
	friend.mount()
	friend.start(_route, 0.0)
	# He films the ride, the others behind him.
	friend.film(true)
	loss.set_lamp(true)
	_enter(Phase.RIDE)
	_checkpoint("cp1_2", _marks["spawn_loc03"])


## Host: of the whole ride only its end is on the tape: the rest of it need not be filmed.
func _film_the_ride() -> void:
	if footage.recording < 0 and PathWalker.length(_route) - friend.distance <= FILMS_FROM:
		footage.start(ArmanFootage.Part.RIDE)


## Where he comes to a stand: before the swarm until it is over, at the bus stop until he has filmed the dark, at the end.
## Host: on the ride, with neither the swarm nor the bus stop at hand in the next few seconds: then he may be knocked down.
func can_spare_him() -> bool:
	return phase == Phase.RIDE and not swarm.is_blocking() and events.state in [RoadEvents.State.WAITING, RoadEvents.State.PAST] \
		and _he_stops_at() - friend.distance >= SPARED_UNTIL


func _he_stops_at() -> float:
	return minf(PathWalker.length(_route), events.holds_him_at(_route) if swarm.is_over() else _swarm_at() - LocustSwarm.STANDS_OFF)


func _swarm_at() -> float:
	return PathWalker.project(_route, swarm.spot)


## The grass gets louder and louder, somebody says so; then they come. Nobody is interrupted for it.
func _ride_into_the_swarm(team: Array[Player], delta: float) -> void:
	var ahead: float = _swarm_at() - friend.distance
	if swarm.state == LocustSwarm.State.WAITING and not _is_moo_talked:
		return
	var was: LocustSwarm.State = swarm.state
	# While he rides beside them the first of them counts: it all begins where it always did.
	swarm.tick(delta, team, minf(ahead, _swarm_at() - _first_of(team) - _lead.gap) if friend.companion != null else ahead)
	if was != swarm.state:
		_swarm_said = 0
	var words: Array = LOCUST_WORDS.get(swarm.state, [])
	if _swarm_said < words.size() and swarm.clock >= float(words[_swarm_said][0]) and (swarm.state == LocustSwarm.State.BURST or talk.is_over()):
		talk.play(words[_swarm_said][1] as Array, friend.global_position)
		_swarm_said += 1
	var insects_said: bool = swarm.state == LocustSwarm.State.COMING and _swarm_said > 0
	tuesday.tick(delta, team, swarm, _is_moo_talked, insects_said, ahead)


## How far the first of them is along the way (metres).
func _first_of(team: Array[Player]) -> float:
	return team.map(func(player: Player) -> float: return RideLead.progress(_route, player.global_position)).max()


## Far off in the fields a cow, the first of the night; then the insects, the fog and the quiet.
func _talk_on_the_ride(delta: float) -> void:
	if not _is_moo_heard and phase_time >= MOO_AT:
		_is_moo_heard = true
		narrator.cue(StoryNarrator.MOO, friend.global_position + MOO_FROM, 9.0, 0.92, 300.0)
	if not _is_moo_talked and phase_time >= MOO_AT + MOO_TALK_AFTER:
		_is_moo_talked = true
		talk.play(ChapterOneTalks.MOO, friend.global_position)
	if swarm.is_over() and friend.is_moving:
		_silence += delta
	if not _is_quiet_said and talk.is_over() and _silence >= QUIET_AFTER_SWARM:
		_is_quiet_said = true
		talk.play(ChapterOneTalks.in_the_quiet(MarchMemory.is_shared()), friend.global_position)


## He says that he goes; he goes when he has said it.
func _on_said(key: String) -> void:
	if key.begins_with("S8_TREE") and phase == Phase.STOP:
		goodbye.begin(SpeechVoice.seconds(SPEAKER, tr(key), SpeechVoice.mood_of(key)))


## Whoever is led back out of the fog hears him.
func _call_back(delta: float) -> void:
	_give_me_clock -= delta
	# Whoever calls him when he hums no more gets no answer.
	if leash.is_leading() and _give_me_clock <= 0.0 and talk.is_over() and _gone_for >= 0.0 and not loss.hum.is_missed():
		_give_me_clock = BUSH_LINE_EVERY
		talk.play(ChapterOneTalks.GIVE_ME, friend.global_position)


func _mind_the_bush(team: Array[Player], delta: float) -> void:
	_bush_clock -= delta
	if bush == null or _bush_clock > 0.0 or not talk.is_over() or phase == Phase.TAPE:
		return
	var who: Player = bush.daring(team)
	if who != null:
		_bush_clock = BUSH_LINE_EVERY
		talk.play(ChapterOneTalks.BUSHES, who.global_position, who.get_multiplayer_authority())


static func _nearest_to(team: Array[Player], at: Vector3) -> Player:
	var best: Player = team[0]
	for player: Player in team:
		if player.global_position.distance_squared_to(at) < best.global_position.distance_squared_to(at):
			best = player
	return best


@rpc("authority", "call_local", "reliable")
func _apply_dread(on: bool) -> void:
	if on:
		PhoneMemory.it_is_past(PhoneMemory.HE_SCREAMS)
	if bush != null:
		bush.frighten(on)


## Every peer: how many of them are there, in their own language.
@rpc("authority", "call_local", "reliable")
func _apply_count(key: String, here: int, all: int) -> void:
	if key in ["CH1_GATHER", "CH1_AT_BIKES"]:
		_tell_own(tr(key) % [here, all])


@rpc("authority", "call_local", "reliable")
func _apply_phone_hint() -> void:
	_tell_own(tr("CH1_PHONE_HINT") % ControlBindings.label_of(&"phone"))


## Every peer: whoever stayed at home has written, and when the phone comes out now it cannot be answered (PhoneUnsent).
@rpc("authority", "call_local", "reliable")
func _apply_nobody_hears() -> void:
	var team: Array[Player] = Graybox.players(get_tree())
	for player: Player in team:
		if player.is_multiplayer_authority():
			var memory: PhoneMemory = PhoneMemory.of(player.character)
			memory.unanswered = AbsentFriends.waits_for_an_answer(memory, team)


## Every peer: his lens is on them.
@rpc("authority", "call_local", "reliable")
func _apply_wave_hint() -> void:
	_tell_own(tr("C1_HINT_WAVE") % ControlBindings.label_of(HandSignals.ACTION))


## Host: whoever has just left the game needs none.
func _show_light_hint(peer: int, on: bool) -> void:
	if peer == multiplayer.get_unique_id() or multiplayer.get_peers().has(peer):
		_apply_light_hint.rpc_id(peer, on)


## The one whose light is still on, or not on again: the key for it (in a saddle it is the key of every light).
@rpc("authority", "call_local", "reliable")
func _apply_light_hint(on: bool) -> void:
	_tell_own(tr("C1_HINT_LIGHT" if on else "C1_HINT_DARK").format({"torch": ControlBindings.label_of(&"flashlight")}))


## Every peer: nobody has the phone in the hand while the tape plays, nor before their eyes when she comes: they were asked to
## take it out at the tree.
@rpc("authority", "call_local", "reliable")
func _apply_phones_away() -> void:
	PhoneMemory.it_is_past(PhoneMemory.THE_TAPE_PLAYS)
	for player: Player in Graybox.players(get_tree()):
		if player.is_multiplayer_authority():
			player.pocket_light.shine(PocketLight.Kind.NONE)


func _tell_own(words: String) -> void:
	for player: Player in Graybox.players(get_tree()):
		if player.is_multiplayer_authority():
			player.message_requested.emit(words)


## His ride: the road bends, so along the artist's points, over the thorns and to where he leaves the bike.
func road_way() -> Array:
	var way: Array = [_marks["spawn_loc03"] + Vector3(5.0, 0.0, 0.0)]
	way.append_array(Array(SteppeKit.markers(_steppe, "path_road_")))
	way.append_array([_marks["trigger_thorns"], _marks["marker_bikes_parked"]])
	return way


## His way from the bikes down the slope and round the trunk to the far side of it.
func tree_way() -> PackedVector3Array:
	return ground_route([friend.position, _marks["marker_friend_leaves_bike"]]
		+ Array(SteppeKit.markers(_steppe, "marker_friend_path_")).slice(0, 2) + [ROUND_TRUNK, hiding_place()])


## For a test: the stop, without riding there first.
func player_stops_for_test() -> void:
	_stop()


## For a test: she has shown herself and waits for them to ride.
func enter_walk_for_test() -> void:
	reveal.show_done()
	_enter(Phase.WALK)


## Flat tyres. He gets off and leaves at once: he has to pee, behind the tree. The fog is thicker here than anywhere.
func _stop() -> void:
	friend.dismount(Transform3D(Basis(Vector3.UP, friend.rotation.y), friend.global_position))
	talk.play(ChapterOneTalks.THORNS, friend.global_position)
	if events.state != RoadEvents.State.PAST:
		events.skip(true)
	_gone_for = -1.0
	footage.pause()
	_fog_to = RoadFog.CLEAR_NONE
	_close_fog(RoadFog.THICK, FOG_CLOSES)
	_behind_for = -1.0
	_route = tree_way()
	friend.film(true)
	loss.set_lamp(true)
	_enter(Phase.STOP)


## Host, from the stop to the scream: what he still says, the fog closing behind him, and his place behind the trunk.
func _see_him_off(delta: float) -> void:
	if goodbye.tick(delta, living(Graybox.players(get_tree()))):
		_apply_wave_hint.rpc()
	if goodbye.is_leaving():
		goodbye.set_off()
		_gone_for = 0.0
		friend.start(_route, WALK_SPEED)
	if _gone_for < 0.0:
		return
	_gone_for += delta
	if _behind_for >= 0.0:
		_behind_for += delta
		return
	if not _fog_closed and PathWalker.length(_route) - friend.distance <= FOG_CLOSES_AT:
		_fog_closed = true
		_close_fog(RoadFog.HIDES_HIM, FOG_CLOSES)
	if not friend.is_moving:
		_at_the_tree()


## Host: from the stop to the scream the fog only ever gets thicker.
func _close_fog(to: float, seconds: float) -> void:
	if to < _fog_to - 0.01:
		_fog_to = to
		fog.clear_to(to, seconds)


## Nobody has tape. He has a roll in his bag; when he is gone and that one is lost, another lies there.
func _on_spare_given() -> void:
	narrator.message("ROAD_TAPE_LIES")


## Flat tyres: whoever still sits on a bike is put on their feet, and the repair begins.
func _stopped(team: Array[Player]) -> void:
	var riding: Array[Player] = team.filter(
		func(player: Player) -> bool: return Vehicle.of_peer(player.get_multiplayer_authority(), get_tree()) != null)
	if not riding.is_empty():
		if phase_time >= DISMOUNT_AFTER:
			for player: Player in riding:
				var ride: Vehicle = Vehicle.of_peer(player.get_multiplayer_authority(), get_tree())
				ride.dismount_to_walk(player.get_multiplayer_authority())
				# Off it for good: the bike stays where it is and nobody is left holding it.
				(ride.get_node(BikePush.NODE_NAME) as BikePush).release()
		return
	if _gone_for < REPAIR_AFTER:
		return
	# A bike for the dead too: they get up when the tyres are mended.
	var dead: int = DeathDirector.current.dead_count() if DeathDirector.current != null else 0
	thorns.begin(team.size() + dead)
	_enter(Phase.REPAIR)


## Every bike of the team rides again; the tape is used up.
func _repair(team: Array[Player], delta: float) -> void:
	thorns.tick(delta, team)
	var share: float = thorns.progress(team.size())
	if share > 0.0:
		_close_fog(RoadFog.closed_by_repair(share), RoadFog.REPAIR_SECONDS)
	_hum(share)
	_film_the_repair(share, delta)
	if not thorns.is_mended(team.size()):
		return
	thorns.finish(team)
	_enter(Phase.MENDED)
	talk.play(ChapterOneTalks.READY, _marks["marker_bikes_parked"])
	_checkpoint("cp1_3", _marks["marker_group_wait"])


## Host: from behind the tree he films them on their knees by the bikes, while somebody works, for so many frames.
func _film_the_repair(share: float, delta: float) -> void:
	_idle_for = 0.0 if share > _share_seen else _idle_for + delta
	_share_seen = share
	if _behind_for < 0.0:
		return
	var taken: int = footage.counts()[ArmanFootage.Part.TREE]
	var at_work: bool = (_idle_for <= WORK_PAUSE or taken < WHERE_FRAMES) and taken < REPAIR_FRAMES
	if at_work and footage.recording < 0:
		footage.start(ArmanFootage.Part.TREE)
	elif not at_work and footage.recording == ArmanFootage.Part.TREE:
		footage.hold(ArmanFootage.Part.TREE)
		footage.pause()


## Host: they are done with it, and he still films them: this goes on up to his scream.
func _film_the_wait() -> void:
	if _behind_for < 0.0:
		return
	footage.start(ArmanFootage.Part.TREE)
	if not _is_wait_filmed and footage.counts()[ArmanFootage.Part.TREE] >= WHERE_FRAMES:
		_is_wait_filmed = true
		footage.hold(ArmanFootage.Part.TREE)


## Host: how far they are with the bikes (0 to 1) tells what is heard from behind the tree. However quick they were, he is
## heard there first, and then he is not.
func _hum(share: float) -> void:
	var hum: TreeHum = loss.hum
	if hum.state == TreeHum.State.BEFORE and _behind_for >= HUMS_AFTER:
		hum.begin()
	elif share >= HUM_ENDS_AT and hum.hummed >= HUMS_AT_LEAST:
		hum.cut()
	elif hum.hummed >= BREATH_AFTER:
		hum.breathe()


## Behind the trunk he films the fog where they are.
func _at_the_tree() -> void:
	var at: Vector3 = hiding_place()
	friend.place(at, PathWalker.yaw_of(TRUNK - at))
	friend.stand_with(ArmanNpc.CLIP_AT_TREE)
	footage.close(ArmanFootage.Part.RIDE)
	_behind_for = 0.0
	_gone_for = maxf(_gone_for, 0.0)


## Host: two rings at the bikes, by whoever stands nearest to one, and nobody answers.
func _ring_for_him(team: Array[Player]) -> void:
	_is_rung_for = true
	var bikes: Array[Vehicle] = thorns.bikes_here()
	if bikes.is_empty():
		return
	var who: Player = _nearest_to(team, _marks["marker_bikes_parked"])
	var bike: Vehicle = bikes[0]
	for other: Vehicle in bikes:
		if other.global_position.distance_to(who.global_position) < bike.global_position.distance_to(who.global_position):
			bike = other
	_apply_ring_for_him.rpc(bike.get_path(), who.get_multiplayer_authority())


## Every peer: a hand on the bell of this bike, twice.
@rpc("authority", "call_local", "reliable")
func _apply_ring_for_him(at: NodePath, by: int) -> void:
	var bike: Vehicle = get_node_or_null(at) as Vehicle
	if bike == null or not _level.is_ancestor_of(bike):
		return
	var bar: Vector3 = bike.handlebar().global_position if bike.handlebar() != null else bike.global_position + Vector3.UP
	for player: Player in Graybox.players(get_tree()):
		if player.get_multiplayer_authority() == by and player.is_multiplayer_authority() and player.global_position.distance_to(bike.global_position) <= BELL_REACH:
			(player.get_node(^"Sync") as PlayerSync).gesture(&"interact", bar)
	var blow: Callable = func() -> void: AiSfx.play_at(bike, BikeBell.ONE_BLOW, bar, 1.0, BikeBell.REACH[BikeBell.Voice.CALM])
	blow.call()
	# The bike's own: it goes with it.
	var second: Tween = bike.create_tween()
	second.tween_interval(RoadFriend.RING_APART)
	second.tween_callback(blow)


# ---- the scream and what is left -----------------------------------------------------------------------

func _scream() -> void:
	_enter(Phase.SCREAM)
	narrator.cut_speech()
	loss.scream()


## The camcorder falls and films on from the grass. When it is quiet again they can go and look for him.
func _scream_step() -> void:
	if loss.has_fallen() and footage.recording == ArmanFootage.Part.TREE:
		footage.close(ArmanFootage.Part.TREE)
		footage.start(ArmanFootage.Part.TAKEN)
		clues.show_clues()
	if phase_time < QUIET_AFTER or not loss.is_over:
		return
	fog.clear_to(RoadFog.CLEAR_TREE, FOG_OPENS)
	events.silence(0.0)
	_seen_remains = false
	_enter(Phase.SEARCH)
	_apply_dread.rpc(true)
	talk.play(ChapterOneTalks.SCREAM, _marks["marker_bikes_parked"])
	narrator.message("ROAD_OBJ_CHECK")


## They go and look: his backpack, his jacket, blood that leads to the bushes, and the camera.
func _search(team: Array[Player]) -> void:
	if footage.recording == ArmanFootage.Part.TAKEN and (phase_time >= GRASS_SECONDS or _any_within(team, loss.spot, GRASS_REACH)):
		footage.close(ArmanFootage.Part.TAKEN)
	if not _seen_remains and _any_within(team, loss.spot, REMAINS_REACH):
		_seen_remains = true
		talk.play(ChapterOneTalks.REMAINS, loss.spot)
		_objective("ROAD_OBJ_CAMERA")


## Somebody has picked the camera up: they all come and watch it together.
func _on_camera_taken(player: Player) -> void:
	if phase != Phase.SEARCH or not multiplayer.is_server():
		return
	footage.close(ArmanFootage.Part.TAKEN)
	_taker = player.get_multiplayer_authority()
	_enter(Phase.GATHER)
	_tell_clock = TELL_EVERY * 0.5
	clues.put_away()
	clues.lift(player)
	circle.begin(clues.item, player, living(Graybox.players(get_tree())))
	talk.play(ChapterOneTalks.CAMERA, player.global_position, _taker)


func _gather(team: Array[Player], delta: float) -> void:
	circle.tick(delta, team, talk.is_over())
	if phase != Phase.GATHER:
		return
	if not CutscenePlayer.enabled and talk.is_over() and team.all(func(player: Player) -> bool: return player.global_position.distance_to(clues.camera_at) <= GATHER_REACH):
		# A level built on its own has no scenes: the story goes by its own clock.
		_play_the_tape()
		return
	_tell_clock -= delta
	if circle.here < team.size() and _tell_clock <= 0.0:
		_tell_clock = TELL_EVERY
		for player: Player in team:
			if not circle.has_in(player.get_multiplayer_authority()):
				_apply_count.rpc_id(player.get_multiplayer_authority(), "CH1_GATHER", circle.here, team.size())


func _play_the_tape() -> void:
	_enter(Phase.TAPE)
	circle.play()
	_apply_phones_away.rpc()
	loss.set_lamp(false)
	var args: Dictionary = {"spot": loss.spot, "away": loss.on, "counts": footage.counts(),
		"chase": ArmanReel.count(ArmanReel.CHASING_THE_MUG)}
	var scene: CutscenePlayer = CutscenePlayer.play_story_scene(_level, RoadScenes.TAPE, args)
	if scene == null:
		_tape_over()
	else:
		scene.finished.connect(func(_id: StringName, _skipped: bool) -> void: _after_the_tape(), CONNECT_ONE_SHOT)


## The camera goes back by itself to the picture from under the bridge, and one more stands in it: they look round, and there is
## nothing, and no sound either. Once in an evening; far from her own coming, the whole way to the bikes lies between.
func _after_the_tape() -> void:
	if not ScareDirector.has_been(PHOTO) and circle.show_one_more():
		ScareDirector.tell(_level, PHOTO, ScareRhythm.Kind.FALSE)
		_apply_silence.rpc(PHOTO_SECONDS + NOTHING_SECONDS)
		await get_tree().create_timer(PHOTO_SECONDS, false).timeout
		if not is_inside_tree() or phase != Phase.TAPE:
			return
		circle.finish()
		await get_tree().create_timer(NOTHING_SECONDS, false).timeout
		if not is_inside_tree() or phase != Phase.TAPE:
			return
	_tape_over()


## Every peer: the night holds its breath.
@rpc("authority", "call_local", "reliable")
func _apply_silence(seconds: float) -> void:
	ScareKit.of(_level).hush(ScareKit.HUSH_DOWN, clampf(seconds, 0.0, 10.0))


## They have heard the whistling. From here on fear is real; somebody thinks of the phones.
func _tape_over() -> void:
	tape_seen = true
	circle.finish()
	clues.free_camera()
	fog.clear_to(RoadFog.CLEAR_TAPE, FOG_THINS)
	_keep_on_the_team_tape()
	_frighten()
	_enter(Phase.PHONE)
	talk.play(ChapterOneTalks.WHISTLE, clues.camera_at)


func _frighten() -> void:
	if StressDirector.current != null:
		StressDirector.current.reveal(TAPE_FEAR)


## The first who looks at their phone finds no signal, and says what they all think. `phone_checked` comes from the light of
## the phone itself (PocketLight), which every peer shows.
func _wait_for_a_phone(team: Array[Player]) -> void:
	clues.tell_the_taker()
	if not talk.is_over():
		return
	if not _is_phone_hinted:
		_is_phone_hinted = true
		_apply_phone_hint.rpc()
		_apply_nobody_hears.rpc()
	var looks: Array[Player] = team.filter(func(player: Player) -> bool: return player.pocket_light.kind == PocketLight.Kind.PHONE)
	if looks.is_empty() and phase_time < PHONE_LIMIT:
		return
	var who: Player = looks[0] if not looks.is_empty() else _nearest_to(team, clues.camera_at)
	talk.play(ChapterOneTalks.NO_SIGNAL, who.global_position, who.get_multiplayer_authority())
	_enter(Phase.AFTER)
	EveningCount.count_this_one()
	_checkpoint("cp1_4", _marks["marker_tree_evidence"])


## They run back to the bikes. Nothing happens until all of them are there.
func _after(team: Array[Player], delta: float) -> void:
	clues.tell_the_taker()
	var bikes_at: Vector3 = _marks["marker_bikes_parked"]
	var late: Array[Player] = team.filter(func(player: Player) -> bool: return player.global_position.distance_to(bikes_at) > BIKES_REACH)
	if not _is_wave_missed and not goodbye.waved.is_empty() and talk.is_over() and phase_time >= 1.0:
		_is_wave_missed = true
		talk.play(ChapterOneTalks.HE_ASKED, bikes_at, goodbye.waved[0])
	_tell_clock -= delta
	if not late.is_empty() and late.size() < team.size() and _tell_clock <= 0.0:
		_tell_clock = TELL_EVERY
		_apply_count.rpc("CH1_AT_BIKES", team.size() - late.size(), team.size())
	if not talk.is_over() or not _patience.wait_for(team, late, delta, bikes_at):
		return
	_retry_at = _marks["marker_group_wait"]
	_enter(Phase.REVEAL)
	_apply_phones_away.rpc()
	_off_the_bikes()
	reveal.begin()


## She has grown before their eyes: the bikes, now.
func _on_revealed() -> void:
	if phase != Phase.REVEAL:
		return
	_checkpoint("cp1_5", _marks["marker_group_wait"])
	talk.play(ChapterOneTalks.TO_THE_BIKES, _marks["marker_bikes_parked"])
	_enter(Phase.WALK)


## His last recording joins the team's tape (evidence for the police): four frames of the fallen camera.
func _keep_on_the_team_tape() -> void:
	if TapeLog.current == null:
		return
	var taken: int = footage.counts()[ArmanFootage.Part.TAKEN]
	var stills: Array[Image] = []
	for slot: int in TapeStills.SLOTS:
		var picture: Image = footage.image(ArmanFootage.Part.TAKEN, int(float(taken) * TEAM_TAPE_AT[slot]))
		if picture != null:
			stills.append(picture)
	TapeLog.current.add_scripted_clip(Filmable.Category.ARMAN_TAPE, 35, stills)


# ---- the road forward --------------------------------------------------------------------------------

## Host: a rider cannot turn right round, and she stands behind them: everybody on their feet to see her.
func _off_the_bikes() -> void:
	for player: Player in living(Graybox.players(get_tree())):
		var ride: Vehicle = Vehicle.of_peer(player.get_multiplayer_authority(), get_tree())
		if ride != null:
			ride.dismount_to_walk(player.get_multiplayer_authority())


## At the mark, or past it anywhere in this part of the corn: nobody has to find the exact spot.
func _is_in_the_corn(team: Array[Player]) -> bool:
	var mark: Vector3 = _marks["trigger_field_enter"]
	return _any_within(team, mark, TRIGGER_REACH) or team.any(func(player: Player) -> bool:
		return player.global_position.z > mark.z and absf(player.global_position.x - mark.x) < CORN_HALF_WIDTH)


## She waits for them under her lamp; then she runs them down the road, to the herd and into the corn.
func _walk(team: Array[Player], delta: float) -> void:
	_calm = maxf(_calm - delta, 0.0)
	if _restarting or _calm > 0.0:
		return
	if not chase.is_on():
		reveal.keep_her(delta)
		_chase_begins(team)
	if _is_in_the_corn(team):
		_enter(Phase.FIELD)
		_open_the_field(FOG_GOES)
		return
	if chase.is_on():
		chase.tick(delta, team)
	if not _warned and chase.lamps_burst > 0:
		_warned = true
		talk.play(ChapterOneTalks.BEHIND, _marks["marker_bikes_parked"])


## The fog becomes the farm's night, and the farm's level is read in the background.
func _open_the_field(fog_goes: float) -> void:
	fog.hand_over(fog_goes)
	if ChapterDirector.current != null:
		ChapterDirector.current.expect_next_level(1)


## The first of the corn is a checkpoint: a death in the field never costs the road again. Not while she has somebody.
func _reach_the_field() -> void:
	_is_in_the_field = true
	var waits: Array[Player] = Graybox.dead(get_tree())
	_checkpoint(FIELD_CHECKPOINT, _marks["trigger_field_enter"])
	if DeathDirector.current != null and DeathDirector.current.dead_count() > 0:
		# Without a save running (a test, a joined game) they get up here all the same.
		DeathDirector.current.on_checkpoint(_marks["trigger_field_enter"] + Vector3.UP * 0.4)
	_seat_the_risen(waits)


## Whoever fell on the road rides in behind the last of the others, not on foot before her.
func _seat_the_risen(risen: Array[Player]) -> void:
	if risen.is_empty():
		return
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree() or phase != Phase.FIELD:
		return
	var others: Array[Player] = living(Graybox.players(get_tree())).filter(func(player: Player) -> bool: return not risen.has(player))
	var last: float = field.spread(others).y if not others.is_empty() else RIDES_IN_AT
	_mount(risen.filter(func(player: Player) -> bool: return is_instance_valid(player) and not player.is_dead), last - RIDES_APART)


## Host: these sit on free bikes on the track of the field, the first at this metre, the others behind, and roll.
func _mount(team: Array[Player], first: float) -> void:
	_one_bike_each()
	var free: Array[Vehicle] = _bikes().filter(func(bike: Vehicle) -> bool:
		return bike.driver() == 0 or team.any(func(player: Player) -> bool: return bike.driver() == player.get_multiplayer_authority()))
	for index: int in mini(team.size(), free.size()):
		var at: Vector2 = Vector2(first - RIDES_APART * index, 0.0)
		var way: Vector3 = field.route.way_at(maxf(at.x, 0.0))
		var bike: Vehicle = free[index]
		bike.rotation.y = atan2(-way.x, -way.z)
		bike.return_to(field.ground(at) + Vector3.UP * 0.1)
		Arrivals.send(team[index], field.ground(at) + Vector3.UP * 0.1)
		bike.seat(team[index])
		bike.roll(RIDES_AT)


## Host: the whole team in the saddle at the first of the corn (a retry, or a save from there); they know the silence.
func _start_in_the_field() -> void:
	_is_mounting = true
	_is_in_the_field = true
	_open_the_field(0.5)
	# A save puts everybody on their feet at its spawn point a moment from now.
	for frame: int in 4:
		await get_tree().physics_frame
		if not is_inside_tree():
			return
	_hide_cow()
	chase.give_her_away()
	_mount(living(Graybox.players(get_tree())), RIDES_IN_AT)
	await get_tree().physics_frame
	await get_tree().physics_frame
	if is_inside_tree() and phase == Phase.FIELD:
		field.begin(living(Graybox.players(get_tree())), true)
	_is_mounting = false


func _on_field_line(line: FieldHunt.Line, peer: int) -> void:
	var team: Array[Player] = living(Graybox.players(get_tree()))
	if team.is_empty():
		return
	talk.play(ChapterOneTalks.FIELD[line], team[0].global_position, peer)
	if line in [FieldHunt.Line.SLOW, FieldHunt.Line.HEARD]:
		_apply_soft_hint.rpc()


## Every peer: with the rule comes the key that obeys it, and again after the warning.
@rpc("authority", "call_local", "reliable")
func _apply_soft_hint() -> void:
	_tell_own(tr("FIELD_SOFT") % ControlBindings.label_of(&"crouch"))


## Through the field: first she is still behind the last of them, then she hunts them. When she has gone and nobody is
## hunted the farm's level takes over.
func _field(team: Array[Player], delta: float) -> void:
	if _is_mounting:
		return
	var ahead: Vector2 = field.spread(team)
	if not field.is_on:
		if _restarting or chase.phase == SteppeChase.Phase.HELD:
			return
		if not _is_in_the_field:
			_reach_the_field()
		if ahead.y < 0.0 and ahead.x < HUNT_FROM:
			if chase.is_on():
				chase.tick(delta, team)
			return
		chase.give_her_away()
		field.begin(team)
	field.tick(delta, team)
	if _restarting or field.is_held:
		return
	if not is_time_for_the_farm(ahead, field.hunt.is_quiet()):
		return
	_enter(Phase.DONE)
	field.hand_over()
	if ChapterDirector.current != null:
		ChapterDirector.current.complete_chapter(1, true)


## `ahead`: how far the first (x) and the last (y) of them are. Never while she has any of them under her.
static func is_time_for_the_farm(ahead: Vector2, is_quiet: bool) -> bool:
	return is_quiet and ahead.x >= CUT_FROM and (ahead.y >= CUT_LAST or ahead.x >= CUT_ALONE)


# ---- the cow ------------------------------------------------------------------------------------------

## Host: she is gone at once, behind a black screen or for a retry.
func _hide_cow() -> void:
	_forget_the_hunt()
	stage.cut()


# ---- the herd breaks ---------------------------------------------------------------------------------------

## Host: the last of them is on a bike, they have had their head start, or somebody walks up to her: she comes.
func _chase_begins(team: Array[Player]) -> void:
	if chase.phase != SteppeChase.Phase.READY:
		return
	var near: bool = cow.visible and _any_within(team, cow.global_position, CLOSE)
	if near or phase_time >= HEAD_START or SteppeChase.all_riding(team, get_tree()):
		reveal.let_go()
		chase.begin(team)


## She has one of them. While somebody else is alive that one dies and she goes on after the others; the dead one
## watches until the next checkpoint (the farm) raises them. With the last of them everybody starts again at the bikes.
func _on_chase_caught(player: Player) -> void:
	var deaths: DeathDirector = DeathDirector.current
	var others: Array[Player] = living(Graybox.players(get_tree()))
	others.erase(player)
	if deaths == null or others.is_empty():
		_caught(player)
		return
	_save_the_camera(player, others)
	cow.hold()
	if cow.has_meta(KillDirector.HANDLER):
		cow.remove_meta(KillDirector.HANDLER)
	if KillDirector.current != null:
		cow.set_combat(true, false)
	if KillDirector.current != null and cow.combat:
		cow.catch_player(player)
	else:
		deaths.kill(player.get_multiplayer_authority())
	await get_tree().create_timer(CHASE_AFTER_KILL, false).timeout
	if is_inside_tree() and not _restarting and phase != Phase.DONE:
		# The others ride on: so does she.
		if field.is_on:
			field.resume()
		else:
			chase.resume()


## Host: nobody goes back for what the dead one drops on the road: Arman's camera passes to one who rides on.
func _save_the_camera(victim: Player, others: Array[Player]) -> void:
	var camera: WorldItem = clues.item
	if not is_instance_valid(camera) or camera.holder_id != victim.get_multiplayer_authority():
		return
	camera.release(victim.global_position + Vector3.UP * 0.5, Vector3.ZERO)
	for other: Player in others:
		if camera.state == WorldItem.State.IN_WORLD:
			other.inventory.pick_up(camera)


## Host: whoever had Arman's camera has left the game in the chase: one who rides on has it now.
func _on_peer_gone(_peer_id: int) -> void:
	if not multiplayer.is_server() or not phase in [Phase.WALK, Phase.FIELD]:
		return
	# What they carried is on the road a moment later.
	await get_tree().create_timer(0.3, false).timeout
	if not is_inside_tree() or not is_instance_valid(clues.item):
		return
	for player: Player in living(Graybox.players(get_tree())):
		if clues.item.state == WorldItem.State.IN_WORLD:
			player.inventory.pick_up(clues.item)


func _forget_the_hunt() -> void:
	cow.hold()


@rpc("authority", "call_local", "reliable")
func _apply_cow(shown: bool, at: Vector3, yaw: float) -> void:
	cow.visible = shown
	if shown:
		FigureLight.mark(cow)
	# Her own pose updates would show her again on the other peers.
	cow.is_kept_hidden = not shown
	cow.collision_layer = 1 << 3 if shown else 0
	if not multiplayer.is_server():
		cow.snap_to(at, yaw)


## She has him. The kill scene plays when the session has a director; else the card alone.
func _caught(player: Player) -> void:
	_restarting = true
	_camera_back_to = clues.item.holder_id if is_instance_valid(clues.item) else 0
	_give_up_on_the_kill()
	cow.hold()
	var director: KillDirector = KillDirector.current
	if director != null:
		cow.set_meta(KillDirector.HANDLER, _start_over)
		cow.set_combat(true, false)
		if cow.combat:
			cow.catch_player(player)
	if director == null or not director.is_running_for(player.get_multiplayer_authority()):
		cow.voice.speak(&"cow_roar")
		_start_over(0, "")


## The kill scene reports its end (`_start_over`); should it ever not, the story does not wait for it.
func _give_up_on_the_kill() -> void:
	_kills += 1
	var mine: int = _kills
	await get_tree().create_timer(KILL_LIMIT, false).timeout
	if is_inside_tree() and _restarting and mine == _kills:
		_start_over(0, "")


## Host: the card goes up and everybody stands again where the road was last quiet.
func _start_over(victim_peer: int, _kill_id: String) -> void:
	var deaths: DeathDirector = DeathDirector.current
	if deaths != null and deaths.is_going_back():
		# The last heart gave out meanwhile: the whole team is on its way to the checkpoint already.
		_restarting = false
		return
	if deaths != null and victim_peer != 0:
		deaths.fall(victim_peer)
	if _level.has_method(&"card"):
		_level.card.rpc(_card_of_the_death(), false)
	await get_tree().create_timer(RETRY_AFTER, false).timeout
	if not is_inside_tree() or (deaths != null and deaths.is_going_back()):
		_restarting = false
		return
	_hide_cow()
	field.stop()
	chase.reset()
	var back_to: Vector3 = _marks["trigger_field_enter"] if _is_in_the_field else _retry_at
	if deaths != null:
		deaths.revive_all(back_to + Vector3.UP * 0.3)
	_level.call(&"back_to", back_to)
	_give_the_camera_back()
	if _is_in_the_field:
		_restarting = false
		reveal.show_done()
		_enter(Phase.FIELD)
		_start_in_the_field()
		return
	_warned = false
	_patience.waited = 0.0
	_restarting = false
	_calm = CALM_AFTER_RETRY
	# Back at the bikes, the card still black: she stands under her lamp and comes again when they ride.
	_park_the_bikes()
	reveal.show_done()
	_enter(Phase.WALK)


## In the field the card says what gave them away; on the road only a second time is "again".
func _card_of_the_death() -> String:
	if field.is_on and field.hunt != null:
		return FieldRide.CARDS[field.hunt.cause]
	return "MSG_CAUGHT" if _kills > 1 else FieldRide.CARDS[FieldHunt.Cause.CHASED]


func _give_the_camera_back() -> void:
	for player: Player in Graybox.players(get_tree()):
		if player.get_multiplayer_authority() == _camera_back_to and clues.item.state == WorldItem.State.IN_WORLD:
			player.inventory.pick_up(clues.item)


## Host: the bikes stand in a file at the parking place again, ahead of where the team stands (a retry of the chase).
func _park_the_bikes() -> void:
	var spot: Vector3 = _marks["marker_bikes_parked"]
	_one_bike_each()
	var bikes: Array[Vehicle] = _bikes()
	for index: int in bikes.size():
		bikes[index].return_to(spot + Vector3(BIKES_AHEAD + index * BIKE_SPACING, 0.4, 0.0))


# ---- helpers ------------------------------------------------------------------------------------------

func _checkpoint(checkpoint_id: String, spawn: Vector3) -> void:
	var service: CheckpointService = CheckpointService.current
	if service != null:
		service.reach(_level, checkpoint_id, spawn + Vector3.UP * 0.4, LEVEL_INDEX)


## Host: whoever has just got up has a bike too, and there is none too many (nobody sees them come: a cut).
func _one_bike_each() -> void:
	var bikes: TeamBikes = TeamBikes.of(_level)
	if bikes != null:
		bikes.settle(true)


func _bikes() -> Array[Vehicle]:
	var out: Array[Vehicle] = []
	for node: Node in get_tree().get_nodes_in_group(&"vehicles"):
		if _level.is_ancestor_of(node) and node is Vehicle:
			out.append(node as Vehicle)
	return out


func _all_within(team: Array[Player], at: Vector3, reach: float) -> bool:
	return team.all(func(player: Player) -> bool: return player.global_position.distance_to(at) < reach)


func _any_within(team: Array[Player], at: Vector3, reach: float) -> bool:
	return at.is_finite() and team.any(func(player: Player) -> bool: return player.global_position.distance_to(at) < reach)


## Arman leads as on every ride (RideLead): ahead of them, waiting for whoever falls behind; nobody rides far ahead.
func _follow(team: Array[Player], delta: float) -> void:
	var awake: Array[Player] = _patience.awake(team)
	if awake.is_empty():
		awake = team
	var riders: Array[float] = []
	for player: Player in awake:
		riders.append(RideLead.progress(_route, player.global_position))
	if swarm.is_blocking():
		_lead.reset()
		friend.speed = move_toward(friend.speed, 0.0, SKID * delta)
		return
	friend.speed = _lead.pace(friend.distance, riders, _he_stops_at(), delta, tuesday.beside(_route, _lead.gap)) * ThirdBell.hurry()
	_held_clock -= delta
	if _held_clock <= 0.0:
		_held_clock = HOLD_EVERY
		RideLead.hold_back_the_foremost(awake, _route, friend.distance)


## Host: she is behind them, on the ride after the locusts, while they are under way.
func is_followed() -> bool:
	return phase == Phase.RIDE and swarm != null and swarm.is_over() and friend.is_moving and friend.speed > 1.0 \
		and events.state in [RoadEvents.State.WAITING, RoadEvents.State.GOING_OUT, RoadEvents.State.PAST]


## How far this player is behind him along the way.
func _behind(player: Player) -> float:
	return friend.distance - PathWalker.project(_route, player.global_position)


## A way laid onto the ground, a point every metre and a half (world positions in, world positions out).
func ground_route(points: Array) -> PackedVector3Array:
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	var out: PackedVector3Array = []
	for index: int in points.size():
		var here: Vector3 = points[index] as Vector3
		var last: bool = index == points.size() - 1
		var next: Vector3 = here if last else points[index + 1] as Vector3
		var steps: int = 1 if last else maxi(ceili(here.distance_to(next) / 1.5), 1)
		for step: int in steps:
			var at: Vector3 = here.lerp(next, float(step) / steps)
			var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
				at + Vector3.UP * 3.0, at + Vector3.DOWN * 4.0, 1)
			if friend != null and friend.has_node(^"Solid"):
				query.exclude = [(friend.get_node(^"Solid") as AnimatableBody3D).get_rid()]
			var hit: Dictionary = space.intersect_ray(query)
			out.append(hit["position"] as Vector3 if not hit.is_empty() else at)
	return out
