class_name HouseSigns
extends Node3D
## Somebody lives in the house: a bowl of water on the floor that stands elsewhere later, straw under the stairs, the wet prints of two
## hands that lead from the cellar to the stairs and dry, a heel that goes down through a hole in the floor, hands and knees on the boards overhead. All
## of it quiet, and nobody explains it. The host decides when, where nobody looks; it also knows what of it somebody
## has seen or heard (`noticed`): without that nothing of hers may frighten.

## Host: somebody has seen or heard one of them for the first time.
signal was_noticed(what: Sign)

enum Sign { BOWL, STRAW, PRINTS, HEEL, STEPS }

## Where the bowl stands, one after the other, and at last in the cellar, upside down (she ran into it).
const BOWLS: Array[Vector3] = [Vector3(62.05, 0.61, -46.75), Vector3(66.75, 3.61, -53.1), Vector3(56.35, 0.61, -34.35)]
const BOWL_BELOW: Vector3 = Vector3(63.05, -1.79, -43.3)
const STRAW_AT: Vector3 = Vector3(53.6, 0.61, -32.9)
## Out of the cellar, through the door of the kitchen, over the hall to the foot of the stairs.
const TRAIL: Array[Vector3] = [
	Vector3(64.35, 0.612, -44.6), Vector3(63.7, 0.612, -43.3), Vector3(62.7, 0.612, -42.0), Vector3(62.4, 0.612, -40.3), Vector3(57.0, 0.612, -39.5), Vector3(55.4, 0.612, -38.0),
	Vector3(53.7, 0.612, -35.1), Vector3(52.9, 0.612, -34.1),
]
const STEP: float = 0.4
const HAND_ASIDE: float = 0.17
const DRIES: float = 95.0
## The hole in the floor over the smokehouse, and the way her feet go down it.
const HOLE: Vector3 = Vector3(65.5, 3.6, -52.3)
const HEEL_FROM: Vector3 = Vector3(65.12, 3.62, -52.55)
const HEEL_DOWN: float = 1.7
## The feet hang there for a moment, still, before she draws them after her.
const HEEL_STAYS: float = 0.45
const HEEL_PACE: float = 1.5
## So near to the hole one has to come (metres), and not nearer.
const HEEL_WITHIN: Vector2 = Vector2(2.2, 6.5)
const HOUSE: AABB = AABB(Vector3(47.0, 0.4, -58.0), Vector3(25.0, 6.0, 26.0))
const UPSTAIRS: float = 3.4
## Host: what is looked at is seen from so near, within this of the middle of the view (cosine).
const SEEN_WITHIN: float = 6.5
const SEEN_AHEAD: float = 0.62
## Nobody is this near to a thing that changes, nor has it before their eyes.
const UNSEEN_FROM: float = 7.0
## Times (seconds): the bowl moves after it was seen; between two of her own deeds; how often each.
const BOWL_MOVES_AFTER: float = 45.0
const BETWEEN: Vector2 = Vector2(38.0, 70.0)
const MOST_TRAILS: int = 2
const MOST_STEPS: int = 2
const LOOK_EVERY: float = 0.25
const STEPS_DB: float = -3.0

var noticed: Dictionary[int, bool] = {}
## BOWLS.size(): it lies in the cellar.
var bowl_at: int = 0
var heel_shown: bool = false

var _farm: Node3D
var _asel: Asel
var _bowl: Node3D
var _straw: HayHeap
var _trail: MultiMeshInstance3D
var _wet_for: float = INF
var _speaker: AudioStreamPlayer3D
var _look_in: float = 0.0
var _next_in: float = 25.0
var _bowl_seen_for: float = 0.0
var _trails: int = 0
var _steps: int = 0


## His note on the wall beside the fridge: who takes the milk and leaves the meat. The cow does not drink milk. Whoever has seen the board knows a name to
## the number; the others will know it at the gate.
const NOTE_AT: Vector3 = Vector3(65.83, 1.36, -46.05)
const NOTE_SIZE: Vector2 = Vector2(0.44, 0.33)
const NOTE_LINES: Array[String] = ["FST_FOOD_1", "FST_FOOD_2", "FST_FOOD_3", "FST_FOOD_4"]


