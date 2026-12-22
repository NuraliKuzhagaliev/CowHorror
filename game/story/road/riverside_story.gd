class_name RiversideStory
extends Node
## Chapter 1 on the riverside maps, the host's side (docs/story/SCRIPT_2026-12-16.md and the owner's script of
## 2026-12-22): the ride with the friend, the shop of the petrol station with nobody at the till, the cashier who catches
## them at the door (CashierScare) and is paid, the scare in the toilet that only the friend sees, the walk over the
## broken bridge, and the ride down the road to the time skip, after which the story goes on in the steppe (SteppeStory).

enum Phase {
	GATHER, RIDE, FAR_RIDE, SHOPPING, CAUGHT, TALK, TO_TILL, PAYING, PAID, TO_DOOR, AT_DOOR, GOING_IN, INSIDE, COMING_OUT, CHECK, LEAVE,
	TO_BRIDGE, CROSSING, TO_SKIP, SKIP,
}

const SPEAKER: String = "N1_SPK_ARMAN"
## His bike speed, and the slowest he waits at; he slows when the last player falls behind.
const RIDE_SPEED: float = 6.0
const WAIT_SPEED: float = 1.5
const LAG_FROM: float = 8.0
const LAG_SPAN: float = 20.0
const WALK_SPEED: float = 1.5
const FLEE_SPEED: float = 4.8
## How long he is in the toilet before he runs out (the script: 20 to 30 seconds).
const INSIDE_SECONDS: float = 25.0
## In the shop he goes to the door of the toilet, finds it locked and waits by the coolers (model coordinates).
const IN_SPEED: float = 2.2
const WAY_TO_WAIT: PackedVector3Array = [Vector3(1572.4, 9.2, -103.5), Vector3(1574.5, 9.2, -103.6), Vector3(1578.6, 9.2, -104.4)]
## Somebody inside with the tape on them, this near the door, brings the cashier out.
const CATCH_NEAR: float = 1.9
## He comes out of the toilet only when the friend is this far from its door.
const WC_CLEAR: float = 1.6
## Arman reminds them of the tape this often; with the tape taken, of the door.
const SHOP_NAG_EVERY: float = 40.0
## The talk at the door: seconds after his look is back, who speaks (C the cashier, P a player, A Arman), and the key.
const TALK_LINES: Array = [[0.3, "C", "CS_WHY"], [3.6, "P", "FR_HERO_EXCUSE"], [7.0, "A", "FR_EXCUSE"], [10.6, "C", "CS_COUNT"]]
const TALK_SECONDS: float = 13.0
## At the till he asks for the money this often; after this long the friend pays for everybody.
const PAY_NAG_EVERY: float = 18.0
const PAY_LIMIT: float = 120.0
## ... and this long when nobody is left in the shop.
const OUTSIDE_LIMIT: float = 6.0
## A line is left on the screen this long before the next one takes its place.
const READ_SECONDS: float = 2.2
const PAID_SECONDS: float = 3.5
const CHECK_TIMEOUT: float = 40.0
## Lines of the first ride: metres of his route, and the key. Between the last two the team passes the bench (BenchCouple).
const RIDE_LINES: Array = [[12.0, "FR_RIDE_1"], [90.0, "FR_RIDE_2"], [265.0, "FR_RIDE_3"]]
## His way in the model's own coordinates (both locations share one frame).
const ROUTE_FAR: PackedVector3Array = [
	Vector3(1376.0, 9.6, -78.6), Vector3(1434.7, 9.6, -70.6), Vector3(1480.0, 9.6, -66.0), Vector3(1520.0, 9.6, -60.0),
	Vector3(1553.2, 9.6, -58.2), Vector3(1560.0, 9.4, -80.0), Vector3(1565.5, 9.2, -96.0),
]
const PARKING: Vector3 = Vector3(1565.5, 9.2, -97.3)
## Into the shop and down the hall to the toilet door: the way in from the bike rack, then the way through the door.
const WAY_IN: PackedVector3Array = [
	Vector3(1565.5, 9.2, -96.0), Vector3(1576.5, 9.2, -96.7), Vector3(1576.7, 9.2, -102.9), Vector3(1574.5, 9.2, -103.2),
	Vector3(1572.4, 9.2, -103.5), Vector3(1572.27, 9.2, -105.5),
]
## The way to the door ends here (index into WAY_IN: marker_azs_toilet_door_out), and the toilet starts after it.
const AT_DOOR_INDEX: int = 4
## Where the senior man stands behind the counter (model coordinates), turned to the customer's side of it.
const CASHIER_AT: Vector3 = Vector3(1581.76, 9.19, -100.02)
const CASHIER_YAW: float = -0.147
## The toilet room in model coordinates (x and z): the artist's 2.7 x 2.9 m room in the far left corner of the hall.
const TOILET: Rect2 = Rect2(1570.9, -107.5, 3.0, 3.1)
## Back to the bridge, over it on foot, and on down the road to the time skip (model coordinates).
const ROUTE_BACK: PackedVector3Array = [
	Vector3(1565.5, 9.2, -96.0), Vector3(1560.0, 9.4, -80.0), Vector3(1553.2, 9.6, -58.2), Vector3(1530.0, 9.6, -59.0),
	Vector3(1505.6, 9.6, -59.0),
]
const ROUTE_OVER: PackedVector3Array = [
	Vector3(1505.6, 9.6, -59.0), Vector3(1505.6, 9.7, -53.0), Vector3(1505.6, 10.5, -39.5), Vector3(1506.2, 10.8, -23.8),
	Vector3(1505.7, 10.7, -19.5), Vector3(1504.65, 10.2, -10.9), Vector3(1503.6, 9.4, -2.4), Vector3(1502.4, 7.1, 0.9),
	Vector3(1500.0, 6.8, 5.0), Vector3(1498.0, 6.3, 12.0), Vector3(1495.9, 5.3, 24.6), Vector3(1492.4, 0.1, 51.2),
]
## He stops this near the end of the narrow edge (model coordinates) until it has come down on the far part; then
## everybody runs.
const EDGE_STOP: Vector3 = Vector3(1504.1, 9.8, -6.6)
const RUN_OVER_SPEED: float = 3.4
## The fear of everybody after the fall of the bridge (of 100): high, but no heart gives out from it.
const BRIDGE_FEAR: float = 85.0
## From the hill below the bridge onto the old road (marker_hill_bottom, marker_far_road_east), where the picture cuts
## to the evening on the river road.
const ROUTE_ROAD: PackedVector3Array = [
	Vector3(1492.4, 0.1, 51.2), Vector3(1521.7, 0.1, 55.5), Vector3(1575.0, 0.1, 62.6),
]
const PUSH_SPEED: float = 1.5
## After the station he sets off this long after the last words, so nobody is left putting their bike away.
const LEAVE_SECONDS: float = 5.0
## Somebody has to be this near before he goes on to the next thing.
const NEAR_TEAM: float = 18.0
## He waits on the bridge when the last one is this far behind (metres along the way).
## Leading, he stands when somebody is this far behind and goes on when they are this near (metres of the way).
const WAIT_AT: float = 16.0
const GO_AT: float = 10.0
const HURRY_EVERY: float = 11.0
## Going with the team he stays this little way in front of the foremost (so no bike ever rolls into him), and may
## go a little faster than a bike to get there.
const KEEP_AHEAD: float = 4.5
const CATCH_GAIN: float = 3.0
const CATCH_UP: float = 1.2
## On the last stretch he never crawls slower than this: easing off all the way he would never quite arrive.
const ARRIVE_SPEED: float = 1.5
## Somebody this near the end of the way (metres, flat) has arrived there: he finishes it and waits for them.
const ARRIVE_NEAR: float = 25.0
## The toilet door (model coordinates): he reaches for it, then it swings.
const WC_DOOR: Vector3 = Vector3(1572.77, 10.2, -104.46)
## The creature shows in the window this long before he runs out.
const TENTACLES_BEFORE: float = 6.0
## After his last word on the road, this long until the picture cuts to the evening.
const SKIP_AFTER_SECONDS: float = 3.0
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
## Before the bridge: a fall off it kills, so nobody rides to the station again for it. The team gets up on the road
## before the blocks, a good way from any edge (model coordinates).
const BRIDGE_CHECKPOINT: String = "cp1_1_b"
## After the till: the shop is paid for, Arman goes to the toilet. The team gets up in the yard, clear of the pumps.
const STATION_CHECKPOINT: String = "cp1_1_c"
const IN_THE_YARD: Vector3 = Vector3(1561.0, 9.3, -92.0)
const BEFORE_BRIDGE: Vector3 = Vector3(1508.0, 9.6, -66.0)
## Somebody who stands in the toilet for this long while he waits for it is put outside its door.
const BUSY_LIMIT: float = 40.0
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
var cashier: CashierNpc
## The shop, its door and the cashier's scene (`open_shop`).
var shop: AzsShop
var scare: CashierScare
var shop_door: Door
## What he films with, and the recordings of the day.
var camcorder: ArmanCamcorder
var footage: ArmanFootage
## The two on the bench by the first ride; none in a test that has the story alone.
var couple: BenchCouple
## The bridge that falls; none in a test that has the story alone.
var collapse: BridgeCollapse:
	set(value):
		collapse = value
		collapse.frightened.connect(_on_bridge_fell)
		collapse.way_back_gone.connect(_on_way_back_gone)
