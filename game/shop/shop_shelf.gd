class_name ShopShelf
extends StaticBody3D
## The box one of the shop's goods stands in (AzsShop): E takes one, and one is gone from the box. The box and what is in
## it are the artist's (`item_box_azs_*` with its `pickup_azs_*_NN`); the host decides, AzsShop sends the book.

## Host: a player pressed E here.
signal take_requested(player: Player)

const BOX: String = "item_box_azs_%s"
const PIECE: String = "pickup_azs_%s_"
## So far round the box and its goods E still finds them (metres).
const ROOM: float = 0.015

var good: int = 0

## What is in the box, one mesh for each piece of the stock.
var _pieces: Array[MeshInstance3D] = []


## The box of `of_good` under `station` (the map's node); `kind` is the artist's word for the good. Null when the map has none.
static func build(station: Node3D, parent: Node3D, of_good: int, kind: String) -> ShopShelf:
	var box: MeshInstance3D = station.find_child(BOX % kind, true, false) as MeshInstance3D
	if box == null:
		push_error("ShopShelf: no '%s' in the map" % (BOX % kind))
		return null
	var shelf: ShopShelf = ShopShelf.new()
	shelf.name = "Shelf%d" % of_good
	shelf.good = of_good
	parent.add_child(shelf)
	shelf._take_pieces(box, kind)
	return shelf


func _take_pieces(box: MeshInstance3D, kind: String) -> void:
	collision_layer = 1
	collision_mask = 0
	for node: Node in box.find_children(PIECE % kind + "*", "MeshInstance3D", true, false):
		# A piece has parts of its own (a cap, a label): they go with it.
		if String(node.name).trim_prefix(PIECE % kind).is_valid_int():
			_pieces.append(node as MeshInstance3D)
	_pieces.sort_custom(func(a: MeshInstance3D, b: MeshInstance3D) -> bool: return String(a.name) < String(b.name))
	# Turned as the shop is, so that the body lies close round the box.
	var frame: Transform3D = Transform3D(Basis(Vector3.UP, YardProps.SHOP_YAW), Vector3.ZERO)
	var to_model: Transform3D = (get_parent() as Node3D).global_transform.affine_inverse()
	var around: AABB = _box_of(box, frame.affine_inverse() * to_model)
	for piece: MeshInstance3D in _pieces:
		around = around.merge(_box_of(piece, frame.affine_inverse() * to_model))
	transform = Transform3D(frame.basis, frame * around.get_center())
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.name = "Shape"
	var solid: BoxShape3D = BoxShape3D.new()
	solid.size = around.size + Vector3.ONE * ROOM * 2.0
	shape.shape = solid
	add_child(shape)
	var interactable: Interactable = Graybox.add_interactable(self, "PROMPT_TAKE")
	interactable.hand = &"take"
	interactable.interacted.connect(func(player: Player) -> void: take_requested.emit(player))
	for piece: MeshInstance3D in _pieces:
		# Ours holds the whole box; a piece that is gone must hold nothing.
		for body: Node in piece.find_children("*", "StaticBody3D", true, false):
			body.queue_free()
		piece.reparent(self)


static func _box_of(mesh: MeshInstance3D, into: Transform3D) -> AABB:
	var at: Transform3D = into * mesh.global_transform
	var faces: PackedVector3Array = mesh.mesh.get_faces()
	var around: AABB = AABB(at * faces[0], Vector3.ZERO)
	for corner: Vector3 in faces:
		around = around.expand(at * corner)
	return around


## How many pieces the artist put in.
func stock() -> int:
	return _pieces.size()


func piece(index: int) -> MeshInstance3D:
	return _pieces[index]


## The piece in the box that somebody looks at: the nearest to the line of their eyes, or -1 when it is empty.
func piece_looked_at(eyes: Transform3D) -> int:
	var best: int = -1
	var best_off: float = INF
	for index: int in _pieces.size():
		if not _pieces[index].visible:
			continue
		var to: Vector3 = MeshCut.middle(_pieces[index]) - eyes.origin
		var off: float = to.cross(-eyes.basis.z.normalized()).length()
		if off < best_off:
			best_off = off
			best = index
	return best


## Every peer: whether this piece is in the box.
func show_piece(index: int, is_here: bool) -> void:
	if index < _pieces.size():
		_pieces[index].visible = is_here
