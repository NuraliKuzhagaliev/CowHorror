class_name RiversideStory
extends Node
## Chapter 1 on the riverside maps, the host's side (docs/story/SCRIPT_CH1_2026-12-25.md; who says what is in
## ChapterOneTalks): the start under the bridge (BridgeIntro), half of his bar and two rings of his bell (`_gather`), the ride
## beside the friend, the shop of the petrol station with nobody at the till, the cashier who catches
## them at the door (CashierScare) and is paid, the scare in the toilet that only the friend sees, the walk over the
## broken bridge, and the ride down the road to the time skip, after which the story goes on in the steppe (SteppeStory).

enum Phase {
	GATHER, RIDE, FAR_RIDE, SHOPPING, CAUGHT, TALK, TO_TILL, PAYING, PAID, TO_DOOR, AT_DOOR, GOING_IN, INSIDE, COMING_OUT, CHECK, LEAVE,
	TO_BRIDGE, CROSSING, TO_SKIP, SKIP,
	## Nobody stands at the sign any more: only older saves can hold this number.
	SIGN,
}

const SPEAKER: String = "N1_SPK_ARMAN"
## The pace of the ride: the players' bikes go a little faster than this, he himself up to RideLead.BIKE_TOP.
const RIDE_SPEED: float = 6.0
const WALK_SPEED: float = 1.5
const FLEE_SPEED: float = 4.8
## How long he is in the toilet before he runs out: what climbs in at the window (ToiletScare) is over him then.
const INSIDE_SECONDS: float = 4.6
## He hears it and looks up at the window this long before.
const LOOKS_UP: float = 1.6
## In the shop he goes to the door of the toilet, finds it locked and waits by the coolers (model coordinates).
const IN_SPEED: float = 2.2
const WAY_TO_WAIT: PackedVector3Array = [Vector3(1572.4, 9.2, -103.75), Vector3(1574.6, 9.2, -103.85), Vector3(1578.6, 9.2, -104.2)]
## Somebody inside with the tape on them, this near the door, brings the cashier out.
const CATCH_NEAR: float = 1.9
## He comes out of the toilet only when the friend is this far from its door.
const WC_CLEAR: float = 1.6
## Arman reminds them of the tape this often; with the tape taken, of the door.
const SHOP_NAG_EVERY: float = 40.0
## At the till he asks for the money this often; after this long the friend pays for everybody.
const PAY_NAG_EVERY: float = 18.0
const PAY_LIMIT: float = 120.0
## ... and this long when nobody is left in the shop.
const OUTSIDE_LIMIT: float = 6.0
## While they lay their things down he does not ask for the money, and grumbles no oftener than this (seconds).
const PAY_NAG_AFTER: float = 9.0
const GRUMBLE_EVERY: float = 6.0
## A line is left on the screen this long before the next one takes its place.
const READ_SECONDS: float = 2.2
## He stands this far to the left of his parked bike at the start.
const BESIDE_BIKE: float = 0.95
## Out of the toilet he stops this far past its door and waits until somebody is this near. Nobody comes: he calls every so
## often. Then he sends them to look; they have looked when somebody stood in the room or looked in through the door for a
## moment. If nobody does, he looks himself after a while and they ride on: nothing here can hold the story up.
const PAST_THE_DOOR: float = 1.5
const TELL_REACH: float = 2.5
const CALL_EVERY: float = 3.2
const CALLS_AT_MOST: int = 1
const LOOK_SECONDS: float = 1.5
const LOOK_REACH: float = 3.6
const LOOK_DOT: float = 0.8
## All of that together takes no longer than this when nobody looks.
const DOOR_LIMIT: float = 12.0
const FLEE_BRAKING: float = 6.0
## Then he goes to his bike, quickly, on foot.
const TO_BIKE_SPEED: float = 2.2
## The old sign at the fork is passed on the bikes: from so far before it (metres of the way) he speaks of it, and his hand is
## stretched out to it from here until he is this far past it.
const SIGN_FROM: float = 17.0
const POINTS_FROM: float = 9.0
const POINTS_UNTIL: float = 1.5
## He turns to whom he talks to at this rate (radians a second).
const TURN_TO_TALK: float = 4.0
## By his bike he holds half of his bar out to somebody this near, for so long (metres, seconds).
const HALF_REACH: float = 5.0
const HALF_FOR: float = 7.0
## He speaks of the bell this long after that, and in the saddle asks once more whoever still stands (seconds).
const BELL_AFTER: float = 0.4
const HOP_ON_AFTER: float = 5.0
## By day he rides beside the nearest of them, this little ahead (metres), a little more to get across their line. He changes
## over to another one who is nearer by this much.
const BESIDE_AHEAD: float = 0.5
const CROSSES_AHEAD: float = 3.0
## With no room beside them he rides behind their shoulder.
const NO_ROOM_AHEAD: float = -2.6
const KEEPS_HIS_COMPANION: float = 4.0
## By the river nobody is held who is no further ahead than this (metres): there is room to race.
const FREE_BY_THE_RIVER: float = 25.0
## Down the hill and to the end of this map nobody is held at all: he films, they roll. The picture is cut as soon as all of
## them are this near to the end (metres), wherever he is by then.
const FREE_DOWN_THE_HILL: float = 250.0
const AT_THE_END: float = 8.0
## He is this near to the fence of the bridge: the players may lay hands on it (metres).
const GATE_NEAR: float = 30.0
## So near to the end of a way nobody knocks him off his bike any more (metres).
const SPARED_UNTIL: float = 32.0
## So many lamps have to come on for somebody before him until he says something about it.
const LAMPS_IN_A_ROW: int = 2
## The talks of the first ride begin at these metres of his route; between them the team passes the bench (BenchCouple).
const RIDE_TALKS_AT: Array[float] = [12.0, 205.0]
## The cut waits this long at most for the last words of the ride (s); then the friend's sentence is cut off.
const LAST_WORDS_LIMIT: float = 9.0
## Somebody who makes for the fence of the bridge before the shop is paid is told so, this often.
const BRIDGE_NEAR: float = 14.0
const NO_TAPE_EVERY: float = 20.0
## His way in the model's own coordinates (both locations share one frame).
const ROUTE_FAR: PackedVector3Array = [
	Vector3(1376.0, 9.6, -78.6), Vector3(1434.7, 9.6, -70.6), Vector3(1480.0, 9.6, -66.0), Vector3(1520.0, 9.6, -60.0),
	Vector3(1553.2, 9.6, -58.2), Vector3(1560.0, 9.4, -80.0), Vector3(1565.5, 9.2, -96.0),
]
const PARKING: Vector3 = Vector3(1565.5, 9.2, -97.3)
## Into the shop and down the hall to the toilet door: the way in from the bike rack, then the way through the door.
const WAY_IN: PackedVector3Array = [
	Vector3(1565.5, 9.2, -96.0), Vector3(1576.5, 9.2, -96.7), Vector3(1577.1, 9.2, -103.4), Vector3(1574.6, 9.2, -103.85),
	Vector3(1572.4, 9.2, -103.75), Vector3(1572.27, 9.2, -105.5),
]
## The way to the door ends here (index into WAY_IN: marker_azs_toilet_door_out), and the toilet starts after it.
const AT_DOOR_INDEX: int = 4
## Where the senior man stands behind the counter (model coordinates), turned to the customer's side of it.
const CASHIER_AT: Vector3 = Vector3(1582.8, 9.19, -99.98)
const CASHIER_YAW: float = -1.718
## The newspaper on the counter (paper_news_02), with the smeared notice about the cow; read from this near.
const NOTICE_REACH: float = 2.6
## So much of its face has to be turned to them (1: straight), and the door hangs back for them this long, once (seconds):
## the big letters are seen, and whoever just walks in does not run against the glass. The words are read out either way.
const NOTICE_FACES: float = 0.35
const NOTICE_WAITS: float = 0.3
const NOTICE_LINE: String = "S3_FLYER"
## The toilet room in model coordinates (x and z): the artist's 2.7 x 2.9 m room in the far left corner of the hall.
const TOILET: Rect2 = Rect2(1570.9, -107.5, 3.0, 3.1)
## Back to the bridge, over it on foot, and on down the road to the time skip (model coordinates).
## The third stretch keeps to the red path: beside it there are lamp posts.
const ROUTE_BACK: PackedVector3Array = [
	Vector3(1565.5, 9.2, -97.3), Vector3(1560.0, 9.4, -80.0), Vector3(1553.2, 9.6, -58.7), Vector3(1513.0, 9.6, -61.5),
	Vector3(1505.6, 9.6, -59.0),
]
const ROUTE_OVER: PackedVector3Array = [
	Vector3(1505.6, 9.6, -59.0), Vector3(1505.6, 9.7, -53.0), Vector3(1505.6, 10.5, -39.5), Vector3(1506.2, 10.8, -23.8),
	Vector3(1505.7, 10.7, -19.5), Vector3(1504.65, 10.2, -10.9), Vector3(1503.6, 9.4, -2.4), Vector3(1502.4, 7.1, 0.9),
	Vector3(1500.0, 6.8, 5.0), Vector3(1498.0, 6.3, 12.0), Vector3(1495.9, 5.3, 24.6), Vector3(1493.6, 4.3, 40.0),
	Vector3(1492.4, 3.5, 51.0), Vector3(1495.0, 3.4, 53.4), Vector3(1501.0, 3.4, 53.6),
]
## Before the first of them is where it falls they see that it ends in the air: so far before (metres).
const EDGE_SEEN_FROM: float = 7.0
## He lets them by where the deck is still wide, and comes no nearer to its end than this before it goes (metres of the deck).
const LETS_BY_AT: float = 15.0
const HIS_LAST_STOP: float = 37.5
## So far behind the hindmost of them (metres), at this pace, setting off so quickly (m/s, m/s²).
const BEHIND_THEM: float = 2.4
const FOLLOWS_AT: float = 3.4
const SETS_OFF: float = 7.0
## The jolt of the bridge going takes his feet from him for so long (seconds).
const STUMBLES_FOR: float = 0.5
## When the last of the bridge is down he films the gap for so long, some steps from its edge.
const GAP_SECONDS: float = 4.5
## Where the gap is (model coordinates).
const GAP_AT: Vector3 = Vector3(1505.0, 7.0, -22.0)
## Where they see him run (model coordinates): their eyes are drawn round to him once, gently, as the bridge goes. Whoever
## holds him sees the rest over his head; the others look where they like, and if nobody has a hand for him all of them see the
## whole span break and go down into the river. When he is out nobody says a word for a moment.
const HE_RUNS_TO: Vector3 = Vector3(1503.0, 7.9, -2.0)
const GAP_SOFT: float = 0.9
## Their eyes narrow on it so far meanwhile (degrees).
const GAP_VIEW: float = 40.0
const GAP_SILENCE: float = 0.5
## Somebody is this far before him on the bridge (metres), or it is down: he may run so fast.
const RUN_AFTER_FROM: float = 6.0
const RUN_AFTER_SPEED: float = 5.8
## From the gap in the parapet of the embankment, where they get on (marker_bike_mount), along the old road past the blue
## sign, where the picture cuts to the evening on the river road.
const ROUTE_ROAD: PackedVector3Array = [
	Vector3(1501.0, 3.4, 53.6), Vector3(1521.7, 1.5, 55.5), Vector3(1575.0, 0.1, 62.6),
]
## The steppe's map lies on where this road ends; from its end the farm is so far ahead and so far to the right (metres).
const FARM_FROM_THE_END: Vector2 = Vector2(430.0, 745.0)
## He comes off his bike so far before the fence (metres): whoever wants to move it is not kept from it.
const FALLS_BEFORE: float = 4.0
const PUSH_SPEED: float = 1.5
## After the station he sets off this long after the last words, so nobody is left putting their bike away.
const LEAVE_SECONDS: float = 5.0
## Somebody has to be this near before he goes on to the next thing.
const NEAR_TEAM: float = 18.0
const HURRY_EVERY: float = 11.0
## On foot over the bridge he stays this little way in front of the foremost.
const WALK_GAP: float = 4.0
## ... and may walk a little faster than they push their bikes to get there.
const CATCH_UP: float = 1.2
## A rider far ahead of the company is told their speed this often (Vehicle.hold_back).
const HOLD_EVERY: float = 0.2
## Somebody this near the end of the way (metres, flat) has arrived there: he finishes it and waits for them.
const ARRIVE_NEAR: float = 25.0
## The toilet door (model coordinates): he reaches for it, then it swings.
const WC_DOOR: Vector3 = Vector3(1572.77, 10.2, -104.46)
## They are all at the end of the old road: this long until the picture cuts to the evening.
const SKIP_AFTER_SECONDS: float = 0.2
## With the mug: this many talks are behind them when the night begins, and so long after it they go on (seconds).
const NIGHT_LINE: int = 2
const NIGHT_TALK_AFTER: float = 4.0
## Somebody behind them with a mug has so long for it (seconds).
const BEHIND_AT_MOST: float = 18.0
## Between two keys nobody has needed before (seconds).
const KEYS_APART: float = 4.0
const REACH_SECONDS: float = 0.7
const OPEN_AFTER: float = 1.4
## The moment he stands frozen in the doorway before he runs.
const FRIGHT_SECONDS: float = 0.5
## Arman films a little of each part of the day; the camera's beep ends a recording at every time skip.
const CLIP_SECONDS: float = 16.0
const BEEP: String = "res://assets/audio/map_v15/camera_beep_stop.wav"
## Here the broken bridge comes into sight (marker_bridge_first_view, model coordinates).
const FIRST_VIEW: Vector3 = Vector3(1434.68, 9.6, -70.61)
const DOOR_PATH: NodePath = ^"RiversideFar/DoorWc"
## This level's index in Main.LEVELS, and the checkpoint after the first time skip.
const LEVEL_INDEX: int = 12
const CHECKPOINT: String = "cp1_1"
## After the first scene: whoever starts again does not have to see it again.
const START_CHECKPOINT: String = "cp1_0"
## So far back towards the city from the start he calls (m), and not again for so long (s).
const WRONG_WAY_AFTER: float = 14.0
const WRONG_WAY_EVERY: float = 25.0
## Before the bridge: a fall off it kills, so nobody rides to the station again for it. The team gets up on the road
## before the blocks, a good way from any edge (model coordinates).
const BRIDGE_CHECKPOINT: String = "cp1_1_b"
## After the till: the shop is paid for, Arman goes to the toilet. The team gets up in the yard, clear of the pumps.
const STATION_CHECKPOINT: String = "cp1_1_c"
const IN_THE_YARD: Vector3 = Vector3(1561.0, 9.3, -92.0)
const BEFORE_BRIDGE: Vector3 = Vector3(1508.0, 9.6, -66.0)
## Somebody who stays in the toilet with him for this long: then they stay, and the door is shut behind both of them.
const PUTS_UP_AFTER: float = 5.0
const BUSY_EVERY: float = 8.0
## The door that flies open sends whoever stands before it back: from so near (metres), so fast (m/s).
const DOOR_HITS: float = 1.15
const DOOR_SENDS: float = 2.6
## The line of the notebook for each part.
const OBJECTIVES: Dictionary[Phase, String] = {
	Phase.RIDE: "N1_OBJ_RIDE", Phase.FAR_RIDE: "N1_OBJ_RIDE", Phase.SHOPPING: "SHOP_OBJ_TAPE",
	Phase.PAYING: "SHOP_OBJ_PAY", Phase.PAID: "N1_OBJ_WAIT", Phase.INSIDE: "N1_OBJ_WAIT",
	Phase.CHECK: "N1_OBJ_TOILET", Phase.LEAVE: "N1_OBJ_RIDE",
}