## Host: from the fall of the bridge on this level frightens (StressDirector asks).
var is_frightening: bool = false

var _level: Node3D
var _line: int = 0
## The whole way over the bridge as it was laid before the fall, and the metres of it where he waits for the fall.
var _over_whole: PackedVector3Array
var _hold_at: float = INF
var _is_edge_seen: bool = false
var _route: PackedVector3Array
var _busy_clock: float = -100.0
var _tentacles: Node3D
var _holding: bool = false
var _hurry_clock: float = 0.0
var _patience: TeamPatience = TeamPatience.new()
var _blocked_for: float = 0.0
## In the shop: how far he has got (0 on his way in, 1 at the locked door, 2 aside, 3 waiting), and the next reminder.
var _shop_step: int = 0
var _step_time: float = 0.0
var _nag_at: float = 0.0
var _is_tape_seen: bool = false
## Host: how long nobody has been in the shop while the bill is open.
var _outside_for: float = 0.0
## Arman paid the bill for everybody.
var _has_he_paid: bool = false
var _said: int = 0
var _is_bridge_seen: bool = false


static func create(level: Node3D) -> RiversideStory:
	var story: RiversideStory = RiversideStory.new()
	story.name = "Story"
	story._level = level
	story.narrator = StoryNarrator.new()
	story.narrator.name = "Narrator"
	level.add_child(story.narrator)
	story.friend = RoadFriend.new()
	story.friend.name = "Friend"
	story.friend.position = RiversideKit.ROUTE[0]
	story.friend.rotation.y = PathWalker.yaw_of(RiversideKit.ROUTE[1] - RiversideKit.ROUTE[0])
	level.add_child(story.friend)
	level.add_child(story)
	story.camcorder = ArmanCamcorder.new()
	story.camcorder.name = "Camcorder"
	level.add_child(story.camcorder)
	story.friend.carry_camera(story.camcorder)
	story.footage = ArmanFootage.create(level)
	story.footage.camcorder = story.camcorder
	# A weak lamp over the bike rack: without it the station's yard is black and the bikes cannot be found.
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.name = "ParkingLamp"
	lamp.omni_range = 9.0
	lamp.light_color = Color(1.0, 0.72, 0.42)
	lamp.light_energy = 1.8
	lamp.position = RiversideKit.to_world(PARKING) + Vector3.UP * 3.2
	level.add_child(lamp)
	return story


