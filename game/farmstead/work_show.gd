class_name WorkShow
extends Node
## Every peer: what is seen and heard of the farmer at his day's work (`FarmerDay`, which only the host has). The host tells
## what he begins and when he stops; each peer moves him by the same clock, so that the blow is seen when it is heard and
## heard where one stands. The axe stays in the block and the bucket in the cowshed when he is not there, and every tally
## adds a gate of strokes to the wall of the barn.

## A beat of his work was heard here (`FarmerDay.BEATS`).
signal beat(job: FarmerDay.Job, count: int)

## The top of the block; his hand low, on the way up and high (his own space, metres, -Z ahead).
const BLOCK: Vector3 = Vector3(80.6, 0.5, -63.2)
const HAND_LOW: Vector3 = Vector3(-0.1, 1.05, -0.66)
const HAND_WAY: Vector3 = Vector3(-0.35, 2.3, -1.2)
const HAND_HIGH: Vector3 = Vector3(-0.4, 3.15, 0.05)
## The axe falls in so long; it is pulled out so long after a blow and is high again after so long.
const FALLS: float = 0.22
const LIFTS: Vector2 = Vector2(0.5, 1.75)
const BACK_LOW: float = 0.85
const BACK_HIGH: float = -0.14
## Which way the handle points, up from level ahead: high it hangs down behind his head; in the block it stands so.
const AXE_BEHIND: float = 2.45
const TAKES_AFTER: float = 0.25
## The little axe the artist drew into the block, as he drew it (mesh, the box it lies in): his own stands there instead.
const DRAWN: Dictionary[String, AABB] = {
	"farm_yard16_iron": AABB(Vector3(80.45, 0.4, -63.3), Vector3(0.3, 0.3, 0.22)),
	"farm_yard16_wood": AABB(Vector3(80.61, 0.45, -63.6), Vector3(0.6, 0.5, 0.45)),
}
const TAKES_IN: float = 3.5
## Where the bucket stands, how he holds it, and how far it is tipped.
const BUCKET_AT: Vector3 = Vector3(36.75, 0.02, -5.55)
const BUCKET_HAND: Vector3 = Vector3(-0.25, 1.5, -0.95)
const POURS: float = 3.8
const TIPS: float = 1.75
## The wall, on the other side of the door from the board of the herd (HerdBoard): the first stroke, between two strokes, two gates, two rows; so many are there from before.
const WALL: Vector3 = Vector3(20.6, 2.3, -63.575)
const STROKE_NEXT: float = 0.06
const GATE_NEXT: Vector2 = Vector2(0.4, 0.42)
const GATES_IN_ROW: int = 7
const MOST_STROKES: int = 140
const OLD_STROKES: int = 45
const HAND_OFF_WALL: float = 0.12
## His hand comes down on the side of the truck, by the empty hub, and stays so long.
const HAND_STAYS: float = 0.9
const HAND_COMES: float = 0.75
## On the bed: his eyes are on the door, then on the floor, by turns of so many seconds.
const DOZES_EVERY: float = 8.0
const GETS_UP: float = 1.6
## Bent double: his hands on his knees (his own space).
const KNEES: Vector3 = Vector3(0.0, 0.95, -0.4)

var farmer: FarmsteadFarmer
var job: FarmerDay.Job = FarmerDay.Job.NONE
## Seconds since he began.
var clock: float = 0.0
var strokes: int = OLD_STROKES
var axe: MeshInstance3D
var bucket: MeshInstance3D

var _seconds: float = 0.0
var _is_dark: bool = false
var _beats: int = 0
## 0 to 1: in his hand.
var _axe_held: float = 0.0
var _bucket_held: float = 0.0
var _chips: CPUParticles3D
var _slops: CPUParticles3D
var _wall: MultiMeshInstance3D


func _ready() -> void:
	axe = FarmerTools.axe()
	bucket = FarmerTools.bucket()
	_chips = FarmerTools.chips()
	_chips.position = BLOCK
	_slops = FarmerTools.slops()
	_wall = FarmerTools.strokes(MOST_STROKES)
	for node: Node3D in [axe, bucket, _chips, _slops, _wall]:
		add_child(node)
	for index: int in MOST_STROKES:
		_wall.multimesh.set_instance_transform(index, stroke_at(index))
	_wall.multimesh.visible_instance_count = strokes
	_clear_the_block()
	axe.global_transform = axe_at_rest()
	bucket.global_transform = bucket_at_rest()
	multiplayer.peer_connected.connect(_send_state)


func _clear_the_block() -> void:
	var farm: Node3D = farmer.get_parent().get(&"farm") as Node3D
	if farm == null:
		return
	for called: String in DRAWN:
		var drawn: MeshInstance3D = farm.find_child(called, true, false) as MeshInstance3D
		if drawn == null:
			continue
		var box: AABB = farm.global_transform.affine_inverse() * DRAWN[called]
		var piece: MeshInstance3D = MeshCut.take(drawn, farm, box, "SmallAxe")
		if piece != null:
			piece.queue_free()


