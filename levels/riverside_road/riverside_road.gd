extends Node3D
## The artist's two riverside locations to walk and ride through, before the story is moved onto them.
## Location 1 ends at a line across the bike path: when everybody is over it the picture fades to the start of location
## 2, about a kilometre further along the same frame.

const BIKE_COUNT: int = 4
## World z past which location 1 is over. The path goes on for 88 m after it, towards the town that is drawn behind its
## end (TownAhead): whoever is over the line rides on until the last one is (RideLead lets nobody get more than 30 m ahead).
const CUT_Z: float = RiversideKit.CUT_Z
## Whoever is first is never let further than this (world z): here the last words begin, whoever is still behind and whatever
## is being said. Standing on the pedals they are 35 to 50 m on when it is black; the path goes on before their eyes for 20 m
## more at the least, and then only to look at (the artist's invisible wall).
const LAST_Z: float = 70.0
## His mug is heard and seen on their handlebar so long before the picture goes (seconds).
const MUG_SECONDS: float = 0.45
## The cut only looks at this band of z, so nobody in location 2 (far negative z) sets it off.
const CUT_BAND: float = 200.0
const CUT_COOLDOWN: float = 4.0
const SPARE_BIKES: Vector3 = Vector3(-2.2, 0.0, 0.0)
## Cars on each lane of the road, in the evening town and at night by the petrol station.
const EVENING_CARS: int = 6
const NIGHT_CARS: int = 5
## World x/z of the two areas of the map (the same as the outlines in bounds.tres).
const FLOORS: Array[Rect2] = [Rect2(-159.0, -10.0, 329.0, 652.0), Rect2(-148.0, -1594.0, 419.0, 640.0)]
## The places where the model still lets a walker out (cracks in the ground of the field and of the start): world corner
## and size of an invisible block for each, flush with the ground. None is on the bridge: there one falls, and dies
## (`deadly` in bounds.tres). `test_riverside_road` walks the whole map and fails when a new one appears.
const PLUGS: Array[AABB] = [
	AABB(Vector3(125.0, -2.0, -1371.5), Vector3(3.0, 5.0, 3.0)), AABB(Vector3(-6.2, -1.0, 451.3), Vector3(1.4, 0.68, 1.4)),
]
## The broken bridge and its approach (world): bikes are only walked here.
const BRIDGE_WALK: AABB = AABB(Vector3(-17.3, 3.0, -1107.0), Vector3(81.3, 9.0, 24.0))
## Outside the windows of the shop (model coordinates), and how steeply their light falls (degrees).
const SPILLS: PackedVector3Array = [Vector3(1573.6, 11.6, -97.3), Vector3(1577.4, 11.6, -97.3), Vector3(1581.2, 11.6, -97.3)]
const SPILL_FALLS: float = 35.0
## The first cut: the clock of the camcorder in the corner of the black picture. The name of the chapter stands on it too,
## and the black is longer for it: the game itself begins without one.
const CLOCK_AFTER_CUT: String = "21:40"
const CLOCK_SECONDS: float = 1.0
const CUT_BLACK_SECONDS: float = 1.5
const TITLE_BLACK_SECONDS: float = 3.4
const MSG_EVENING: String = "MSG_MAP_CUT"
const CUT_BACK_SECONDS: float = 0.12
## The second cut, after the bridge: the story goes on in the steppe level (Main.LEVELS), at night. The camera's clock again.
const CLOCK_IN_THE_STEPPE: String = "23:26"
const STEPPE_LEVEL: int = SteppeStory.LEVEL_INDEX
## The black screen with its line holds this long before the next level is asked for.
const STEPPE_CUT_SECONDS: float = 2.2
## The fade of the time skip: into black, the pause in black (when everyone is moved), out again.
const FADE_SECONDS: float = 1.2
const BLACK_SECONDS: float = 1.8
## Where the glow of the sunset and, after the time skip, the moon stand (degrees, SkyRig).
const DUSK_HEADING: float = 35.0
const NIGHT_HEADING: float = 33.0

