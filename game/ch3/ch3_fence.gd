class_name Ch3Fence
extends Node3D
## P5, the farm fence (docs/GDD.md section 11, docs/chapters/ch3_mechanics.md 4.2). Three ways in:
## the wire panel (hold E with wire cutters in the pockets, anybody, also solo), the boost wall
## (one gives a boost, the other climbs over), and the barred gate that the one inside unlatches.
## The host decides; the state is saved with the checkpoint.

const DOOR: PackedScene = preload("res://game/interaction/door.tscn")
const CUTTERS: ItemData = preload("res://game/items/data/wire_cutters.tres")
const WALL_HEIGHT: float = 2.0
const LATCH_REACH: float = 3.5

signal opened(how: Ch3Rules.Fence)

## For the hint ladder (HintDirector reads these three names from the group "puzzles").
var puzzle_id: StringName = &"ch3_fence"
var hint_keys: PackedStringArray = PackedStringArray(["C3_HINT_FENCE_1", "C3_HINT_FENCE_2", "C3_HINT_FENCE_3"])
var is_solved: bool = false
var state: Ch3Rules.Fence = Ch3Rules.Fence.CLOSED
var gate: Door
var panel: StaticBody3D
var wall: Climbable
var boost: BoostSpot
var latch: StaticBody3D


func _ready() -> void:
	add_to_group(&"stateful")
	add_to_group(&"puzzles")
	_build_panel()
	_build_gate()
	_build_boost_wall()
	multiplayer.peer_connected.connect(_send_state)


func _build_panel() -> void:
	panel = StaticBody3D.new()
	panel.name = "WirePanel"
	panel.collision_layer = 1
	panel.position = Vector3(Ch3Layout.CUT_X, Ch3World.FENCE_HEIGHT / 2.0, Ch3Layout.FENCE_Z)
	Ch3World.add_box_shape(panel, Vector3(1.2, Ch3World.FENCE_HEIGHT, 0.1))
	var mesh: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(1.2, Ch3World.FENCE_HEIGHT, 0.1)
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = Color(0.5, 0.5, 0.5, 0.6)
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	box.material = paint
	mesh.mesh = box
	panel.add_child(mesh)
	var hold: Interactable = Interactable.new()
	hold.name = "Interactable"
	hold.kind = Interactable.Kind.HOLD
	hold.hold_seconds = Ch3Rules.CUT_SECONDS
	hold.prompt_key = "C3_PROMPT_CUT"
	panel.add_child(hold)
	hold.interacted.connect(_on_cut_used)
	add_child(panel)


func _build_gate() -> void:
	gate = DOOR.instantiate() as Door
	gate.name = "SmallGate"
	gate.is_locked = true
	gate.breakable_by_monsters = false
	gate.position = Vector3(Ch3Layout.GATE_X - 0.5, 0.0, Ch3Layout.FENCE_Z)
	add_child(gate)
	latch = StaticBody3D.new()
	latch.name = "Latch"
	latch.collision_layer = 1
	latch.position = Vector3(Ch3Layout.GATE_X + 1.0, 1.2, Ch3Layout.FENCE_Z - 1.0)
	Ch3World.add_box_shape(latch, Vector3(0.3, 0.3, 0.3))
	var mesh: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(0.3, 0.3, 0.3)
	mesh.mesh = box
	latch.add_child(mesh)
	var use: Interactable = Interactable.new()
	use.name = "Interactable"
	use.prompt_key = "C3_PROMPT_LATCH"
	latch.add_child(use)
	use.interacted.connect(_on_latch_used)
	add_child(latch)