func _ready() -> void:
	set_physics_process(multiplayer.is_server())
	add_to_group(&"stateful")
	multiplayer.peer_connected.connect(_on_peer)
	RoadScenes.register()
	var station: Node3D = _level.get_node(^"RiversideFar") as Node3D
	(station.find_child("npc_cashier_placeholder", true, false) as Node3D).visible = false
	cashier = CashierNpc.create(station, narrator, CASHIER_AT, CASHIER_YAW)
	cashier.take_register(station)
	# What is in the window of the toilet is only there while he is in the room (the door is shut).
	_tentacles = station.find_child("event_wc_tentacles", true, false) as Node3D
	if _tentacles != null:
		_tentacles.visible = false


## Every peer: the shop of the station with its glass door. The toilet is locked until the cashier comes out of it.
func open_shop(goods: AzsShop, entrance: Door) -> void:
	shop = goods
	shop_door = entrance
	var wc: Door = _level.get_node(DOOR_PATH) as Door
	wc.is_locked = true
	scare = CashierScare.create(_level, _level.get_node(^"RiversideFar") as Node3D, cashier, narrator, shop_door, wc)
	scare.blocked.connect(func() -> void: cashier.say("CS_HEY"))
	scare.revealed.connect(_enter.bind(Phase.TALK))
	scare.at_counter.connect(_on_cashier_at_counter)
	shop.paid.connect(func(_player: Player) -> void: _on_paid())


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
	phase_time += delta
	if couple != null and phase in [Phase.GATHER, Phase.RIDE]:
		couple.overhear(team, narrator, delta)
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
			_talk(team)
		Phase.PAYING:
			_paying(team, delta)
		Phase.PAID:
			if phase_time >= PAID_SECONDS + (READ_SECONDS if _has_he_paid else 0.0):
				_go_to_toilet(PackedVector3Array([WAY_TO_WAIT[2], WAY_TO_WAIT[1], WAY_TO_WAIT[0]]))
		Phase.TO_DOOR:
			if not friend.is_moving:
				_enter(Phase.AT_DOOR)
		Phase.AT_DOOR:
			_at_door(delta)
		Phase.GOING_IN:
			_going_in(delta)
		Phase.INSIDE:
			if _tentacles != null and phase_time >= inside_seconds - TENTACLES_BEFORE:
				_tentacles.visible = true
			if phase_time >= inside_seconds:
				_scare()
		Phase.COMING_OUT:
			if friend.speed <= 0.0:
				if phase_time >= FRIGHT_SECONDS:
					friend.speed = FLEE_SPEED
			elif not friend.is_moving:
				narrator.say(SPEAKER, "FR_OUT_2")
				_enter(Phase.CHECK)
		Phase.CHECK:
			if team.any(func(player: Player) -> bool: return is_in_toilet(player.global_position)) and phase_time > 2.0:
				narrator.player_line("FR_NOTHING", friend.global_position)
				_leave()
			elif phase_time > CHECK_TIMEOUT:
				_leave()
		Phase.LEAVE:
			if phase_time >= LEAVE_SECONDS:
				friend.mount()
				_go(ROUTE_BACK, RIDE_SPEED, Phase.TO_BRIDGE)
		Phase.TO_BRIDGE:
			_follow(team, delta, RIDE_SPEED)
			if not friend.is_moving and _ready_here(team, delta):
				_cross()
		Phase.CROSSING:
			_go_over(team, delta)
			if not friend.is_moving:
				friend.mount()
				narrator.say(SPEAKER, "FR_ON")
				_go(ROUTE_ROAD, RIDE_SPEED, Phase.TO_SKIP)
				footage.film_clip(ArmanReel.AFTER_THE_BRIDGE, CLIP_SECONDS)
		Phase.TO_SKIP:
			_follow(team, delta, RIDE_SPEED)
			if not friend.is_moving and _ready_here(team, delta):
				narrator.say(SPEAKER, "FR_DUSK")
				_enter(Phase.SKIP)
		Phase.SKIP:
			if phase_time >= SKIP_AFTER_SECONDS and _level.has_method(&"cut_to_steppe"):
				phase_time = -INF
				_keep_the_tape(team)
				_level.call(&"cut_to_steppe")


