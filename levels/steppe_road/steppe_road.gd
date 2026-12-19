extends Node3D
## Chapter 1, after the time skip: the old road on the embankment along the river, at night (the artist's location 3,
## docs/story/SCRIPT_2026-12-16.md). The team arrives riding; the story (SteppeStory) takes them to the lone tree, the
## herd and the corn that leads to the farm.

const BIKE_COUNT: int = 4
## The area of the map (world x, z), the same as the outline in bounds.tres.
const FLOOR_FROM: Vector2 = Vector2(-62.0, -70.0)
const FLOOR_SIZE: Vector2 = Vector2(584.0, 270.0)
const FADE_SECONDS: float = 1.2
const BLACK_SECONDS: float = 1.8
## The night as in the riverside level.
const SKY: Color = Color(0.039, 0.051, 0.078)
const AMBIENT: Color = Color(0.11, 0.133, 0.188)
const FOG: Color = Color(0.078, 0.102, 0.141)
const NIGHT_SKY_TOP: Color = Color(0.012, 0.017, 0.042)
const NIGHT_CLOUD: Color = Color(0.17, 0.2, 0.31)
const NIGHT_MOON: Color = Color(0.75, 0.82, 1.0)

var story: SteppeStory
var steppe: Node3D
var spawn_point: Vector3 = Vector3(2.0, 6.9, -2.3)
## The next players line up across the road (their markers are spread along Z).
var spawn_step: Vector3 = Vector3(0.0, 0.0, 1.0)
## Always night here.
var is_night: bool = true

var _environment: Environment
var _sky_material: ShaderMaterial
var _black: ColorRect
var _title: Label


func _ready() -> void:
	steppe = SteppeKit.place(self)
	# Four players side by side across the road (the guardrails stand at its edges).
	spawn_point = SteppeKit.marker(steppe, "spawn_loc03") + Vector3(0.0, 0.3, -1.3)
	_build_safety_floor()
	_build_sky()
	_build_card()
	_build_bikes()
	story = SteppeStory.create(self)
	# On every peer from the start: the host's call to play a recording must find it (as M-01 in MECHANICS_REVIEW_2).
	CutscenePlayer.ensure(self)
	RiversideAmbience.create(self)
	DreadDirector.create(self, story)
	MapBounds.add_to(self, preload("res://levels/steppe_road/bounds.tres"))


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


## True while the team is led through the corn (the riverside level's rider guide; not used here).
func is_leading_through_corn() -> bool:
	return false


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
			player.respawn.rpc_id(player.get_multiplayer_authority(), at + Vector3(0.0, 0.0, 1.2 * index))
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
		bike.max_speed = SteppeStory.RIDE_SPEED
		add_child(bike)
		var lamp: SpotLight3D = SpotLight3D.new()
		lamp.name = "Lamp"
		lamp.position = Vector3(0.0, 1.0, -0.8)
		lamp.spot_range = 28.0
		lamp.spot_angle = 38.0
		lamp.light_energy = 2.2
		lamp.light_color = Color(1.0, 0.95, 0.8)
		bike.add_child(lamp)


func _build_sky() -> void:
	_environment = Environment.new()
	_environment.background_color = SKY
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.ambient_light_color = AMBIENT
	# The moon is only seen; what lights the way is the bike's lamp and the flashlight.
	_environment.ambient_light_energy = 0.42
	_environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_environment.fog_enabled = true
	_environment.fog_light_color = FOG
	_environment.fog_density = 0.012
	_environment.fog_sky_affect = 0.12
	_sky_material = NightSky.make_material(NIGHT_SKY_TOP, FOG, FOG * 0.4, 1.0, 0.5, NIGHT_CLOUD, 1.0)
	_sky_material.set_shader_parameter(&"moon_color", NIGHT_MOON)
	_sky_material.set_shader_parameter(&"moon_size", 0.034)
	NightSky.attach(_environment, _sky_material)
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = _environment
	add_child(world)
	var moon: DirectionalLight3D = DirectionalLight3D.new()
	moon.name = "Moon"
	moon.light_color = Color(0.56, 0.64, 0.84)
	moon.light_energy = 0.03
	moon.rotation_degrees = Vector3(-38.0, 40.0, 0.0)
	add_child(moon)