func is_on() -> bool:
	return job != FarmerDay.Job.NONE


## He stands in the dark and does not make himself heard.
func is_lurking() -> bool:
	return job == FarmerDay.Job.TRUCK and _is_dark


func is_winded() -> bool:
	return job == FarmerDay.Job.WINDED


# ---- the host tells --------------------------------------------------------------------------------------------------

## `since`: so many seconds of it he has done before.
func tell(which: FarmerDay.Job, seconds: float, parts: int, since: float = 0.0) -> void:
	_apply_work.rpc(int(which), seconds, since, FarmerDay.lurks(which, parts), strokes)


func _send_state(peer: int) -> void:
	if multiplayer.is_server():
		_apply_work.rpc_id(peer, int(job), _seconds, clock, _is_dark, strokes)


@rpc("authority", "call_local", "reliable")
func _apply_work(which: int, seconds: float, since: float, dark: bool, on_the_wall: int) -> void:
	job = (which if FarmerDay.SECONDS.has(which) else int(FarmerDay.Job.NONE)) as FarmerDay.Job
	_seconds = seconds
	clock = since
	_is_dark = dark
	_beats = FarmerDay.beats_by(job, clock)
	_count(on_the_wall)


func _count(on_the_wall: int) -> void:
	strokes = clampi(on_the_wall, 0, MOST_STROKES)
	_wall.multimesh.visible_instance_count = strokes


func _physics_process(delta: float) -> void:
	if not is_on():
		return
	clock += delta
	var now: int = FarmerDay.beats_by(job, clock)
	if now > _beats:
		_beats = now
		_on_beat()


func _on_beat() -> void:
	match job:
		FarmerDay.Job.CHOP:
			_chips.restart()
			farmer.throat.work("chop", BLOCK)
		FarmerDay.Job.BED:
			farmer.throat.work("bed_springs", farmer.global_position + Vector3.UP * 0.5)
			if _beats == 1:
				farmer.throat.groan("sit_groan")
		FarmerDay.Job.TALLY:
			farmer.throat.work("chalk", stroke_at(strokes).origin)
			_count(strokes + 1)
		FarmerDay.Job.PEN:
			farmer.throat.work("bucket_pour", farmer.to_global(BUCKET_HAND))
		FarmerDay.Job.TRUCK:
			if not _is_dark:
				farmer.throat.work("knock_hood", FarmerDay.FACES[job])
		FarmerDay.Job.WINDED:
			farmer.throat.groan("cough_bent")
	beat.emit(job, _beats)


# ---- what is seen of him ---------------------------------------------------------------------------------------------

## What his body does at his work, asked for every tick.
func wish(pose: FarmerPose) -> void:
	if not is_on():
		return
	if FarmerDay.FACES.has(job):
		pose.look_at = FarmerDay.FACES[job]
	match job:
		FarmerDay.Job.CHOP:
			var high: float = raised(clock)
			pose.wants_light = 0.3
			pose.wants_bow = lerpf(BACK_LOW, BACK_HIGH, high)
			pose.wants_bend = 0.1
			_reach(pose, farmer.to_global(hand_on_the_axe(high)))
		FarmerDay.Job.BED:
			_wish_to_sit(pose)
		FarmerDay.Job.TALLY:
			pose.wants_light = 0.7
			var to: Vector3 = stroke_at(strokes if _beats < int(FarmerDay.BEATS[job].z) else strokes - 1).origin
			pose.look_at = to
			_reach(pose, to + Vector3(0.0, 0.0, -HAND_OFF_WALL))
		FarmerDay.Job.PEN:
			pose.wants_light = 0.35
			pose.wants_bow = 0.45
			_reach(pose, farmer.to_global(BUCKET_HAND) if _bucket_held > 0.6 else BUCKET_AT + Vector3.UP * 0.6)
		FarmerDay.Job.TRUCK:
			if _is_dark:
				pose.wants_dark = 1.0
			else:
				pose.wants_light = 0.6
				if hand_is_down(clock):
					pose.wants_bow = 0.3
					_reach(pose, FarmerDay.FACES[job])
		FarmerDay.Job.WINDED:
			pose.wants_bow = 0.95 + 0.07 * sin(clock * 7.0)
			pose.wants_sit = 0.3
			pose.look_at = farmer.to_global(Vector3(0.0, 0.2, -1.4))
			pose.one_hand = false
			pose.wants_reach = 1.0
			pose.reach_to = farmer.to_global(KNEES)


func _reach(pose: FarmerPose, at: Vector3) -> void:
	pose.one_hand = true
	pose.wants_reach = 1.0
	pose.reach_to = at


## He sits and watches the door; by turns his head sinks.
func _wish_to_sit(pose: FarmerPose) -> void:
	if clock > _seconds - GETS_UP:
		return
	pose.wants_sit = 1.0
	var dozes: bool = int(clock / DOZES_EVERY) % 2 == 1
	pose.wants_bow = 0.55 if dozes else 0.3
	if dozes:
		pose.look_at = farmer.to_global(Vector3(0.0, 0.1, -1.2))


