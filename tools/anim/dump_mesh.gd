extends SceneTree
# Prints coarse vertex slices of the bike and car meshes (model space of the glb).

func _verts(mi: MeshInstance3D) -> PackedVector3Array:
	var out: PackedVector3Array = PackedVector3Array()
	var mesh: Mesh = mi.mesh
	for s: int in mesh.get_surface_count():
		var arr: Array = mesh.surface_get_arrays(s)
		out.append_array(arr[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	return out

func _slice(label: String, v: PackedVector3Array, off: Vector3, axis: int, lo: float, hi: float) -> void:
	var mn: Vector3 = Vector3(1e9, 1e9, 1e9)
	var mx: Vector3 = Vector3(-1e9, -1e9, -1e9)
	var n: int = 0
	for p: Vector3 in v:
		var q: Vector3 = p + off
		if q[axis] >= lo and q[axis] <= hi:
			mn = mn.min(q); mx = mx.max(q); n += 1
	print(label, " n=", n, " min ", mn, " max ", mx)

func _init() -> void:
	var b: Node3D = (load("res://assets/models/vehicles/bicycle.glb") as PackedScene).instantiate()
	var body: MeshInstance3D = b.get_node("Body")
	var front: MeshInstance3D = b.get_node("Front")
	var bv: PackedVector3Array = _verts(body)
	var fv: PackedVector3Array = _verts(front)
	print("bike body verts ", bv.size(), " front verts ", fv.size())
	# slices along y for body, in z bands
	for z0: float in [-0.5, -0.3, -0.1, 0.1, 0.3, 0.5, 0.7]:
		_slice("body z[%.1f,%.1f]" % [z0, z0 + 0.2], bv, body.position, 2, z0, z0 + 0.2)
	for y0: float in [0.17, 0.35, 0.5, 0.7, 0.85]:
		_slice("body y[%.2f,%.2f]" % [y0, y0 + 0.15], bv, body.position, 1, y0, y0 + 0.15)
	for y0: float in [0.3, 0.5, 0.7, 0.85, 0.95]:
		_slice("front y[%.2f,%.2f]" % [y0, y0 + 0.1], fv, front.position, 1, y0, y0 + 0.1)
	# bottom bracket candidates: body vertices with y < 0.35 and |z| < 0.4
	var low: Array[String] = []
	for p: Vector3 in bv:
		if p.y < 0.30 and absf(p.x) < 0.2:
			low.append("(%.2f,%.2f,%.2f)" % [p.x, p.y, p.z])
	print("low body verts: ", " ".join(low.slice(0, 60)))
	var top: Array[String] = []
	for p: Vector3 in bv:
		if p.y > 0.86:
			top.append("(%.2f,%.2f,%.2f)" % [p.x, p.y, p.z])
	print("top body verts: ", " ".join(top.slice(0, 60)))
	var ftop: Array[String] = []
	for p: Vector3 in fv:
		var q: Vector3 = p + front.position
		if q.y > 0.93:
			ftop.append("(%.2f,%.2f,%.2f)" % [q.x, q.y, q.z])
	print("front top verts: ", " ".join(ftop.slice(0, 60)))
	var c: Node3D = (load("res://assets/models/vehicles/car.glb") as PackedScene).instantiate()
	var cb: MeshInstance3D = c.get_node("Body")
	var cv: PackedVector3Array = _verts(cb)
	print("car verts ", cv.size())
	for y0: float in [0.35, 0.5, 0.65, 0.8, 0.95, 1.1, 1.25]:
		_slice("car y[%.2f,%.2f]" % [y0, y0 + 0.15], cv, cb.position, 1, y0, y0 + 0.15)
	for z0: float in [-2.0, -1.5, -1.0, -0.5, 0.0, 0.5, 1.0, 1.5]:
		_slice("car z[%.1f,%.1f]" % [z0, z0 + 0.5], cv, cb.position, 2, z0, z0 + 0.5)
	# cabin: vertices with |x|<0.8 and y>0.6 and y<1.3: print distinct coarse boxes
	quit()