var phase: Phase = Phase.GATHER
var phase_time: float = 0.0
## Seconds he stays inside; tests shorten it.
var inside_seconds: float = INSIDE_SECONDS

var friend: RoadFriend
var narrator: StoryNarrator
## Host: what is being said now; a new talk takes the place of the old one.
var talk: Conversation
## The first scene; null when a test has no use for it.
var intro: BridgeIntro
## Two rings: "I'm here".
var bell: ArmanBell
## What he shares with them by the bikes.
var half: HalfBar
## He can be knocked off his bike on every ride (ArmanKnock).
var rammed: ArmanKnock
## His mug and the tag with it; null: the chapter without it (MugGame.MUG_GAME).
var mug: MugGame
## A new key was shown so long ago (seconds): the next one waits.
var _key_ago: float = 100.0
var _wrong_way_in: float = 0.0
var cashier: CashierNpc
## The shop, its door and the cashier's scene (`open_shop`).
var shop: AzsShop
var scare: CashierScare
var shop_door: Door
## What he films with, and the recordings of the day.
var camcorder: ArmanCamcorder
var footage: ArmanFootage
## The two on the bench by the first ride; none in a test that has the story alone.
var couple: BenchCouple:
	set(value):
		couple = value
		if value != null:
			hush = BenchHush.create(_level, value, friend, bell, mug, talk)
## They pass the two quietly; the lamps by the river that come on before whoever is first.
var hush: BenchHush
var lamps: RideLamps:
	set(value):
		lamps = value
		lamps.came_on_for_a_player.connect(_on_lamps_for_them)
var _is_traitor_said: bool = false
var _is_grass_said: bool = false
var _grumbled: PackedInt32Array = []
var _grumbles_at: float = 0.0
## What they hold out to him; none in a test that has the story alone.
var goods_talk: ShownGoods:
	set(value):
		goods_talk = value
		goods_talk.may_show = func() -> bool: return phase < Phase.CAUGHT or phase >= Phase.PAYING
## Those on the window of the shop; none in a test that has the story alone.
var locusts: WindowLocusts
## The bridge that falls; none in a test that has the story alone.
var collapse: BridgeCollapse:
	set(value):
		collapse = value
		collapse.collapsed.connect(_on_bridge_falls)
		collapse.way_back_gone.connect(_on_way_back_gone)
## He comes off his bike once, before the fence; none in a test that has the story alone.
var spill: ArmanSpill
## The light out in the steppe; none in a test that has the story alone.
var light_talk: LightTalk
## Whose hand he hangs by at the end of it; none in a test that has the story alone.
var hand: BridgeHand:
	set(value):
		hand = value
		hand.called.connect(_on_he_calls)
		hand.climbed_out.connect(_on_climbed_out)
## The notice on the glass door and the note on the counter; none in a test that has the story alone.
var notes: ShopNotes:
	set(value):
		notes = value
		if value != null and value.door != null:
			value.door.stays_shut_for = _door_waits_for
var _door_waits: float = NOTICE_WAITS
var _is_notice_next: bool = false
## The old sign at the fork; none in a test that has the story alone.
var fork_sign: VillageSign
## Draws their eyes round to the bridge when it goes; none in a test that has the story alone.
var look: LookLock
## The builders' fence before the bridge; none in a test that has the story alone.
var gate: BridgeGate
## Waiting for the whole team, but not for ever (the level asks it who is away from the keyboard).
var patience: TeamPatience = TeamPatience.new()

## The steps of the start: the first scene, he walks to his bike and tells them the plan, waits in the saddle. NONE: the
## picture is cut to the second map. BAR and BELL: beside his bike he shares his bar, then says what two rings mean.
enum GatherStep { INTRO, TO_BIKE, WAITING, NONE, BAR, BELL }