## What DreadDirector asks: the cow is never shown on these maps, nothing is scripted silent, no corn grows near yet.
func dread_cow_shown() -> bool:
	return false


func dread_quiet() -> bool:
	return false


func dread_corn() -> bool:
	return false


## Host: the camera stops recording, for everybody to hear.
func beep() -> void:
	if multiplayer.is_server():
		narrator.cue(BEEP, friend.global_position + Vector3.UP, 2.0, 1.0, 60.0)
		footage.end_clip()


## The level moved everyone to the second location.
func on_time_skip() -> void:
	if not multiplayer.is_server():
		return
	_route = on_ground(ROUTE_FAR)
	friend.mount()
	friend.start(_route, 0.0)
	_enter(Phase.FAR_RIDE)
	narrator.say(SPEAKER, "FR_FAR_1")
	var service: CheckpointService = CheckpointService.current
	if service != null:
		service.reach(_level, CHECKPOINT, RiversideKit.to_world(RiversideKit.FAR_SPAWN_LOCAL) + Vector3.UP * 0.4, LEVEL_INDEX)


# ---- a saved game -------------------------------------------------------------------------------------

func get_state() -> Dictionary:
	return {"phase": int(phase)}


## Host: a save taken after the first time skip goes on there (the skip is played again); any other starts the level.
func set_state(state: Dictionary) -> void:
	var saved: Variant = state.get("phase")
	if not multiplayer.is_server() or not (saved is int or saved is float):
		return
	if int(saved) >= Phase.CROSSING:
		_resume_at_the_bridge()
	elif int(saved) >= Phase.TO_DOOR:
		_resume_at_the_station()
	elif int(saved) >= Phase.FAR_RIDE and _level.has_method(&"cut_to_far"):
		# Nothing of the first evening is said or ridden meanwhile.
		_enter(Phase.GATHER)
		_line = 1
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
	if not ArmanReel.has(ArmanReel.GAS_STATION):
		footage.film_clip(ArmanReel.GAS_STATION, CLIP_SECONDS)
	friend.place(on_ground([WAY_IN[0]])[0], PI)
	_go(WAY_IN.slice(0, AT_DOOR_INDEX + 1), WALK_SPEED, Phase.TO_DOOR)


