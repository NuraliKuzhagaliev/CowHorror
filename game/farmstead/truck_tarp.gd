class_name TruckTarp
extends MeshInstance3D
## The tarp over the farmer's truck. Pulled, it slides along the body to the tail, falls over the end of the bed and stays
## behind the truck in a heap (`pull`, 0 to 1). In the space of the truck: -Z its nose, y 0 the floor.

## The line of the truck under it: z and how high the cloth lies there.
const LINE: Array[Vector2] = [
	Vector2(-2.95, 1.16), Vector2(-1.35, 1.34), Vector2(-0.65, 2.16), Vector2(1.1, 2.16), Vector2(1.4, 1.32), Vector2(2.85, 1.24),
]
const HALF: float = 1.08
const FLARE: float = 1.35
const HEM: float = 0.22
const ROWS: int = 18
## Past the end of the bed it falls; on the floor the folds lie closer, each a little higher than the last.
const FOLD: float = 0.16
const HEAP: float = 0.34
const HEAP_BACK: float = 0.55
## The cloth hangs lower at its sides while it is dragged, and wrinkles.
const WRINKLE: float = 0.05

## How much of it is off (0 to 1).
var pull: float = -1.0


static func make(cloth: Material) -> TruckTarp:
	var tarp: TruckTarp = TruckTarp.new()
	tarp.name = "Tarp"
	tarp.material_override = cloth
	tarp.lay(0.0)
	return tarp


## Shows it with this share of it pulled off.
func lay(share: float) -> void:
	if is_equal_approx(share, pull):
		return
	pull = share
	var length: float = LINE[-1].x - LINE[0].x
	var rows: Array[PackedVector3Array] = []
	for index: int in ROWS:
		var along: float = float(index) / (ROWS - 1)
		rows.append(_row(LINE[0].x + along * length + share * (length + HEAP_BACK), along, share))
	mesh = _sheet(rows)


## Four points across the truck where the cloth has come to `z`.
func _row(z: float, along: float, share: float) -> PackedVector3Array:
	var end: float = LINE[-1].x
	var wave: float = sin(along * 37.0 + share * 9.0) * WRINKLE * minf(share * 6.0, 1.0)
	if z <= end:
		var top: float = _height(z) + wave
		return PackedVector3Array([Vector3(-FLARE, HEM, z), Vector3(-HALF, top, z), Vector3(HALF, top, z), Vector3(FLARE, HEM, z)])
	var over: float = z - end
	var drop: float = LINE[-1].y
	if over < drop:
		# Hanging over the tail.
		var y: float = maxf(drop - over, 0.05) + wave * 0.5
		var back: float = end + 0.08 + over * 0.12
		return PackedVector3Array([Vector3(-FLARE, minf(HEM, y), back), Vector3(-HALF, y, back), Vector3(HALF, y, back), Vector3(FLARE, minf(HEM, y), back)])
	# In folds on the floor, one over the other.
	var folded: float = (over - drop) / FOLD
	var zig: float = absf(fposmod(folded, 2.0) - 1.0)
	var heaped: float = clampf((over - drop) / (end - LINE[0].x), 0.0, 1.0)
	var place: float = end + 0.18 + zig * HEAP_BACK * (1.0 - heaped * 0.5)
	var high: float = 0.03 + heaped * HEAP + absf(wave)
	return PackedVector3Array([
		Vector3(-FLARE * 0.92, 0.02, place), Vector3(-HALF * 0.8, high, place), Vector3(HALF * 0.8, high * 0.85, place), Vector3(FLARE * 0.92, 0.02, place),
	])


static func _height(z: float) -> float:
	for index: int in range(1, LINE.size()):
		if z <= LINE[index].x:
			return lerpf(LINE[index - 1].y, LINE[index].y, inverse_lerp(LINE[index - 1].x, LINE[index].x, z))
	return LINE[-1].y


static func _sheet(rows: Array[PackedVector3Array]) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for index: int in rows.size() - 1:
		var v: Vector2 = Vector2(index, index + 1) / float(rows.size() - 1) * (LINE[-1].x - LINE[0].x)
		for side: int in 3:
			_quad(tool, [rows[index][side], rows[index][side + 1], rows[index + 1][side + 1], rows[index + 1][side]], v, side)
	_quad(tool, [rows[0][3], rows[0][2], rows[0][1], rows[0][0]], Vector2(0.0, 0.8), 0)
	var last: PackedVector3Array = rows[rows.size() - 1]
	_quad(tool, [last[0], last[1], last[2], last[3]], Vector2(0.0, 0.8), 0)
	tool.generate_normals()
	return tool.commit()


## The pattern goes with the cloth, not with the place it has come to.
static func _quad(tool: SurfaceTool, corners: Array[Vector3], along: Vector2, side: int) -> void:
	var across: Array[float] = [side * 1.1, side * 1.1 + 1.1]
	var marks: Array[Vector2] = [Vector2(along.x, across[0]), Vector2(along.x, across[1]), Vector2(along.y, across[1]), Vector2(along.y, across[0])]
	for corner: int in [0, 1, 2, 0, 2, 3]:
		tool.set_uv(marks[corner])
		tool.add_vertex(corners[corner])
