class_name StepGrid
extends Resource
## What the ground of a map is made of, seen from above in cells (tools/make_ground_surfaces.py writes these): one mesh
## holds soil, stubble, grass and mud, and the physics does not tell which triangle a shoe is on.

## The corner of the first cell (x, z of the model), the size of a cell (metres), and how many of them.
@export var corner: Vector2 = Vector2.ZERO
@export var cell: float = 1.0
@export var wide: int = 0
@export var deep: int = 0
## One byte for each cell, row after row, zlib-packed.
@export var packed: PackedByteArray = PackedByteArray()

const NOTHING: int = 255

var _cells: PackedByteArray = PackedByteArray()


## The number of the kind of ground at a point of the model (StepSurface.GRID), or NOTHING.
func at(point: Vector3) -> int:
	if _cells.is_empty():
		_cells = packed.decompress(wide * deep, FileAccess.COMPRESSION_DEFLATE)
		if _cells.size() != wide * deep:
			push_error("StepGrid: %s does not unpack" % resource_path)
			_cells = PackedByteArray([NOTHING])
	var column: int = floori((point.x - corner.x) / cell)
	var row: int = floori((point.z - corner.y) / cell)
	if column < 0 or row < 0 or column >= wide or row >= deep or _cells.size() != wide * deep:
		return NOTHING
	return _cells[row * wide + column]
