class_name N1Outhouse
extends Node3D
## The outhouse of the petrol station (docs/story/NEW_MECHANICS.md M7.3): a 1.3 m shed with a door on its west
## side. While Arman is inside the door will not open ("Occupied!"). Later the first player who opens it gets the
## chapter's one cheap scare, a crow out of the hole. The host decides; every peer plays the same swing and flight.

## A player opened the door by hand (never the scripted swing). Host only. `first` is true until the crow has flown.
signal opened_by(player: Player, first: bool)
## A player tried the door while Arman was inside. Host only.
signal knocked(player: Player)
signal crow_flew

const OPEN_ANGLE: float = deg_to_rad(105.0)
const OPEN_SECONDS: float = 0.45
const CROW_SECONDS: float = 0.8
const CROW_TRAUMA: float = 0.4
const DOOR_WIDTH: float = 0.9

var occupied: bool = false
var door_open: bool = false
var crow_done: bool = false
var hole_looked: bool = false

var _pivot: Node3D
var _door_body: StaticBody3D
var _door_interactable: Interactable
var _hole: StoryProp
var _tween: Tween


## The shed at `at` (floor centre); the door faces -x (west). Added to `parent`.
static func build(parent: Node, at: Vector3) -> N1Outhouse:
	var shed: N1Outhouse = N1Outhouse.new()
	shed.name = "Outhouse"
	shed.position = at
	parent.add_child(shed)
	return shed


func _ready() -> void:
	add_to_group(&"stateful")
	_build_walls()
	_build_door()
	_build_hole()
	multiplayer.peer_connected.connect(_send_state)


func _build_walls() -> void:
	var size: Vector3 = N1Rules.OUTHOUSE_SIZE
	var colour: Color = Color(0.32, 0.22, 0.13)
	var half: float = size.x / 2.0
	Graybox.box(self, Vector3(0.1, size.y, size.z), Vector3(half - 0.05, size.y / 2.0, 0.0), colour)
	Graybox.box(self, Vector3(size.x, size.y, 0.1), Vector3(0.0, size.y / 2.0, half - 0.05), colour)
	Graybox.box(self, Vector3(size.x, size.y, 0.1), Vector3(0.0, size.y / 2.0, -half + 0.05), colour)
	Graybox.box(self, Vector3(size.x + 0.2, 0.1, size.z + 0.2), Vector3(0.0, size.y + 0.05, 0.0), Color(0.2, 0.18, 0.16))
	# The seat with the hole, and the floor.
	Graybox.box(self, Vector3(0.7, 0.45, 0.5), Vector3(0.25, 0.225, 0.0), Color(0.4, 0.3, 0.2))
	Graybox.visual(self, Vector3(0.3, 0.02, 0.3), Vector3(0.25, 0.46, 0.0), Color(0.02, 0.02, 0.02))
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.name = "Glow"
	lamp.position = Vector3(0.0, 1.9, 0.0)
	lamp.omni_range = 3.5
	lamp.light_energy = 0.5
	lamp.light_color = Color(0.9, 0.8, 0.55)
	add_child(lamp)


## The door: a panel on a pivot on the west wall's north edge; it swings outwards (towards -x).
func _build_door() -> void:
	var half: float = N1Rules.OUTHOUSE_SIZE.x / 2.0
	_pivot = Node3D.new()
	_pivot.name = "DoorPivot"
	_pivot.position = Vector3(-half, 0.0, DOOR_WIDTH / 2.0 - 0.0)
	add_child(_pivot)
	_door_body = Graybox.box(_pivot, Vector3(0.06, 2.0, DOOR_WIDTH), Vector3(0.0, 1.0, -DOOR_WIDTH / 2.0), Color(0.38, 0.27, 0.16))
	_door_body.name = "DoorPanel"
	_door_interactable = Graybox.add_interactable(_door_body, "PROMPT_OPEN")
	_door_interactable.interacted.connect(_on_door_interacted)


func _build_hole() -> void:
	_hole = StoryProp.new()
	_hole.name = "Hole"
	_hole.prompt_key = "N1_PROMPT_LOOK"
	_hole.cooldown = 6.0
	_hole.position = Vector3(0.25, 0.5, 0.0)
	_hole.collision_layer = 1
	Graybox.add_parts(_hole, Vector3(0.34, 0.08, 0.34), Color(0.0, 0.0, 0.0))
	add_child(_hole)
	_hole.inspected.connect(_on_hole)


