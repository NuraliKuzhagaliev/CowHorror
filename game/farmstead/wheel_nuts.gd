class_name WheelNuts
extends Node3D
## The bare hub of the farmer's truck with its four rusted nuts, and the spanner that undoes them. A nut fights: the
## spanner goes on, the handle creeps and trembles while the steel squeals higher and higher, then it cracks loose, spins
## off in three swings and rings on the floor. The first one is the worst. Everything is worked out from the share of the
## work (0 to 1), so every peer sees the same and a nut that is off stays off.

const COUNT: int = 4
## Seconds each of them takes, and what of it is always the same: the spanner goes on, it breaks loose, it spins, it falls.
const SECONDS: Array[float] = [2.4, 1.6, 1.4, 2.0]
const ON: float = 0.24
const BREAKS: float = 0.08
const SPINS: float = 0.56
const FALLS: float = 0.14
enum Part { ON, FIGHTS, BREAKS, SPINS, FALLS }

## Seen from the middle of the wheel that belongs there: the axis is X, outwards, the truck's nose is -Z. The artist's drum
## (chassis of pickup.glb) ends at FACE, and its cap stands out so far that a spanner lies over it.
const FACE: float = 0.055
const CIRCLE: float = 0.085
const NUT_RADIUS: float = 0.021
const NUT_DEPTH: float = 0.05
const STUD_LENGTH: float = 0.068
const ON_THE_NUT: float = 0.021
## The handle points to the rear; its angle down from level (degrees): where a pull begins, how far the nut lets it creep
## before it breaks, and where it ends.
const BEGINS: float = -26.0
const CREEPS: float = 7.0
const ENDS: float = 38.0
const TREMBLES: float = 0.5
const TREMBLE_HZ: float = 14.0
## The nut turns so far in all while it is undone (degrees), and comes out this far (metres).
const TURNS: float = 540.0
const COMES_OUT: float = 0.026
const SWINGS: int = 3
## Between two pulls the spanner comes off the nut by this much (metres), on its way to the next one further.
const LIFTED: float = 0.016
const CARRIED: float = 0.05
## The jaw of the spanner in the model's own space, and the model turned so that its handle points to the rear, flat side out.
const JAW: Vector3 = Vector3(0.0, 0.0, -0.127)
const RUST: Color = Color(0.33, 0.17, 0.09)
const BARE: Color = Color(0.30, 0.29, 0.28)
## How far a squeal and a crack are heard by whoever hunts (metres), and a swing.
const SQUEAL_HEARD: float = 9.0
const CRACK_HEARD: float = 20.0
const SWING_HEARD: float = 6.0
const FALL_SECONDS: float = 0.24
const DRIVES_OFF: float = 1.0
## The squeal rises with the pull (pitch), from a groan.
const PITCH: Vector2 = Vector2(0.72, 1.28)
const SQUEAL_DB: Vector2 = Vector2(-17.0, -3.0)
const SQUEAL_REACH: float = 24.0
const QUIET_DB: float = -60.0

var share: float = 0.0
var is_pulling: bool = false

var _truck: Node3D
var _hub_at: Vector3 = Vector3.ZERO
var _home: Vector3 = Vector3.INF
var _floor: Transform3D = Transform3D.IDENTITY
## Seconds since each nut fell; long ago for those that lay there already.
var _fallen: Array[float] = [9.0, 9.0, 9.0, 9.0]
var _hub: Node3D
var _nuts: Array[MeshInstance3D] = []
var _squeal: AudioStreamPlayer3D
var _squealing: int = -1


## `sprung` is what the hub hangs on, `truck` what stands on the floor (its own space: the nose to -Z).
static func make(truck: Node3D, sprung: Node3D, hub_at: Vector3) -> WheelNuts:
	var made: WheelNuts = WheelNuts.new()
	made.name = "WheelNuts"
	made._truck = truck
	made._hub_at = hub_at
	made._build_hub(sprung, hub_at)
	return made


static func total() -> float:
	return SECONDS.reduce(func(sum: float, one: float) -> float: return sum + one, 0.0)


func _build_hub(sprung: Node3D, hub_at: Vector3) -> void:
	_hub = Node3D.new()
	_hub.name = "Studs"
	_hub.position = hub_at
	sprung.add_child(_hub)
	for index: int in COUNT:
		var stud: MeshInstance3D = _drum(0.008, STUD_LENGTH, 6, FACE + STUD_LENGTH / 2.0, BARE)
		stud.position += seat(index) * Vector3(0.0, 1.0, 1.0)
		_hub.add_child(stud)
	PsxMaterial.apply_to(_hub)


func _ready() -> void:
	for index: int in COUNT:
		var nut: MeshInstance3D = _drum(NUT_RADIUS, NUT_DEPTH, 6, 0.0, RUST.lightened(0.08))
		nut.name = "Nut%d" % index
		nut.top_level = true
		add_child(nut)
		_nuts.append(nut)
	PsxMaterial.apply_to(self)
	_squeal = AudioStreamPlayer3D.new()
	_squeal.name = "Squeal"
	_squeal.bus = Settings.BUS_SFX
	_squeal.unit_size = 4.0
	_squeal.max_distance = SQUEAL_REACH
	_squeal.volume_db = QUIET_DB
	add_child(_squeal)