## Night again, everybody and every bike on the road before the bridge, and he sets off over it.
func _resume_at_the_bridge() -> void:
	_line = 1
	_level.call(&"begin_at_night")
	_level.call(&"back_to", BEFORE_BRIDGE)
	scare.skip()
	friend.mount()
	friend.film(true)
	friend.place(RiversideKit.to_world(ROUTE_OVER[0]), 0.0)
	# Not saved here: the save this comes from is only being put back, nobody has their things in hand yet.
	_cross(false)


func _cross(is_saved: bool = true) -> void:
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
	phase = next
	phase_time = 0.0
	_holding = false
	_hurry_clock = 0.0
	_blocked_for = 0.0
	_patience.waited = 0.0
	if OBJECTIVES.has(next) and Notebook.current != null:
		Notebook.current.set_objective(OBJECTIVES[next])


## The chapter starts with him waiting by the bikes: nobody rides off until everybody is in a saddle.
func _gather(team: Array[Player], delta: float) -> void:
	if _line == 0 and phase_time >= 1.0:
		_line = 1
		narrator.say(SPEAKER, "FR_GATHER")
		friend.film(true)
		footage.film_clip(ArmanReel.UNDER_THE_BRIDGE, CLIP_SECONDS)
	var ready: bool = team.all(
		func(player: Player) -> bool: return Vehicle.of_peer(player.get_multiplayer_authority(), get_tree()) != null)
	if not ready and phase_time >= TeamPatience.SECONDS:
		_seat_the_rest(team)
	if ready and phase_time >= 3.0:
		narrator.say(SPEAKER, "FR_START")
		_line = 0
		_go(RiversideKit.ROUTE, RIDE_SPEED, Phase.RIDE, false)
	elif phase_time > HURRY_EVERY:
		_nag(delta)


## Somebody sits ready and somebody does not come: the others are put in a saddle too.
func _seat_the_rest(team: Array[Player]) -> void:
	var on_foot: Array[Player] = team.filter(
		func(player: Player) -> bool: return Vehicle.of_peer(player.get_multiplayer_authority(), get_tree()) == null)
	if on_foot.size() == team.size():
		return
	for node: Node in get_tree().get_nodes_in_group(&"vehicles"):
		var bike: Vehicle = node as Vehicle
		if on_foot.is_empty():
			return
		if bike != null and _level.is_ancestor_of(bike) and bike.driver() == 0:
			bike.seat(on_foot.pop_back())


## The first evening: he leads, and stands for whoever falls behind.
func _ride(team: Array[Player], delta: float) -> void:
	var behind: float = _furthest_behind(_patience.awake(team))
	_holding = behind > (GO_AT if _holding else WAIT_AT)
	if _holding:
		friend.speed = 0.0
		_nag(delta)
		_patience.wait_for(team, team.filter(func(player: Player) -> bool: return _behind(player) > GO_AT), delta)
	else:
		_patience.waited = 0.0
		friend.speed = PathWalker.follow_speed(behind, RIDE_SPEED, WAIT_SPEED, LAG_FROM, LAG_SPAN)
	# While the two on the bench talk he keeps quiet: his line comes after theirs.
	while not _is_couple_heard() and _line < RIDE_LINES.size() and friend.distance >= float(RIDE_LINES[_line][0]):
		narrator.say(SPEAKER, str(RIDE_LINES[_line][1]))
		_line += 1


func _far_ride(team: Array[Player], delta: float) -> void:
	_follow(team, delta, RIDE_SPEED)
	if not _is_bridge_seen and friend.distance >= PathWalker.project(_route, RiversideKit.to_world(FIRST_VIEW)):
		_is_bridge_seen = true
		narrator.say(SPEAKER, "FR_FAR_2")
	if friend.is_moving:
		return
	var spot: Transform3D = Transform3D(Basis(Vector3.UP, friend.rotation.y), on_ground([PARKING])[0])
	friend.dismount(spot)
	narrator.say(SPEAKER, "FR_PARK")
	footage.film_clip(ArmanReel.GAS_STATION, CLIP_SECONDS)
	friend.film(true)
	_shop_step = 0
	_nag_at = SHOP_NAG_EVERY
	_go(WAY_IN.slice(0, AT_DOOR_INDEX + 1), IN_SPEED, Phase.SHOPPING)


