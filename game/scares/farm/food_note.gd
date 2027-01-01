class_name FoodNote
extends RefCounted
## His note on the wall beside the fridge: who takes the milk and leaves the meat. The cow does not drink milk. Whoever has seen the board knows a name to
## the number; the others will know it at the gate.

const AT: Vector3 = Vector3(65.921, 1.36, -46.05)
const SIZE: Vector2 = Vector2(0.44, 0.33)
const LINES: Array[String] = ["FST_FOOD_1", "FST_FOOD_2", "FST_FOOD_3", "FST_FOOD_4"]


static func make() -> Node3D:
	var note: Node3D = Node3D.new()
	note.name = "FoodNote"
	note.position = AT
	note.rotation = Vector3(0.0, -PI / 2.0, 0.045)
	FarmThings.box(note, Vector3(SIZE.x, SIZE.y, 0.004), Vector3.ZERO, Color(0.62, 0.57, 0.45))
	var high: float = SIZE.y / (LINES.size() + 0.6)
	for index: int in LINES.size():
		var at: Vector3 = Vector3(0.0, SIZE.y / 2.0 - high * (index + 0.8), 0.0035)
		FarmThings.written(note, LINES[index], at, Vector2(SIZE.x, high * 0.8), FarmThings.PENCIL)
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_mask = 0
	body.collision_layer = Papers.LAYER
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(SIZE.x, SIZE.y, 0.06)
	shape.shape = box
	body.add_child(shape)
	note.add_child(body)
	var use: Interactable = Graybox.add_interactable(body, "PROMPT_READ")
	use.is_local = true
	use.interacted.connect(func(player: Player) -> void:
		var rustle: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		rustle.stream = load(PaperReader.SOUNDS % "paper_take") as AudioStream
		rustle.unit_size = 3.0
		rustle.bus = Settings.BUS_SFX
		rustle.finished.connect(rustle.queue_free)
		note.add_child(rustle)
		rustle.play()
		player.show_message("FST_FOOD_NOTE"))
	return note