var _level: Node3D
var _line: int = 0
var _gather_step: GatherStep = GatherStep.INTRO
## His pace on the way (one rule for every ride, and for the walk over the bridge).
var _lead: RideLead = RideLead.new()
var _held_clock: float = 0.0
## After the fall: he hangs over the edge (HANGING), they catch their breath, he films the gap, they go on.
enum GapStep { BEFORE, TALKING, FILMING, AFTER, HANGING }
var _gap: GapStep = GapStep.BEFORE
var _gap_clock: float = 0.0
var _rest_of_way: PackedVector3Array
## He stands before the fence of the bridge and works at it.
var _is_at_gate: bool = false
## The way from the toilet to his bike.
var _way_out: PackedVector3Array
## The metres of the way over the bridge where he waits for the fall.
var _hold_at: float = INF
## Nobody gave him a hand in time, or somebody had him when the span went into the water.
var _is_left_alone: bool = false
var _was_helped: bool = false
var _is_edge_seen: bool = false
var _is_noted: bool = false
var _route: PackedVector3Array
var _busy_clock: float = -100.0
## What climbs in at the window of the toilet, and is gone when they look.
var claws: ToiletScare
## Before that they knock at his door.
var knock: ToiletKnock
## Their own chase, for the tape behind the tree.
var chase: ChaseFootage
var _hurry_clock: float = 0.0
var _blocked_for: float = 0.0
## Host: somebody will not come out of the toilet, and he has given up asking; who was in there with him when it came.
var _puts_up_with_them: bool = false
var _witnesses: PackedInt32Array = []
## In the shop: how far he has got (0 on his way in, 1 at the locked door, 2 aside, 3 waiting), and the next reminder.
var _shop_step: int = 0
var _step_time: float = 0.0
var _nag_at: float = 0.0
var _is_tape_seen: bool = false
## Host: how long nobody has been in the shop while the bill is open.
var _outside_for: float = 0.0
## Arman paid the bill for everybody.
var _has_he_paid: bool = false
var _is_bridge_seen: bool = false
## What two rings mean has been said, and somebody has rung.
var _is_bell_said: bool = false
var _has_rung: bool = false
var _is_hopping: bool = false
var _gather_clock: float = 0.0
var _is_sign_seen: bool = false
var _is_fence_told: bool = false
## At the door of the toilet since he ran out of it (seconds).
var _at_wc_for: float = 0.0
var _is_smart_said: bool = false
var _was_inside: bool = false
## At the toilet: he has told them, how long somebody has looked in, how often he has called, who looked.
var _has_told: bool = false
var _is_on_his_way_out: bool = false
var _looked_for: float = 0.0
var _calls: int = 0
var _no_tape_clock: float = 0.0


static func create(level: Node3D) -> RiversideStory:
	var story: RiversideStory = RiversideStory.new()
	story.name = "Story"
	story._level = level
	story.narrator = StoryNarrator.new()
	story.narrator.name = "Narrator"
	level.add_child(story.narrator)
	story.talk = Conversation.new(story.narrator)
	story.friend = RoadFriend.new()
	story.friend.name = "Friend"
	story.friend.position = RiversideKit.ROUTE[0]
	story.friend.rotation.y = PathWalker.yaw_of(RiversideKit.ROUTE[1] - RiversideKit.ROUTE[0])
	level.add_child(story.friend)
	story.friend.stand_beside(story.friend.transform, BESIDE_BIKE, RiversideKit.SPAWN)
	level.add_child(story)
	story.camcorder = ArmanCamcorder.new()
	story.camcorder.name = "Camcorder"
	level.add_child(story.camcorder)
	story.friend.carry_camera(story.camcorder)
	story.footage = ArmanFootage.create(level)
	story.footage.camcorder = story.camcorder
	story.footage.keeper = story.friend
	story.intro = BridgeIntro.create(level, story.friend, story.narrator, story.footage)
	story.intro.finished.connect(story._on_intro_over)
	story.half = HalfBar.create(level, story.friend)
	story.bell = ArmanBell.create(level, story.friend)
	story.bell.rung.connect(story._on_rung)
	WhoAnswers.create(level, story.bell)
	MarchMemory.listen(story.talk)
	AbsentFriends.create(level, story)
	story.patience.before_bringing = story._put_in_a_saddle
	story.rammed = ArmanKnock.create(level, story.friend, story.narrator)
	story.rammed.may_fall = story.can_spare_him
	story.rammed.is_rough = story._is_tag_on
	if MugGame.MUG_GAME:
		story.mug = MugGame.create(level, story.friend, story.talk)
		story.mug.may_begin = story._may_begin_a_game
		story.mug.may_speak = func() -> bool: return story._may_speak(Graybox.players(story.get_tree()))
		story.bell.rung.connect(story.mug.on_rung)
	# A weak lamp over the bike rack: without it the station's yard is black and the bikes cannot be found.
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.name = "ParkingLamp"
	lamp.omni_range = 9.0
	lamp.light_color = Color(1.0, 0.72, 0.42)
	lamp.light_energy = 1.8
	lamp.position = RiversideKit.to_world(PARKING) + Vector3.UP * 3.2
	level.add_child(lamp)
	return story


## Where the farm lies in the world of this level (FarLight).
static func farm_place() -> Vector3:
	var end: Vector3 = RiversideKit.to_world(ROUTE_ROAD[2])
	var on: Vector3 = end - RiversideKit.to_world(ROUTE_ROAD[1])
	on = Vector3(on.x, 0.0, on.z).normalized()
	return end + on * FARM_FROM_THE_END.x + on.cross(Vector3.UP) * FARM_FROM_THE_END.y


func _ready() -> void:
	set_physics_process(multiplayer.is_server())
	add_to_group(&"stateful")
	multiplayer.peer_connected.connect(_on_peer)
	RoadScenes.register()
	var station: Node3D = _level.get_node(^"RiversideFar") as Node3D
	(station.find_child("npc_cashier_placeholder", true, false) as Node3D).visible = false
	cashier = CashierNpc.create(station, narrator, CASHIER_AT, CASHIER_YAW)
	cashier.take_register(station)
	cashier.talk = talk
	claws = ToiletScare.create(_level, station)
	knock = ToiletKnock.create(_level, _level.get_node(DOOR_PATH) as Door, friend, talk)
	knock.is_within = is_in_toilet
	PhaseMeter.add_to(_level)


## Every peer: the shop of the station with its glass door. The toilet is locked until the cashier comes out of it.
func open_shop(goods: AzsShop, entrance: Door) -> void:
	shop = goods
	shop_door = entrance
	var wc: Door = _level.get_node(DOOR_PATH) as Door
	wc.is_locked = true
	wc.locked_message = "MSG_LOCKED_INSIDE"
	shop_door.locked_message = "MSG_LOCKED_HELD"
	scare = CashierScare.create(_level, _level.get_node(^"RiversideFar") as Node3D, cashier, narrator, shop_door, wc, friend)
	scare.blocked.connect(func() -> void: talk.play(ChapterOneTalks.HEY, cashier.figure.global_position))
	scare.revealed.connect(_on_cashier_revealed)
	scare.at_counter.connect(_on_cashier_at_counter)
	shop.paid.connect(func(_player: Player) -> void: _on_paid())
	shop.put_down.connect(func(_player: Player, good: int) -> void: _on_put_down(good))


func _on_peer(peer_id: int) -> void:
	if multiplayer.is_server():
		friend.send_state(peer_id)


func _physics_process(delta: float) -> void:
	tick(delta)


## Host: one step of the story. With nobody in the world nothing moves.
func tick(delta: float) -> void:
	var team: Array[Player] = Graybox.players(get_tree())
	if not multiplayer.is_server() or team.is_empty():
		return
	if not _is_noted:
		_is_noted = true
		PhaseLog.note("riverside", str(Phase.find_key(phase)), get_tree())
	phase_time += delta
	_key_ago += delta
	if rammed != null and rammed.is_on():
		# He lies on the road: seconds, and the story stands still for them.
		phase_time -= delta
		return
	if mug != null:
		mug.tick(delta)
	if couple != null and phase in [Phase.GATHER, Phase.RIDE]:
		couple.overhear(team, narrator, delta)
		if phase == Phase.RIDE:
			hush.tick(team, delta)
	if _may_speak(team):
		talk.tick(delta, friend.global_position)
	if light_talk != null and (phase == Phase.TO_SKIP or phase == Phase.CROSSING and _gap in [GapStep.FILMING, GapStep.AFTER]):
		light_talk.tick(team, team.size() + 1, delta, _until_the_cut(team) if phase == Phase.TO_SKIP else INF)
	_mind_the_bridge(team, delta)
	_mind_the_city(team, delta)
	match phase:
		Phase.GATHER:
			_gather(team, delta)
		Phase.RIDE:
			_ride(team, delta)
		Phase.FAR_RIDE:
			_far_ride(team, delta)
		Phase.SHOPPING:
			_shopping(team, delta)
		Phase.TALK:
			_talk_at_the_door()
		Phase.PAYING:
			_paying(team, delta)
		Phase.PAID:
			if talk.is_over():
				_go_to_toilet(PackedVector3Array([WAY_TO_WAIT[2], WAY_TO_WAIT[1], WAY_TO_WAIT[0]]))
		Phase.TO_DOOR:
			if not friend.is_moving:
				_enter(Phase.AT_DOOR)
		Phase.AT_DOOR:
			_at_door(delta)
		Phase.GOING_IN:
			_going_in(delta)
		Phase.INSIDE:
			if phase_time >= inside_seconds - LOOKS_UP:
				friend.turn_to(PathWalker.yaw_of(claws.window() - friend.global_position), TURN_TO_TALK, delta)
			if phase_time >= inside_seconds:
				_scare()
		Phase.COMING_OUT:
			_run_out(team, delta)
		Phase.CHECK:
			_tell(team, delta)
		Phase.LEAVE:
			if not _is_on_his_way_out:
				_turn_to_nearest(team, delta)
				if talk.is_over():
					_go_out()
			elif phase_time >= LEAVE_SECONDS and not friend.is_moving:
				friend.mount()
				_go(ROUTE_BACK, RIDE_SPEED, Phase.TO_BRIDGE)
		Phase.TO_BRIDGE:
			if _is_at_gate:
				if gate.work(friend, delta):
					_cross()
				return
			scare.watch_them_leave(team)
			_ride_on(team, delta)
			_come_to_the_gate(team, delta)
		Phase.CROSSING:
			_go_over(team, delta)
			if collapse == null and not friend.is_moving and _ready_here(team, delta):
				_roll_down()
		Phase.TO_SKIP:
			if mug != null and mug.creep_up(team, _route, delta):
				_he_moved_himself(team, delta)
			else:
				_ride_on(team, delta)
			_pass_the_sign()
			if _are_at_the_end(team) and not _is_he_still_behind() or (not friend.is_moving and _ready_here(team, delta)):
				_enter(Phase.SKIP)
		Phase.SKIP:
			if phase_time >= SKIP_AFTER_SECONDS and _level.has_method(&"cut_to_steppe"):
				phase_time = -INF
				_keep_the_tape(team)
				_level.call(&"cut_to_steppe")


