class_name AselWardrobe
extends ScareCard
## Somebody else hides from him in the same wardrobe. A second breath beside one's own; under the old clothes two eyes open, and Asel lays a
## finger on her lips. He goes by. Then the door opens by itself, and she goes, on her hands and knees, without a sound. Nothing here is loud, and
## nothing here gives anybody away: he hears only what he would have heard anyway, and if he does tear the door open, she is not there.

const ID: String = "asel_wardrobe"
## Where her face is (the space of the hiding place): she crouches on the sacks and leans back to look up at him. And in her own.
const FACE_AT: Vector3 = Vector3(0.45, 1.1, -0.06)
const FACE_IN_CLIP: Vector3 = Vector3(-0.02, 0.72, -0.26)
const LEANS_BACK: float = 0.42
## Seconds: her breath, her eyes, the finger; then she waits for him to be gone, no longer than that.
const BREATHES_AT: float = 2.6
const EYES_AT: float = 5.2
const FINGER_AFTER: float = 0.9
const STAYS_LEAST: float = 5.0
const WAITS_MOST: float = 45.0
const EYES_OPEN: float = 0.7
## Nothing is written over her face for so long, unless he stands outside: then the breath is what counts.
const SCREEN_FOR: float = 4.0
## Off him by so much (metres) he is gone, unless he stands before the place.
const GONE_FROM: float = 9.0
## The door first, then she; and the door is drawn to after her.
const DOOR_BEFORE: float = 0.7
const DOOR_AFTER: float = 2.6
const PACE: float = 1.5
const BREATH_DB: float = 8.0
const LIGHT: float = 0.3
const COLD: Color = Color(0.62, 0.74, 0.86)
## Where she goes from each wardrobe (the world, on the floor): round the corner of it and along the wall.
const WAYS: Dictionary[String, Array] = {
	"HideBedroomWardrobe": [Vector3(70.2, 3.61, -43.1), Vector3(69.7, 3.61, -44.0), Vector3(69.6, 3.61, -47.0)],
	"HideGrandpaWardrobe": [Vector3(50.4, 3.61, -43.3), Vector3(49.7, 3.61, -43.8), Vector3(49.6, 3.61, -45.4)],
	"HideNwWardrobe": [Vector3(50.5, 0.61, -54.0), Vector3(50.0, 0.61, -54.6), Vector3(50.0, 0.61, -57.2)],
	"HideLandingWardrobe": [Vector3(53.6, 3.61, -35.0), Vector3(54.3, 3.61, -36.0), Vector3(54.4, 3.61, -39.2), Vector3(52.9, 3.61, -40.2)],
}

var asel: Asel
var furniture: Openables
var hunters: FarmHunters
## Host: where it is to be (`FarmsteadScares` sets it before the start).
var next_spot: HideSpot

var _spot: HideSpot
var _breathes: bool = false
var _looks: bool = false
var _hushes: bool = false
var _goes_at: float = INF
var _is_out: bool = false
var _is_shut: bool = false


func _init() -> void:
	id = ID
	kind = ScareRhythm.Kind.MEDIUM
	way = ScareRhythm.Way.RIGHT
	sort = &"breath"
	longest = EYES_AT + WAITS_MOST + 12.0


func is_ready(_run: ScareRun) -> bool:
	return false


func pick_place(_run: ScareRun) -> Transform3D:
	return Transform3D(Basis.IDENTITY, next_spot.global_position) if next_spot != null else Transform3D.IDENTITY


## Where she crouches in this wardrobe, looking up at whoever stands in it.
static func seat_in(spot: HideSpot) -> Transform3D:
	var at: Vector3 = spot.global_transform * FACE_AT
	var sits: Basis = Asel.facing(at, spot.global_position).basis * Basis(Vector3.RIGHT, LEANS_BACK)
	return Transform3D(sits, at - sits * FACE_IN_CLIP)


static func way_from(spot: HideSpot) -> Array[Transform3D]:
	var points: Array[Transform3D] = []
	for at: Vector3 in WAYS.get(String(spot.name), []) as Array:
		points.append(Asel.on(at))
	return points


