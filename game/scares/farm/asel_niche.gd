class_name AselNiche
extends ScareCard
## The hand from the niche. A low passage, a hollow in its wall with a bowl and a little straw: empty. The second time somebody crawls by, a hand comes
## out of it and closes round their wrist, and there is a face: Asel. She lows, so softly that it is hardly heard, puts a bar of chocolate into their
## palm, lets go, and is gone through a hole at the back of the hollow. She asks for nothing yet.

const ID: String = "asel_niche"
const NICHES: Array[String] = ["hide_ug_niche_hangar", "hide_ug_niche_shelter", "hide_ug_niche_west"]
const BAR_NAME: String = "BarFromHer"
## In the space of the hollow (its -Z looks into the passage, the passage runs along X): the middle of the passage, half its width.
const PASSAGE_AT: float = -1.65
const PASSAGE_HALF: float = 0.75
## So far before the hollow somebody is (metres) when the hand comes; so far off they have gone by it.
const COMES_AT: Vector2 = Vector2(0.62, 1.2)
const GONE_BY: float = 3.0
## Somebody this near to the middle of it sits in it.
const TAKEN: float = 0.9
## Where she kneels, so far beyond the middle, that she looks them in the face, and where the hand closes: before their chest, low.
const KNEELS: Vector3 = Vector3(-0.3, 0.0, -1.18)
## The clip `asel_reach`: the hand is out here in her own space, and closes after so long.
const HAND_IN_CLIP: Vector3 = Vector3(0.0, 0.56, -0.56)
const CLOSES: float = 0.4
const GIVES_AT: float = 1.9
const LETS_GO: float = 2.6
const PULLS_BACK: float = 1.5
## Whoever is this far off has torn himself free.
const TORN_FREE: float = 1.45
## The back wall.
const BACK: float = 0.4
const PACE: float = 2.6
const HOLE: Vector2 = Vector2(0.62, 0.56)
const LIGHT: float = 0.75
const COLD: Color = Color(0.7, 0.8, 0.86)

var asel: Asel
var bar: WorldItem
var hollows: Dictionary[String, Node3D] = {}
## Host: the one it is to be (`FarmsteadScares` sets it before the start).
var next_hollow: Node3D

var _hollow: Node3D
var _side: float = 1.0
var _is_out: bool = false
var _has_closed: bool = false
var _has_given: bool = false
var _goes_at: float = INF


func _init() -> void:
	id = ID
	kind = ScareRhythm.Kind.MEDIUM
	way = ScareRhythm.Way.NONE
	sort = &"hand"
	longest = 7.0


## Every peer, as the level is built: a hollow somebody comes to, a hole at the back of it that is not hers alone to see, and the bar.
func furnish(level: Node3D, farm: Node3D) -> void:
	for mark: String in NICHES:
		# As FarmUnderground turns the hiding place there, which comes and goes with the ways down.
		var hollow: Node3D = Node3D.new()
		hollow.name = mark.trim_prefix("hide_").to_pascal_case()
		hollow.position = SteppeKit.marker(farm, mark)
		hollow.rotation_degrees.y = FarmUnderground.HIDES[mark][0]
		level.add_child(hollow)
		hollows[mark] = hollow
		var bowl: Node3D = _make_bowl()
		bowl.position = Vector3(-0.36, 0.01, -0.62)
		hollow.add_child(bowl)
		var hole: MeshInstance3D = FarmThings.box(hollow, Vector3(HOLE.x, HOLE.y, 0.02), Vector3(0.0, HOLE.y / 2.0, BACK - 0.02), Color.BLACK)
		hole.name = "Hole"
	var made: WorldItem = StartKit.WORLD_ITEM.instantiate() as WorldItem
	made.name = BAR_NAME
	made.data = ItemCatalog.data(ItemCatalog.BAR)
	made.position = Vector3(74.5, -2.8, -80.0)
	level.add_child(made)
	made.set_dormant(true)
	bar = made


func is_ready(_run: ScareRun) -> bool:
	return false


func pick_place(_run: ScareRun) -> Transform3D:
	return Transform3D(Basis.IDENTITY, next_hollow.global_position) if next_hollow != null else Transform3D.IDENTITY


func leaves_something() -> bool:
	return true


func settle(_run: ScareRun) -> void:
	if bar.dormant:
		bar.set_dormant(false)
		bar.visible = bar.state != WorldItem.State.CONSUMED


