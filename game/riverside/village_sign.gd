class_name VillageSign
extends StaticBody3D
## The old sign at the fork behind the bridge: a rusty arrow to the left on a crooked post. Somebody has painted over the
## name; only VILLAGE can be read. E looks at it. Arman points at it, and it is the way they ride.

const WORD: String = "VILLAGE"
## Where it stands (the model of the second map), on the far side of the way down, turned to whoever comes from the bridge.
const PLACE: Vector3 = Vector3(1498.7, 3.4, 56.5)
const YAW: float = PI + 0.32
const LEANS: Vector2 = Vector2(0.05, 0.09)
const HIGH: float = 2.25
const BOARD: Vector3 = Vector3(1.5, 0.36, 0.03)
const BOARD_AT: float = 1.86
const RUST: Color = Color(0.29, 0.16, 0.09)
const PALE: Color = Color(0.5, 0.47, 0.38)
const LETTERS: Color = Color(0.13, 0.11, 0.1)
const PAINT: Color = Color(0.045, 0.04, 0.045)


static func create(station: Node3D) -> VillageSign:
	var made: VillageSign = VillageSign.new()
	made.name = "VillageSign"
	made.collision_mask = 0
	made._build()
	station.add_child(made)
	made.position = PLACE
	made.basis = Basis(Vector3.UP, YAW) * Basis(Vector3.RIGHT, LEANS.x) * Basis(Vector3.BACK, LEANS.y)
	return made


## On the ground, whatever the map has there.
func _ready() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	var ground: float = RoadFriend.floor_height(get_world_3d(), to_global(Vector3(0.0, 0.5, 0.7)), 3.0, 6.0)
	if not is_nan(ground):
		global_position.y = ground


## The middle of its board (the world).
func board() -> Vector3:
	return to_global(Vector3(0.0, BOARD_AT, 0.0))


func _build() -> void:
	FarmThings.drum(self, 0.035, HIGH, Vector3.DOWN * 0.2, RUST, 6)
	# The board with its tip to the left of whoever reads it; the rust has eaten its edges.
	var plate: PrismMesh = PrismMesh.new()
	plate.size = Vector3(BOARD.y, 0.3, BOARD.z)
	var tip: MeshInstance3D = MeshInstance3D.new()
	tip.mesh = plate
	tip.material_override = FarmThings.paint(PALE)
	tip.position = Vector3(-BOARD.x / 2.0 - 0.15, BOARD_AT, 0.05)
	tip.rotation.z = PI / 2.0
	add_child(tip)
	FarmThings.box(self, BOARD, Vector3(0.0, BOARD_AT, 0.05), PALE)
	for patch: Array in [
		[Vector3(0.62, 0.13, 0.0), Vector2(0.3, 0.1)], [Vector3(-0.6, -0.15, 0.0), Vector2(0.42, 0.06)], [Vector3(0.1, -0.165, 0.0), Vector2(0.5, 0.035)],
		[Vector3(-0.3, 0.16, 0.0), Vector2(0.22, 0.045)], [Vector3(0.71, -0.08, 0.0), Vector2(0.09, 0.2)],
	] as Array[Array]:
		var size: Vector2 = patch[1]
		FarmThings.box(self, Vector3(size.x, size.y, 0.004), Vector3(0.0, BOARD_AT, 0.067) + (patch[0] as Vector3), RUST)
	# The name: black paint in three strokes over it. After it the one word.
	for stroke: Array in [[-0.52, 0.03, 0.05], [-0.4, -0.015, -0.04], [-0.46, -0.05, 0.02]] as Array[Array]:
		var smear: MeshInstance3D = FarmThings.box(self, Vector3(0.44, 0.085, 0.004), Vector3(float(stroke[0]), BOARD_AT + float(stroke[1]), 0.07), PAINT)
		smear.rotation.z = float(stroke[2])
	var word: Label3D = FarmThings.written(self, WORD, Vector3(0.24, BOARD_AT, 0.0725), Vector2(0.88, 0.24), LETTERS)
	word.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var post: CollisionShape3D = CollisionShape3D.new()
	var round_it: BoxShape3D = BoxShape3D.new()
	round_it.size = Vector3(0.1, HIGH, 0.1)
	post.shape = round_it
	post.position.y = HIGH / 2.0
	add_child(post)
	var touch: StaticBody3D = StaticBody3D.new()
	touch.name = "Board"
	touch.collision_layer = VehicleParts.LAYER
	touch.collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(BOARD.x + 0.3, 0.7, 0.16)
	shape.shape = box
	shape.position = Vector3(-0.1, BOARD_AT - 0.1, 0.05)
	touch.add_child(shape)
	add_child(touch)
	var use: Interactable = Graybox.add_interactable(touch, "STATION_PROMPT_LOOK")
	use.hand = &"take"
	use.is_local = true
	use.interacted.connect(func(player: Player) -> void:
		# A knock on the loose tin.
		WorldSfx.play_at(self, "tin_shake", board(), -14.0, 0.8, 9.0)
		player.show_message("CH1_SIGN_LOOK"))
