class_name LocustMesh
extends RefCounted
## One locust, a few triangles, drawn by numbers: it looks along -Z and is as long as a finger. UV2 tells the shader what
## is wing (x) and how far from the hinge (y).

const BODY: Color = Color(0.40, 0.33, 0.17)
const BELLY: Color = Color(0.52, 0.45, 0.26)
const WING: Color = Color(0.68, 0.62, 0.46)
const LEG: Color = Color(0.32, 0.24, 0.12)
const EYE: Color = Color(0.10, 0.07, 0.04)
const LONG: float = 0.036

static var _mesh: ArrayMesh


static func mesh() -> ArrayMesh:
	if _mesh == null:
		_mesh = _build()
	return _mesh


static func _build() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# The body: four-sided, thick at the chest, thin at the tail.
	var rings: Array = [[-LONG, 0.0035], [-LONG * 0.62, 0.0075], [0.0, 0.0065], [LONG, 0.0015]]
	for index: int in rings.size() - 1:
		var a: Array = rings[index]
		var b: Array = rings[index + 1]
		for side: int in 4:
			var from: float = PI / 4.0 + side * PI / 2.0
			var to: float = from + PI / 2.0
			var paint: Color = BELLY if side == 2 else (EYE if index == 0 and side != 0 else BODY)
			var p: Array[Vector3] = [
				Vector3(cos(from) * a[1], sin(from) * a[1], a[0]), Vector3(cos(to) * a[1], sin(to) * a[1], a[0]),
				Vector3(cos(to) * b[1], sin(to) * b[1], b[0]), Vector3(cos(from) * b[1], sin(from) * b[1], b[0]),
			]
			_quad(tool, p, paint, 0.0, [0.0, 0.0, 0.0, 0.0])
	for side: float in [-1.0, 1.0] as Array[float]:
		# A long fore wing and the broad pale one behind it.
		var hinge: Vector3 = Vector3(0.004 * side, 0.006, -LONG * 0.45)
		_quad(tool, [hinge, hinge + Vector3(0.040 * side, 0.002, 0.012), hinge + Vector3(0.036 * side, 0.002, 0.026), hinge + Vector3(0.0, 0.0, 0.014)],
			WING, 1.0, [0.0, 0.040, 0.036, 0.0])
		_quad(tool, [hinge + Vector3(0.0, 0.0, 0.012), hinge + Vector3(0.030 * side, 0.001, 0.024), hinge + Vector3(0.018 * side, 0.001, 0.050), hinge + Vector3(0.0, 0.0, 0.034)],
			WING * 0.86, 1.0, [0.0, 0.030, 0.018, 0.0])
		# The jumping leg: up to the knee, down behind.
		var hip: Vector3 = Vector3(0.006 * side, 0.0, 0.0)
		var knee: Vector3 = Vector3(0.013 * side, 0.014, 0.016)
		_quad(tool, [hip, knee, knee + Vector3(0.0, -0.004, 0.003), hip + Vector3(0.0, -0.005, 0.0)], LEG, 0.0, [0.0, 0.0, 0.0, 0.0])
		_quad(tool, [knee, knee + Vector3(0.004 * side, -0.024, 0.014), knee + Vector3(0.004 * side, -0.024, 0.017), knee + Vector3(0.0, -0.003, 0.004)], LEG, 0.0, [0.0, 0.0, 0.0, 0.0])
	return tool.commit()


static func _quad(tool: SurfaceTool, p: Array, paint: Color, wing: float, from_hinge: Array) -> void:
	var normal: Vector3 = ((p[1] as Vector3) - (p[0] as Vector3)).cross((p[2] as Vector3) - (p[0] as Vector3)).normalized()
	if wing > 0.0:
		normal = Vector3.UP
	for corner: int in [0, 1, 2, 0, 2, 3]:
		tool.set_color(paint)
		tool.set_normal(normal)
		tool.set_uv2(Vector2(wing, from_hinge[corner]))
		tool.add_vertex(p[corner])