## The story of this level; a test may free it to have the place to itself.
var story: RiversideStory
var shop: AzsShop
## The stray by the shop door: fed with dog food it follows the team about the station (never onto the bridge).
var dog: StrayDog
var collapse: BridgeCollapse
## The two on the bench, in the evening half.
var couple: BenchCouple
## The builders' fence before the broken bridge.
var gate: BridgeGate

var _evening_traffic: CityTraffic
var _town_ahead: TownAhead
var _night_traffic: CityTraffic
## Who lives by the river and who is out there in the evening.
var town: TownLife
var folk: RiverFolk

var spawn_point: Vector3 = RiversideKit.SPAWN + Vector3(0.0, 0.4, 0.0)

## False near sunset at the start, true after the time skip.
var is_night: bool = false
const EVENING_INSECTS: float = 0.3
const NIGHT_INSECTS: float = 0.75

var _quiet: float = 1.0
## Host: who has not crossed the end of location 1 yet is waited for, but not for ever.
var _patience: TeamPatience = TeamPatience.new()
var far_light: FarLight
var _sky: SkyRig
var _black: ColorRect
var _title: Label
var _clock: Label
## Host: seconds everybody has been over the line and the last words are still being said.
var _waits_for_words: float = 0.0
var _is_cutting: bool = false
## Behind the bridge the bikes are still pushed, until the last of it is down.
var _hill_walk: WalkBikeZone
var _bridge_walk: WalkBikeZone


func _ready() -> void:
	var near: Node3D = RiversideKit.place(self)
	var far: Node3D = RiversideKit.place_far(self)
	_evening_traffic = CityTraffic.create(near, false, EVENING_CARS)
	_night_traffic = CityTraffic.create(far, true, NIGHT_CARS, RiversideKit.FAR_LANES)
	YardProps.add_to(far)
	_light_the_forecourt(far)
	_town_ahead = TownAhead.create(self, near)
	town = TownLife.create(self, near)
	folk = RiverFolk.create(self)
	_build_safety_floors()
	_build_plugs()
	var walk: WalkBikeZone = WalkBikeZone.new()
	walk.name = "BridgeWalk"
	walk.box = BRIDGE_WALK
	add_child(walk)
	_bridge_walk = walk
	_hill_walk = WalkBikeZone.new()
	_hill_walk.name = "HillWalk"
	_hill_walk.box = _around(RiversideStory.ROUTE_OVER.slice(6), Vector3(16.0, 8.0, 7.0))
	add_child(_hill_walk)
	_build_bikes()
	_build_sky()
	multiplayer.peer_connected.connect(_send_time)
	story = RiversideStory.create(self)
	# The shop of the station: its shelves and till, the glass door, the cashier who is not there at first.
	shop = AzsShop.create(far, story.cashier)
	var glass: ShopDoor = ShopDoor.create(far)
	story.open_shop(shop, glass.door)
	story.notes = ShopNotes.create(far, glass)
	story.fork_sign = VillageSign.create(far)
	dog = StrayDog.create(far, StrayDog.find_sleeper(far))
	StationThings.create(far)
	story.locusts = WindowLocusts.create(far)
	story.goods_talk = ShownGoods.add_to(story.friend, story.talk)
	couple = BenchCouple.create(self, near, story.narrator)
	story.couple = couple
	story.lamps = RideLamps.create(self, near, story.friend)
	for index: int in BIKE_COUNT:
		(get_node("Bike%d" % index) as Vehicle).spill.fell.connect(story.on_spilled)
	# On every peer from the start: the host's call to play a recording must find it (as M-01 in MECHANICS_REVIEW_2).
	CutscenePlayer.ensure(self)
	gate = BridgeGate.create(self)
	story.gate = gate
	story.spill = ArmanSpill.create(self, story.friend)
	collapse = BridgeCollapse.create(self, story.narrator, story.friend)
	story.collapse = collapse
	story.look = LookLock.create(self)
	story.spill.look = story.look
	story.hand = BridgeHand.create(self, collapse, story.friend, story.look)
	# Out of the steppe behind the river: nobody sees it before there is no way back.
	LightTalk.forget()
	WhoAnswers.forget()
	MarchMemory.forget()
	far_light = FarLight.create(self, RiversideStory.farm_place(), FarLight.OVER_THE_HILLS)
	far_light.is_lit = false
	collapse.way_back_gone.connect(func() -> void: far_light.is_lit = true)
	story.light_talk = LightTalk.create(self, far_light, story.talk)
	# The first scene begins in the dark.
	cover(true, 0.0)
	# Past the bridge there is not a soul: the last cars drive away.
	collapse.way_back_gone.connect(_night_traffic.run_dry)
	# Whoever leaves the map from then on is put back on this side of the river.
	collapse.way_back_gone.connect(func() -> void: spawn_point = RiversideKit.to_world(BridgeCollapse.HILL_FOOT) + Vector3.UP * 0.4)
	# The bed of sound (every peer) and the far sounds in the dark (the host picks them).
	RiversideAmbience.create(self)
	NightInsects.create(self)
	RoomLight.create(self, far, RoomPlans.station())
	LampShadows.create(self)
	LampHum.create(self)
	LampMoths.create(self, far, ["light_u_azs_01_canopy", "light_u_azs_02_canopy"])
	GroundSpots.create(self)
	AirDust.create(self)
	DreadDirector.create(self, story)
	var scares: ScareDirector = ScareDirector.create(self, story)
	for card: ScareCard in [EmptyHush.new(), FridgeNumber.new(), DogGrowl.new()] as Array[ScareCard]:
		scares.add(card)
	# The only quiet minute of the chapter has room for one of them; which, nobody knows.
	var lying: Ambushes = Ambushes.create(self, scares, [GuessWho.new(), RidesBeside.new()], func(_at: Vector3) -> bool:
		return story.phase == RiversideStory.Phase.FAR_RIDE and story.phase_time >= Ambushes.ROAD_IS_QUIET)
	lying.draw_one()
	MapBounds.add_to(self, preload("res://levels/riverside_road/bounds.tres"))
	Papers.create(self, self)
	ShadowCasters.join(far)
	TownDetail.create(near)
	TownDetail.create(far)


