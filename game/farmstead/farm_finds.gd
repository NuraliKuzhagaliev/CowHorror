class_name FarmFinds
extends Node
## The small things that lie in the furniture of the farm (the owner, 2027-01-01: "you lift the lid, and there is another lid"): boots of
## every size, number plates, a doll. Nobody takes them, and no goal hangs on them: one look, one line, and the evening is a little worse.
## They are drawn by tools/farm/farm_finds.py into the model (`find_<furniture>_<word>`); the line is FIND_<WORD> in farm_life.csv.

const NODE_NAME: String = "FarmFinds"
const PREFIX: String = "find_"
const PROMPT: String = "PROMPT_LOOK_CLOSER"
## Seen from the first crack on, and out of the picture while shut away.
const SEEN_FROM: float = 0.02
## So often (physics ticks) it is asked what stands open.
const LOOK_EVERY: int = 4
## A thing as thin as paper is still hit by the eyes.
const THICK: float = 0.03
const TOUCH_DB: float = -12.0
const TOUCH_REACH: float = 8.0

## What lies there, and the body the hand finds it by.
var finds: Dictionary[Node3D, StaticBody3D] = {}

var _furniture: Openables


## On every peer, in the level's _ready(), after the furniture.
static func create(level: Node3D, farm: Node3D, furniture: Openables) -> FarmFinds:
	var made: FarmFinds = FarmFinds.new()
	made.name = NODE_NAME
	made._furniture = furniture
	for node: Node in farm.find_children(PREFIX + "*", "MeshInstance3D", true, false):
		made._lay(node as MeshInstance3D)
	level.add_child(made)
	return made


## What is said about it, by its name in the model.
static func line_of(find: Node) -> String:
	return "FIND_" + String(find.name).get_slice("_", String(find.name).get_slice_count("_") - 1).to_upper()


func _lay(find: MeshInstance3D) -> void:
	_furniture.keeps(find)
	var around: AABB = find.get_aabb()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = around.size.max(Vector3.ONE * THICK)
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = box
	shape.position = around.get_center()
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Touch"
	body.collision_layer = 0
	body.collision_mask = 0
	body.add_child(shape)
	find.add_child(body)
	var use: Interactable = Graybox.add_interactable(body, PROMPT)
	use.shows = find
	use.interacted.connect(_on_looked.bind(line_of(find), finds.size()))
	find.visible = false
	finds[find] = body


## Host.
func _on_looked(player: Player, line: String, number: int) -> void:
	if player != null:
		player.show_message(line)
	if multiplayer.is_server():
		_apply_touched.rpc(number)


## Every peer: a finger has turned it over.
@rpc("authority", "call_local", "unreliable")
func _apply_touched(number: int) -> void:
	if number >= 0 and number < finds.size():
		WorldSfx.play_at(self, "set_light", (finds.keys()[number] as Node3D).global_position, TOUCH_DB, 1.0, TOUCH_REACH)


func _physics_process(_delta: float) -> void:
	if Engine.get_physics_frames() % LOOK_EVERY != 0:
		return
	for find: Node3D in finds:
		var gap: float = _furniture.gap_before(find)
		var is_seen: bool = gap > SEEN_FROM
		if find.visible != is_seen:
			find.visible = is_seen
		var layer: int = WorldItem.LAYER if gap > Openables.COUNTS_AS_OPEN else 0
		if finds[find].collision_layer != layer:
			finds[find].collision_layer = layer
