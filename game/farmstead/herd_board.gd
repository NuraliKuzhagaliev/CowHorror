class_name HerdBoard
extends StaticBody3D
## The farmer's board on the wall of the barn, across from the first cage: fourteen nails, fourteen numbers. They were his
## cows. Now some have names of people, struck out in chalk, and each of the players has one: when he has put a tag on
## somebody it is gone from its nail, and a stroke of chalk stands for every time he had to lock them up. The nail of 0417,
## the cow of the newspaper, is torn out. Every peer draws it from `FarmCages`.

const AT: Vector3 = Vector3(11.75, 1.72, -63.6)
const SIZE: Vector3 = Vector3(2.5, 1.25, 0.05)
const PLANKS: int = 4
## Of the same boards as this chest in the barn.
const WOOD_LIKE: String = "openable_barn_box*"
const DARKER: Color = Color(0.42, 0.38, 0.35)
const COLUMNS: int = 7
const FIRST: int = 404
const LAST: int = 417
const WOOD: Color = Color(0.2, 0.145, 0.095)
const CHALK: Color = Color(0.74, 0.73, 0.68)
const IRON: Color = Color(0.12, 0.1, 0.09)
const SPLINTERS: Color = Color(0.45, 0.33, 0.2)
const TAG: Vector3 = Vector3(0.12, 0.13, 0.008)
## Those before them. All of them are dead.
const GONE: Dictionary[int, String] = {404: "FST_NAME_VET", 405: "FST_NAME_POST", 406: "FST_NAME_ASEL", 407: "FST_NAME_NONE"}
const ARMAN: int = 412
const LOOK_EVERY: float = 0.5
## He makes the stroke after he has shut the cage (seconds).
const STROKE_AFTER: float = 2.2
## How the lost things of a player hang on their nail (`LostThings`): item -> which way of its own (x, y, z) is up. What is
## not here is heavy and stands on the floor under the board.
const HANGS_BY: Dictionary[String, Vector3] = {"pickup_keys": Vector3.BACK, "pickup_belt": Vector3.RIGHT, "wrench": Vector3.BACK}
## Where something hangs already the next thing hangs beside it, tried in such steps.
const HANG_EVERY: float = 0.03
## So much of its half length is over the nail, and so far it hangs from the boards.
const OVER_THE_NAIL: float = 0.92
const OFF_THE_WOOD: float = 0.035
## The heavy ones stand so far from the wall; a wheel stands on its tread and leans on it (radians).
const BEFORE_THE_WALL: float = 0.34
const LEANS: float = 0.16
const STAND_EVERY: float = 0.2
const FLOOR_BELOW: float = 2.6

## The bulb of the barn over it, and the cages opposite: what hangs here glints faintly in its light, so that a prisoner
## without a torch sees where the keys are.
const LAMP: String = "light_d_barn_flicker"
const CAGES: String = "farm_barn_cages*"
const LAMPLIGHT: float = 0.55
const LAMP_REACH: float = 9.0
## A bulb that hardly glows lights nothing.
const LAMP_BURNS: float = 0.2

## How a plate hangs when nobody touches it (radians).
const HANGS: StringName = &"hangs"

## Host: somebody has read it.
signal read(player: Player)

## Arman, who hangs in the basement (null: no such body).
var friend: ArmanRemains
var _cages: FarmCages
var _farm: Node3D
var _lamp: Light3D
var _wood: Material
var _drawn: String = ""
var _rows: Node3D
var _plates: Array[MeshInstance3D] = []
var _strokes: int = 0
var _look_in: float = 0.0


static func create(level: Node3D, farm: Node3D, cages: FarmCages) -> HerdBoard:
	var board: HerdBoard = HerdBoard.new()
	board.name = "HerdBoard"
	board._cages = cages
	board._farm = farm
	for bars: Node in farm.find_children(CAGES, "StaticBody3D", true, false):
		bars.add_to_group(ItemGlint.BARS)
	var chests: Array[Node] = farm.find_children(WOOD_LIKE, "MeshInstance3D", true, false)
	if not chests.is_empty():
		# Darker than the wall behind it, black with hands: the chalk stands out.
		board._wood = (chests[0] as MeshInstance3D).get_active_material(0).duplicate() as Material
		if board._wood is ShaderMaterial:
			(board._wood as ShaderMaterial).set_shader_parameter(&"albedo", DARKER)
	board.position = AT
	# Its face looks at the cages, to the north.
	board.rotation.y = PI
	level.add_child(board)
	return board


