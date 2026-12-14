extends SceneTree

func _init() -> void:
	for who: String in ["timur", "kira"]:
		var m: Node3D = (load("res://assets/models/characters/%s.glb" % who) as PackedScene).instantiate()
		var mi: MeshInstance3D = m.find_children("Body", "MeshInstance3D", true, false)[0]
		var arr: Array = mi.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		print(who, " verts ", v.size(), " bones/vert ", bones.size() / v.size())
		for band: Array in [[0.0, 0.03], [0.03, 0.08], [0.08, 0.14], [0.14, 0.25]]:
			var mn: Vector3 = Vector3(1e9, 1e9, 1e9); var mx: Vector3 = -mn
			for p: Vector3 in v:
				if p.y >= band[0] and p.y < band[1] and p.x > 0:
					mn = mn.min(p); mx = mx.max(p)
			print("  foot band ", band, " min ", mn, " max ", mx)
		# right hand: lowest vertices with x>0.2
		var lo: float = 1e9; var hz: Vector3
		for p: Vector3 in v:
			if p.x > 0.2 and p.y < lo and p.y > 0.4:
				lo = p.y; hz = p
		print("  lowest right-arm vertex ", hz)
		var wmn: Vector3 = Vector3(1e9, 1e9, 1e9); var wmx: Vector3 = -wmn
		for p: Vector3 in v:
			if p.x > 0.2 and p.y < lo + 0.12 and p.y > 0.4:
				wmn = wmn.min(p); wmx = wmx.max(p)
		print("  hand region min ", wmn, " max ", wmx)
		# torso depth: z extents at y in [1.2,1.3]
		var tmn: float = 1e9; var tmx: float = -1e9
		for p: Vector3 in v:
			if p.y > 1.15 and p.y < 1.3 and absf(p.x) < 0.15:
				tmn = minf(tmn, p.z); tmx = maxf(tmx, p.z)
		print("  chest z range ", tmn, " ", tmx)
	quit()
