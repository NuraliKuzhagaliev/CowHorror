class_name Ch5FuelSpot
extends StaticBody3D
## One of the three marked spots in the barn (P15). Hold E with the canister to pour (3 s); once
## poured, E lights it. A flare from the pistol that hits the spot lights it too (on_stunned).

signal pour_requested(player: Player)
signal light_requested(player: Player, by_flare: bool)

var poured: bool = false
var enabled: bool = false

var _interactable: Interactable
var _puddle: MeshInstance3D


func _ready() -> void:
	collision_layer = Ch5World.PROP_LAYER
	collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var bounds: BoxShape3D = BoxShape3D.new()
	bounds.size = Vector3(1.8, 0.2, 1.8)
	shape.shape = bounds
	shape.position.y = 0.1
	add_child(shape)
	Ch5World.box(self, Vector3(2.0, 0.03, 2.0), Vector3(0.0, 0.015, 0.0), Color(0.9, 0.75, 0.1), false, false)
	_puddle = Ch5World.box(self, Vector3(1.5, 0.04, 1.5), Vector3(0.0, 0.04, 0.0), Color(0.05, 0.04, 0.02), false, false) as MeshInstance3D
	_puddle.visible = false
	_interactable = Ch5World.interactable(self, "", Interactable.Kind.HOLD, Ch5Rules.POUR_HOLD)
	_interactable.interacted.connect(_on_interacted)
	refresh()


func refresh() -> void:
	if _interactable == null:
		return
	_puddle.visible = poured
	_interactable.kind = Interactable.Kind.TAP if poured else Interactable.Kind.HOLD
	_interactable.prompt_key = "" if not enabled else ("C5_PROMPT_LIGHT" if poured else "C5_PROMPT_POUR")


func _on_interacted(player: Player) -> void:
	if not multiplayer.is_server() or not enabled:
		return
	if poured:
		light_requested.emit(player, false)
	else:
		pour_requested.emit(player)


## A flare shot at the spot (Inventory.stunnable_of finds this method).
func on_stunned(_seconds: float) -> void:
	if multiplayer.is_server() and enabled:
		light_requested.emit(null, true)