## The light of the shop falls out of its windows onto the concrete, one square after another. Named like the lamps of the
## station, so they sink with them (CashierScare).
func _light_the_forecourt(station: Node3D) -> void:
	for index: int in SPILLS.size():
		var window: Node3D = Node3D.new()
		window.name = "light_u_azs_spill_%d" % index
		window.position = SPILLS[index]
		var light: Light3D = LampTable.make(window.name)
		light.rotation_degrees = Vector3(-SPILL_FALLS, 180.0, 0.0)
		window.add_child(light)
		station.add_child(window)


## The n-th place in a single file on the path at the start of location 2.
static func far_spot(index: int) -> Vector3:
	var first: Vector3 = RiversideKit.to_world(RiversideKit.FAR_SPAWN_LOCAL)
	return first + Vector3(0.0, 0.3, -1.6 * float(index))


## The world box round some points of the model, so much wider on every side.
static func _around(points: PackedVector3Array, room: Vector3) -> AABB:
	var box: AABB = AABB(RiversideKit.to_world(points[0]), Vector3.ZERO)
	for point: Vector3 in points:
		box = box.expand(RiversideKit.to_world(point))
	return AABB(box.position - room, box.size + room * 2.0)


## Host: the bridge is behind them, and whoever wants to gets on.
func let_them_ride() -> void:
	_hill_walk.box = AABB()
	# The zone of the bridge reaches as far as the head of the hill, where they stand when it has fallen.
	_bridge_walk.box = AABB()


## Whether a phone finds a network here: until the bridge is down.
func has_phone_signal() -> bool:
	return collapse == null or not collapse.is_way_back_gone()


