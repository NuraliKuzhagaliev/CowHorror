class_name NightInsects
extends Node3D
## The insects of an August night: a dense chorus all round, and a few singers one can point at in the grass beside the
## road. A singer stops when somebody comes near and starts again behind them. How many there are is the level's word
## (`insect_share`, 0 to 1): when something frightens them, the night goes silent, and that is worse than any sound.
## Every peer has its own (looks and sound only).

const BED: String = "amb_insects_night"
const SINGERS: Array[String] = ["cricket_1", "cricket_2", "cricket_3", "cricket_1", "cricket_2"]
const BED_DB: float = -8.0
const SINGER_DB: float = -13.0
const SILENT_DB: float = -60.0
## How fast the chorus dies and how slowly it comes back (dB a second).
const DIES_DB: float = 48.0
const COMES_DB: float = 40.0
## Nobody sings to somebody nearer than this; so far behind a singer is a new one ahead (metres).
const SHY_OF: float = 5.0
const LEFT_BEHIND: float = 16.0
const AHEAD: Vector2 = Vector2(9.0, 26.0)
const ASIDE: Vector2 = Vector2(4.5, 9.0)

var _level: Node
var _bed: AudioStreamPlayer
var _singers: Array[AudioStreamPlayer3D] = []
var _last: Vector3 = Vector3.INF
var _way: Vector3 = Vector3.RIGHT


static func create(level: Node) -> NightInsects:
	var made: NightInsects = NightInsects.new()
	made.name = "NightInsects"
	made._level = level
	level.add_child(made)
	return made


func _ready() -> void:
	_bed = AudioStreamPlayer.new()
	_bed.name = "Bed"
	_bed.stream = AiSfx.loop(BED)
	_bed.bus = Settings.BUS_AMBIENCE
	_bed.volume_db = SILENT_DB
	add_child(_bed)
	for index: int in SINGERS.size():
		var one: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		one.name = "Singer%d" % index
		one.stream = AiSfx.loop(SINGERS[index])
		one.pitch_scale = 0.94 + 0.03 * index
		one.volume_db = SILENT_DB
		one.unit_size = 3.0
		one.max_distance = 30.0
		one.bus = Settings.BUS_AMBIENCE
		one.position = Vector3(0.0, -500.0, 0.0)
		add_child(one)
		_singers.append(one)


## 0..1 how loud the night sings here and now; above 1 it swells.
func share() -> float:
	return clampf(float(_level.call(&"insect_share")), 0.0, 2.0) if _level.has_method(&"insect_share") else 0.0


## The level of the chorus (dB) for a share.
static func bed_db(of: float) -> float:
	return SILENT_DB if of <= 0.01 else BED_DB + linear_to_db(clampf(of, 0.01, 2.0))


func _process(delta: float) -> void:
	var now: float = share()
	_fade(_bed, bed_db(now), delta)
	var ear: Player = _own()
	if ear == null:
		return
	var at: Vector3 = ear.global_position
	if _last.is_finite() and at.distance_to(_last) > 0.02 and at.distance_to(_last) < 3.0:
		_way = _way.lerp(((at - _last) * Vector3(1.0, 0.0, 1.0)).normalized(), 0.08).normalized()
	_last = at
	for index: int in _singers.size():
		var one: AudioStreamPlayer3D = _singers[index]
		var to: Vector3 = one.global_position - at
		if to.length() > 40.0 or to.dot(_way) < -LEFT_BEHIND:
			_move_ahead(one, at)
			to = one.global_position - at
		var sings: bool = to.length() > SHY_OF and now > 0.05
		_fade(one, SINGER_DB + linear_to_db(clampf(now, 0.01, 1.0)) if sings else SILENT_DB, delta)


## Another one, in the grass on one side of the way ahead.
func _move_ahead(one: AudioStreamPlayer3D, at: Vector3) -> void:
	var side: Vector3 = _way.cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0)
	one.global_position = at + _way * randf_range(AHEAD.x, AHEAD.y) + side * randf_range(ASIDE.x, ASIDE.y) + Vector3.DOWN * 0.4
	one.volume_db = SILENT_DB


func _fade(player: Node, wanted: float, delta: float) -> void:
	var now: float = float(player.get(&"volume_db"))
	now = move_toward(now, wanted, (DIES_DB if wanted < now else COMES_DB) * delta)
	player.set(&"volume_db", now)
	var is_heard: bool = now > SILENT_DB + 0.5
	if is_heard and not bool(player.get(&"playing")):
		player.call(&"play", randf() * 2.0)
	elif not is_heard and bool(player.get(&"playing")):
		player.call(&"stop")


func _own() -> Player:
	for player: Player in Graybox.players(get_tree()):
		if player.is_multiplayer_authority():
			return player
	return null
