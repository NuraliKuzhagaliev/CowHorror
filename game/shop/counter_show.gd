class_name CounterShow
extends Node3D
## What is seen of a sale (AzsShop keeps the book): when somebody stands at the till with unpaid things, the team's goods
## are laid out on the counter one by one; paid, the cashier draws them over with a beep each, a note goes to him, the
## drawer springs open and shuts, and they are packed again. Every peer works it out from the book and from who stands
## there, so nothing of it is sent, and nobody is held up by it. In the model's own coordinates (as AzsShop).

## The first thing's place on the counter; the rest follow along it, away from the bell, in rows.
const FIRST: Vector3 = Vector3(1581.60, 10.18, -100.72)
const STEP: float = 0.155
const ROW: int = 6
const ROW_STEP: float = 0.15
const LAY_EVERY: float = 0.13
const LAY_SECONDS: float = 0.16
const DROP: float = 0.14
## Drawn over to him: how far, and how long each takes at most; all of them no longer than MOST_SECONDS.
const OVER: float = 0.17
const BEEP_EVERY: float = 0.3
const MOST_SECONDS: float = 2.4
const NOTE_SECONDS: float = 0.45
const DRAWER_SECONDS: float = 0.16
const DRAWER_OPEN: float = 0.75
const NOTE: Vector2 = Vector2(0.135, 0.065)
const NOTE_COLOUR: Color = Color(0.46, 0.56, 0.42)
const BEEP_HZ: float = 1480.0
const BEEP_SECONDS: float = 0.09

var shop: AzsShop

var _laid: Array[Node3D] = []
var _goods: PackedInt32Array = PackedInt32Array()
var _lay_in: float = 0.0
var _is_ringing: bool = false

static var _beep: AudioStreamWAV


static func create(for_shop: AzsShop) -> CounterShow:
	var show: CounterShow = CounterShow.new()
	show.name = "CounterShow"
	show.shop = for_shop
	for_shop.add_child(show)
	return show