static func is_past_the_end(at: Vector3) -> bool:
	return at.z < CUT_Z and at.z > CUT_Z - CUT_BAND


func _physics_process(delta: float) -> void:
	_quiet = maxf(_quiet - delta, 0.0)
	if _quiet > 0.0 or _is_cutting or not multiplayer.is_server():
		return
	if _is_somebody_at_the_last():
		cut_to_far()
	elif _is_everybody_over(delta):
		_waits_for_words += delta
		if not is_instance_valid(story) or story.may_cut(_waits_for_words):
			cut_to_far()


## Host: the foremost has ridden as far as anybody may before the night. Somebody who has run ahead on foot takes nobody with
## them: then, and as long as the ride has not begun, the picture goes when all of them are over the line.
func _is_somebody_at_the_last() -> bool:
	if is_instance_valid(story) and story.phase != RiversideStory.Phase.RIDE:
		return false
	return Graybox.players(get_tree()).any(func(player: Player) -> bool:
		return (is_past_the_end(player.global_position) and player.global_position.z <= LAST_Z
			and Vehicle.of_peer(player.get_multiplayer_authority(), get_tree()) != null))


## Host: all the living are over the line. Whoever is away from the keyboard is not waited for, and somebody who does not
## come for long is brought to the others.
func _is_everybody_over(delta: float) -> bool:
	var team: Array[Player] = Graybox.players(get_tree())
	var over: Array[Player] = team.filter(func(player: Player) -> bool: return is_past_the_end(player.global_position))
	if over.is_empty():
		_patience.waited = 0.0
		return false
	var late: Array[Player] = team.filter(func(player: Player) -> bool: return not over.has(player))
	return _patience.wait_for(team, story.patience.awake(late) if is_instance_valid(story) else late, delta, over[0].global_position)


## Host: the time skip. The friend's sentence is cut off by the beep of his camera, the screen is black at once, the whole
## team and every bike go to the start of location 2, and the picture is there again, at night.
func cut_to_far() -> void:
	if _is_cutting:
		return
	_is_cutting = true
	var words: float = story.begin_last_words() if is_instance_valid(story) else 0.0
	if words > 0.0:
		await get_tree().create_timer(words, false).timeout
		if not is_inside_tree():
			return
	_is_cutting = false
	_quiet = CUT_COOLDOWN
	if is_instance_valid(story):
		if words > 0.0 and story.hang_the_mug():
			# In the middle of the word it hangs on their handlebar; only then the camera stops.
			story.narrator.cut_speech()
			await get_tree().create_timer(MUG_SECONDS, false).timeout
			if not is_inside_tree():
				return
		story.beep()
		story.narrator.cut_speech()
	cover.rpc(true, 0.0)
	# From a ride, not from a save put back on the other side of the cut.
	var is_titled: bool = words > 0.0 and ChapterDirector.current != null
	if is_titled:
		ChapterDirector.current.show_title(TITLE_BLACK_SECONDS)
	var black: float = TITLE_BLACK_SECONDS if is_titled else CUT_BLACK_SECONDS
	await get_tree().create_timer(0.1, false).timeout
	if not is_inside_tree():
		return
	_move_team()
	if is_instance_valid(story):
		story.on_time_skip()
	_come_back_at_night.rpc(black)
	# The picture comes back with the team already on the move.
	await get_tree().create_timer(black, false).timeout
	if not is_inside_tree():
		return
	for node: Node in get_tree().get_nodes_in_group(&"vehicles"):
		if is_ancestor_of(node):
			(node as Vehicle).roll(RiversideStory.RIDE_SPEED)


## Host: the time skip after the bridge. The picture fades out with a line and the story goes on in the steppe level.
func cut_to_steppe() -> void:
	if not multiplayer.is_server():
		return
	story.beep()
	card.rpc(CLOCK_IN_THE_STEPPE, true)
	await get_tree().create_timer(FADE_SECONDS + STEPPE_CUT_SECONDS, false).timeout
	if is_inside_tree() and ChapterDirector.current != null:
		ChapterDirector.current.level_requested.emit(STEPPE_LEVEL)