static func create(level: Node3D, farm: Node3D, asel: Asel) -> HouseSigns:
	var made: HouseSigns = HouseSigns.new()
	made.name = "HouseSigns"
	made._farm = farm
	made._asel = asel
	level.add_child(made)
	return made


func _ready() -> void:
	multiplayer.peer_connected.connect(_send_state)
	_bowl = make_bowl()
	add_child(_bowl)
	_put_bowl(0)
	var hay: MeshInstance3D = _farm.find_child("ug_cover_haybarn_hay", true, false) as MeshInstance3D
	if hay != null:
		_straw = HayHeap.make(hay.get_active_material(0), 406)
		_straw.scale = Vector3(0.95, 0.2, 0.62)
		_straw.position = STRAW_AT
		_straw.rotation.y = PI / 2.0
		add_child(_straw)
	add_child(_make_note())
	_trail = WetPalm.trail(hands_along(TRAIL))
	_trail.visible = false
	add_child(_trail)
	_speaker = AudioStreamPlayer3D.new()
	_speaker.unit_size = 3.5
	_speaker.max_distance = 15.0
	_speaker.attenuation_filter_cutoff_hz = 900.0
	_speaker.bus = AudioMix.SCARE
	add_child(_speaker)


static func _make_note() -> Node3D:
	var note: Node3D = Node3D.new()
	note.name = "FoodNote"
	note.position = NOTE_AT
	note.rotation = Vector3(0.0, -PI / 2.0, 0.045)
	FarmThings.box(note, Vector3(NOTE_SIZE.x, NOTE_SIZE.y, 0.004), Vector3.ZERO, Color(0.62, 0.57, 0.45))
	var high: float = NOTE_SIZE.y / (NOTE_LINES.size() + 0.6)
	for index: int in NOTE_LINES.size():
		var at: Vector3 = Vector3(0.0, NOTE_SIZE.y / 2.0 - high * (index + 0.8), 0.0035)
		FarmThings.written(note, NOTE_LINES[index], at, Vector2(NOTE_SIZE.x, high * 0.8), FarmThings.PENCIL)
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_mask = 0
	body.collision_layer = Papers.LAYER
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(NOTE_SIZE.x, NOTE_SIZE.y, 0.06)
	shape.shape = box
	body.add_child(shape)
	note.add_child(body)
	var use: Interactable = Graybox.add_interactable(body, "PROMPT_READ")
	use.is_local = true
	use.interacted.connect(func(player: Player) -> void:
		var rustle: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		rustle.stream = load(PaperReader.SOUNDS % "paper_take") as AudioStream
		rustle.unit_size = 3.0
		rustle.bus = Settings.BUS_SFX
		rustle.finished.connect(rustle.queue_free)
		note.add_child(rustle)
		rustle.play()
		player.show_message("FST_FOOD_NOTE"))
	return note


static func make_bowl() -> Node3D:
	var made: Node3D = Node3D.new()
	made.name = "Bowl"
	FarmThings.drum(made, 0.1, 0.075, Vector3.ZERO, FarmThings.ENAMEL, 10, 0.17)
	var water: MeshInstance3D = FarmThings.drum(made, 0.118, 0.003, Vector3.UP * 0.073, FarmThings.WET, 10)
	water.name = "Water"
	water.material_override = FarmThings.paint(Color(0.12, 0.15, 0.16), 0.05)
	return made


## Where the hands come down along a way: left and right by turns, the fingers ahead.
static func hands_along(points: Array[Vector3]) -> Array[Transform3D]:
	var made: Array[Transform3D] = []
	var over: float = 0.0
	for index: int in points.size() - 1:
		var leg: Vector3 = points[index + 1] - points[index]
		var ahead: Vector3 = (leg * Vector3(1.0, 0.0, 1.0)).normalized()
		var side: Vector3 = ahead.cross(Vector3.UP)
		while over < leg.length():
			var out: float = -1.0 if made.size() % 2 == 0 else 1.0
			var at: Vector3 = points[index] + leg.normalized() * over + side * out * HAND_ASIDE
			made.append(Transform3D(Basis(Vector3.UP, atan2(-ahead.x, -ahead.z) - out * 0.18), at))
			over += STEP
		over -= leg.length()
	return made


# ---- the host --------------------------------------------------------------------------------------------------------

func count() -> int:
	return noticed.size()