func _build_boost_wall() -> void:
	wall = Climbable.new()
	wall.name = "BoostWall"
	wall.collision_layer = 1
	wall.position = Vector3(Ch3Layout.BOOST_X, WALL_HEIGHT / 2.0, Ch3Layout.FENCE_Z)
	Ch3World.add_box_shape(wall, Vector3(3.0, WALL_HEIGHT, 0.5))
	var mesh: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(3.0, WALL_HEIGHT, 0.5)
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = Color(0.35, 0.3, 0.25)
	box.material = paint
	mesh.mesh = box
	wall.add_child(mesh)
	var climb: Interactable = Interactable.new()
	climb.name = "Interactable"
	climb.is_local = true
	climb.prompt_key = "PROMPT_CLIMB"
	wall.add_child(climb)
	boost = BoostSpot.new()
	boost.name = "BoostSpot"
	boost.collision_layer = 1
	boost.position = Vector3(Ch3Layout.BOOST_X, 0.15, Ch3Layout.FENCE_Z + 1.6)
	Ch3World.add_box_shape(boost, Vector3(0.9, 0.3, 0.9))
	var spot_mesh: MeshInstance3D = MeshInstance3D.new()
	var spot_box: BoxMesh = BoxMesh.new()
	spot_box.size = Vector3(0.9, 0.3, 0.9)
	var spot_paint: StandardMaterial3D = StandardMaterial3D.new()
	spot_paint.albedo_color = Color(0.9, 0.8, 0.2)
	spot_box.material = spot_paint
	spot_mesh.mesh = spot_box
	boost.add_child(spot_mesh)
	var give: Interactable = Interactable.new()
	give.name = "Interactable"
	give.prompt_key = "PROMPT_GIVE_BOOST"
	boost.add_child(give)
	wall.boost = boost
	add_child(boost)
	add_child(wall)


# ---- the rules ---------------------------------------------------------------------------

## Host: the wire panel's hold ran out. Without cutters in the pockets nothing happens.
func _on_cut_used(player: Player) -> void:
	if not multiplayer.is_server() or state != Ch3Rules.Fence.CLOSED:
		return
	if player.inventory.find_item(CUTTERS) == null:
		player.show_message("C3_MSG_NEED_CUTTERS")
		return
	_apply_state.rpc(int(Ch3Rules.Fence.CUT))


## Host: only a player on the farm's side may unlatch the gate.
func _on_latch_used(player: Player) -> void:
	if not multiplayer.is_server() or gate.is_locked == false:
		return
	if player.global_position.z > Ch3Layout.FENCE_Z or player.global_position.distance_to(latch.global_position) > LATCH_REACH:
		player.show_message("C3_MSG_LATCH_INSIDE")
		return
	_apply_state.rpc(int(Ch3Rules.Fence.LATCHED))


@rpc("authority", "call_local", "reliable")
func _apply_state(next: int) -> void:
	var value: Ch3Rules.Fence = next as Ch3Rules.Fence
	if value == state:
		return
	state = value
	is_solved = Ch3Rules.fence_is_open(state)
	var cut: bool = state == Ch3Rules.Fence.CUT
	panel.collision_layer = 0 if cut else 1
	panel.visible = not cut
	(panel.get_node(^"Interactable") as Interactable).prompt_key = "" if cut else "C3_PROMPT_CUT"
	gate.is_locked = state != Ch3Rules.Fence.LATCHED
	if cut:
		Sfx.play_at(self, "hit_metal", panel.global_position, 0.0, 1.4, 25.0)
	elif state == Ch3Rules.Fence.LATCHED:
		Sfx.play_at(self, "door_unlock", gate.global_position, 0.0, 1.0, 25.0)
	opened.emit(state)


func get_state() -> Dictionary:
	return {"fence": int(state), "gate_locked": gate.is_locked}


func set_state(saved: Dictionary) -> void:
	var value: Variant = saved.get("fence", 0)
	var wanted: int = clampi(int(value) if value is int or value is float else 0, 0, int(Ch3Rules.Fence.LATCHED))
	_apply_state.rpc(wanted)


func _send_state(peer_id: int) -> void:
	if multiplayer.is_server() and state != Ch3Rules.Fence.CLOSED:
		_apply_state.rpc_id(peer_id, int(state))
