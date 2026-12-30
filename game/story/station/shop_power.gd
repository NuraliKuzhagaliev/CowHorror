class_name ShopPower
extends Node
## The current of the station's shop: its lamps, its neon, the lit fridges and the four compressors behind them. CashierScare
## cuts it, gives it back, and puts the hall out row by row when they have gone. Every peer for itself.

## Everything that shines in here and right outside (model coordinates); what hangs further off is not the shop's.
const REACH: AABB = AABB(Vector3(1566.0, 9.0, -108.5), Vector3(20.0, 6.0, 25.5))
## Stays on: the bulb of the toilet, which is a scene of its own (ToiletScare).
const SPARED: String = "light_d_azs_wc_flicker"
## What glows without being a lamp.
const GLOWS: Array[String] = [
	"azs_neon_24_hours", "azs_neon_atm", "azs_neon_cigarettes", "azs_neon_coffee", "azs_neon_cold_beer_flicker", "azs_neon_cold_drinks",
	"azs_neon_open", "azs_neon_snacks", "azs_neon_welcome_flicker", "azs_neon_tubes", "azs_fridge_lights",
]
## The lamps of the hall, the fridges' row first; the last is the one over the window he stands at.
const ROWS: Array[Array] = [["light_u_azs_06", "light_u_azs_07"], ["light_u_azs_05", "light_u_azs_08"], ["light_u_azs_04"]]
## The artist's glass is drawn in dots, a man behind it is lost in them from afar: while he stands there it is as clean as air.
const GLASS: String = "azs_shop_glass"
## The lamp behind him alone has to light all one sees of the hall.
const LAST_LAMP: float = 3.0
## The compressors, from the left to the right as one looks at them.
const COMPRESSORS: PackedVector3Array = [
	Vector3(1574.3, 9.6, -106.6), Vector3(1575.9, 9.6, -106.4), Vector3(1577.6, 9.6, -106.1), Vector3(1579.2, 9.6, -105.8),
]
const HUM: String = "fridge_hum_%d"
const STOP: String = "fridge_stop_%d"
const HUM_REACH: float = 18.0
const HUM_NEAR: float = 4.0
## A stop begins with a moment of its own hum: the loop is drawn out under it so fast (seconds).
const CROSS: float = 0.03

## Without its lamps so much of the night comes in through the glass.
const NIGHT_LEFT: float = 0.16
const HALL: Vector3 = Vector3(1577.0, 10.5, -102.5)

var is_on: bool = true

var _station: Node3D
var _lamps: Array[Light3D] = []
var _was_visible: Dictionary[Node3D, bool] = {}
var _full: Dictionary[Light3D, float] = {}
var _glows: Array[Node3D] = []
var _rows: Array[Array] = []
var _hums: Array[AudioStreamPlayer3D] = []
var _pane: MeshInstance3D


static func create(station: Node3D) -> ShopPower:
	var made: ShopPower = ShopPower.new()
	made.name = "ShopPower"
	made._station = station
	station.add_child(made)
	return made


func _ready() -> void:
	for node: Node in _station.find_children("*", "Light3D", true, false):
		var lamp: Light3D = node as Light3D
		if REACH.has_point(_station.to_local(lamp.global_position)) and lamp.get_parent().name != SPARED:
			_lamps.append(lamp)
			_full[lamp] = lamp.light_energy
	for called: String in GLOWS:
		var glow: Node3D = _station.find_child(called, true, false) as Node3D
		if glow != null:
			_glows.append(glow)
	for row: Array in ROWS:
		var lamps: Array = []
		for called: String in row:
			var anchor: Node = _station.find_child(called, true, false)
			if anchor != null and anchor.has_node(^"Light"):
				lamps.append(anchor.get_node(^"Light"))
		_rows.append(lamps)
	for index: int in COMPRESSORS.size():
		var hum: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		hum.name = "Compressor%d" % index
		hum.stream = ScareSounds.loop(HUM % index)
		hum.pitch_scale = ScareSounds.loop_pitch(HUM % index)
		hum.volume_db = ScareSounds.loop_db(HUM % index)
		hum.unit_size = HUM_NEAR
		hum.max_distance = HUM_REACH
		hum.bus = AudioMix.HUM
		hum.autoplay = true
		add_child(hum)
		hum.global_position = compressor_place(index)
		_hums.append(hum)
	_pane = _station.find_child(GLASS, true, false) as MeshInstance3D