## Every peer, when the whole bill has just been paid: `counts` is what was on it (ShopGoods.ALL order).
func ring_up(counts: PackedInt32Array) -> void:
	_lay_out(_list(counts), true)
	if _laid.is_empty() or _is_ringing:
		return
	_is_ringing = true
	var every: float = minf(BEEP_EVERY, MOST_SECONDS / _laid.size())
	var tween: Tween = create_tween()
	var over: Vector3 = _along(Vector3.RIGHT) * OVER
	for piece: Node3D in _laid:
		tween.tween_property(piece, "position", piece.position + over + Vector3.UP * 0.05, every * 0.5)
		tween.tween_callback(_beep_at.bind(piece.global_position))
		tween.tween_property(piece, "position", piece.position + over, every * 0.5)
	tween.tween_callback(_pay_a_note)
	tween.tween_interval(NOTE_SECONDS)
	tween.tween_callback(_hear.bind("till_drawer", -2.0))
	tween.tween_method(_pull_drawer, 0.0, 1.0, DRAWER_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_interval(DRAWER_OPEN)
	tween.tween_callback(_hear.bind("till_shut", -3.0))
	tween.tween_method(_pull_drawer, 1.0, 0.0, DRAWER_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		_is_ringing = false
		_clear()
		_hear("body_cloth", -10.0))


## How long a sale of so many things is seen (seconds).
static func seconds_for(things: int) -> float:
	return minf(BEEP_EVERY * things, MOST_SECONDS) + NOTE_SECONDS + DRAWER_SECONDS * 2.0 + DRAWER_OPEN


func _process(delta: float) -> void:
	var customers: Array[Player] = _at_the_counter()
	for player: Player in customers:
		# What lies on the counter is not in the hand as well.
		var held: WorldItem = player.inventory.held_item()
		if held != null and _goods.has(ShopGoods.good_of(held.data)):
			player.animator.lay_by()
	if _is_ringing:
		return
	if customers.is_empty() or not shop.is_till_open or shop.ledger.bill() <= 0:
		if not _laid.is_empty():
			_clear()
			_hear("body_cloth", -12.0)
		return
	var wanted: PackedInt32Array = _list(shop.ledger.unpaid())
	if wanted == _goods:
		return
	_lay_in -= delta
	if _lay_in > 0.0:
		return
	_lay_in = LAY_EVERY
	# One more, or, when something was given back, the whole lot anew.
	if wanted.size() > _goods.size() and wanted.slice(0, _goods.size()) == _goods:
		_lay_out(wanted.slice(0, _goods.size() + 1), false)
	else:
		_lay_out(wanted, true)


func _at_the_counter() -> Array[Player]:
	return Graybox.players(get_tree()).filter(func(player: Player) -> bool:
		return not player.is_dead and player.vehicle == null and shop.is_at_counter(player.global_position))


## A good for each thing on the bill, in the order of the menu.
static func _list(counts: PackedInt32Array) -> PackedInt32Array:
	var goods: PackedInt32Array = PackedInt32Array()
	for slot: int in counts.size():
		for _one: int in counts[slot]:
			goods.append(ShopGoods.ALL[slot])
	return goods


func _lay_out(goods: PackedInt32Array, at_once: bool) -> void:
	var is_more: bool = goods.size() > _goods.size() and goods.slice(0, _goods.size()) == _goods
	if not is_more:
		if goods == _goods:
			return
		_clear()
	for index: int in range(_laid.size(), goods.size()):
		var data: ItemData = ShopGoods.data(goods[index])
		var piece: Node3D = PsxMaterial.spawn(data.model)
		piece.name = "Laid%d" % index
		add_child(piece)
		var place: Vector3 = _place(index) + Vector3.UP * data.size.y / 2.0
		piece.transform = Transform3D(Basis(Vector3.UP, YardProps.SHOP_YAW - PI / 2.0), place)
		_laid.append(piece)
		if at_once:
			continue
		piece.position.y += DROP
		var tween: Tween = piece.create_tween()
		tween.tween_property(piece, "position:y", place.y, LAY_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_callback(_hear.bind("goods_down", -6.0))
	_goods = goods


func _place(index: int) -> Vector3:
	return FIRST + _along(Vector3.BACK) * STEP * (index % ROW) + _along(Vector3.RIGHT) * ROW_STEP * floorf(float(index) / ROW)


## Along the counter (BACK: towards the door) or across it (RIGHT: to the cashier), in the model's coordinates.
static func _along(way: Vector3) -> Vector3:
	return YardProps.shop_frame().basis * way


func _clear() -> void:
	for piece: Node3D in _laid:
		piece.queue_free()
	_laid.clear()
	_goods = PackedInt32Array()


## One note over the counter to the till.
func _pay_a_note() -> void:
	_hear("banknote", -3.0)
	var note: MeshInstance3D = MeshInstance3D.new()
	var paper: PlaneMesh = PlaneMesh.new()
	paper.size = NOTE
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = NOTE_COLOUR
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paper.material = paint
	note.mesh = paper
	add_child(note)
	var from: Vector3 = FIRST + _along(Vector3.BACK) * 0.35 - _along(Vector3.RIGHT) * 0.12 + Vector3.UP * 0.14
	note.position = from
	note.rotation = Vector3(0.25, YardProps.SHOP_YAW + 0.4, 0.0)
	var tween: Tween = note.create_tween()
	tween.tween_property(note, "position", from + _along(Vector3.RIGHT) * 0.62 + Vector3.UP * 0.05, NOTE_SECONDS).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(note.queue_free)


func _pull_drawer(share: float) -> void:
	if is_instance_valid(shop.cashier):
		shop.cashier.pull_drawer(share)


func _hear(sound: String, volume_db: float) -> void:
	WorldSfx.play_at(self, sound, to_global(FIRST), volume_db, 1.0, 14.0)


## The scanner of an old till: one plain tone.
func _beep_at(at: Vector3) -> void:
	if _beep == null:
		_beep = _make_beep()
	var speaker: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	speaker.stream = _beep
	speaker.volume_db = -14.0
	speaker.max_distance = 14.0
	speaker.bus = Settings.BUS_SFX
	speaker.finished.connect(speaker.queue_free)
	add_child(speaker)
	speaker.global_position = at
	speaker.play()


static func _make_beep() -> AudioStreamWAV:
	var rate: int = 22050
	var count: int = int(rate * BEEP_SECONDS)
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	for index: int in count:
		var time: float = float(index) / rate
		var edge: float = minf(1.0, minf(time, BEEP_SECONDS - time) / 0.004)
		var wave: float = sin(TAU * BEEP_HZ * time) + 0.25 * sin(TAU * BEEP_HZ * 3.0 * time)
		data.encode_s16(index * 2, int(wave * edge * 14000.0))
	var made: AudioStreamWAV = AudioStreamWAV.new()
	made.format = AudioStreamWAV.FORMAT_16_BITS
	made.mix_rate = rate
	made.data = data
	return made
