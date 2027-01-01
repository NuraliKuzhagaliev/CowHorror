extends SceneTree
## What every scene of the game is made of, as one line per property, to compare an exported build with the project:
##   godot --headless --path PROJECT -s tools/release/scene_state.gd -- OUT.txt          the project
##   godot --headless --main-pack BUILD.pck -s /full/path/scene_state.gd -- OUT.txt      the build
## (check_pack.sh does both). Godot keeps converted scenes of earlier exports in .godot/exported and does not notice when a
## scene *inside* one of them has changed: on 2027-01-02 a build went out whose lobby had no size.

const SKIP: Array[String] = ["res://tests/", "res://tools/", "res://addons/", "res://docs/", "res://builds/"]

var _lines: PackedStringArray = []


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var scenes: PackedStringArray = []
	_find("res://", scenes)
	for path: String in scenes:
		var packed: PackedScene = load(path) as PackedScene
		if packed == null:
			_lines.append("%s CANNOT BE LOADED" % path)
			continue
		var root_node: Node = packed.instantiate()
		_tell(path, root_node, root_node)
		root_node.free()
	var file: FileAccess = FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	file.store_string("\n".join(_lines) + "\n")
	file.close()
	print("SCENES %d, LINES %d" % [scenes.size(), _lines.size()])
	quit()


func _find(folder: String, into: PackedStringArray) -> void:
	for entry: String in ResourceLoader.list_directory(folder):
		var path: String = folder + entry
		if entry.ends_with("/"):
			if not path in SKIP and not entry.begins_with("."):
				_find(path, into)
		elif entry.get_extension() == "tscn":
			into.append(path)


func _tell(scene: String, top: Node, node: Node) -> void:
	var at: String = "%s %s" % [scene, top.get_path_to(node)]
	_lines.append("%s : %s" % [at, node.get_class()])
	for property: Dictionary in node.get_property_list():
		if int(property["usage"]) & PROPERTY_USAGE_STORAGE:
			_lines.append("%s.%s = %s" % [at, property["name"], _said(node.get(property["name"]), top)])
	for child: Node in node.get_children():
		_tell(scene, top, child)


## Objects are told by their file or their kind: their numbers are others at every start.
func _said(value: Variant, top: Node) -> String:
	if value is Node:
		return "node %s" % top.get_path_to(value as Node)
	if value is Resource:
		var path: String = (value as Resource).resource_path
		return path if path != "" and not path.contains("::") else (value as Resource).get_class()
	if value is Object or value is Callable or value is Signal or value is RID:
		return type_string(typeof(value))
	if value is Array or value is Dictionary:
		return "%s of %d" % [type_string(typeof(value)), value.size()]
	return var_to_str(value)