## At the end of a way: everybody behind him is here (whoever went on ahead is not waited for, not brought back).
func _ready_here(team: Array[Player], delta: float) -> bool:
	return _patience.is_ready_on(team, _route, friend.distance, friend.global_position, NEAR_TEAM, delta)


## The second location: he goes with them, beside their pace. Nobody is ever left behind: he is never more than
## WAIT_AT in front of the last one, and stands for them. Somebody who goes on ahead he does not chase, and does not wait
## for either: he finishes the way with the rest.
func _follow(team: Array[Player], delta: float, full: float) -> void:
	var lead: float = 0.0
	var rear: float = INF
	var near: bool = false
	var end: Vector3 = _route[_route.size() - 1]
	var at_end: bool = false
	var awake: Array[Player] = _patience.awake(team)
	for player: Player in team:
		var along: float = PathWalker.project(_route, player.global_position)
		lead = maxf(lead, along)
		if awake.has(player):
			rear = minf(rear, along)
		near = near or player.global_position.distance_to(friend.global_position) < NEAR_TEAM
		at_end = at_end or Vector2(player.global_position.x - end.x, player.global_position.z - end.z).length() < ARRIVE_NEAR
	if rear == INF:
		rear = lead
	var total: float = PathWalker.length(_route)
	var finishing: bool = at_end or lead > total - 8.0
	var goal: float = total if finishing else lead + KEEP_AHEAD
	var behind: float = friend.distance - rear
	_holding = behind > (GO_AT if _holding else WAIT_AT)
	# At the end of the way the stop itself waits (_ready_here): the clock is counted once, and never reset here.
	if _holding:
		goal = friend.distance
		if friend.is_moving:
			_patience.wait_for(team, awake.filter(
				func(player: Player) -> bool: return friend.distance - PathWalker.project(_route, player.global_position) > GO_AT),
				delta, friend.global_position)
	else:
		if friend.is_moving:
			_patience.waited = 0.0
		goal = minf(goal, minf(rear + WAIT_AT, _hold_at))
	# On his bike he is never faster than the players can ride; on foot he may hurry.
	friend.speed = clampf((goal - friend.distance) * CATCH_GAIN, 0.0, full if friend.is_riding else full * CATCH_UP)
	if finishing and friend.is_moving and not _holding and goal >= total - 0.01:
		friend.speed = maxf(friend.speed, ARRIVE_SPEED)
	if friend.speed <= 0.0 and not near:
		_nag(delta)


## Over the bridge: a slow walk to the end of the near side, a stop where it hangs over the rest, and a run when it has
## come down. While the deck moves his way goes down with it.
func _go_over(team: Array[Player], delta: float) -> void:
	if collapse != null and collapse.is_moving():
		for index: int in _over_whole.size():
			_route[index] = collapse.lowered(_over_whole[index])
		friend.path = _route
	var is_open: bool = collapse == null or collapse.is_down()
	if is_open:
		_hold_at = INF
	elif not _is_edge_seen and friend.distance >= _hold_at - 0.3:
		_is_edge_seen = true
		narrator.say(SPEAKER, "FR_EDGE")
	_follow(team, delta, RUN_OVER_SPEED if is_open else PUSH_SPEED)


## Host: the bridge has come down under them. The stress meter shows for the first time, and high.
func _on_bridge_fell() -> void:
	is_frightening = true
	var stress: StressDirector = StressDirector.current
	if stress == null:
		return
	# The stress system's own first showing, where it has one (branch v15-systems).
	if stress.has_method(&"reveal"):
		stress.call(&"reveal", BRIDGE_FEAR)
		return
	stress.active = true
	for player: Player in Graybox.players(get_tree()):
		var peer: int = player.get_multiplayer_authority()
		stress.add_stress(peer, maxf(BRIDGE_FEAR - stress.value_of(peer), 0.0))


func _on_way_back_gone() -> void:
	narrator.say(SPEAKER, "FR_NO_WAY_BACK")
	if shop != null:
		shop.move_home(RiversideKit.to_world(BridgeCollapse.HILL_FOOT) + Vector3.UP * 0.5)


## Host: the next chapter of the ride needs the tape: whoever carried it may be dead or gone, or has dropped it.
## True when he gave it to somebody, and said so.
func _keep_the_tape(team: Array[Player]) -> bool:
	if shop == null or not shop.hand_over_tape(team):
		return false
	narrator.say(SPEAKER, "FR_TAPE_BACK")
	return true