func compressor_place(index: int) -> Vector3:
	return _station.to_global(COMPRESSORS[index])


## One compressor gives up; the others go on.
func stop_compressor(index: int, kit: ScareKit) -> void:
	kit.hit(STOP % index, compressor_place(index), 4.0, HUM_REACH * 2.0)
	var hum: AudioStreamPlayer3D = _hums[index]
	var tween: Tween = hum.create_tween()
	tween.tween_property(hum, "volume_db", -60.0, CROSS)
	tween.tween_callback(hum.stop)


func running() -> int:
	return _hums.filter(func(hum: AudioStreamPlayer3D) -> bool: return hum.playing).size()


## All of it, at once. The sign outside stays.
func cut() -> void:
	if not is_on:
		return
	is_on = false
	_was_visible.clear()
	for lamp: Light3D in _lamps:
		if is_instance_valid(lamp):
			_was_visible[lamp] = lamp.visible
			lamp.visible = false
	for glow: Node3D in _glows:
		_was_visible[glow] = glow.visible
		glow.visible = false
	_stop_hums()
	_let_night_in(NIGHT_LEFT)


## While it is cut: so much of the night comes in, and no more.
func dim(part: float) -> void:
	if not is_on:
		_let_night_in(part)


func _exit_tree() -> void:
	_let_night_in(1.0)


func _let_night_in(part: float) -> void:
	if is_instance_valid(RoomLight.current) and _station.is_inside_tree():
		RoomLight.current.darken(_station.to_global(HALL), part)


## Everything as it was; `seconds` long for eyes that want no blow of light (0: at once).
func give_back(seconds: float = 0.0) -> void:
	if not is_on:
		is_on = true
		for thing: Node3D in _was_visible:
			if is_instance_valid(thing):
				thing.visible = _was_visible[thing]
		_was_visible.clear()
		_let_night_in(1.0)
		if seconds > 0.0:
			for lamp: Light3D in _lamps:
				if is_instance_valid(lamp) and not lamp is LampFlicker:
					lamp.light_energy = 0.0
					lamp.create_tween().tween_property(lamp, "light_energy", _full[lamp], seconds)
	for index: int in _hums.size():
		if not _hums[index].playing:
			_hums[index].volume_db = ScareSounds.loop_db(HUM % index)
			_hums[index].play()


func _stop_hums() -> void:
	for hum: AudioStreamPlayer3D in _hums:
		hum.stop()


## The lamps of one row go out: with the first all that shines in colours, with the second the roof over the pumps.
func row_out(index: int) -> void:
	if index == 1:
		if _pane != null:
			_pane.visible = false
		for lamp: Light3D in _rows[_rows.size() - 1]:
			lamp.light_energy = _full[lamp] * LAST_LAMP
		var hall: Array = []
		for row: Array in _rows:
			hall.append_array(row)
		for lamp: Light3D in _lamps:
			if is_instance_valid(lamp) and not hall.has(lamp):
				lamp.visible = false
	if index == _rows.size() - 1 and _pane != null:
		_pane.visible = true
	if index == 0:
		for glow: Node3D in _glows:
			glow.visible = false
		_stop_hums()
	for lamp: Light3D in _rows[index]:
		lamp.visible = false
	_let_night_in(lerpf(1.0, NIGHT_LEFT, float(index + 1) / _rows.size()))


func row_place(index: int) -> Vector3:
	return (_rows[index][0] as Light3D).global_position if not _rows[index].is_empty() else compressor_place(0)