## Host, every tick. `may_act`: nothing else goes on; she may stir. Things that are there are noticed at any time.
func tick(delta: float, team: Array[Player], may_act: bool) -> void:
	_bowl_seen_for += delta if noticed.has(int(Sign.BOWL)) else 0.0
	_next_in -= delta if may_act else 0.0
	_look_in -= delta
	if _look_in > 0.0:
		return
	_look_in = LOOK_EVERY
	if _anybody_sees(team, _bowl.global_position):
		_note(Sign.BOWL)
	if _anybody_sees(team, STRAW_AT + Vector3.UP * 0.1):
		_note(Sign.STRAW)
	if _wet_for < DRIES * 0.7 and TRAIL.any(func(at: Vector3) -> bool: return _anybody_sees(team, at)):
		_note(Sign.PRINTS)
	if may_act:
		_stir(team)


func _note(what: Sign) -> void:
	if not noticed.has(int(what)):
		noticed[int(what)] = true
		was_noticed.emit(what)


func _stir(team: Array[Player]) -> void:
	if not heel_shown and _next_in <= 20.0 and _sees_the_hole(team):
		_apply_heel.rpc()
		_note(Sign.HEEL)
		_rest()
		return
	if bowl_at < BOWLS.size() - 1 and _bowl_seen_for >= BOWL_MOVES_AFTER and _is_unwatched(team, _bowl.global_position) and _is_unwatched(team, BOWLS[bowl_at + 1]):
		_bowl_seen_for = 0.0
		_apply_bowl.rpc(bowl_at + 1, false)
		return
	if _next_in > 0.0:
		return
	var inside: Array[Player] = team.filter(func(player: Player) -> bool: return HOUSE.has_point(player.global_position))
	if inside.is_empty():
		return
	if _steps < MOST_STEPS and _steps <= _trails and not team.any(func(player: Player) -> bool: return player.global_position.y > UPSTAIRS and HOUSE.has_point(player.global_position)):
		_apply_steps.rpc(inside[0].global_position)
		_steps += 1
		_note(Sign.STEPS)
		_rest()
	elif _trails < MOST_TRAILS and _wet_for >= DRIES and TRAIL.all(func(at: Vector3) -> bool: return _is_unwatched(team, at, 3.5)):
		_apply_trail.rpc(0.0)
		_trails += 1
		_rest()


func _rest() -> void:
	_next_in = randf_range(BETWEEN.x, BETWEEN.y)


func _anybody_sees(team: Array[Player], at: Vector3, within: float = SEEN_WITHIN) -> bool:
	return team.any(func(player: Player) -> bool: return sees(player, at, within))


## Whether this player has the point before their eyes, with nothing between.
static func sees(player: Player, at: Vector3, within: float, ahead: float = SEEN_AHEAD) -> bool:
	var eyes: Transform3D = player.view_transform()
	var to: Vector3 = at - eyes.origin
	if player.is_dead or player.is_asleep or to.length() > within or (-eyes.basis.z).dot(to.normalized()) < ahead:
		return false
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(eyes.origin, at + Vector3.UP * 0.12, 1)
	return player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## Nobody is near it, and nobody looks at it from further off.
static func _is_unwatched(team: Array[Player], at: Vector3, near: float = UNSEEN_FROM) -> bool:
	return not team.any(func(player: Player) -> bool:
		return absf(player.global_position.y - at.y) < 1.8 and player.global_position.distance_to(at) < near or sees(player, at, 22.0, 0.45))


## Somebody comes to the hole from upstairs, and nobody is in the room under it.
func _sees_the_hole(team: Array[Player]) -> bool:
	if team.any(func(player: Player) -> bool: return player.global_position.y < UPSTAIRS and Vector2(player.global_position.x - HOLE.x, player.global_position.z - HOLE.z).length() < 8.0):
		return false
	return team.any(func(player: Player) -> bool:
		var gap: float = player.global_position.distance_to(HOLE)
		return player.global_position.y > UPSTAIRS and gap >= HEEL_WITHIN.x and gap <= HEEL_WITHIN.y and sees(player, HEEL_FROM + Vector3.UP * 0.25, 9.0, 0.75))


## Host: she has run into it.
func knock_the_bowl_over() -> void:
	if bowl_at < BOWLS.size():
		_apply_bowl.rpc(BOWLS.size(), true)


