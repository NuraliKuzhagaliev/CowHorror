class_name TableCrawl
extends Node
## The tables of a map one can get under: whoever goes for one crouched goes down on hands and knees and in below the top.
## The artist marks each with `crawl_under_*`: the middle of the table on the floor, its scale half the table and the room
## under it. Nothing is decided here and nothing is sent: a body's own peer makes it low enough (Stance), every peer sees
## from the same marks that it crawls (FootstepEmitter), and whoever hunts looks under the top and not over it.
##   TableCrawl.create(level, model)        # in _ready(), on every peer

const MARKS: String = "crawl_under_*"
const RADIUS: float = 0.3
## On another floor (metres up or down).
const SAME_FLOOR: float = 0.35
## Going for a table one is low this far before its edge, and up again this far behind it (metres from the body's skin).
const BEFORE: float = 0.14
const BEHIND: float = 0.02
## How straight at the table one has to go (cosine).
const AT_IT: float = 0.45
## The body of a crawler is seen this far in: from there on it lies as low as the top wants it.
const SEEN_LOW: float = 0.1
## Under this much room the back is level, and as low as it gets at the second (metres).
const LOW_UNDER: Vector2 = Vector2(1.05, 0.55)

static var current: TableCrawl


class Table:
	extends RefCounted
	## From the world into the table's own space, its middle on the floor.
	var into: Transform3D
	var half: Vector2
	var room: float
	var middle: Vector3

	func _init(mark: Transform3D) -> void:
		var size: Vector3 = mark.basis.get_scale()
		into = Transform3D(mark.basis.orthonormalized(), mark.origin).affine_inverse()
		half = Vector2(size.x, size.z)
		room = size.y
		middle = mark.origin

	## How far outside the edge of the top a point is, over the floor (0 and less under it).
	func outside(feet: Vector3) -> float:
		if absf(feet.y - middle.y) > SAME_FLOOR:
			return INF
		var at: Vector3 = into * feet
		return maxf(absf(at.x) - half.x, absf(at.z) - half.y)


var tables: Array[Table] = []


static func create(level: Node, model: Node3D) -> TableCrawl:
	var made: TableCrawl = TableCrawl.new()
	made.name = "TableCrawl"
	for node: Node in model.find_children(MARKS, "Node3D", true, false):
		made.tables.append(Table.new((node as Node3D).global_transform))
	level.add_child(made)
	return made


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


## The table whose top is over the feet, or no further from them than `margin`; null for none.
static func table_at(feet: Vector3, margin: float = 0.0) -> Table:
	if current == null:
		return null
	for table: Table in current.tables:
		if table.outside(feet) <= margin:
			return table
	return null


## Whether a crouched body has to be lower still: it goes for a table (`wish`, the way it wants to go in the world), or is
## (`is_under`) not out again on the other side.
static func goes_under(feet: Vector3, wish: Vector3, is_under: bool) -> bool:
	var table: Table = table_at(feet, RADIUS + BEFORE)
	if table == null:
		return false
	if is_under and table.outside(feet) <= RADIUS + BEHIND:
		return true
	var to: Vector3 = (table.middle - feet) * Vector3(1.0, 0.0, 1.0)
	return wish.length() > 0.1 and wish.normalized().dot(_way_in(table, feet, to)) > AT_IT


## The shortest way under the top: a long table is not entered towards its middle.
static func _way_in(table: Table, feet: Vector3, otherwise: Vector3) -> Vector3:
	var at: Vector3 = table.into * feet
	var inner: Vector2 = table.half * 0.6
	var way: Vector3 = Vector3(clampf(at.x, -inner.x, inner.x) - at.x, 0.0, clampf(at.z, -inner.y, inner.y) - at.z)
	if way.length() < 0.05:
		way = table.into.basis * otherwise
	return (table.into.basis.inverse() * way).normalized()


## 0 to 1: how flat a crawling body makes itself here for others to see, 0 where no table is over it.
static func lowness(feet: Vector3) -> float:
	var table: Table = table_at(feet, SEEN_LOW)
	return clampf(inverse_lerp(LOW_UNDER.x, LOW_UNDER.y, table.room), 0.0, 1.0) if table != null else 0.0
