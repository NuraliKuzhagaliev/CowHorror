extends Node
## The one scene the game always runs (docs/TECH_ARCHITECTURE.md section 3).
## The 3D world is drawn at low resolution; the UI stays sharp.

@onready var _level: Node = %Level
@onready var _hud: Hud = %Hud


func _ready() -> void:
	var player: Player = _level.find_children("*", "CharacterBody3D", true, false)[0]
	_hud.bind(player)