func begin(run: ScareRun) -> void:
	_breathes = false
	_looks = false
	_hushes = false
	_goes_at = INF
	_is_out = false
	_is_shut = false
	_spot = _spot_at(run)
	if _spot == null:
		return
	asel.appear(seat_in(_spot), &"asel_coats", 0.0)
	asel.face.put(ScareFace.SHUT, 1.0)
	run.kit.hush(2.0, 14.0, 6.0)


func _spot_at(run: ScareRun) -> HideSpot:
	for called: String in WAYS:
		var spot: HideSpot = run.level.get_node_or_null(NodePath(called)) as HideSpot
		if spot != null and spot.global_position.distance_to(run.place.origin) < 0.5:
			return spot
	return null


func tick(run: ScareRun, _delta: float) -> bool:
	if _spot == null:
		return true
	if _is_out:
		_draw_to(run)
		return _is_shut and not asel.is_running
	# He looks in, or whoever hid climbs out: nobody has ever been there.
	if _is_torn_open() or _spot.occupants.is_empty():
		asel.vanish()
		return true
	if not _breathes and run.clock >= BREATHES_AT:
		_breathes = true
		asel.breathe(BREATH_DB)
	if run.clock >= EYES_AT:
		_look(run)
	if run.clock >= _goes_at + DOOR_BEFORE:
		_go()
	elif _goes_at == INF and run.clock >= EYES_AT + STAYS_LEAST and (_is_he_gone() or run.clock >= EYES_AT + WAITS_MOST):
		_goes_at = run.clock
		_swing(run, true)
	return false


func _look(run: ScareRun) -> void:
	var since: float = run.clock - EYES_AT
	if not _looks:
		_looks = true
		asel.face.put(ScareFace.HAIR, 1.0)
		if run.is_mine() and not hunters.farmer.visit_show.is_on():
			run.kit.hide_screen(SCREEN_FOR)
	asel.face.put(ScareFace.SHUT, 1.0 - smoothstep(0.0, EYES_OPEN, since))
	asel.face.put(ScareFace.WIDE, 0.6 * smoothstep(EYES_OPEN, EYES_OPEN + 0.5, since))
	if not _hushes and since >= FINGER_AFTER:
		_hushes = true
		asel.play(&"asel_hush", 1.0, 0.3)
		FarmScareSounds.hit(run.kit, "asel_shh", asel.face_point(), 0.0, 6.0)
	if run.is_mine():
		run.kit.light_face(asel.face_point(), run.victim().view_transform().origin, LIGHT * smoothstep(0.0, 1.6, since), COLD)


func _is_torn_open() -> bool:
	var show: VisitShow = hunters.farmer.visit_show
	return show.is_on() and show.spot == _spot and show.step == HideVisit.Step.OPEN


func _is_he_gone() -> bool:
	var show: VisitShow = hunters.farmer.visit_show
	return not (show.is_on() and show.spot == _spot) and hunters.farmer.global_position.distance_to(_spot.global_position) >= GONE_FROM


func _swing(run: ScareRun, open: bool) -> void:
	if run.level.multiplayer.is_server():
		furniture.swing_leaf(_spot, 1.0, open)


func _go() -> void:
	_is_out = true
	asel.hush()
	asel.face.rest()
	var way_out: Array[Transform3D] = way_from(_spot)
	asel.run(way_out, PACE, &"asel_crawl", "")
	asel.arrived.connect(asel.vanish, CONNECT_ONE_SHOT)


func _draw_to(run: ScareRun) -> void:
	run.kit.dark()
	if not _is_shut and run.clock >= _goes_at + DOOR_BEFORE + DOOR_AFTER:
		_is_shut = true
		if not _spot.occupants.is_empty():
			_swing(run, false)


## Cut short (a chase begins elsewhere): once she is on her way she goes on by herself.
func end(run: ScareRun) -> void:
	run.kit.dark()
	asel.hush()
	if not asel.is_running:
		asel.vanish()
	asel.face.rest()
