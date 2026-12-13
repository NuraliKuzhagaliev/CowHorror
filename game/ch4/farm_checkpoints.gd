class_name FarmCheckpoints
extends RefCounted
## The eight checkpoints of chapter 4 (docs/chapters/ch4_mechanics.md section 7) and which facts arm them.

## id -> [centre, size, flag set on reaching, armed from the start]
const TABLE: Array[Dictionary] = [
	{"id": "cp4_0", "at": Vector3(0.0, 0.0, -26.0), "size": Vector3(6.0, 2.0, 4.0), "flag": &"", "armed": true},
	{"id": "cp4_1", "at": Vector3(10.5, 0.0, -25.5), "size": Vector3(4.0, 2.0, 3.0), "flag": &"", "armed": false},
	{"id": "cp4_2", "at": Vector3(17.5, 0.0, -9.0), "size": Vector3(6.0, 2.0, 10.0), "flag": &"hatch", "armed": false},
	{"id": "cp4_3", "at": Vector3(34.0, 0.0, -50.5), "size": Vector3(6.0, 2.0, 4.0), "flag": &"inside", "armed": true},
	{"id": "cp4_4", "at": Vector3(34.0, 0.0, -57.5), "size": Vector3(8.0, 2.0, 4.0), "flag": &"escaped", "armed": false},
	{"id": "cp4_5", "at": Vector3(-44.5, 0.0, -2.5), "size": Vector3(4.0, 2.0, 3.0), "flag": &"", "armed": false},
	{"id": "cp4_6", "at": Vector3(9.5, 0.0, -3.5), "size": Vector3(5.0, 2.0, 5.0), "flag": &"", "armed": false},
	{"id": "cp4_7", "at": Vector3(28.0, -4.0, -43.5), "size": Vector3(4.0, 2.0, 3.0), "flag": &"", "armed": true},
]


static func build(parent: Node3D, progress: Ch4Progress) -> Dictionary[String, GatedCheckpoint]:
	var made: Dictionary[String, GatedCheckpoint] = {}
	for entry: Dictionary in TABLE:
		var point: GatedCheckpoint = GatedCheckpoint.new()
		point.name = String(entry["id"]).to_pascal_case()
		point.checkpoint_id = entry["id"]
		point.level_index = Chapters.level_index(4)
		point.size = entry["size"]
		point.position = entry["at"]
		point.armed = entry["armed"]
		point.flag_on_reach = entry["flag"]
		point.progress = progress
		parent.add_child(point)
		made[point.checkpoint_id] = point
	return made


## Which checkpoints are open for these facts (a pure rule, also used to re-arm after a restore).
static func armed_for(facts: Dictionary) -> Dictionary[String, bool]:
	var has_a: bool = bool(facts.get(&"fuse_a", false))
	var open: Dictionary[String, bool] = {}
	open["cp4_1"] = has_a
	open["cp4_2"] = has_a and bool(facts.get(&"fuse_b", false))
	open["cp4_4"] = bool(facts.get(&"reveal", false))
	open["cp4_5"] = bool(facts.get(&"gen", false))
	open["cp4_6"] = bool(facts.get(&"power", false))
	return open
