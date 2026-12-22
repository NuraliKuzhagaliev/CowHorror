class_name ShopShelf
extends StaticBody3D
## The place on a shelf where one of the shop's goods lies (AzsShop): E takes one. The goods are
## shown as a row of their models, as many as still lie there; the host decides, AzsShop sends the counts.

## Host: a player pressed E here.
signal take_requested(player: Player)

## Distance between two shown goods, along the shelf (metres).
const GAP: float = 0.09

var good: int = 0
## How many lie here now (every peer, from AzsShop).
var count: int = 0

var _row: Node3D
var _models: Array[Node3D] = []


## A shelf place of `good` at `at` (in `parent`'s space), the row running along `along` (a unit vector), the box that E
## aims at of `size`.
static func build(parent: Node3D, of_good: int, at: Vector3, along: Vector3, size: Vector3, start_count: int) -> ShopShelf:
	var shelf: ShopShelf = ShopShelf.new()
	shelf.name = "Shelf%d" % of_good
	shelf.good = of_good
	shelf.count = start_count
	shelf.position = at
	parent.add_child(shelf)
	shelf._build(along, size, start_count)
	return shelf


func _build(along: Vector3, size: Vector3, slots: int) -> void:
	collision_layer = 1
	collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.name = "Shape"
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(size.x, size.y, size.z) if absf(along.x) > 0.5 else Vector3(size.z, size.y, size.x)
	shape.shape = box
	add_child(shape)
	var interactable: Interactable = Graybox.add_interactable(self, "PROMPT_TAKE")
	interactable.interacted.connect(func(player: Player) -> void: take_requested.emit(player))
	_row = Node3D.new()
	_row.name = "Row"
	add_child(_row)
	var data: ItemData = ShopGoods.data(good)
	# Two deep when there are many, so that a row of eight still fits on a shelf.
	var per_line: int = ceili(slots / 2.0) if slots > 4 else slots
	for index: int in slots:
		var model: Node3D = data.model.instantiate() as Node3D
		var line: int = index / per_line if per_line > 0 else 0
		var place: int = index % per_line if per_line > 0 else 0
		var across: Vector3 = Vector3.UP.cross(along).normalized()
		model.position = along * (place - (per_line - 1) / 2.0) * maxf(GAP, data.size.x + 0.02) + across * line * (data.size.z + 0.02)
		model.rotation.y = atan2(-along.z, along.x)
		model.position.y = data.model_height / 2.0 - size.y / 2.0
		_row.add_child(model)
		_models.append(model)
	show_count(count)


## Every peer: shows `left` of the goods.
func show_count(left: int) -> void:
	count = maxi(left, 0)
	for index: int in _models.size():
		_models[index].visible = index < count