func _move_team() -> void:
	if DeathDirector.current != null and DeathDirector.current.dead_count() > 0:
		# Whoever fell, or came into the running game, gets up here and rides with the others.
		DeathDirector.current.on_checkpoint(far_spot(0))
	var bikes: Array[Vehicle] = []
	for node: Node in get_tree().get_nodes_in_group(&"vehicles"):
		var ride: Vehicle = node as Vehicle
		if ride != null and is_ancestor_of(ride):
			bikes.append(ride)
	# Everybody arrives in the saddle, one bike each, in a file; spare bikes are left on the grass beside it, never
	# in the way of a rider.
	var riders: int = Graybox.players(get_tree()).size()
	for number: int in bikes.size():
		var spot: Vector3 = far_spot(number) if number < riders else far_spot(number - riders) + SPARE_BIKES
		# Turned first: `return_to` tells every peer the way it faces, and the rider's own copy is the one that rolls on.
		bikes[number].rotation.y = 0.0
		bikes[number].return_to(spot)
	var index: int = 0
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player == null or player.is_dead:
			continue
		if index < bikes.size():
			Arrivals.send(player, far_spot(index))
			bikes[index].seat(player)
		else:
			Arrivals.send(player, far_spot(index) + Vector3(1.0, 0.0, 0.0))
		index += 1


## Every peer: the picture goes black, or comes back, in so many seconds (0: at once).
@rpc("authority", "call_local", "reliable")
func cover(dark: bool, seconds: float) -> void:
	if not is_finite(seconds) or seconds <= 0.0:
		_black.color.a = 1.0 if dark else 0.0
	else:
		create_tween().tween_property(_black, "color:a", 1.0 if dark else 0.0, minf(seconds, 10.0))


@rpc("authority", "call_local", "reliable")
func _come_back_at_night(black: float) -> void:
	set_night(true)
	# Whoever leaves the map from now on is put back on this half of it.
	spawn_point = far_spot(0)
	var dark: float = clampf(black, CLOCK_SECONDS, TITLE_BLACK_SECONDS)
	_clock.text = "%s  %s" % [tr(MSG_EVENING), CLOCK_AFTER_CUT]
	var tween: Tween = create_tween()
	tween.tween_property(_clock, "visible", true, 0.0)
	tween.tween_interval(maxf(CLOCK_SECONDS, dark - 0.5))
	tween.tween_property(_clock, "visible", false, 0.0)
	tween.tween_interval(minf(0.5, dark - CLOCK_SECONDS))
	tween.tween_property(_black, "color:a", 0.0, CUT_BACK_SECONDS)


## Every peer: the screen goes black with a line on it, and comes back unless `stays`.
@rpc("authority", "call_local", "reliable")
func card(key: String, stays: bool) -> void:
	_title.text = tr(key)
	var tween: Tween = create_tween()
	tween.tween_property(_black, "color:a", 1.0, FADE_SECONDS)
	tween.tween_property(_title, "modulate:a", 1.0, 0.3)
	if stays:
		return
	tween.tween_interval(BLACK_SECONDS)
	tween.tween_property(_title, "modulate:a", 0.0, 0.3)
	tween.tween_property(_black, "color:a", 0.0, FADE_SECONDS)


## Host: the whole team and every bike back to one place on the second map (model coordinates), in a row.
func back_to(spot: Vector3) -> void:
	var at: Vector3 = RiversideKit.to_world(spot) + Vector3.UP * 0.3
	var index: int = 0
	for node: Node in get_tree().get_nodes_in_group(&"vehicles"):
		var ride: Vehicle = node as Vehicle
		if ride != null and is_ancestor_of(ride):
			ride.rotation.y = -PI / 2.0
			ride.return_to(at + Vector3(0.0, 0.0, -1.6 * index))
			index += 1
	index = 0
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player != null and not player.is_dead:
			Arrivals.send(player, at + Vector3(1.2, 0.0, -1.6 * index))
			index += 1


