extends "res://tools/bench/bench.gd"
## What the import adds to the forms of the big maps (LODs, shadow meshes): size on the disk, loading, memory of the
## graphics card. Copies are written to out=FOLDER, nothing of the project is changed. The cost in frames: bench.gd strip=...

const MAPS: Dictionary[String, String] = {
	"steppe": "res://assets/steppe/models/env_steppe_loc03.glb", "farm": "res://assets/farm/models/env_farm.glb",
	"town": "res://assets/riverside/models/env_riverside_seg01.glb", "station": "res://assets/riverside/models/env_riverside_seg02.glb",
}
const KINDS: Dictionary[String, String] = {"as_imported": "", "no_lods": "lods", "no_shadow": "shadow", "neither": "lods,shadow"}

var _made: Dictionary[Mesh, Mesh] = {}


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			_out = arg.trim_prefix("out=")
	DirAccess.make_dir_recursive_absolute(_out)
	await _frames(5)
	for map: String in MAPS:
		var source: PackedScene = load(MAPS[map]) as PackedScene
		for kind: String in KINDS:
			_strip = KINDS[kind].split(",", false)
			_write(source, "%s/%s_%s.scn" % [_out, map, kind])
		source = null
		await _frames(3)
		for kind: String in KINDS:
			await _time(map, kind)
	get_tree().quit()


func _process(_delta: float) -> void:
	pass


func _physics_process(_delta: float) -> void:
	pass


func _write(source: PackedScene, path: String) -> void:
	var root: Node = source.instantiate()
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var form: ArrayMesh = (node as MeshInstance3D).mesh as ArrayMesh
		if form == null or form.get_blend_shape_count() > 0 or _strip.is_empty():
			continue
		var looks: Array[Material] = []
		for surface: int in form.get_surface_count():
			looks.append((node as MeshInstance3D).get_surface_override_material(surface))
		(node as MeshInstance3D).mesh = _once(form)
		for surface: int in looks.size():
			(node as MeshInstance3D).set_surface_override_material(surface, looks[surface])
	var packed: PackedScene = PackedScene.new()
	packed.pack(root)
	var error: Error = ResourceSaver.save(packed, path, ResourceSaver.FLAG_COMPRESS)
	if error != OK:
		push_error("%s: %s" % [path, error_string(error)])
	root.free()
	_made.clear()


func _once(form: ArrayMesh) -> Mesh:
	if not _made.has(form):
		_made[form] = _bare(form)
	return _made[form]


func _time(map: String, kind: String) -> void:
	var path: String = "%s/%s_%s.scn" % [_out, map, kind]
	var best: float = INF
	var memory: float = 0.0
	for turn: int in 4:
		var before: float = Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED)
		var began: int = Time.get_ticks_usec()
		var packed: PackedScene = ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
		var root: Node = packed.instantiate()
		best = minf(best, (Time.get_ticks_usec() - began) / 1000.0)
		await _frames(2)
		memory = Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) - before
		root.free()
		packed = null
		await _frames(3)
	print("FORMS %-8s %-12s disk %6.2f MB, load %6.1f ms, buffers %6.1f MB" % [map, kind, FileAccess.get_file_as_bytes(path).size() / 1048576.0, best, memory / 1048576.0])
