class_name CampFire
extends StaticBody3D
## P1, the campfire (docs/GDD.md section 11): three dry branches in the pit, then matches light it.
## The host counts; every peer shows the same pile and flame. Joins the hint ladder as a puzzle.

signal branch_added(count: int)
signal lit

const NEEDED: int = 3
const FLAME_COLOUR: Color = Color(1.0, 0.6, 0.25)

@export var branch: ItemData
@export var matches: ItemData
@export var puzzle_id: StringName = &"c1_fire"
@export var hint_keys: PackedStringArray = PackedStringArray(["C1_HINT_FIRE_1", "C1_HINT_FIRE_2", "C1_HINT_FIRE_3"])

var branches: int = 0
var is_lit: bool = false
## The hint ladder asks for this name.
var is_solved: bool = false

var _interactable: Interactable
var _logs: Array[MeshInstance3D] = []
var _flame: OmniLight3D
var _smoke: CPUParticles3D


func _ready() -> void:
	add_to_group(&"puzzles")
	add_to_group(&"stateful")
	collision_layer = 1
	_build_look()
	_interactable = Graybox.add_interactable(self)
	_interactable.interacted.connect(_on_interacted)
	multiplayer.peer_connected.connect(_send_state)
	_update_prompt()


func _build_look() -> void:
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(1.0, 0.5, 1.0)
	shape.shape = box
	shape.position.y = 0.25
	add_child(shape)
	for index: int in 8:
		var angle: float = TAU * index / 8.0
		Graybox.visual(self, Vector3(0.25, 0.2, 0.2), Vector3(cos(angle) * 0.55, 0.1, sin(angle) * 0.55), Color(0.35, 0.35, 0.33))
	for index: int in NEEDED:
		var log_mesh: MeshInstance3D = Graybox.visual(self, Vector3(0.8, 0.08, 0.08), Vector3(0.0, 0.12 + index * 0.09, 0.0), Color(0.36, 0.26, 0.15))
		log_mesh.rotation.y = index * 1.05
		log_mesh.visible = false
		_logs.append(log_mesh)
	_flame = OmniLight3D.new()
	_flame.position = Vector3(0.0, 0.5, 0.0)
	_flame.light_color = FLAME_COLOUR
	_flame.omni_range = 14.0
	_flame.light_energy = 2.2
	_flame.visible = false
	add_child(_flame)
	_smoke = Vfx.smoke(self, Color(1.0, 0.55, 0.2, 0.8), 14, 0.12)
	_smoke.position = Vector3(0.0, 0.3, 0.0)
	_smoke.emitting = false


func _process(_delta: float) -> void:
	if is_lit:
		_flame.light_energy = 2.0 + 0.5 * sin(Time.get_ticks_msec() * 0.021) + 0.3 * sin(Time.get_ticks_msec() * 0.053)


## Host: a player uses the pit.
func _on_interacted(player: Player) -> void:
	if not multiplayer.is_server() or is_lit:
		return
	if branches < NEEDED:
		var stick: WorldItem = player.inventory.find_item(branch)
		if stick == null:
			player.show_message("C1_MSG_NEED_BRANCH")
			return
		stick._apply_consumed.rpc()
		_apply_branches.rpc(branches + 1)
		return
	var box: WorldItem = player.inventory.find_item(matches)
	if box == null:
		player.show_message("C1_MSG_NEED_MATCHES")
		return
	box._apply_consumed.rpc()
	_apply_lit.rpc()


@rpc("authority", "call_local", "reliable")
func _apply_branches(count: int) -> void:
	var before: int = branches
	branches = clampi(count, 0, NEEDED)
	for index: int in _logs.size():
		_logs[index].visible = index < branches
	_update_prompt()
	if branches > before:
		Sfx.play_at(self, "hit_wood", global_position, -6.0, 1.0, 20.0)
		branch_added.emit(branches)


@rpc("authority", "call_local", "reliable")
func _apply_lit() -> void:
	if is_lit:
		return
	branches = NEEDED
	for log_mesh: MeshInstance3D in _logs:
		log_mesh.visible = true
	is_lit = true
	is_solved = true
	_flame.visible = true
	_smoke.emitting = true
	_update_prompt()
	Sfx.play_at(self, "switch", global_position, -2.0, 0.6, 25.0)
	lit.emit()


func get_state() -> Dictionary:
	return {"branches": branches, "lit": is_lit}


func set_state(state: Dictionary) -> void:
	var count: Variant = state.get("branches", 0)
	_apply_branches.rpc(int(count) if count is int or count is float else 0)
	if str(state.get("lit", false)) == "true":
		_apply_lit.rpc()
	else:
		_apply_unlit.rpc()


@rpc("authority", "call_local", "reliable")
func _apply_unlit() -> void:
	is_lit = false
	is_solved = false
	_flame.visible = false
	_smoke.emitting = false
	_update_prompt()


func _send_state(peer_id: int) -> void:
	if not multiplayer.is_server():
		return
	_apply_branches.rpc_id(peer_id, branches)
	if is_lit:
		_apply_lit.rpc_id(peer_id)


func _update_prompt() -> void:
	if _interactable == null:
		return
	if is_lit:
		_interactable.prompt_key = ""
	elif branches < NEEDED:
		_interactable.prompt_key = "C1_PROMPT_ADD_BRANCH"
	else:
		_interactable.prompt_key = "C1_PROMPT_LIGHT_FIRE"