## Host: a line right after another one. The subtitle shows one at a time, so it waits until the first has been read.
func _say_next(speaker: String, key: String, colour: Color) -> void:
	get_tree().create_timer(READ_SECONDS).timeout.connect(narrator.say.bind(speaker, key, colour))


func _nag(delta: float) -> void:
	_hurry_clock -= delta
	if _hurry_clock <= 0.0 and not _is_couple_heard():
		_hurry_clock = HURRY_EVERY
		narrator.say(SPEAKER, "FR_HURRY")


func _is_couple_heard() -> bool:
	return couple != null and couple.is_heard()


## How far the one furthest behind is from him along the way; someone who has not reached its start counts from
## where they stand.
func _furthest_behind(team: Array[Player]) -> float:
	var behind: float = -INF
	for player: Player in team:
		behind = maxf(behind, _behind(player))
	return behind


func _behind(player: Player) -> float:
	var along: float = PathWalker.project(_route, player.global_position)
	if along <= 0.01:
		along = -Vector2(player.global_position.x - _route[0].x, player.global_position.z - _route[0].z).length()
	return friend.distance - along


## Nobody at the till, the toilet is locked: they choose what they need. Whoever makes for the door with the tape brings
## the cashier out.
func _shopping(team: Array[Player], delta: float) -> void:
	_step_time += delta
	match _shop_step:
		0:
			if not friend.is_moving:
				friend.reach_for(RiversideKit.to_world(WC_DOOR))
				narrator.say(SPEAKER, "FR_LOCKED")
				_next_shop_step()
		1:
			if _step_time >= OPEN_AFTER:
				friend.reach_for(Vector3.INF)
				friend.start(on_ground(WAY_TO_WAIT), WALK_SPEED)
				_next_shop_step()
		2:
			if not friend.is_moving:
				_next_shop_step()
	var is_taken: bool = shop.ledger.has_tape()
	if is_taken and not _is_tape_seen:
		_is_tape_seen = true
		_nag_at = minf(_nag_at, phase_time + 1.5)
	if phase_time >= _nag_at and _shop_step > 0:
		_nag_at = phase_time + SHOP_NAG_EVERY
		narrator.say(SPEAKER, "FR_JUST_GO" if is_taken else "FR_TAPE_HINT")
	if _shop_step >= 2 and is_taken and team.any(_leaves_with_tape):
		var out: Vector3 = RiversideKit.to_world(WAY_TO_WAIT[0])
		if friend.global_position.distance_to(out) >= WC_CLEAR:
			_enter(Phase.CAUGHT)
			shop.look_away(CashierScare.run_seconds() + 0.5)
			scare.catch_them(team.filter(shop.owes))


func _next_shop_step() -> void:
	_shop_step += 1
	_step_time = 0.0


func _leaves_with_tape(player: Player) -> bool:
	var door: Vector3 = RiversideKit.to_world(CashierScare.RUN[4])
	return (shop.is_inside(player.global_position)
		and Vector2(player.global_position.x - door.x, player.global_position.z - door.z).length() <= CATCH_NEAR
		and ItemCatalog.carried(player, ItemCatalog.TAPE) != null)


func _talk(team: Array[Player]) -> void:
	if phase_time < 0.1:
		_said = 0
	while _said < TALK_LINES.size() and phase_time >= float(TALK_LINES[_said][0]):
		var key: String = TALK_LINES[_said][2]
		match str(TALK_LINES[_said][1]):
			"C":
				cashier.say(key)
			"P":
				narrator.player_line(key, cashier.figure.global_position)
			"A":
				narrator.say(SPEAKER, key)
		_said += 1
	if phase_time >= TALK_SECONDS and not team.is_empty():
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


func _on_paid() -> void:
	if phase != Phase.PAYING:
		return
	shop_door.lock(false)
	cashier.is_waiting_for_money = false
	if _has_he_paid:
		_say_next(CashierNpc.SPEAKER, "CS_FREE", CashierNpc.COLOUR)
	else:
		narrator.say(CashierNpc.SPEAKER, "CS_FREE", CashierNpc.COLOUR)
	_enter(Phase.PAID)


func _go_to_toilet(way: PackedVector3Array) -> void:
	narrator.say(SPEAKER, "FR_TOILET")
	_go(way, WALK_SPEED, Phase.TO_DOOR)
	var service: CheckpointService = CheckpointService.current
	if service != null:
		service.reach(_level, STATION_CHECKPOINT, RiversideKit.to_world(IN_THE_YARD) + Vector3.UP * 0.3, LEVEL_INDEX)