## How high the axe is, 0 in the wood to 1 behind his head. After the last blow it stays where it is.
static func raised(at: float) -> float:
	var beats: Vector3 = FarmerDay.BEATS[FarmerDay.Job.CHOP]
	var done: int = FarmerDay.beats_by(FarmerDay.Job.CHOP, at)
	if done >= int(beats.z):
		return 0.0
	var left: float = beats.x + done * beats.y - at
	if left <= FALLS:
		return 1.0 - pow(1.0 - maxf(left, 0.0) / FALLS, 2.0)
	return smoothstep(LIFTS.x, LIFTS.y, beats.y - left)


static func hand_on_the_axe(high: float) -> Vector3:
	return HAND_LOW.lerp(HAND_WAY, high).lerp(HAND_WAY.lerp(HAND_HIGH, high), high)


static func hand_is_down(at: float) -> bool:
	var since: float = FarmerDay.since_beat(FarmerDay.Job.TRUCK, at + HAND_COMES - FarmerDay.EARLY)
	return since <= HAND_COMES + HAND_STAYS


## A stroke of the tally: four upright ones and one across them, gate after gate, row after row.
static func stroke_at(index: int) -> Transform3D:
	@warning_ignore("integer_division")
	var gate: int = index / 5
	var one: int = index % 5
	@warning_ignore("integer_division")
	var corner: Vector3 = WALL + Vector3(-(gate % GATES_IN_ROW) * GATE_NEXT.x, -(gate / GATES_IN_ROW) * GATE_NEXT.y, 0.0)
	# No two are drawn alike.
	var off: float = sin(index * 12.9898) * 0.5
	if one == 4:
		return Transform3D(Basis(Vector3.BACK, 1.05 + off * 0.12) * Basis.from_scale(Vector3(1.0, 1.15, 1.0)), corner + Vector3(-1.5 * STROKE_NEXT, off * 0.03, 0.0))
	return Transform3D(Basis(Vector3.BACK, off * 0.16), corner + Vector3(-one * STROKE_NEXT, off * 0.025, 0.0))


# ---- what he holds ---------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	var rig: GiantRig = farmer.rig()
	if rig == null or rig.stride == null:
		return
	var is_chopping: bool = job == FarmerDay.Job.CHOP and clock >= TAKES_AFTER
	var has_bucket: bool = job == FarmerDay.Job.PEN and clock >= TAKES_AFTER * 3.0 and clock < _seconds - 1.0
	_axe_held = move_toward(_axe_held, 1.0 if is_chopping else 0.0, TAKES_IN * delta)
	_bucket_held = move_toward(_bucket_held, 1.0 if has_bucket else 0.0, TAKES_IN * 0.6 * delta)
	var him: Transform3D = farmer.get_global_transform_interpolated()
	var grip: Vector3 = rig.hand(GiantStride.LEFT)
	if _axe_held > 0.0 or is_chopping:
		axe.global_transform = axe_at_rest().interpolate_with(him * _axe_in_hand(grip), smoothstep(0.0, 1.0, _axe_held))
	var tip: float = _tipped()
	if _bucket_held > 0.0 or has_bucket:
		var hangs: Transform3D = him * Transform3D(Basis(Vector3.RIGHT, -tip), grip)
		bucket.global_transform = bucket_at_rest().interpolate_with(hangs, smoothstep(0.0, 1.0, _bucket_held))
	_slops.emitting = tip > TIPS * 0.6
	if _slops.emitting:
		_slops.global_position = bucket.global_transform * Vector3(0.0, -0.22, -FarmerTools.BUCKET_WIDE.y)


## The handle points at the wood when it is low, and hangs down behind his head when it is high (his own space).
func _axe_in_hand(grip: Vector3) -> Transform3D:
	var to: Vector3 = farmer.to_local(BLOCK) - grip
	var points: float = lerpf(atan2(to.y, Vector2(to.x, to.z).length()), AXE_BEHIND, raised(clock))
	return Transform3D(Basis(Vector3.UP, atan2(-to.x, -to.z)) * Basis(Vector3.RIGHT, points - PI / 2.0), grip)


## 0 to TIPS: how far the bucket is turned over.
func _tipped() -> float:
	if job != FarmerDay.Job.PEN or _bucket_held < 1.0:
		return 0.0
	var since: float = FarmerDay.since_beat(job, clock)
	return TIPS * smoothstep(-FarmerDay.EARLY, 0.5, since) * (1.0 - smoothstep(POURS, POURS + 0.6, since)) if since < POURS + 0.6 else 0.0


static func axe_at_rest() -> Transform3D:
	# Its edge in the block, the handle back towards where he stands.
	var turned: Basis = Basis(Vector3.UP, -PI / 2.0) * Basis(Vector3.RIGHT, -0.55 - PI / 2.0)
	return Transform3D(turned, BLOCK + Vector3.UP * 0.12 - turned.y * FarmerTools.AXE_REACH)


static func bucket_at_rest() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, 0.5), BUCKET_AT + Vector3.UP * (FarmerTools.BUCKET_HIGH + 0.2))