## What ScareDirector asks: nothing of the deck comes while somebody speaks or the story has its own at hand.
func scares_wait() -> bool:
	return not talk.is_over() or phase not in [Phase.RIDE, Phase.FAR_RIDE, Phase.SHOPPING, Phase.TO_BRIDGE, Phase.TO_SKIP]


## What DreadDirector asks: the cow is never shown on these maps, nothing is scripted silent, no corn grows near yet.
func dread_cow_shown() -> bool:
	return false


func dread_quiet() -> bool:
	return false


func dread_corn() -> bool:
	return false


## Not a sound of the cow on these maps: she is first heard on the embankment (SteppeStory).
func dread_cow_unheard() -> bool:
	return true


## Host: the camera stops recording, for everybody to hear.
func beep() -> void:
	if multiplayer.is_server():
		narrator.cue(BEEP, friend.global_position + Vector3.UP, 2.0, 1.0, 60.0)
		footage.end_clip()


## The level moved everyone to the second location.
func on_time_skip() -> void:
	if not multiplayer.is_server():
		return
	rammed.stop()
	# They were all over the line before he had done by the bikes.
	half.put_away()
	friend.mount()
	talk.stop()
	_go(ROUTE_FAR, 0.0, Phase.FAR_RIDE)
	if hush != null:
		hush.stop()
	if mug != null:
		mug.begin_the_night()
	var service: CheckpointService = CheckpointService.current
	if service != null:
		service.reach(_level, CHECKPOINT, RiversideKit.to_world(RiversideKit.FAR_SPAWN_LOCAL) + Vector3.UP * 0.4, LEVEL_INDEX)


# ---- a saved game -------------------------------------------------------------------------------------

func get_state() -> Dictionary:
	return {"phase": int(phase), "met": _gather_step != GatherStep.INTRO, "falls": ArmanKnock.state(), "answers": WhoAnswers.state(), "march": MarchMemory.is_shared()}


## Host: a save taken after the first time skip goes on there (the skip is played again); any other starts the level.
func set_state(state: Dictionary) -> void:
	var saved: Variant = state.get("phase")
	if not multiplayer.is_server() or not (saved is int or saved is float):
		return
	WhoAnswers.restore(state.get("answers"))
	ArmanKnock.restore(state.get("falls"))
	MarchMemory.restore(state.get("march"))
	if str(state.get("met", false)) == "true" or int(saved) > Phase.GATHER:
		# Not by way of the end of the first scene: nothing is saved while a save is being put back.
		_gather_step = GatherStep.TO_BIKE
		intro.end()
	if int(saved) >= Phase.CROSSING:
		_resume_at_the_bridge()
	elif int(saved) >= Phase.TO_DOOR:
		_resume_at_the_station()
	elif int(saved) >= Phase.FAR_RIDE and _level.has_method(&"cut_to_far"):
		# Nothing of the first evening is said or ridden meanwhile.
		_enter(Phase.GATHER)
		_gather_step = GatherStep.NONE
		_level.call(&"cut_to_far")


## Night again, the shop is paid for, and he goes to the toilet.
func _resume_at_the_station() -> void:
	_line = 1
	_level.call(&"begin_at_night")
	_level.call(&"back_to", IN_THE_YARD)
	scare.skip()
	var parked: Vector3 = on_ground([PARKING])[0]
	friend.dismount(Transform3D(Basis(Vector3.UP, PI), parked))
	friend.film(true)
	friend.place(on_ground([WAY_IN[0]])[0], PI)
	_go(WAY_IN.slice(0, AT_DOOR_INDEX + 1), WALK_SPEED, Phase.TO_DOOR)


## Night again, everybody and every bike on the road before the bridge, and he sets off over it.
func _resume_at_the_bridge() -> void:
	_line = 1
	_level.call(&"begin_at_night")
	_level.call(&"back_to", BEFORE_BRIDGE)
	scare.skip()
	if gate != null:
		gate.open_at_once()
	friend.mount()
	friend.film(true)
	friend.place(RiversideKit.to_world(ROUTE_OVER[0]), 0.0)
	# Not saved here: the save this comes from is only being put back, nobody has their things in hand yet.
	_cross(false)


## Host: on the way back to the bridge, with the builders' fence across it. The players move it as soon as he is near; when
## all of them stand there and nobody touches it, he does it himself.
func _come_to_the_gate(team: Array[Player], delta: float) -> void:
	var is_shut: bool = gate != null and not gate.is_open
	if is_shut and PathWalker.length(_route) - friend.distance < GATE_NEAR:
		gate.let_them(true)
	if is_shut and spill != null and not spill.has_been and friend.is_riding and PathWalker.length(_route) - friend.distance < FALLS_BEFORE:
		spill.begin()
	if friend.is_moving or not _ready_here(team, delta):
		return
	# While he lies there he goes nowhere, but the fence waits for nobody: his fall makes nothing longer.
	var is_down: bool = spill != null and spill.is_on()
	if not is_shut:
		if not is_down:
			_cross()
		return
	if not _is_fence_told:
		_is_fence_told = true
		_show_key.rpc("C1_HINT_FENCE", &"interact")
	if gate.is_left_alone(delta) and not is_down:
		_is_at_gate = true
		narrator.say(SPEAKER, "FR_GATE")


## Every peer: a key that is needed now, once.
@rpc("authority", "call_local", "reliable")
func _show_key(text_key: String, action: StringName) -> void:
	for player: Player in Graybox.players(get_tree()):
		if player.is_multiplayer_authority() and InputMap.has_action(action):
			player.message_requested.emit(tr(text_key) % ControlBindings.label_of(action))


func _cross(is_saved: bool = true) -> void:
	_is_at_gate = false
	if is_saved and _keep_the_tape(Graybox.players(get_tree())):
		_say_next(SPEAKER, "FR_WALK", StoryNarrator.ARMAN_COLOUR)
	else:
		narrator.say(SPEAKER, "FR_WALK")
	friend.walk_bike(true)
	_go(ROUTE_OVER, PUSH_SPEED, Phase.CROSSING)
	var service: CheckpointService = CheckpointService.current
	if service != null and is_saved:
		service.reach(_level, BRIDGE_CHECKPOINT, RiversideKit.to_world(BEFORE_BRIDGE + Vector3(-2.5, 0.4, -2.0)), LEVEL_INDEX)


func _enter(next: Phase) -> void:
	PhaseLog.note("riverside", str(Phase.find_key(next)), get_tree())
	phase = next
	phase_time = 0.0
	_hurry_clock = 0.0
	_blocked_for = 0.0
	patience.waited = 0.0
	if locusts != null:
		locusts.reach(WindowLocusts.stage_at(next))
	if OBJECTIVES.has(next) and Notebook.current != null:
		Notebook.current.set_objective(OBJECTIVES[next])


## Whoever rides back to the city at the start hears from him that it is the wrong way.
func _mind_the_city(team: Array[Player], delta: float) -> void:
	_wrong_way_in -= delta
	if phase in [Phase.GATHER, Phase.RIDE] and _wrong_way_in <= 0.0 and talk.is_over() \
			and team.any(func(player: Player) -> bool: return player.global_position.z > RiversideKit.SPAWN.z + WRONG_WAY_AFTER):
		_wrong_way_in = WRONG_WAY_EVERY
		narrator.say(SPEAKER, "S1_WRONG_WAY")


## The chapter starts with the first scene (BridgeIntro). Then he walks to his bike, and everything he has to say there can be
## left behind: as soon as somebody rides, he rides with them. Whatever was not said is said on the way.
func _gather(team: Array[Player], delta: float) -> void:
	_gather_clock += delta
	match _gather_step:
		GatherStep.INTRO:
			if intro != null:
				intro.tick(team, delta)
			return
		GatherStep.TO_BIKE:
			if not friend.is_moving:
				_to_step(GatherStep.BAR)
		GatherStep.BAR:
			_share_the_bar(team, delta)
		GatherStep.BELL:
			_turn_to_nearest(team, delta)
			if _gather_clock >= BELL_AFTER and talk.is_over():
				_say_the_bell()
				_mount_at_the_start()
		GatherStep.WAITING:
			_wait_for_riders(team, delta)
	if _gather_step not in [GatherStep.NONE, GatherStep.WAITING] and _is_anybody_riding(team):
		half.put_away()
		if friend.is_riding:
			return
		_mount_at_the_start()
	if _gather_step != GatherStep.NONE:
		# Whoever rides off already does not get far without him.
		_hold_back_the_foremost(team, RiversideKit.ROUTE, 0.0, delta)


func _to_step(next: GatherStep) -> void:
	_gather_step = next
	_gather_clock = 0.0


func _is_anybody_riding(team: Array[Player]) -> bool:
	return team.any(_is_riding)


func _is_riding(player: Player) -> bool:
	return Vehicle.of_peer(player.get_multiplayer_authority(), get_tree()) != null


## Host: the first scene is over, or a saved game goes on after it.
func _on_intro_over() -> void:
	if _gather_step != GatherStep.INTRO:
		return
	_to_step(GatherStep.TO_BIKE)
	talk.play(ChapterOneTalks.PLAN, friend.global_position)
	friend.start([friend.global_position, friend.global_position.lerp(friend.parked_at(), 0.6)], WALK_SPEED)
	var service: CheckpointService = CheckpointService.current
	if service != null:
		service.reach(_level, START_CHECKPOINT, RiversideKit.SPAWN + Vector3.UP * 0.4, LEVEL_INDEX)


## The first scene is behind them (AbsentFriends).
func is_met() -> bool:
	return _gather_step != GatherStep.INTRO