func begin(run: ScareRun) -> void:
	_hollow = null
	for hollow: Node3D in hollows.values():
		if hollow.global_position.distance_to(run.place.origin) < 0.5:
			_hollow = hollow
	_is_out = false
	_has_closed = false
	_has_given = false
	_goes_at = INF
	var victim: Player = run.victim()
	if _hollow == null or victim == null:
		return
	_side = 1.0 if (_hollow.global_transform.affine_inverse() * victim.global_position).x >= 0.0 else -1.0
	asel.appear(_kneeling(victim), &"asel_reach", 0.0)
	asel.play(&"asel_reach", 1.5, 0.0)
	asel.face.put(ScareFace.HAIR, 1.0)
	asel.face.put(ScareFace.WIDE, 1.0)
	run.kit.hush(0.1, 5.0, 4.0)
	FarmScareSounds.hit(run.kit, "hand_out", asel.face_point(), 0.0 if run.is_mine() else -4.0, 16.0)
	if run.is_mine():
		run.kit.hide_screen(LETS_GO + 0.6)
		run.kit.jolt(0.32)
	if run.level.multiplayer.is_server() and StressDirector.current != null:
		StressDirector.current.add_stress(run.victim_id, 8.0)


## At the mouth of the hollow, with her hand at the wrist of whoever crawls there.
func _kneeling(victim: Player) -> Transform3D:
	var eyes: Transform3D = victim.view_transform()
	var ahead: Vector3 = (-eyes.basis.z * Vector3(1.0, 0.0, 1.0)).normalized()
	var wrist: Vector3 = victim.global_position + ahead * 0.36
	var at: Vector3 = _hollow.global_transform * Vector3(KNEELS.x * _side, KNEELS.y, KNEELS.z)
	var turned: Transform3D = Asel.facing(at, wrist)
	# She leans out no further than that.
	var gap: float = ((wrist - at) * Vector3(1.0, 0.0, 1.0)).length() - absf(HAND_IN_CLIP.z)
	turned.origin -= turned.basis.z * clampf(gap, -0.2, 0.62)
	return turned


func tick(run: ScareRun, delta: float) -> bool:
	var victim: Player = run.victim()
	if _hollow == null or victim == null:
		return true
	if _is_out:
		return not asel.is_running
	var is_near: bool = victim.global_position.distance_to(asel.global_position) < TORN_FREE
	if is_near:
		asel.global_transform = asel.global_transform.interpolate_with(_kneeling(victim), 1.0 - exp(-6.0 * delta))
	if run.is_mine():
		run.kit.light_face(asel.face_point(), victim.view_transform().origin, LIGHT, COLD)
	if not _has_closed and run.clock >= CLOSES:
		_has_closed = true
		FarmScareSounds.hit(run.kit, "asel_whisper", asel.face_point(), 0.0, 14.0)
		if run.is_mine():
			run.kit.jolt(0.12)
	if not _has_given and is_near and run.clock >= GIVES_AT:
		_has_given = true
		_give(run, victim)
	if not is_near or run.clock >= LETS_GO:
		_go(run)
	return false


## The host puts it into their palm; no room for it: it lies before the hollow.
func _give(run: ScareRun, victim: Player) -> void:
	settle(run)
	if not run.level.multiplayer.is_server():
		return
	if victim.inventory.has_room_for(bar):
		bar.take(victim)
	else:
		bar.release(asel.global_position - asel.global_basis.z * 0.5 + Vector3.UP * 0.3, Vector3.ZERO)


func _go(run: ScareRun) -> void:
	_is_out = true
	run.kit.dark()
	asel.face.rest()
	var back: float = BACK
	var points: Array[Transform3D] = []
	for z: float in [0.1, back + 1.1]:
		points.append(Asel.on(_hollow.global_transform * Vector3(0.0, 0.0, z)))
	asel.run(points, PACE, &"asel_scuttle", "asel_crawl_stone", -3.0)
	if run.is_mine():
		run.kit.aftermath(3.0)


func end(run: ScareRun) -> void:
	run.kit.dark()
	asel.vanish()
	asel.face.rest()


# ---- the host: who has gone by ------------------------------------------------------------------------------------------

## Where somebody is before a hollow: x along the passage, INF when they are not in the passage before it.
static func along(hollow: Node3D, feet: Vector3) -> float:
	var at: Vector3 = hollow.global_transform.affine_inverse() * feet
	if absf(at.y) > 0.8 or absf(at.z - PASSAGE_AT) > PASSAGE_HALF:
		return INF
	return at.x


## Whether they come up to it now, their eyes on the way ahead.
static func comes_up(hollow: Node3D, player: Player) -> bool:
	var x: float = along(hollow, player.global_position)
	if absf(x) < COMES_AT.x or absf(x) > COMES_AT.y or not player.has_free_hands():
		return false
	var to: Vector3 = -hollow.global_basis.x * signf(x)
	return (-player.view_transform().basis.z).dot(to) > 0.6


## Her bowl of water.
static func _make_bowl() -> Node3D:
	var made: Node3D = Node3D.new()
	made.name = "Bowl"
	FarmThings.drum(made, 0.1, 0.075, Vector3.ZERO, FarmThings.ENAMEL, 10, 0.17)
	var water: MeshInstance3D = FarmThings.drum(made, 0.118, 0.003, Vector3.UP * 0.073, FarmThings.WET, 10)
	water.name = "Water"
	water.material_override = FarmThings.paint(Color(0.12, 0.15, 0.16), 0.05)
	return made