func is_door_open() -> bool:
	return door_open


## Host: Arman goes in or comes out. While he is inside the door answers for him.
func set_occupied(on: bool) -> void:
	if multiplayer.is_server():
		_apply_occupied.rpc(on)


## Host: the door swings by the script (Arman leaves or checks); no scare and no signal.
func script_door(open: bool) -> void:
	if multiplayer.is_server():
		_apply_door.rpc(open, true)


## Host: the crow bursts out for `player` (null: for the nearest, the caller picks).
func fire_crow(player: Player) -> void:
	if not multiplayer.is_server() or crow_done:
		return
	var peer: int = player.get_multiplayer_authority() if player != null else 0
	_apply_crow.rpc(peer)


## What E on the door does (the bot and the tests call it the way the interaction does).
func use_door(player: Player) -> void:
	_on_door_interacted(player)


func _on_door_interacted(player: Player) -> void:
	if not multiplayer.is_server():
		return
	if occupied:
		knocked.emit(player)
		return
	var open_now: bool = not door_open
	_apply_door.rpc(open_now, false)
	if open_now:
		opened_by.emit(player, not crow_done)


func _on_hole(_prop: StoryProp) -> void:
	hole_looked = true
	if multiplayer.is_server():
		Sfx.play_at(self, "click", global_position + Vector3(0.25, 0.3, 0.0), -12.0, 0.6, 12.0)


func get_state() -> Dictionary:
	return {"open": door_open, "occupied": occupied, "crow": crow_done}


func set_state(state: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	_apply_door.rpc(str(state.get("open", false)) == "true", true)
	_apply_occupied.rpc(str(state.get("occupied", false)) == "true")
	_apply_crow_done.rpc(str(state.get("crow", false)) == "true")


@rpc("authority", "call_local", "reliable")
func _apply_occupied(on: bool) -> void:
	occupied = on


@rpc("authority", "call_local", "reliable")
func _apply_crow_done(done: bool) -> void:
	crow_done = done


@rpc("authority", "call_local", "reliable")
func _apply_door(open: bool, quiet: bool) -> void:
	door_open = open
	if _tween != null:
		_tween.kill()
	var angle: float = OPEN_ANGLE if open else 0.0
	if quiet and is_zero_approx(angle):
		_pivot.rotation.y = 0.0
		return
	_tween = create_tween()
	_tween.tween_property(_pivot, "rotation:y", angle, OPEN_SECONDS)
	if not quiet and is_inside_tree():
		Sfx.play_at(self, "door_creak_open" if open else "door_creak_close", global_position + Vector3(-0.7, 1.0, 0.0), 0.0, 1.0, 16.0)


## The crow: a black box out of the hole to the head of the opener and away over the roof.
@rpc("authority", "call_local", "reliable")
func _apply_crow(peer: int) -> void:
	crow_done = true
	crow_flew.emit()
	var bird: MeshInstance3D = Graybox.visual(self, Vector3(0.35, 0.12, 0.5), Vector3(0.25, 0.5, 0.0), Color(0.02, 0.02, 0.02))
	var target_head: Vector3 = global_position + Vector3(-1.4, 1.6, 0.0)
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player != null and player.get_multiplayer_authority() == peer:
			target_head = player.global_position + Vector3(0.0, 1.6, 0.0)
			if player.is_multiplayer_authority():
				player.get_node(^"%Camera").call(&"add_trauma", CROW_TRAUMA)
	var tween: Tween = bird.create_tween()
	tween.tween_property(bird, "global_position", target_head, CROW_SECONDS * 0.4)
	tween.tween_property(bird, "global_position", global_position + Vector3(3.0, 7.0, 3.0), CROW_SECONDS * 0.6)
	tween.tween_callback(bird.queue_free)
	Sfx.play_at(self, "monster_snarl", global_position + Vector3(0.0, 1.0, 0.0), -4.0, 2.2, 25.0)


func _send_state(peer_id: int) -> void:
	if multiplayer.is_server():
		_apply_door.rpc_id(peer_id, door_open, true)
		_apply_occupied.rpc_id(peer_id, occupied)
		_apply_crow_done.rpc_id(peer_id, crow_done)