## The plan is told; whoever stands near gets half of his bar.
func _share_the_bar(team: Array[Player], delta: float) -> void:
	_turn_to_nearest(team, delta)
	var nearest: Player = _nearest(team, friend.global_position)
	if half.step == HalfBar.Step.POCKET:
		if not talk.is_over():
			return
		if nearest.global_position.distance_to(friend.global_position) > HALF_REACH:
			_to_step(GatherStep.BELL)
			return
		_gather_clock = 0.0
		half.offer(nearest)
		talk.play(ChapterOneTalks.HALF_A_BAR, friend.global_position)
		return
	half.follow(nearest)
	if _gather_clock >= HALF_FOR:
		half.put_away()
	if half.step != HalfBar.Step.HELD_OUT:
		_to_step(GatherStep.BELL)


func _say_the_bell() -> void:
	if _is_bell_said or _has_rung:
		return
	_is_bell_said = true
	_key_ago = 0.0
	talk.add(ChapterOneTalks.TWO_RINGS)
	_show_key.rpc("C1_HINT_BELL", &"bike_bell")


## Host: a bell; he answers by himself (ArmanBell). The first time by the river he is content.
func _on_rung(_peer: int, _voice: BikeBell.Voice) -> void:
	if _has_rung or phase > Phase.RIDE or hush != null and hush.is_quiet():
		return
	_has_rung = true
	talk.add(ChapterOneTalks.THEY_RANG)


func _mount_at_the_start() -> void:
	friend.mount()
	friend.place(on_ground([RiversideKit.ROUTE[0]], false)[0], _start_yaw())
	_to_step(GatherStep.WAITING)
	_hurry_clock = HURRY_EVERY


## In the saddle: with the first of them who sits in theirs he rides. The others come after; whoever is away from the
## keyboard is put in a saddle (`_put_in_a_saddle`).
func _wait_for_riders(team: Array[Player], delta: float) -> void:
	if _is_anybody_riding(team):
		_line = 0
		_go(first_ride(), 0.0, Phase.RIDE, false)
		return
	if not _is_hopping and _gather_clock >= HOP_ON_AFTER and talk.is_over():
		_is_hopping = true
		talk.play(ChapterOneTalks.HOP_ON, friend.global_position)
	_nag(delta)


## Host: this one is about to be brought to the others by the river: with a bike, or they would walk all the way.
func _put_in_a_saddle(player: Player) -> void:
	if phase != Phase.RIDE or _is_riding(player):
		return
	for node: Node in get_tree().get_nodes_in_group(&"vehicles"):
		var bike: Vehicle = node as Vehicle
		if bike != null and _level.is_ancestor_of(bike) and bike.driver() == 0:
			bike.seat(player)
			return


## The bike path as far as the fence at its end (world).
static func first_ride() -> PackedVector3Array:
	return RiversideKit.ROUTE.slice(0, -1)


static func _start_yaw() -> float:
	return PathWalker.yaw_of(RiversideKit.ROUTE[1] - RiversideKit.ROUTE[0])


## Host: standing, he turns to whoever is nearest.
func _turn_to_nearest(team: Array[Player], delta: float) -> void:
	var nearest: Player = _nearest(team, friend.global_position)
	if nearest != null and not friend.is_moving:
		friend.turn_to(PathWalker.yaw_of(nearest.global_position - friend.global_position), TURN_TO_TALK, delta)


static func _nearest(team: Array[Player], to: Vector3) -> Player:
	var best: Player = null
	for player: Player in team:
		if best == null or player.global_position.distance_squared_to(to) < best.global_position.distance_squared_to(to):
			best = player
	return best


## The first evening: he rides beside them, and stands for whoever falls behind. They talk on the way.
func _ride(team: Array[Player], delta: float) -> void:
	if mug != null:
		if chase == null:
			chase = ChaseFootage.new(footage, mug)
		chase.tick(delta, team)
	if mug != null and mug.play_by_the_river(team, _route, _cut_at(), delta):
		_he_moved_himself(team, delta)
	else:
		_ride_on(team, delta)
	if phase_time >= BELL_AFTER and talk.is_over():
		_say_the_bell()
	if _line < RIDE_TALKS_AT.size() and friend.distance >= RIDE_TALKS_AT[_line] and talk.is_over() and not (_line == 1 and _is_tag_on()):
		if mug == null:
			talk.play([ChapterOneTalks.RIDE_1, ChapterOneTalks.RIDE_2][_line], friend.global_position)
		elif _line == 1:
			# Until then the river is the tag's.
			talk.play(ChapterOneTalks.AFTER_THE_TAG, friend.global_position)
		_line += 1


## Host: the lamps come on for them, not for him.
func _on_lamps_for_them(_player: Player, in_a_row: int) -> void:
	if _is_traitor_said or in_a_row < LAMPS_IN_A_ROW or phase != Phase.RIDE or not talk.is_over() or hush != null and hush.is_quiet():
		return
	_is_traitor_said = true
	talk.play(ChapterOneTalks.TRAITORS, friend.global_position)


## Host: somebody lies in the grass beside their bike, laughing: he has one word for it, once an evening. Only on a ride with
## him, and not where he has asked them to be quiet.
func on_spilled(_peer: int) -> void:
	if _is_grass_said or not multiplayer.is_server() or not talk.is_over():
		return
	if phase not in [Phase.RIDE, Phase.FAR_RIDE, Phase.TO_BRIDGE] or hush != null and hush.is_quiet():
		return
	_is_grass_said = true
	talk.play(ChapterOneTalks.IN_THE_GRASS, friend.global_position)


## Host: on a ride, when nothing of the story is at hand in the next few seconds: then he may be knocked down.
func can_spare_him() -> bool:
	if phase not in [Phase.RIDE, Phase.FAR_RIDE, Phase.TO_BRIDGE, Phase.TO_SKIP] or hush != null and hush.is_quiet() or _is_at_gate:
		return false
	if mug != null and mug.stage in [MugGame.Stage.LISTENING, MugGame.Stage.BEHIND] or spill != null and spill.is_on() or _level.get(&"_is_cutting") == true:
		return false
	var end: float = _cut_at() if phase == Phase.RIDE else PathWalker.length(_route)
	return end - friend.distance >= SPARED_UNTIL


func _is_tag_on() -> bool:
	return mug != null and mug.stage == MugGame.Stage.TAG


## The metre of the first way where the picture is cut to the night.
func _cut_at() -> float:
	return PathWalker.length(_route) - maxf(RiversideKit.CUT_Z - _route[_route.size() - 1].z, 0.0)


## Whether somebody may show the next new key now: nobody speaks, and the last one is a while ago.
func _may_begin_a_game() -> bool:
	return talk.is_over() and _key_ago >= KEYS_APART


## While they pass the two on the bench nobody of them begins another line.
func _may_speak(team: Array[Player]) -> bool:
	return couple == null or phase != Phase.RIDE or not couple.is_passed_by(team)


## Host: a game moved him this tick; the rest of the ride is as ever.
func _he_moved_himself(team: Array[Player], delta: float) -> void:
	patience.waited = 0.0
	_lead.reset(friend.speed)
	_hold_back_the_foremost(team, _route, friend.distance, delta)


## Host, at the cut to the night: his mug is hung on the nearest of them, in the middle of his word. True: it was.
func hang_the_mug() -> bool:
	return mug != null and phase == Phase.RIDE and mug.hang_at_the_cut()


## Host: they are at the end of the river path and the picture is to be cut. False while the last words before it are
## still being said.
func may_cut(waited: float) -> bool:
	return phase != Phase.RIDE or waited >= LAST_WORDS_LIMIT or _line >= RIDE_TALKS_AT.size() and talk.is_over()


## Host: the friend begins the sentence that the cut breaks off. How long until the cut (s); 0: at once.
func begin_last_words() -> float:
	if phase != Phase.RIDE:
		return 0.0
	# On the back of his bike it films them all the way; what the camera keeps of the river ends in the middle of this word.
	footage.film_clip(ArmanReel.BY_THE_RIVER, LAST_WORDS_LIMIT)
	# Somebody raced so far ahead that nobody has asked him yet: then that comes first, what was being said is broken off.
	var is_asked: bool = _line >= RIDE_TALKS_AT.size()
	_line = RIDE_TALKS_AT.size()
	if not talk.is_over():
		narrator.cut_speech()
	talk.play((ChapterOneTalks.CUT_OFF if is_asked else ChapterOneTalks.AFTER_THE_TAG + ChapterOneTalks.CUT_OFF), friend.global_position)
	talk.tick(0.0, friend.global_position)
	var asks: float = 0.0 if is_asked else talk.until_the_next()
	var words: String = TranslationServer.translate("S2_CUT")
	return asks + words.length() / SpeechVoice.letters_per_second(SPEAKER, SpeechVoice.Mood.PLAIN)


## Host: on the road at night, and the last of the words on it are said; till they stop, or he begins to listen, nothing is left to do but ride.
func is_road_empty() -> bool:
	return phase == Phase.FAR_RIDE and _is_bridge_seen and talk.is_over() and (mug == null or mug.stage != MugGame.Stage.LISTENING)


func _far_ride(team: Array[Player], delta: float) -> void:
	if mug != null and mug.listen(team, _route, delta):
		_he_moved_himself(team, delta)
	else:
		_ride_on(team, delta)
	if mug != null and _line == NIGHT_LINE and phase_time >= NIGHT_TALK_AFTER:
		_line += 1
		talk.play(ChapterOneTalks.RIDE_1, friend.global_position)
	if not _is_bridge_seen and friend.distance >= PathWalker.project(_route, RiversideKit.to_world(FIRST_VIEW)):
		_is_bridge_seen = true
		if mug == null:
			talk.play(ChapterOneTalks.BRIDGE_SEEN + ChapterOneTalks.TO_THE_STATION + ChapterOneTalks.MONEY, friend.global_position)
		else:
			# The last of the road is quiet: they speak of the tape and the money when they are there.
			talk.put_in(ChapterOneTalks.BRIDGE_SEEN)
	if friend.is_moving:
		return
	var spot: Transform3D = Transform3D(Basis(Vector3.UP, friend.rotation.y), on_ground([PARKING])[0])
	friend.dismount(spot)
	talk.add(ChapterOneTalks.DOG if mug == null else ChapterOneTalks.TO_THE_STATION + ChapterOneTalks.MONEY + ChapterOneTalks.DOG)
	friend.film(true)
	_shop_step = 0
	_nag_at = SHOP_NAG_EVERY
	_go(WAY_IN.slice(0, AT_DOOR_INDEX + 1), IN_SPEED, Phase.SHOPPING)


