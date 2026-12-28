class_name HayHeap
extends MeshInstance3D
## A heap of loose hay to lie under: whoever hides there has their head at its mouth and looks out from under the straw.
## In the space of the hiding place: -Z is the way out, the head lies at the origin and the body behind it (+Z). It is soft:
## it stops nobody.

## The heap from its mouth to its end: z, half its width, its height.
const RINGS: Array[Vector3] = [
	Vector3(-0.16, 0.50, 0.44), Vector3(0.05, 0.60, 0.58), Vector3(0.45, 0.70, 0.66), Vector3(0.95, 0.68, 0.60),
	Vector3(1.45, 0.58, 0.52), Vector3(1.85, 0.40, 0.34), Vector3(2.08, 0.12, 0.05),
]
const SIDES: int = 8
const LUMPS: float = 0.06
## Straw that hangs over the mouth and lies about: how much of it, how long, how wide.
const STRAWS: int = 46
const STRAW_LENGTH: Vector2 = Vector2(0.14, 0.34)
const STRAW_WIDTH: float = 0.012
const UV_METRES: float = 1.0


static func make(hay: Material, seed_value: int) -> HayHeap:
	var heap: HayHeap = HayHeap.new()
	heap.name = "Heap"
	heap._build(seed_value)
	heap.material_override = PsxMaterial.two_sided(hay as ShaderMaterial) if hay is ShaderMaterial else hay
	return heap


func _build(seed_value: int) -> void:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = seed_value
	var rows: Array[PackedVector3Array] = []
	for ring: Vector3 in RINGS:
		var row: PackedVector3Array = PackedVector3Array()
		for step: int in SIDES + 1:
			var angle: float = PI * step / SIDES
			var lump: float = 1.0 + dice.randf_range(-LUMPS, LUMPS) * 1.6
			var on_ground: bool = step == 0 or step == SIDES
			row.append(Vector3(-cos(angle) * ring.y * lump, 0.0 if on_ground else sin(angle) * ring.z * lump, ring.x + dice.randf_range(-LUMPS, LUMPS)))
		rows.append(row)
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for index: int in rows.size() - 1:
		for step: int in SIDES:
			_quad(tool, rows[index][step], rows[index][step + 1], rows[index + 1][step + 1], rows[index + 1][step])
	for straw: int in STRAWS:
		_straw(tool, dice, straw % 2 == 0)
	tool.generate_normals()
	mesh = tool.commit()


## A single stalk: half of them hang over the mouth, the rest lie round the heap.
func _straw(tool: SurfaceTool, dice: RandomNumberGenerator, hangs: bool) -> void:
	var length: float = dice.randf_range(STRAW_LENGTH.x, STRAW_LENGTH.y)
	var from: Vector3
	var way: Vector3
	if hangs:
		var angle: float = dice.randf_range(0.25, PI - 0.25)
		from = Vector3(-cos(angle) * RINGS[0].y, sin(angle) * RINGS[0].z + 0.03, RINGS[0].x + 0.04)
		way = Vector3(dice.randf_range(-0.6, 0.6), dice.randf_range(-0.9, 0.1), -1.0).normalized()
		length *= 0.6
	else:
		var side: float = -1.0 if dice.randf() < 0.5 else 1.0
		from = Vector3(side * dice.randf_range(0.5, 0.95), 0.012, dice.randf_range(-0.35, 2.1))
		way = Vector3(dice.randf_range(-1.0, 1.0), dice.randf_range(0.0, 0.12), dice.randf_range(-1.0, 1.0)).normalized()
	var across: Vector3 = way.cross(Vector3.UP).normalized() * STRAW_WIDTH
	_quad(tool, from - across, from + across, from + way * length + across * 0.4, from + way * length - across * 0.4)


static func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for corner: Vector3 in [a, b, c, a, c, d]:
		tool.set_uv(Vector2(corner.x + corner.y, corner.z - corner.y * 0.3) / UV_METRES)
		tool.add_vertex(corner)