# ---- every peer --------------------------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_bowl(place: int, is_heard: bool) -> void:
	_put_bowl(place)
	if is_heard:
		_speaker.global_position = _bowl.global_position
		_play(FarmScareSounds.stream("bowl_falls"), 6.0)


func _put_bowl(place: int) -> void:
	bowl_at = clampi(place, 0, BOWLS.size())
	var is_over: bool = bowl_at == BOWLS.size()
	_bowl.position = BOWL_BELOW + Vector3.UP * 0.07 if is_over else BOWLS[bowl_at]
	_bowl.rotation = Vector3(PI - 0.25, 0.7, 0.0) if is_over else Vector3.ZERO
	(_bowl.get_node(^"Water") as MeshInstance3D).visible = not is_over


@rpc("authority", "call_local", "reliable")
func _apply_trail(since: float) -> void:
	_wet_for = since
	_trail.visible = since < DRIES


@rpc("authority", "call_local", "reliable")
func _apply_heel() -> void:
	heel_shown = true
	if _asel.visible:
		return
	# Head down in the hole already: only her feet are over the floor.
	var down: Basis = Basis.looking_at(Vector3.DOWN, Vector3.RIGHT)
	_asel.appear(Transform3D(down, HEEL_FROM), &"asel_crawl", 0.3)
	_asel.play(&"asel_crawl", 0.05)
	get_tree().create_timer(HEEL_STAYS, false).timeout.connect(_draw_the_heel.bind(down))


func _draw_the_heel(down: Basis) -> void:
	if not _asel.visible or _asel.is_running:
		return
	_asel.run([Transform3D(down, HEEL_FROM + Vector3.DOWN * HEEL_DOWN)] as Array[Transform3D], HEEL_PACE, &"asel_crawl", "asel_crawl_wood", -4.0)
	_asel.arrived.connect(_asel.vanish, CONNECT_ONE_SHOT)


## Over the head of whoever stands there, a few of them, and away.
@rpc("authority", "call_local", "reliable")
func _apply_steps(under: Vector3) -> void:
	var from: Vector3 = Vector3(clampf(under.x - 1.5, 49.0, 70.0), UPSTAIRS + 0.2, clampf(under.z + 0.5, -56.0, -34.0))
	_speaker.global_position = from
	_play(FarmScareSounds.stream("asel_crawl_wood"), STEPS_DB)
	var tween: Tween = _speaker.create_tween()
	tween.tween_property(_speaker, "global_position", from + Vector3(4.5, 0.0, -1.5), 3.0)


func _play(sound: AudioStream, volume_db: float) -> void:
	_speaker.stream = sound
	_speaker.volume_db = volume_db
	_speaker.play()


func _process(delta: float) -> void:
	if not _trail.visible:
		_wet_for += delta
		return
	_wet_for += delta
	(_trail.material_override as ShaderMaterial).set_shader_parameter(&"dry", clampf(_wet_for / DRIES, 0.0, 1.0))
	_trail.visible = _wet_for < DRIES


# ---- late guests and a saved game --------------------------------------------------------------------------------------

func _send_state(peer: int) -> void:
	if multiplayer.is_server():
		_apply_bowl.rpc_id(peer, bowl_at, false)
		if _trail.visible:
			_apply_trail.rpc_id(peer, _wet_for)


func get_state() -> Dictionary:
	return {"noticed": noticed.keys(), "bowl": bowl_at, "heel": heel_shown, "trails": _trails, "steps": _steps}


## Host only.
func set_state(state: Dictionary) -> void:
	noticed.clear()
	for what: Variant in state.get("noticed") as Array if state.get("noticed") is Array else []:
		if (what is int or what is float) and int(what) >= 0 and int(what) < Sign.size():
			noticed[int(what)] = true
	heel_shown = str(state.get("heel", false)) == "true"
	_trails = _number(state.get("trails"), MOST_TRAILS)
	_steps = _number(state.get("steps"), MOST_STEPS)
	_bowl_seen_for = 0.0
	_rest()
	_apply_bowl.rpc(_number(state.get("bowl"), BOWLS.size()), false)
	_apply_trail.rpc(DRIES)


static func _number(stored: Variant, most: int) -> int:
	return clampi(int(stored), 0, most) if stored is int or stored is float else 0