func _ready() -> void:
	collision_layer = VehicleParts.LAYER
	collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = SIZE + Vector3(0.0, 0.0, 0.05)
	shape.shape = box
	add_child(shape)
	for plank: int in PLANKS:
		var high: float = SIZE.y / PLANKS
		var wood: Color = WOOD.lightened(0.05 * (plank % 2)).darkened(0.08 * (plank % 3))
		var made: MeshInstance3D = FarmThings.box(self, Vector3(SIZE.x - 0.07 * (plank % 2), high * 0.96, SIZE.z), Vector3(0.02 * (plank % 3 - 1), (plank + 0.5) * high - SIZE.y / 2.0, 0.0), wood)
		made.rotation.z = 0.008 * (plank % 3 - 1)
		# Flat on the wall, and a torch held near would draw stripes of its own shadow over it.
		made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if _wood != null:
			made.material_override = _wood
	var use: Interactable = Graybox.add_interactable(self, "FST_PROMPT_BOARD")
	use.hand = &"take_light"
	# Only its two cleats light up under the eyes: over the whole board the light would hide what is written.
	var cleats: Node3D = Node3D.new()
	cleats.name = "Cleats"
	add_child(cleats)
	for side: float in [-1.0, 1.0]:
		FarmThings.box(cleats, Vector3(0.06, SIZE.y * 1.04, 0.03), Vector3(side * (SIZE.x / 2.0 + 0.02), 0.0, SIZE.z / 2.0), WOOD).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	use.shows = cleats
	use.interacted.connect(_on_read)
	_draw()


func _on_read(player: Player) -> void:
	if multiplayer.is_server():
		_apply_touched.rpc()
		read.emit(player)


## The plates knock on the wood under the hand.
@rpc("authority", "call_local", "reliable")
func _apply_touched() -> void:
	WorldSfx.play_at(self, "tag_tick", global_position, -4.0, 0.8)
	_swing_the_plates()