## He takes the handle himself. With somebody already in there he waits outside and says so.
func _at_door(delta: float) -> void:
	var door: Door = _level.get_node(DOOR_PATH) as Door
	var occupied: bool = Graybox.players(get_tree()).any(
		func(player: Player) -> bool: return is_in_toilet(player.global_position))
	if occupied:
		phase_time = 0.0
		_tell_busy(delta)
		return
	if not door.is_open and phase_time >= REACH_SECONDS:
		friend.reach_for(RiversideKit.to_world(WC_DOOR))
		door.swing(true, friend.global_position)
	elif not door.is_open and phase_time > 0.0:
		friend.reach_for(RiversideKit.to_world(WC_DOOR))
	if phase_time >= OPEN_AFTER:
		friend.reach_for(Vector3.INF)
		_go(WAY_IN.slice(AT_DOOR_INDEX), WALK_SPEED, Phase.GOING_IN)


func _tell_busy(delta: float) -> void:
	_blocked_for += delta
	if _blocked_for >= BUSY_LIMIT:
		_blocked_for = 0.0
		for player: Player in Graybox.players(get_tree()):
			if is_in_toilet(player.global_position):
				TeamPatience.bring(player, RiversideKit.to_world(WAY_IN[AT_DOOR_INDEX - 2]), player.global_rotation.y)
	var now: float = Time.get_ticks_msec() / 1000.0
	if now - _busy_clock > 8.0:
		_busy_clock = now
		narrator.say(SPEAKER, "FR_BUSY")


func _going_in(delta: float) -> void:
	var door: Door = _level.get_node(DOOR_PATH) as Door
	if friend.is_moving:
		return
	if Graybox.players(get_tree()).any(func(player: Player) -> bool: return is_in_toilet(player.global_position)):
		_tell_busy(delta)
		return
	door.swing(false, friend.global_position)
	door.lock(true)
	_enter(Phase.INSIDE)


## What he saw stays with him: the others only hear him shout and watch him burst out and run for the bikes.
func _scare() -> void:
	var door: Door = _level.get_node(DOOR_PATH) as Door
	narrator.cue(AiSfx.file("scream_toilet"), friend.global_position + Vector3.UP * 1.4, 0.0, 1.0, 60.0)
	if _tentacles != null:
		_tentacles.visible = false
	door.lock(false)
	door.swing(true, friend.global_position, Door.SLAM_SECONDS)
	var way: PackedVector3Array = on_ground(WAY_IN)
	way.reverse()
	friend.start(way, 0.0)
	narrator.say(SPEAKER, "FR_OUT_1")
	_enter(Phase.COMING_OUT)


func _go(route: PackedVector3Array, speed: float, next: Phase, local: bool = true) -> void:
	_route = on_ground(route, local)
	_hold_at = INF
	if next == Phase.CROSSING:
		_over_whole = _route
		_hold_at = PathWalker.project(_route, RiversideKit.to_world(EDGE_STOP))
	friend.start(_route, speed)
	_enter(next)


func _leave() -> void:
	narrator.say(SPEAKER, "FR_GO")
	_enter(Phase.LEAVE)


static func is_in_toilet(world: Vector3) -> bool:
	var local: Vector3 = Transform3D(Basis(Vector3.UP, RiversideKit.TURN), RiversideKit.OFFSET).affine_inverse() * world
	return TOILET.has_point(Vector2(local.x, local.z))


## A way laid onto the floor under it, a point every metre and a half. `points` are model coordinates unless
## `local` is false.
func on_ground(points: PackedVector3Array, local: bool = true) -> PackedVector3Array:
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	var out: PackedVector3Array = []
	for index: int in points.size():
		var here: Vector3 = RiversideKit.to_world(points[index]) if local else points[index]
		var last: bool = index == points.size() - 1
		var next: Vector3 = here if last else (RiversideKit.to_world(points[index + 1]) if local else points[index + 1])
		var steps: int = 1 if last else maxi(ceili(here.distance_to(next) / 1.5), 1)
		for step: int in steps:
			var at: Vector3 = here.lerp(next, float(step) / steps)
			# From just above the head, so that a ceiling is never taken for the floor.
			var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
				at + Vector3.UP * 1.2, at + Vector3.DOWN * 3.0, 1)
			if friend != null and friend.has_node(^"Solid"):
				query.exclude = [(friend.get_node(^"Solid") as AnimatableBody3D).get_rid()]
			var hit: Dictionary = space.intersect_ray(query)
			out.append(hit["position"] as Vector3 if not hit.is_empty() else at)
	return out
