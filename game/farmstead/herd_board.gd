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

## How a plate hangs when nobody touches it (radians).
const HANGS: StringName = &"hangs"

## Host: somebody has read it.
signal read(player: Player)

## Arman, who hangs in the basement (null: no such body).
var friend: ArmanRemains
var _cages: FarmCages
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


func _draw_nail(number: int, entry: Dictionary) -> void:
	var index: int = number - FIRST
	var cell: Vector2 = Vector2(SIZE.x / COLUMNS, SIZE.y / 2.0)
	var middle: Vector3 = Vector3((index % COLUMNS + 0.5) * cell.x - SIZE.x / 2.0, SIZE.y / 2.0 - (floori(index / float(COLUMNS)) + 0.5) * cell.y, SIZE.z / 2.0)
	var written: String = "%04d" % number
	FarmThings.written(_rows, written, middle + Vector3(0.0, 0.225, 0.006), Vector2(0.26, 0.085), CHALK)
	var nail: Vector3 = middle + Vector3(0.0, 0.145, 0.0)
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
