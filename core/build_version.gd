class_name BuildVersion
extends RefCounted
## Which build this is: the line that tools/stamp_version.py writes into the project just before an export.
## A copy without the stamp (the editor, a checkout) calls itself DEV.

const PATH: String = "res://build_version.txt"
const DEV: String = "dev"
## Longer than any stamp; whatever else is in the file is not shown.
const MAX_LENGTH: int = 40


## "2026-12-23 abc1234", or "dev".
static func stamp(path: String = PATH) -> String:
	if not FileAccess.file_exists(path):
		return DEV
	var line: String = FileAccess.get_file_as_string(path).get_slice("\n", 0).strip_edges().left(MAX_LENGTH)
	return line if not line.is_empty() else DEV


## What the main menu shows: "v 2026-12-23 abc1234", or "dev".
static func label(path: String = PATH) -> String:
	var found: String = stamp(path)
	return found if found == DEV else "v " + found