## At the end of a way: everybody behind him is here (whoever went on ahead is not waited for, not brought back).
func _ready_here(team: Array[Player], delta: float) -> bool:
	return patience.is_ready_on(team, _route, friend.distance, friend.global_position, NEAR_TEAM, delta)


## Any ride with him: he leads the company along the way (RideLead), and nobody rides far ahead of it.
func _ride_on(team: Array[Player], delta: float) -> void:
	_follow(team, delta)
	_hold_back_the_foremost(team, _route, friend.distance, delta)


## He leads them along the way: a little ahead while they come, waiting when somebody is far behind.
func _follow(team: Array[Player], delta: float) -> void:
	var awake: Array[Player] = patience.awake(team)
	if awake.is_empty():
		awake = team
	var end: Vector3 = _route[_route.size() - 1]
	var total: float = PathWalker.length(_route)
	var riders: Array[float] = []
	for player: Player in awake:
		var is_there: bool = Vector2(player.global_position.x - end.x, player.global_position.z - end.z).length() < ARRIVE_NEAR
		riders.append(total if is_there else _along(_route, player.global_position))
	friend.companion = _companion_among(awake)
	var beside: float = NAN
	if friend.companion != null:
		var ahead: float = CROSSES_AHEAD if friend.is_crossing_over() else NO_ROOM_AHEAD if friend.has_no_room else BESIDE_AHEAD
		beside = _along(_route, friend.companion.global_position) + ahead - _lead.gap
	friend.speed = _lead.pace(friend.distance, riders, minf(total, _hold_at), delta, beside)
	# At the end of the way the stop itself waits (_ready_here): the clock is counted once, and never reset here.
	if not friend.is_moving:
		return
	if not _lead.is_waiting:
		patience.waited = 0.0
		return
	patience.wait_for(team, awake.filter(
		func(player: Player) -> bool: return friend.distance - _along(_route, player.global_position) > RideLead.GO_AT),
		delta, friend.global_position)
	if friend.speed <= 0.0:
		_nag(delta)


func _free_ahead() -> float:
	if phase == Phase.TO_SKIP:
		return FREE_DOWN_THE_HILL
	return FREE_BY_THE_RIVER if phase <= Phase.RIDE else RideLead.FREE_AHEAD


## By day: the one of them he rides beside, the nearest in a saddle. At night he rides before them: null.
func _companion_among(team: Array[Player]) -> Player:
	if phase != Phase.RIDE:
		return null
	var best: Player = null
	var nearest: float = INF
	for player: Player in team:
		if not _is_riding(player):
			continue
		var far: float = player.global_position.distance_to(friend.global_position) - (KEEPS_HIS_COMPANION if player == friend.companion else 0.0)
		if far < nearest:
			best = player
			nearest = far
	return best


## Host: whoever is far ahead of the last of the others (him among them) loses their speed along `way`, in the saddle
## only: on foot, sideways and back everybody goes where they like.
func _hold_back_the_foremost(team: Array[Player], way: PackedVector3Array, his: float, delta: float) -> void:
	_held_clock -= delta
	if _held_clock > 0.0:
		return
	_held_clock = HOLD_EVERY
	RideLead.hold_back_the_foremost(patience.awake(team), way, his, _free_ahead())


static func _along(way: PackedVector3Array, at: Vector3) -> float:
	return RideLead.progress(way, at)


## Over the bridge he is the last. He walks before them as far as the wide part goes, lets everybody by, and comes behind the
## hindmost: whoever runs on ahead does not draw him along.
func _go_over(team: Array[Player], delta: float) -> void:
	if _gap != GapStep.BEFORE:
		_film_the_gap(delta)
		return
	if collapse == null:
		_follow(team, delta)
		return
	var along: Array[float] = []
	for player: Player in team:
		along.append(_along(_route, player.global_position))
	var first: float = along.max()
	if not collapse.is_down() and not _is_edge_seen and first >= _place_on_route(BridgeCollapse.COLLAPSE_AT) - EDGE_SEEN_FROM:
		_is_edge_seen = true
		talk.play(ChapterOneTalks.DROP, friend.global_position)
	if collapse.is_way_back_gone():
		_run_to_the_edge(delta)
		return
	_wait_on_the_bridge(team, delta)
	var lets_by: float = _place_on_route(LETS_BY_AT)
	if friend.distance < lets_by - 0.1 and first - friend.distance < RUN_AFTER_FROM:
		_hold_at = lets_by
		_lead.top = PUSH_SPEED * CATCH_UP
		_follow(team, delta)
		return
	# Behind the last of those who are awake, wherever the first is.
	var last: float = INF
	for player: Player in patience.awake(team):
		last = minf(last, _along(_route, player.global_position))
	var goal: float = minf(maxf(last - BEHIND_THEM, minf(lets_by, first)), _place_on_route(HIS_LAST_STOP))
	var left: float = goal - friend.distance
	var top: float = RUN_AFTER_SPEED if collapse.is_down() or left > RUN_AFTER_FROM else FOLLOWS_AT
	friend.speed = move_toward(friend.speed, clampf(left * 1.8, 0.0, top), SETS_OFF * delta)


## Metres of his way at so many metres of the deck.
func _place_on_route(along_the_deck: float) -> float:
	return PathWalker.project(_route, collapse.edge_at(Vector3(4.1, -1.0, along_the_deck)).origin)


## Host: somebody has let go of the game on the bridge while the others wait before or behind it: they are brought along.
func _wait_on_the_bridge(team: Array[Player], delta: float) -> void:
	var lets_by: float = _place_on_route(LETS_BY_AT) - 1.0
	var is_over: Callable = func(player: Player) -> bool: return collapse.is_over(player.global_position, BridgeCollapse.PAST_EDGE)
	var late: Array[Player] = team.filter(func(player: Player) -> bool: return not is_over.call(player)) if team.any(is_over) \
		else team.filter(func(player: Player) -> bool: return _along(_route, player.global_position) < lets_by - NEAR_TEAM)
	patience.wait_for(team, late, delta, friend.global_position)


## The bridge goes: the jolt of it takes his feet from him for a moment, then he runs, and he is at the edge as it falls.
func _run_to_the_edge(delta: float) -> void:
	var left: float = _place_on_route(BridgeHand.EDGE_AT.z) - 0.5 - friend.distance
	var time: float = maxf(BridgeCollapse.strip_falls_at(0) - collapse.clock, 0.05)
	var wanted: float = 0.4 if collapse.clock < STUMBLES_FOR else clampf(left / time, 0.0, RUN_AFTER_SPEED)
	friend.speed = move_toward(friend.speed, wanted, SETS_OFF * 1.8 * delta)


func _on_bridge_falls() -> void:
	if multiplayer.is_server():
		talk.play(ChapterOneTalks.FALLS, friend.global_position)


## The bridge goes, and he is still on it: their eyes are drawn round to him. What comes then is BridgeHand's.
func _on_way_back_gone() -> void:
	if shop != null:
		shop.move_home(RiversideKit.to_world(BridgeCollapse.HILL_FOOT) + Vector3.UP * 0.5)
	if not multiplayer.is_server() or phase != Phase.CROSSING:
		return
	_look_at_the_bridge(HE_RUNS_TO, BridgeCollapse.strip_falls_at(0) + 0.1, 0.0)


## Host: the eyes and the feet of those who see it are held for a while. `but`: this one is busy.
func _look_at_the_bridge(at: Vector3, for_seconds: float, view: float, but: int = 0) -> void:
	if look == null or for_seconds <= 0.0:
		return
	var see_it: Array[Player] = Graybox.players(get_tree()).filter(func(player: Player) -> bool:
		return not player.is_dead and player.get_multiplayer_authority() != but and collapse.is_seen_from(player.global_position))
	look.hold_those(see_it, RiversideKit.to_world(at), for_seconds, view, GAP_SOFT, true)


## Host: he lies over the edge and asks for a hand.
func _on_he_calls() -> void:
	if not multiplayer.is_server() or phase != Phase.CROSSING:
		return
	_gap = GapStep.HANGING
	talk.play(ChapterOneTalks.YOUR_HAND, friend.global_position)


## Host: he is out. They catch their breath, and he did not get it on tape: he films at least the gap.
func _on_climbed_out(was_helped: bool) -> void:
	if not multiplayer.is_server() or phase != Phase.CROSSING:
		return
	_gap = GapStep.TALKING
	_gap_clock = GAP_SILENCE
	_was_helped = was_helped
	_rest_of_way = PathWalker.rest_of(_route, PathWalker.project(_route, friend.global_position))


func _film_the_gap(delta: float) -> void:
	if _gap == GapStep.HANGING:
		# Nobody has a hand for him: all eyes go to the bridge, and he gets out by himself.
		if not _is_left_alone and hand.main == 0 and hand.seconds() >= BridgeHand.LEFT_ALONE:
			_is_left_alone = true
			_look_at_the_bridge(GAP_AT, BridgeHand.climbs_at() - hand.seconds(), GAP_VIEW)
		return
	friend.turn_to(PathWalker.yaw_of(RiversideKit.to_world(GAP_AT) - friend.global_position), TURN_TO_TALK, delta)
	if _gap == GapStep.TALKING:
		if _gap_clock > 0.0:
			_gap_clock -= delta
			if _gap_clock <= 0.0:
				# Their heads and feet are their own again: whoever wants to gets on and rolls.
				_let_them_ride()
				talk.play(ChapterOneTalks.after_the_bridge(_was_helped), friend.global_position)
				# He films while they talk: whoever rolls already is not to wait for him below.
				_gap = GapStep.FILMING
				_gap_clock = GAP_SECONDS
				friend.film(true)
				friend.film_whom(RoadFriend.FILMS_THE_WAY)
				footage.film_clip(ArmanReel.AFTER_THE_BRIDGE, GAP_SECONDS)
		return
	_gap_clock -= delta
	# With the mug he does not wait for the last word: he is to come up behind them.
	if _gap_clock > 0.0 or mug == null and not talk.is_over():
		return
	_gap = GapStep.AFTER
	beep()
	friend.film_whom(0)
	talk.add(ChapterOneTalks.FILMED)
	_roll_down()


