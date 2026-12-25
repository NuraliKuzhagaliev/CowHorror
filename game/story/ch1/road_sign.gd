class_name RoadSign
extends StaticBody3D
## The crooked sign at the fork behind the bridge: "STEPNOYE", to the left along the river (the owner's script of
## 2026-12-25, scene 7). Two posts and a rusty board; E reads it. The same on every peer, only for looking at.

const NAME_KEY: String = "SIGN_VILLAGE"
const BOARD: Vector3 = Vector3(1.7, 0.46, 0.04)
const BOARD_HEIGHT: float = 1.75
const POST: float = 0.07
const LEAN: float = 0.09
const PAINT: Color = Color(0.13, 0.24, 0.42)
const EDGE: Color = Color(0.78, 0.77, 0.7)
const RUST: Color = Color(0.3, 0.17, 0.1)


## `at` on the ground (world); the board faces `reader`.
static func create(level: Node, at: Vector3, reader: Vector3) -> RoadSign:
	var made: RoadSign = RoadSign.new()
	made.name = "RoadSign"
	level.add_child(made)
	made.global_position = at
	made.rotation = Vector3(0.0, atan2(reader.x - at.x, reader.z - at.z), LEAN)
	return made


func _ready() -> void:
	collision_layer = 1 | WorldItem.LAYER
	collision_mask = 0
	for side: float in [-0.6, 0.6]:
		_box(Vector3(POST, BOARD_HEIGHT + BOARD.y, POST), Vector3(side, (BOARD_HEIGHT + BOARD.y) / 2.0 - 0.15, -0.05), RUST)
	_box(BOARD + Vector3(0.08, 0.08, -0.01), Vector3(0.0, BOARD_HEIGHT, 0.0), EDGE)
	_box(BOARD, Vector3(0.0, BOARD_HEIGHT, 0.01), PAINT)
	for spot: Vector2 in [Vector2(-0.62, -0.13), Vector2(0.55, 0.12), Vector2(0.7, -0.16)]:
		_box(Vector3(0.2, 0.1, 0.01), Vector3(spot.x, BOARD_HEIGHT + spot.y, BOARD.z / 2.0 + 0.012), RUST)
	var words: Label3D = Label3D.new()
	words.text = "← STEPNOYE"
	words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	words.font_size = 40
	words.pixel_size = 0.0065
	words.outline_size = 0
	words.modulate = EDGE
	words.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	words.shaded = true
	words.position = Vector3(0.0, BOARD_HEIGHT, BOARD.z / 2.0 + 0.022)
	add_child(words)
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(BOARD.x, BOARD_HEIGHT + BOARD.y, 0.16)
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = box
	shape.position.y = box.size.y / 2.0
	add_child(shape)
	Graybox.add_interactable(self, "PROMPT_READ").interacted.connect(func(player: Player) -> void: player.show_message(NAME_KEY))
	PsxMaterial.apply_to(self)


func _box(size: Vector3, at: Vector3, colour: Color) -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 1.0
	box.material = material
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.mesh = box
	mesh.position = at
	add_child(mesh)