## Host: the night half at once, for every peer (a game saved there goes on).
func begin_at_night() -> void:
	_quiet = CUT_COOLDOWN
	_begin_at_night.rpc()


@rpc("authority", "call_local", "reliable")
func _begin_at_night() -> void:
	set_night(true)
	spawn_point = far_spot(0)


func _send_time(peer_id: int) -> void:
	if multiplayer.is_server() and is_night:
		_set_night_remote.rpc_id(peer_id)


@rpc("authority", "call_remote", "reliable")
func _set_night_remote() -> void:
	set_night(true)
	spawn_point = far_spot(0)


## The artist's walls stop a rider; this floor, under each whole area, only catches what gets past them.
func _build_safety_floors() -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "SafetyFloor"
	for area: Rect2 in FLOORS:
		var box: BoxShape3D = BoxShape3D.new()
		box.size = Vector3(area.size.x, 0.4, area.size.y)
		var shape: CollisionShape3D = CollisionShape3D.new()
		shape.shape = box
		shape.position = Vector3(area.get_center().x, -12.7, area.get_center().y)
		body.add_child(shape)
	add_child(body)


func _build_plugs() -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Plugs"
	for plug: AABB in PLUGS:
		var box: BoxShape3D = BoxShape3D.new()
		box.size = plug.size
		var shape: CollisionShape3D = CollisionShape3D.new()
		shape.shape = box
		shape.position = plug.get_center()
		body.add_child(shape)
	add_child(body)


func _build_bikes() -> void:
	for index: int in BIKE_COUNT:
		var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
		bike.name = "Bike%d" % index
		bike.position = Vector3(-20.9 - 0.2 * index, 0.1, spawn_point.z - 2.0 - 1.5 * index)
		bike.rotation.y = RiversideKit.SPAWN_YAW
		# The group rides together: a bike is only a little faster than the friend they ride with.
		bike.max_speed = RiversideStory.RIDE_SPEED * VehicleRules.FRIEND_LEAD
		bike.is_outing = true
		bike.can_dash = MugGame.MUG_GAME
		add_child(bike)
		BikeSpill.add_to(bike)


## The sky with its light and fog, and the black screen of the time skip.
func _build_sky() -> void:
	_sky = SkyRig.create(self, SkyRig.Kind.SUNSET, DUSK_HEADING, "Sun")
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "TimeSkip"
	add_child(layer)
	_black = ColorRect.new()
	_black.color = Color(0.0, 0.0, 0.0, 0.0)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_black)
	_title = Label.new()
	_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.modulate.a = 0.0
	layer.add_child(_title)
	_clock = Label.new()
	_clock.text = CLOCK_AFTER_CUT
	_clock.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
	_clock.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_clock.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_clock.visible = false
	layer.add_child(_clock)
	set_night(false)


func set_night(night: bool) -> void:
	is_night = night
	PhoneMemory.it_is(PhoneMemory.AT_THE_STATION if night else PhoneMemory.EVENING)
	_evening_traffic.set_running(not night)
	_night_traffic.set_running(night)
	_town_ahead.visible = not night
	town.set_shown(not night)
	folk.set_shown(not night)
	# More than a kilometre away in the haze of the evening: nobody sees it, but it would all be looked through.
	(get_node(^"RiversideFar") as Node3D).visible = night
	if couple != null:
		couple.set_shown(not night)
	if story != null:
		story.camcorder.set_light(night)
	_sky.heading = NIGHT_HEADING if night else DUSK_HEADING
	_sky.apply(SkyRig.Kind.NIGHT_STARS if night else SkyRig.Kind.SUNSET)


## MusicDirector: no drone under the sunset; it comes with the night.
func is_without_drone() -> bool:
	return not is_night


## The first crickets of the evening, then the whole loud August night (NightInsects).
func insect_share() -> float:
	return NIGHT_INSECTS if is_night else EVENING_INSECTS