## A flat round thing with its axis outwards.
static func _drum(radius: float, depth: float, sides: int, out: float, colour: Color) -> MeshInstance3D:
	var shape: CylinderMesh = CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = depth
	shape.radial_segments = sides
	shape.rings = 0
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = colour
	paint.roughness = 1.0
	shape.material = paint
	var drum: MeshInstance3D = MeshInstance3D.new()
	drum.mesh = shape
	drum.transform = Transform3D(Basis(Vector3.BACK, -PI / 2.0), Vector3(out, 0.0, 0.0))
	return drum


## Where a nut sits, in the hub's space: the upper rear one first, then across, as one undoes a wheel.
static func seat(index: int) -> Vector3:
	var angle: float = PI / 4.0 + [0.0, PI, PI / 2.0, PI * 1.5][index]
	return Vector3(FACE + NUT_DEPTH / 2.0, sin(angle) * CIRCLE, cos(angle) * CIRCLE)


## Which nut is worked at, which part of it, how far through that part, and the seconds of the pull so far.
static func at(done: float) -> Dictionary:
	var time: float = clampf(done, 0.0, 1.0) * total()
	var index: int = 0
	while index < COUNT - 1 and time >= SECONDS[index]:
		time -= SECONDS[index]
		index += 1
	var parts: Array[float] = [ON, SECONDS[index] - ON - BREAKS - SPINS - FALLS, BREAKS, SPINS, FALLS]
	var part: int = 0
	while part < Part.FALLS and time >= parts[part]:
		time -= parts[part]
		part += 1
	return {"nut": index, "part": part, "through": clampf(time / parts[part], 0.0, 1.0), "time": time}


## The share of the work at which a part of a nut begins.
static func begins(index: int, part: Part) -> float:
	var time: float = 0.0
	for before: int in index:
		time += SECONDS[before]
	var parts: Array[float] = [ON, SECONDS[index] - ON - BREAKS - SPINS - FALLS, BREAKS, SPINS, FALLS]
	for before: int in part:
		time += parts[before]
	return time / total()


## How hard it is pulled at that share: 0, or up to 1 just before it breaks.
static func strain(done: float) -> float:
	var now: Dictionary = at(done)
	return float(now["through"]) if int(now["part"]) == Part.FIGHTS else 0.0


## The angle of the handle (degrees down from level) and how far the jaw is off the nut (metres).
static func handle(done: float) -> Vector2:
	var now: Dictionary = at(done)
	var through: float = float(now["through"])
	match int(now["part"]):
		Part.ON:
			var from: float = ENDS if int(now["nut"]) > 0 else BEGINS
			return Vector2(lerpf(from, BEGINS, smoothstep(0.0, 1.0, through)), CARRIED * (1.0 - smoothstep(0.6, 1.0, through)))
		Part.FIGHTS:
			var tremble: float = sin(float(now["time"]) * TAU * TREMBLE_HZ) * TREMBLES * smoothstep(0.1, 1.0, through)
			return Vector2(BEGINS + CREEPS * through * through + tremble * (1.0 - smoothstep(0.96, 1.0, through)), 0.0)
		Part.BREAKS:
			return Vector2(lerpf(BEGINS + CREEPS, ENDS, 1.0 - pow(1.0 - through, 2.0)), 0.0)
		Part.SPINS:
			var swing: float = fmod(through * SWINGS, 1.0) if through < 1.0 else 1.0
			if swing < 0.4:
				return Vector2(lerpf(ENDS, BEGINS, smoothstep(0.0, 0.4, swing)), LIFTED * sin(PI * swing / 0.4))
			return Vector2(lerpf(BEGINS, ENDS, smoothstep(0.4, 1.0, swing)), 0.0)
	return Vector2(ENDS, CARRIED * smoothstep(0.0, 1.0, through))


## The spanner in the hub's space.
static func spanner_at(done: float) -> Transform3D:
	var now: Dictionary = at(done)
	var index: int = int(now["nut"])
	var on: Vector3 = seat(index) + Vector3.RIGHT * _out(index, done)
	if int(now["part"]) == Part.ON and index > 0:
		var last: Vector3 = seat(index - 1) + Vector3.RIGHT * COMES_OUT
		on = last.lerp(on, smoothstep(0.0, 0.75, float(now["through"])))
	var held: Vector2 = handle(done)
	var turned: Basis = Basis(Vector3.RIGHT, deg_to_rad(held.x)) * Basis(Vector3.DOWN, Vector3.RIGHT, Vector3.BACK)
	return Transform3D(turned, on + Vector3.RIGHT * (ON_THE_NUT + held.y) - turned * JAW)


## How far a nut has turned (0 to 1) at that share.
static func undone(index: int, done: float) -> float:
	var from: float = begins(index, Part.BREAKS)
	var to: float = begins(index, Part.FALLS)
	return smoothstep(0.0, 1.0, clampf((done - from) / (to - from), 0.0, 1.0))


