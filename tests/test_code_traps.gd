extends GutTest
## Spellings that pass every check of the editor and break in the middle of a game.

const FOLDERS: Array[String] = ["res://core/", "res://game/", "res://ui/", "res://autoload/", "res://levels/"]


## `a if c else [b] as Array[T]` casts the whole choice, not the list: the list stays untyped, the function that wanted a typed
## one stops there, and an exported game reads what it never got (2 January 2027: closed after ten minutes without the key).
func test_a_typed_list_after_else_stands_in_brackets() -> void:
	var trap: RegEx = RegEx.create_from_string("\\selse \\[[^\\[\\]\\n]*\\] as (Array|Dictionary)\\[")
	assert_not_null(trap.search("x if y else [1] as Array[int]"))
	assert_null(trap.search("x if y else ([1] as Array[int])"))
	var read: int = 0
	for path: String in _scripts():
		read += 1
		var found: RegExMatch = trap.search(FileAccess.get_file_as_string(path))
		assert_null(found, "%s: %s" % [path, found.get_string() if found != null else ""])
	assert_gt(read, 300)


func _scripts() -> Array[String]:
	var found: Array[String] = []
	var left: Array[String] = FOLDERS.duplicate()
	while not left.is_empty():
		var folder: String = left.pop_back()
		for inner: String in DirAccess.get_directories_at(folder):
			left.append(folder + inner + "/")
		for file: String in DirAccess.get_files_at(folder):
			if file.ends_with(".gd"):
				found.append(folder + file)
	return found