func _let_them_ride() -> void:
	if _level.has_method(&"let_them_ride"):
		_level.call(&"let_them_ride")


## Host: he gets on as well: the hill is rolled down, past the sign and on along the old road.
func _roll_down() -> void:
	_let_them_ride()
	friend.mount()
	var way: PackedVector3Array = _rest_of_way if not _rest_of_way.is_empty() else PackedVector3Array([friend.global_position])
	way.append_array(on_ground(ROUTE_ROAD.slice(1)))
	_go(way, 0.0, Phase.TO_SKIP, false)
	if mug != null:
		mug.begin_behind()


func _are_at_the_end(team: Array[Player]) -> bool:
	var end: float = PathWalker.length(_route) - AT_THE_END
	return _is_sign_seen and talk.is_over() and team.all(func(player: Player) -> bool:
		return _is_riding(player) and _along(_route, player.global_position) >= end)


## How long at the least until the last of them is at the end (seconds).
func _until_the_cut(team: Array[Player]) -> float:
	var last: float = INF
	for player: Player in team:
		last = minf(last, _along(_route, player.global_position))
	return maxf(PathWalker.length(_route) - AT_THE_END - last, 0.0) / RIDE_SPEED


## The cut waits a little for whoever is about to hang his mug on them.
func _is_he_still_behind() -> bool:
	return mug != null and mug.is_behind() and phase_time < BEHIND_AT_MOST


## The old sign: he points at it as he comes by, and nobody stops for it.
func _pass_the_sign() -> void:
	if fork_sign == null:
		return
	var sign_at: float = PathWalker.project(_route, fork_sign.board())
	var left: float = sign_at - friend.distance
	var is_near: Callable = func(player: Player) -> bool: return sign_at - _along(_route, player.global_position) <= SIGN_FROM
	if not _is_sign_seen and (left <= SIGN_FROM or Graybox.players(get_tree()).any(is_near)):
		_is_sign_seen = true
		if mug == null:
			talk.play(ChapterOneTalks.SIGN, friend.global_position)
		else:
			# He is behind them, they have not talked themselves out at the edge yet: the sign comes first, it goes by.
			talk.put_in(ChapterOneTalks.SIGN)
	friend.reach_for(fork_sign.board() if left <= POINTS_FROM and left >= -POINTS_UNTIL else Vector3.INF)


## Host: the next chapter of the ride needs the tape: whoever carried it may be dead or gone, or has dropped it.
## True when he gave it to somebody, and said so.
func _keep_the_tape(team: Array[Player]) -> bool:
	if shop == null or not shop.hand_over_tape(team):
		return false
	narrator.say(SPEAKER, "FR_TAPE_BACK")
	return true


## Host: a line right after another one. The subtitle shows one at a time, so it waits until the first has been read.
func _say_next(speaker: String, key: String, colour: Color) -> void:
	get_tree().create_timer(READ_SECONDS, false).timeout.connect(narrator.say.bind(speaker, key, colour))


func _nag(delta: float) -> void:
	_hurry_clock -= delta
	if _hurry_clock <= 0.0:
		_hurry_clock = HURRY_EVERY
		bell.call_them()


## Nobody at the till, the toilet is locked: they choose what they need. Whoever makes for the door with the tape brings
## the cashier out.
func _shopping(team: Array[Player], delta: float) -> void:
	_step_time += delta
	match _shop_step:
		0:
			if not friend.is_moving:
				friend.reach_for(RiversideKit.to_world(WC_DOOR))
				_next_shop_step()
		1:
			if _step_time >= OPEN_AFTER:
				friend.reach_for(Vector3.INF)
				friend.start(on_ground(WAY_TO_WAIT), WALK_SPEED)
				_next_shop_step()
		2:
			if not friend.is_moving:
				_next_shop_step()
	if not _was_inside and team.any(func(player: Player) -> bool: return shop.is_inside(player.global_position)):
		_was_inside = true
		talk.add(ChapterOneTalks.NOBODY)
	if not _is_smart_said and shop.ledger.bill() > 0:
		_is_smart_said = true
		talk.add(ChapterOneTalks.SMART)
	_mind_the_notice(team, delta)
	var is_taken: bool = shop.ledger.has_tape()
	if is_taken and not _is_tape_seen:
		_is_tape_seen = true
		_nag_at = minf(_nag_at, phase_time + 1.5)
	if phase_time >= _nag_at and _shop_step > 0 and talk.is_over():
		_nag_at = phase_time + SHOP_NAG_EVERY
		narrator.say(SPEAKER, "FR_JUST_GO" if is_taken else "FR_TAPE_HINT")
	var leaving: Array[Player] = team.filter(_leaves_with_tape)
	if _shop_step >= 2 and is_taken and not leaving.is_empty():
		var out: Vector3 = RiversideKit.to_world(WAY_TO_WAIT[0])
		if friend.global_position.distance_to(out) >= WC_CLEAR:
			_enter(Phase.CAUGHT)
			talk.stop()
			narrator.cut_speech()
			shop.look_away(CashierScare.longest() + 0.5)
			scare.catch_them(team.filter(shop.owes), leaving[0])


func _next_shop_step() -> void:
	_shop_step += 1
	_step_time = 0.0


func _leaves_with_tape(player: Player) -> bool:
	var door: Vector3 = RiversideKit.to_world(CashierScare.DOOR_AT)
	return (shop.is_inside(player.global_position)
		and Vector2(player.global_position.x - door.x, player.global_position.z - door.z).length() <= CATCH_NEAR
		and ItemCatalog.carried(player, ItemCatalog.TAPE) != null)


## He has asked where they think they are going: Arman finds words, and the cashier wants to see everything on the counter.
func _on_cashier_revealed() -> void:
	_enter(Phase.TALK)
	talk.add(ChapterOneTalks.SORRY)


func _talk_at_the_door() -> void:
	if talk.is_over():
		_enter(Phase.TO_TILL)
		scare.walk_to_counter()


func _on_cashier_at_counter() -> void:
	shop.open_till(true)
	cashier.is_waiting_for_money = true
	_outside_for = 0.0
	_nag_at = 1.0
	_enter(Phase.PAYING)


## They stay in until the bill is paid; when nobody comes to the till for long, he pays it himself. Soon when nobody
## is left inside (the others stand before the locked door).
func _paying(team: Array[Player], delta: float) -> void:
	var is_empty: bool = not team.any(func(player: Player) -> bool: return shop.is_inside(player.global_position))
	_outside_for = _outside_for + delta if is_empty else 0.0
	if phase_time >= PAY_LIMIT or _outside_for >= OUTSIDE_LIMIT:
		narrator.say(SPEAKER, "FR_I_PAY")
		_has_he_paid = true
		shop.pay_for_all()
		# Nothing may keep the door shut after that.
		_on_paid()
	elif phase_time >= _nag_at:
		_nag_at = phase_time + PAY_NAG_EVERY
		cashier.say("CS_PAY")


## He grumbles over what they lay before him: one word for each good, not too fast, and never the same twice.
func _on_put_down(good: int) -> void:
	_nag_at = maxf(_nag_at, phase_time + PAY_NAG_AFTER)
	if phase != Phase.PAYING or _grumbled.has(good) or phase_time < _grumbles_at or not talk.is_over():
		return
	_grumbled.append(good)
	_grumbles_at = phase_time + GRUMBLE_EVERY
	cashier.say("SHOP_GRUMBLE_%d" % good)


func _on_paid() -> void:
	if phase != Phase.PAYING:
		return
	shop_door.lock(false)
	cashier.is_waiting_for_money = false
	talk.play(ChapterOneTalks.PAID, friend.global_position)
	_enter(Phase.PAID)


func _go_to_toilet(way: PackedVector3Array) -> void:
	talk.play(ChapterOneTalks.TO_THE_TOILET, friend.global_position)
	_go(way, WALK_SPEED, Phase.TO_DOOR)
	var service: CheckpointService = CheckpointService.current
	if service != null:
		service.reach(_level, STATION_CHECKPOINT, RiversideKit.to_world(IN_THE_YARD) + Vector3.UP * 0.3, LEVEL_INDEX)


## He takes the handle himself. With somebody already in there he waits outside and says so, but not for long.
func _at_door(delta: float) -> void:
	var door: Door = _level.get_node(DOOR_PATH) as Door
	if _is_kept_out(delta):
		phase_time = 0.0
		return
	if not door.is_wide() and phase_time >= REACH_SECONDS:
		friend.reach_for(RiversideKit.to_world(WC_DOOR))
		# Towards himself, out into the hall: whoever stands there sees past it.
		door.swing(true, RiversideKit.to_world(WAY_IN[AT_DOOR_INDEX + 1]))
	elif not door.is_wide() and phase_time > 0.0:
		friend.reach_for(RiversideKit.to_world(WC_DOOR))
	if phase_time >= OPEN_AFTER:
		friend.reach_for(Vector3.INF)
		_go(WAY_IN.slice(AT_DOOR_INDEX), WALK_SPEED, Phase.GOING_IN)


func _who_is_within() -> Array[Player]:
	return Graybox.players(get_tree()).filter(func(player: Player) -> bool: return is_in_toilet(player.global_position))


## Host: somebody is in there and he still wants them out. They do not go: then they may stay, whoever it is.
func _is_kept_out(delta: float) -> bool:
	if _puts_up_with_them or _who_is_within().is_empty():
		return false
	_blocked_for += delta
	if _blocked_for >= PUTS_UP_AFTER:
		_puts_up_with_them = true
		talk.play(ChapterOneTalks.STAY_THEN, friend.global_position)
		return false
	var now: float = GameClock.msec() / 1000.0
	if now - _busy_clock > BUSY_EVERY:
		_busy_clock = now
		narrator.say(SPEAKER, "FR_BUSY")
	return true


