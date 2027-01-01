extends Node3D
## Chapter 1, after the time skip: the old road on the embankment along the river, at night (the artist's location 3,
## docs/story/SCRIPT_2026-12-22.md). The team arrives riding; the story (SteppeStory) takes them to the lone tree, the
## herd and the corn that leads to the farm.

const BIKE_COUNT: int = 4
## The area of the map (world x, z), the same as the outline in bounds.tres.
const FLOOR_FROM: Vector2 = Vector2(-372.0, -70.0)
const FLOOR_SIZE: Vector2 = Vector2(812.0, 470.0)
## The farm's yard on the farm's map: there the farmer's lantern is (FarLight).
const FARM_YARD: Vector3 = Vector3(40.0, 6.0, 20.0)
const FADE_SECONDS: float = 1.2
const BLACK_SECONDS: float = 1.8

var story: SteppeStory
var steppe: Node3D
var spawn_point: Vector3 = Vector3(-300.0, 6.3, 0.3)
## The next players line up across the road (their markers are spread along Z).
var spawn_step: Vector3 = Vector3(0.0, 0.0, 1.0)
var fog: RoadFog
## Always night here.
var is_night: bool = true
## Where a point of this level is in the next one: the team rides on at the same place (SeamlessCut).
var exit_join: Transform3D = FieldJoin.TO_FARM

var _black: ColorRect
var _title: Label
var far_light: FarLight
## One for each of them.
var bikes: TeamBikes
var _farm_ahead: FarmAhead


func _ready() -> void:
	PhoneMemory.it_is(PhoneMemory.ON_THE_ROAD)
	steppe = SteppeKit.place(self)
	# Four players side by side across the road (the guardrails stand at its edges).
	spawn_point = SteppeKit.marker(steppe, "spawn_loc03") + Vector3(0.0, 0.3, -1.3)
	_build_safety_floor()
	fog = RoadFog.create(self, steppe, SteppeNight.build(self, RoadFog.FIRST_HEADING))
	_farm_ahead = FarmAhead.create(self, FieldJoin.add_farm(self, steppe), FieldJoin.TO_FARM.affine_inverse())
	far_light = FarLight.create(self, FieldJoin.TO_FARM.affine_inverse() * FARM_YARD, FarLight.OVER_THE_CORN)
	_build_card()
	_build_bikes()
	bikes = TeamBikes.create(self)
	story = SteppeStory.create(self)
	story.light_talk = LightTalk.create(self, far_light, story.talk)
	SteppeDog.create(self, steppe, story)
	# On every peer from the start: the host's call to play a recording must find it (as M-01 in MECHANICS_REVIEW_2).
	CutscenePlayer.ensure(self)
	RiversideAmbience.create(self)
	NightInsects.create(self)
	RoomLight.create(self, steppe, [] as Array[RoomLight.Room])
	BloodMarks.create(self, BloodPlaces.steppe(SteppeKit.markers(steppe, "path_road_")))
	LampShadows.create(self)
	LampHum.create(self)
	LampMoths.create(self, steppe, [RoadLamps.BUS_STOP_LIGHT])
	GroundSpots.create(self)
	AirDust.create(self).open_air = 0.3
	DreadDirector.create(self, story)
	ScareDirector.create(self, story).add(EmptyHush.new())
	MapBounds.add_to(self, preload("res://levels/steppe_road/bounds.tres"))
	Papers.create(self, self)


func _process(_delta: float) -> void:
	var eye: Camera3D = get_viewport().get_camera_3d()
	if eye != null:
		var at: Vector3 = eye.global_position
		far_light.covered = FarLight.cover_at(at.x, fog.level * (1.0 - fog.cleared), _farm_ahead.strength_for(at))


## The artist's ground stops a rider; this floor, under the whole area, only catches what gets past it.
func _build_safety_floor() -> void:
	var area: Rect2 = Rect2(FLOOR_FROM, FLOOR_SIZE)
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "SafetyFloor"
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(area.size.x, 0.4, area.size.y)
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = box
	shape.position = Vector3(area.get_center().x, -12.7, area.get_center().y)
	body.add_child(shape)
	add_child(body)


## Between the tree and the cow there is time to hand the camera over (PlaceRules).
func is_calm() -> bool:
	return story.phase in [SteppeStory.Phase.GATHER, SteppeStory.Phase.TAPE, SteppeStory.Phase.PHONE, SteppeStory.Phase.AFTER]


## She stands on the road, runs them down, and is lost in the corn: the camera records that by itself (PlaceRules).
func is_big_moment() -> bool:
	return story.phase in [SteppeStory.Phase.SCREAM, SteppeStory.Phase.REVEAL, SteppeStory.Phase.WALK]


## How loud the insects are (NightInsects): louder and louder towards the swarm, and after it not one, all night.
func insect_share() -> float:
	return story.swarm.insect_share() if story.swarm != null else 1.0


## How dead the air is (RiversideAmbience): from the bus stop to the scream not even the wind is left.
func hush_share() -> float:
	return story.events.hush if story.events != null else 0.0


## True while the player at this machine rides between tall stalks: their rustle is heard (RiversideAmbience).
func is_leading_through_corn() -> bool:
	return story != null and story.field != null and story.field.is_in_tall_corn()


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


## Host: the whole team back to one place (the retry after a death), side by side.
func back_to(spot: Vector3) -> void:
	var at: Vector3 = spot + Vector3.UP * 0.3
	var index: int = 0
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player != null and not player.is_dead:
			Arrivals.send(player, at + Vector3(0.0, 0.0, 1.2 * index))
			index += 1


func _build_card() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "Card"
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


## The bikes stand in a file at the start, each facing along the road (+X).
func _build_bikes() -> void:
	var starts: PackedVector3Array = SteppeKit.markers(steppe, "spawn_loc03_p")
	for index: int in BIKE_COUNT:
		var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
		bike.name = "Bike%d" % index
		bike.position = (starts[index] if index < starts.size() else spawn_point) + Vector3(0.0, 0.2, 0.0)
		bike.rotation.y = -PI / 2.0
		bike.max_speed = SteppeStory.RIDE_SPEED * VehicleRules.FRIEND_LEAD
		bike.is_outing = true
		bike.can_dash = MugGame.MUG_GAME
		add_child(bike)
