class_name WindowShadow
extends ScareCard
## A false alarm of the shop: over the shelves and up the shop window by the door a shadow grows, a man's, head and shoulders, far
## too big. Whoever turns round sees whose it is: Arman stands before the lit fridges at the back. It really is his
## shadow, of the lamp of the fridge behind him.

const ID: String = "window_shadow"
## The lamp behind him: so far (it stands for the whole lit row; only he stops its light), over the ground at the height of his shoulders. It shines at the window by the door (model coordinates).
const BEHIND: float = 6.0
const HIGH: float = 0.95
const WINDOW: Vector3 = Vector3(1577.2, 10.6, -97.9)
const ENERGY: float = 9.0
const COLOUR: Color = Color(0.72, 0.9, 1.0)
const RANGE: float = 20.0
const WIDE: float = 24.0
const GROWS: float = 1.6
const STAYS: float = 5.0
const FADES: float = 1.2

var _lamp: SpotLight3D


func _init() -> void:
	id = ID
	kind = ScareRhythm.Kind.FALSE
	delay = Vector2(0.0, 2.0)
	longest = 9.0


func is_ready(run: ScareRun) -> bool:
	return pick_victim(run) != null


## Somebody in the shop between him and the window, who has the window before them and not him.
func pick_victim(run: ScareRun) -> Player:
	var story: RiversideStory = run.level.get(&"story") as RiversideStory
	if story == null or story.phase != RiversideStory.Phase.SHOPPING or story.friend == null or story.friend.is_moving:
		return null
	var him: Vector3 = story.friend.global_position
	var window: Vector3 = RiversideKit.to_world(WINDOW)
	if not story.shop.is_inside(him):
		return null
	for player: Player in run.team():
		var here: Vector3 = player.global_position
		if story.shop.is_inside(here) and here.distance_to(him) > 1.5 and is_in_view([player], window) and not is_in_view([player], him + Vector3.UP):
			return player
	return null


func pick_place(run: ScareRun) -> Transform3D:
	var him: Vector3 = (run.level.get(&"story") as RiversideStory).friend.global_position
	var window: Vector3 = RiversideKit.to_world(WINDOW)
	var way: Vector3 = ((window - him) * Vector3(1.0, 0.0, 1.0)).normalized()
	var at: Vector3 = him - way * BEHIND + Vector3.UP * HIGH
	return Transform3D(Basis.looking_at(window - at, Vector3.UP), at)


func begin(run: ScareRun) -> void:
	_lamp = SpotLight3D.new()
	_lamp.name = "FridgeGlare"
	_lamp.light_color = COLOUR
	_lamp.light_energy = 0.0
	_lamp.light_specular = 0.0
	_lamp.spot_range = RANGE
	_lamp.spot_angle = WIDE
	_lamp.spot_attenuation = 0.4
	_lamp.shadow_enabled = true
	_lamp.shadow_caster_mask = FigureLight.LAYER
	_mark(run, true)
	run.level.add_child(_lamp)
	_lamp.global_transform = run.place


func tick(run: ScareRun, _delta: float) -> bool:
	_lamp.light_energy = ENERGY * smoothstep(0.0, GROWS, run.clock) * (1.0 - smoothstep(STAYS, STAYS + FADES, run.clock))
	return run.clock >= STAYS + FADES


## He alone throws a shadow in it: the shelves would make a grid of it.
func _mark(run: ScareRun, on: bool) -> void:
	var story: RiversideStory = run.level.get(&"story") as RiversideStory
	if story == null or story.friend == null:
		return
	for node: Node in story.friend.find_children("*", "VisualInstance3D", true, false):
		if not node is Light3D:
			var part: VisualInstance3D = node as VisualInstance3D
			part.layers = part.layers | FigureLight.LAYER if on else part.layers & ~FigureLight.LAYER


func end(run: ScareRun) -> void:
	_mark(run, false)
	if is_instance_valid(_lamp):
		_lamp.queue_free()
	_lamp = null