func _going_in(delta: float) -> void:
	if friend.is_moving or _is_kept_out(delta):
		return
	knock.begin()
	if not knock.tick(delta):
		return
	_witnesses = PackedInt32Array(_who_is_within().map(func(player: Player) -> int: return player.get_multiplayer_authority()))
	claws.begin()
	_enter(Phase.INSIDE)


## What he saw stays with him and whoever went in with him: the others hear it through the shut door, and see him burst out.
func _scare() -> void:
	var door: Door = _level.get_node(DOOR_PATH) as Door
	narrator.cue(AiSfx.file("scream_toilet"), friend.global_position + Vector3.UP * 1.4, 0.0, 1.0, 60.0)
	knock.end()
	door.lock(false)
	# Out into the hall, as he opened it.
	door.swing(true, RiversideKit.to_world(WAY_IN[AT_DOOR_INDEX + 1]), Door.SLAM_SECONDS)
	_send_them_from(door)
	claws.pull_back()
	_way_out = on_ground(WAY_IN)
	_way_out.reverse()
	friend.start(_way_out, 0.0)
	_enter(Phase.COMING_OUT)


## Host: whoever had their ear to it gets the door.
func _send_them_from(door: Door) -> void:
	var out: Vector3 = (RiversideKit.to_world(WAY_IN[AT_DOOR_INDEX]) - RiversideKit.to_world(WAY_IN[AT_DOOR_INDEX + 1])) * Vector3(1.0, 0.0, 1.0)
	for player: Player in Graybox.players(get_tree()):
		var off: Vector3 = (player.global_position - door.middle()) * Vector3(1.0, 0.0, 1.0)
		if not is_in_toilet(player.global_position) and off.length() < DOOR_HITS:
			player.knock.rpc_id(player.get_multiplayer_authority(), out.normalized() * DOOR_SENDS, 0.0)


func _go(route: PackedVector3Array, speed: float, next: Phase, local: bool = true) -> void:
	_route = on_ground(route, local)
	_hold_at = INF
	_lead = RideLead.new(PUSH_SPEED * CATCH_UP, WALK_GAP) if next == Phase.CROSSING else RideLead.new()
	friend.start(_route, speed)
	_enter(next)


## Out of the door in a panic. He stops right outside it and stares back.
func _run_out(_team: Array[Player], delta: float) -> void:
	if phase_time < FRIGHT_SECONDS:
		return
	var rest: float = PathWalker.project(_way_out, RiversideKit.to_world(WAY_IN[AT_DOOR_INDEX])) + PAST_THE_DOOR - friend.distance
	if rest > 0.15 and friend.is_moving:
		var wanted: float = minf(FLEE_SPEED, maxf(sqrt(2.0 * FLEE_BRAKING * rest), 0.8))
		friend.speed = move_toward(friend.speed, wanted, FLEE_BRAKING * 2.0 * delta)
		return
	friend.halt()
	friend.speed = 0.0
	friend.stand_with(&"talk")
	_has_told = false
	_at_wc_for = 0.0
	_looked_for = 0.0
	_calls = 0
	_enter(Phase.CHECK)


## He waits at the door until somebody comes, sends them to look, and they tell him what they found.
func _tell(team: Array[Player], delta: float) -> void:
	_turn_to_nearest(team, delta)
	_at_wc_for += delta
	# Nobody has to look who has been in there with him: they have it out at once.
	var witnesses: Array[Player] = team.filter(func(player: Player) -> bool: return _witnesses.has(player.get_multiplayer_authority()))
	if not witnesses.is_empty():
		_leave(ChapterOneTalks.BOTH_SAW_IT, witnesses[0].get_multiplayer_authority())
		return
	if not _has_told:
		var nearest: Player = _nearest(team, friend.global_position)
		if nearest.global_position.distance_to(friend.global_position) <= TELL_REACH or _calls >= CALLS_AT_MOST:
			_has_told = true
			phase_time = 0.0
			talk.play(ChapterOneTalks.GO_LOOK, friend.global_position, nearest.get_multiplayer_authority())
		elif phase_time >= CALL_EVERY:
			phase_time = 0.0
			_calls += 1
			talk.play(ChapterOneTalks.COME_BACK, friend.global_position)
		return
	var looking: Player = _who_looks(team)
	_looked_for = _looked_for + delta if looking != null else 0.0
	# What he shouted is read first, also when somebody was in there before he said it.
	if not talk.is_over():
		return
	if looking != null and (_looked_for >= LOOK_SECONDS or is_in_toilet(looking.global_position)):
		_leave(ChapterOneTalks.EMPTY, looking.get_multiplayer_authority())
	elif looking == null and _at_wc_for >= DOOR_LIMIT:
		_leave(ChapterOneTalks.WHATEVER)


## Somebody who stands in the toilet, or before its open door with their eyes on it (he has run out of it).
func _who_looks(team: Array[Player]) -> Player:
	var door: Vector3 = RiversideKit.to_world(WC_DOOR)
	var middle: Vector3 = RiversideKit.to_world(Vector3(TOILET.get_center().x, WC_DOOR.y, TOILET.get_center().y))
	for player: Player in team:
		if is_in_toilet(player.global_position):
			return player
		var way: Vector3 = middle - player.global_position
		way.y = 0.0
		if player.global_position.distance_to(door) <= LOOK_REACH and (-player.global_basis.z).dot(way.normalized()) >= LOOK_DOT:
			return player
	return null


## Host: the last words about it; then he goes to his bike.
func _leave(words: Array, doer: int = 0) -> void:
	talk.play(words, friend.global_position, doer)
	_enter(Phase.LEAVE)


func _go_out() -> void:
	_is_on_his_way_out = true
	phase_time = 0.0
	friend.stand_with(&"idle")
	friend.start(PathWalker.rest_of(_way_out, friend.distance), TO_BIKE_SPEED)
	if shop != null and shop.ledger.count(ShopGoods.ALL.find(ShopGoods.Good.DOG_FOOD), ShopLedger.Where.PAID) > 0:
		talk.play(ChapterOneTalks.DOG_FOOD, friend.global_position)


## Host: whoever stands before the notice on the glass door reads it aloud, once, whether they press a key or not. They do
## not wait until the others have said everything: by then the door is open and the sheet out of sight.
func _mind_the_notice(team: Array[Player], delta: float) -> void:
	if notes == null:
		return
	if narrator.heard.has(NOTICE_LINE):
		_is_notice_next = false
		_door_waits -= delta
		return
	var readers: Array[Player] = team.filter(_reads_the_notice)
	if readers.is_empty():
		return
	_door_waits -= delta
	if not _is_notice_next or talk.is_over():
		_is_notice_next = true
		talk.put_in([[Conversation.tag_of(readers[0]), NOTICE_LINE]])


## Its face is before their eyes, near enough for its big letters.
func _reads_the_notice(player: Player) -> bool:
	var way: Vector3 = (notes.notice.global_position - player.global_position) * Vector3(1.0, 0.0, 1.0)
	return way.length() <= NOTICE_REACH and -way.normalized().dot(notes.notice.global_basis.z.normalized()) >= NOTICE_FACES \
		and (-player.global_basis.z).dot(way.normalized()) >= LOOK_DOT


## Host: the glass door does not swing the sheet away from whoever has just begun to read it. A hand opens it at any time.
func _door_waits_for(player: Player) -> bool:
	return phase == Phase.SHOPPING and _door_waits > 0.0 and _reads_the_notice(player)


## Host: the bridge is fenced off until the shop is paid for; whoever goes there first is told why.
func _mind_the_bridge(team: Array[Player], delta: float) -> void:
	_no_tape_clock -= delta
	if phase <= Phase.FAR_RIDE or phase >= Phase.PAID or _no_tape_clock > 0.0 or not talk.is_over():
		return
	var fence: Vector3 = RiversideKit.to_world(BridgeGate.LEFT.lerp(BridgeGate.RIGHT, 0.5))
	if team.any(func(player: Player) -> bool: return player.global_position.distance_to(fence) < BRIDGE_NEAR):
		_no_tape_clock = NO_TAPE_EVERY
		talk.play(ChapterOneTalks.NO_TAPE, friend.global_position)


static func is_in_toilet(world: Vector3) -> bool:
	var local: Vector3 = Transform3D(Basis(Vector3.UP, RiversideKit.TURN), RiversideKit.OFFSET).affine_inverse() * world
	return TOILET.has_point(Vector2(local.x, local.z))


## A way laid onto the floor under it, a point every metre and a half. `points` are model coordinates unless
## `local` is false. A point with no floor under it (a gap of the bridge) lies between its neighbours.
func on_ground(points: PackedVector3Array, local: bool = true) -> PackedVector3Array:
	var world: World3D = _level.get_world_3d()
	var out: PackedVector3Array = []
	var gaps: Array[int] = []
	for index: int in points.size():
		var here: Vector3 = RiversideKit.to_world(points[index]) if local else points[index]
		var last: bool = index == points.size() - 1
		var next: Vector3 = here if last else (RiversideKit.to_world(points[index + 1]) if local else points[index + 1])
		var steps: int = 1 if last else maxi(ceili(here.distance_to(next) / 1.5), 1)
		for step: int in steps:
			var at: Vector3 = here.lerp(next, float(step) / steps)
			# From just above the head, so that a ceiling is never taken for the floor.
			var floor_y: float = RoadFriend.floor_height(world, at, 1.2, 3.0)
			if is_nan(floor_y):
				gaps.append(out.size())
			else:
				at.y = floor_y
			out.append(at)
	for gap: int in gaps:
		var before: int = gap - 1
		var after: int = gap + 1
		while gaps.has(after):
			after += 1
		if before >= 0 and after < out.size():
			out[gap].y = lerpf(out[before].y, out[after].y, 1.0 / float(after - before))
	return out