static func _out(index: int, done: float) -> float:
	return COMES_OUT * undone(index, done)


static func is_off(index: int, done: float) -> bool:
	return done >= begins(index, Part.FALLS)


## What is heard of it, and what gives the one at the spanner away. The squeal itself follows the hand (`_process`).
static func beats() -> Array[JobMotion.Beat]:
	var made: Array[JobMotion.Beat] = []
	for index: int in COUNT:
		made.append(JobMotion.beat(begins(index, Part.FIGHTS), "spanner_on", -8.0, 1.0, 0.0))
		var from: float = begins(index, Part.FIGHTS)
		var to: float = begins(index, Part.BREAKS)
		for at_share: float in [lerpf(from, to, 0.25), lerpf(from, to, 0.75)]:
			made.append(JobMotion.beat(at_share, "", 0.0, 1.0, SQUEAL_HEARD))
		made.append(JobMotion.beat(to, "nut_crack", 2.0, 1.0, CRACK_HEARD))
		var spin: float = begins(index, Part.SPINS)
		for swing: int in SWINGS:
			made.append(JobMotion.beat(lerpf(spin, begins(index, Part.FALLS), (swing + 0.35) / SWINGS), "nut_turn", -5.0, 1.0 + 0.06 * swing, SWING_HEARD))
		if index < COUNT - 1:
			made.append(JobMotion.beat(minf(begins(index, Part.FALLS) + (FALLS + 0.1) / total(), 0.999), "nut_drop", -6.0, 1.0, 0.0))
	made.append(JobMotion.beat(0.995, "nut_drop", -6.0, 0.96, 0.0))
	return made


## Every peer: so much of it is done, and somebody is at it now or not.
func show_share(done: float, pulling: bool) -> void:
	share = done
	is_pulling = pulling


## Where the spanner is held now (world).
func spanner() -> Transform3D:
	return _hub.global_transform.orthonormalized() * spanner_at(share)


func _process(delta: float) -> void:
	if not is_instance_valid(_hub) or not _hub.is_inside_tree():
		return
	for index: int in COUNT:
		_nuts[index].global_transform = _place_of(index, delta)
	_squeal_on(delta)


## On its stud, on its way down, or on the floor.
func _place_of(index: int, delta: float) -> Transform3D:
	if not is_off(index, share):
		_fallen[index] = 0.0
		var turned: float = -deg_to_rad(TURNS) * undone(index, share)
		var on: Vector3 = seat(index) + Vector3.RIGHT * _out(index, share)
		return _hub.global_transform.orthonormalized() * Transform3D(Basis(Vector3.RIGHT, turned) * Basis(Vector3.BACK, -PI / 2.0), on)
	_fallen[index] += delta
	var from: Vector3 = _hub.global_transform * (seat(index) + Vector3.RIGHT * COMES_OUT)
	var to: Vector3 = _lies(index)
	var gone: float = minf(_fallen[index] / FALL_SECONDS, 1.0)
	var at_point: Vector3 = from.lerp(to, gone)
	at_point.y = lerpf(from.y, to.y, gone * gone)
	if gone >= 1.0:
		# Two small hops, and it lies.
		var hop: float = (_fallen[index] - FALL_SECONDS) / 0.16
		at_point.y += maxf(sin(PI * clampf(hop, 0.0, 1.0)), 0.0) * 0.05
	return Transform3D(Basis(Vector3.UP, index * 1.3) * Basis(Vector3.RIGHT, PI / 2.0 + (1.0 - gone) * 7.0), at_point)


## On the floor under the hub, each where it rolled to; the truck drives off without them.
func _lies(index: int) -> Vector3:
	if _home == Vector3.INF:
		_home = _truck.global_position
	if _truck.global_position.distance_to(_home) < DRIVES_OFF:
		_floor = _truck.global_transform * Transform3D(Basis.IDENTITY, _hub_at * Vector3(1.0, 0.0, 1.0))
	return _floor * Vector3(0.14 + 0.06 * [0.0, 1.6, 0.5, 2.2][index], NUT_RADIUS, [0.16, -0.1, 0.02, 0.2][index])


## The steel squeals for as long as somebody pulls, higher the harder; let go, it is silent at once.
func _squeal_on(delta: float) -> void:
	var pull: float = strain(share) if is_pulling else 0.0
	var nut: int = int(at(share)["nut"]) if pull > 0.02 else -1
	if nut >= 0 and nut != _squealing:
		_squeal.stream = WorldSfx.stream("nut_squeal")
		_squeal.global_position = _hub.global_position
		_squeal.volume_db = SQUEAL_DB.x
		_squeal.play()
	_squealing = nut
	if nut < 0:
		_squeal.volume_db = move_toward(_squeal.volume_db, QUIET_DB, 700.0 * delta)
		if _squeal.volume_db <= QUIET_DB:
			_squeal.stop()
		return
	_squeal.pitch_scale = lerpf(PITCH.x, PITCH.y, pull)
	_squeal.volume_db = lerpf(SQUEAL_DB.x, SQUEAL_DB.y, sqrt(pull))
