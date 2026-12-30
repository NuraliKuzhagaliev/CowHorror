extends GutTest
## Two scripts with the same `class_name` do not fail loudly: every import gives the name to one of them, and the level of the other breaks or not
## by chance (2026-12-31: chapter 4 and the scares of the farm).

const FOLDERS: Array[String] = ["res://game", "res://levels", "res://ui", "res://tools"]


func test_every_class_has_its_name_for_itself() -> void:
	var owners: Dictionary[String, String] = {}
	var pattern: RegEx = RegEx.create_from_string("(?m)^class_name\\s+(\\w+)")
	for folder: String in FOLDERS:
		for path: String in _scripts_in(folder):
			var found: RegExMatch = pattern.search(FileAccess.get_file_as_string(path))
			if found == null:
				continue
			var called: String = found.get_string(1)
			assert_false(owners.has(called), "%s is the name of %s and of %s" % [called, owners.get(called, ""), path])
			owners[called] = path
	assert_gt(owners.size(), 100)


func _scripts_in(folder: String) -> PackedStringArray:
	var found: PackedStringArray = []
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			found.append(folder.path_join(file))
	for inner: String in DirAccess.get_directories_at(folder):
		found.append_array(_scripts_in(folder.path_join(inner)))
	return found