func _swing_the_plates() -> void:
	for plate: MeshInstance3D in _plates:
		if is_instance_valid(plate) and plate.is_inside_tree():
			var hangs: float = plate.get_meta(HANGS, 0.0)
			var swing: Tween = plate.create_tween()
			swing.tween_property(plate, ^"rotation:z", hangs + randf_range(0.12, 0.3), 0.1)
			swing.tween_property(plate, ^"rotation:z", hangs, 0.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_look_in -= delta
	if _look_in > 0.0:
		return
	_look_in = LOOK_EVERY
	_draw()


## The number of each nail; which players are in the game, who wears a tag and how often he got them.
func _draw() -> void:
	var entries: Dictionary[int, Dictionary] = entries_now()
	var now: String = str(entries)
	if now == _drawn:
		return
	var strokes: int = 0
	for number: int in entries:
		strokes += int(entries[number]["strokes"])
	if strokes > _strokes and _drawn != "":
		# He writes it down when he is done with the cage.
		get_tree().create_timer(STROKE_AFTER, false).timeout.connect(func() -> void: WorldSfx.play_at(self, "chalk_stroke", global_position, 2.0, 1.0, 22.0))
	_strokes = strokes
	_drawn = now
	if _rows != null:
		_rows.queue_free()
	_plates.clear()
	_rows = Node3D.new()
	_rows.name = "Rows"
	add_child(_rows)
	for number: int in entries:
		_draw_nail(number, entries[number])
	for part: Node in _rows.find_children("*", "GeometryInstance3D", true, false):
		(part as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Number -> what hangs on its nail: {"name": key or "", "gone": struck out, "tag": EarTag.Colour on the nail, "strokes": n}.
func entries_now() -> Dictionary[int, Dictionary]:
	var found: Dictionary[int, Dictionary] = {}
	for number: int in range(FIRST, LAST + 1):
		found[number] = {"name": "", "gone": false, "tag": EarTag.Colour.YELLOW, "strokes": 0}
	for number: int in GONE:
		found[number] = {"name": GONE[number], "gone": true, "tag": EarTag.Colour.RED, "strokes": 2}
	# His name stands there from the first; that it is struck out is seen by nobody before they know it.
	found[ARMAN] = {"name": FarmSack.ARMAN, "gone": friend != null and friend.was_seen, "tag": EarTag.Colour.YELLOW, "strokes": 0}
	found[LAST]["tag"] = EarTag.Colour.NONE
	if is_inside_tree():
		for node: Node in get_tree().get_nodes_in_group(&"players"):
			var player: Player = node as Player
			var peer: int = player.get_multiplayer_authority()
			var number: int = EarTag.number_of(player.character).to_int()
			var worn: EarTag.Colour = _cages.tag_of(peer)
			found[number] = {
				"name": PlayerRegistry.CHARACTERS[player.character], "gone": false,
				"tag": EarTag.Colour.NONE if worn != EarTag.Colour.NONE else EarTag.Colour.YELLOW, "strokes": _cages.strokes_of(peer),
			}
	return found


static func _cell() -> Vector2:
	return Vector2(SIZE.x / COLUMNS, SIZE.y / 2.0)


## The middle of what is written round a nail, on the face of the board (its own space).
static func _middle_of(number: int) -> Vector3:
	var index: int = number - FIRST
	return Vector3((index % COLUMNS + 0.5) * _cell().x - SIZE.x / 2.0, SIZE.y / 2.0 - (floori(index / float(COLUMNS)) + 0.5) * _cell().y, SIZE.z / 2.0)


static func _nail_of(number: int) -> Vector3:
	return _middle_of(number) + Vector3(0.0, 0.145, 0.0)


## Where a lost thing of whoever has this number is put (world): on their nail, or on the floor under it, beside what stands
## there already.
func place_for(number: int, called: String, item: ItemData, others: Array[WorldItem]) -> Transform3D:
	var nail: Vector3 = _nail_of(clampi(number, FIRST, LAST))
	if HANGS_BY.has(called):
		return global_transform * _hung_on(nail, item, HANGS_BY[called], others)
	return global_transform * _stood_under(nail.x, item, others)


func _hung_on(nail: Vector3, item: ItemData, up: Vector3, others: Array[WorldItem]) -> Transform3D:
	# The flat side on the wood, the end with the hole up.
	var turn: Basis = Basis(up.cross(Vector3.UP), up, Vector3.UP).inverse()
	var half: float = (item.size * up).length() / 2.0
	var wide: float = (item.size * up.cross(Vector3.UP)).length()
	var place: Vector3 = nail + Vector3(0.0, -half * OVER_THE_NAIL, OFF_THE_WOOD + item.size.y / 2.0)
	for step: int in 2 * ceili(_cell().x / HANG_EVERY):
		var aside: float = ceilf(step / 2.0) * HANG_EVERY * (1.0 if step % 2 == 0 else -1.0)
		var at: Vector3 = place + Vector3(aside, 0.0, 0.0)
		if others.all(func(other: WorldItem) -> bool: return _hangs_clear_of(other, at, wide)):
			return Transform3D(turn, at)
	return Transform3D(turn, place)


func _hangs_clear_of(other: WorldItem, at: Vector3, wide: float) -> bool:
	var there: Vector3 = to_local(other.global_position)
	var turned: Basis = global_basis.inverse() * other.global_basis
	var its: float = absf(turned.x.x) * other.data.size.x + absf(turned.y.x) * other.data.size.y + absf(turned.z.x) * other.data.size.z
	return absf(there.y - at.y) > _cell().y / 2.0 or absf(there.x - at.x) >= (its + wide) / 2.0


func _stood_under(x: float, item: ItemData, others: Array[WorldItem]) -> Transform3D:
	# A wheel stands on its tread.
	var is_round: bool = is_equal_approx(item.size.x, item.size.z)
	var high: float = item.size.x if is_round else item.size.y
	var turn: Basis = Basis(Vector3.RIGHT, PI / 2.0 - LEANS) if is_round else Basis.IDENTITY
	var best: Vector3 = Vector3(x, 0.0, BEFORE_THE_WALL)
	var best_gap: float = INF
	for step: int in range(-floori(SIZE.x / 2.0 / STAND_EVERY), floori(SIZE.x / 2.0 / STAND_EVERY) + 1):
		var at: Vector3 = Vector3(step * STAND_EVERY, 0.0, BEFORE_THE_WALL)
		if absf(at.x - x) < best_gap and _is_room_at(at.x, item.size.x, others):
			best_gap = absf(at.x - x)
			best = at
	var over: Vector3 = global_transform * best
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(over, over + Vector3.DOWN * FLOOR_BELOW, 1))
	var ground: float = (hit["position"] as Vector3).y if not hit.is_empty() else 0.0
	return Transform3D(turn, Vector3(best.x, to_local(Vector3(over.x, ground, over.z)).y + high / 2.0 + 0.004, best.z))


func _is_room_at(x: float, wide: float, others: Array[WorldItem]) -> bool:
	return others.all(func(other: WorldItem) -> bool:
		var there: Vector3 = to_local(other.global_position)
		return there.y > -SIZE.y or absf(there.x - x) > (other.data.size.x + wide) / 2.0 + 0.04)


## How well the bulb of the barn lights this point just now, 0 to 1. It flickers, and so does this.
func lamplight_on(at: Vector3) -> float:
	if _lamp == null:
		var anchor: Node = _farm.find_child(LAMP, true, false)
		_lamp = anchor.get_node_or_null(^"Light") as Light3D if anchor != null else null
	if _lamp == null or not _lamp.is_visible_in_tree() or _lamp.light_energy < LAMP_BURNS:
		return 0.0
	if _lamp.global_position.distance_to(at) > LAMP_REACH or not ItemGlint.reaches(_lamp, at):
		return 0.0
	return LAMPLIGHT


## Every peer: he has just hung something up: the plates knock on the wood, and in the still night that is heard far off.
func knock(reach: float) -> void:
	_swing_the_plates()
	WorldSfx.play_at(self, "tag_tick", global_position, 5.0, 0.75, reach)


func _draw_nail(number: int, entry: Dictionary) -> void:
	var index: int = number - FIRST
	var cell: Vector2 = _cell()
	var middle: Vector3 = _middle_of(number)
	var written: String = "%04d" % number
	FarmThings.written(_rows, written, middle + Vector3(0.0, 0.225, 0.006), Vector2(0.26, 0.085), CHALK)
	var nail: Vector3 = _nail_of(number)
	if number == LAST:
		_draw_torn(nail)
		return
	FarmThings.box(_rows, Vector3(0.014, 0.014, 0.05), nail + Vector3(0.0, 0.0, 0.02), IRON)
	var tag: EarTag.Colour = entry["tag"]
	if tag != EarTag.Colour.NONE:
		var plate: MeshInstance3D = FarmThings.box(_rows, TAG, nail + Vector3(0.0, -0.075, 0.016), EarTag.PLASTIC[tag].darkened(0.1))
		plate.rotation.z = sin(index * 2.3) * 0.12
		plate.set_meta(HANGS, plate.rotation.z)
		_plates.append(plate)
		FarmThings.written(plate, written, Vector3(0.0, -0.012, TAG.z * 0.5 + 0.001), Vector2(TAG.x, TAG.y * 0.5), EarTag.INK)
	if str(entry["name"]) == "":
		return
	var line: Vector3 = middle + Vector3(0.0, -0.09, 0.006)
	FarmThings.written(_rows, str(entry["name"]), line, Vector2(cell.x * 0.98, 0.07), CHALK).rotation.z = 0.03 * sin(index * 1.7)
	if bool(entry["gone"]):
		var struck: MeshInstance3D = FarmThings.box(_rows, Vector3(cell.x * 0.86, 0.013, 0.002), line + Vector3(0.0, 0.0, 0.002), CHALK)
		struck.rotation.z = 0.05 * sin(index * 2.9 + 1.0)
	for stroke: int in int(entry["strokes"]):
		var tally: MeshInstance3D = FarmThings.box(_rows, Vector3(0.012, 0.1, 0.002), middle + Vector3(-0.04 + 0.05 * stroke, -0.2, 0.006), CHALK)
		tally.rotation.z = -0.12 + 0.05 * stroke


## Here nothing hangs any more: a hole, splinters, the number scratched over.
func _draw_torn(nail: Vector3) -> void:
	FarmThings.box(_rows, Vector3(0.05, 0.075, 0.004), nail + Vector3(0.0, -0.02, 0.0), Color(0.03, 0.025, 0.02))
	for index: int in 5:
		var splinter: MeshInstance3D = FarmThings.box(_rows, Vector3(0.008, 0.11 - 0.014 * index, 0.012), nail + Vector3(-0.036 + 0.018 * index, -0.03 - 0.02 * (index % 2), 0.008), SPLINTERS)
		splinter.rotation = Vector3(0.25 * (index % 3 - 1), 0.0, 0.35 * (index - 2))
	for index: int in 3:
		var scratch: MeshInstance3D = FarmThings.box(_rows, Vector3(0.3, 0.008, 0.002), nail + Vector3(0.0, 0.07 + 0.022 * index, 0.008), SPLINTERS)
		scratch.rotation.z = 0.2 - 0.17 * index
