class_name ShopNotes
extends Node
## The two papers of the petrol station that are read where they hang and lie: the notice of a missing cow on the outer side
## of the glass door (ear tag 0417, "do not approach"), and what the cashier has left on the counter. E reads them, each for
## themselves; whoever stands before the notice reads it aloud (`RiversideStory`). The words are in the player's language.

enum Which { MISSING, CASHIER }

const CASHIER_NOTE: PackedScene = preload("res://assets/items/models/item_note_cashier.glb")
const TEXTS: Dictionary[Which, String] = {Which.MISSING: "ITEM_TEXT_NOTE_MISSING", Which.CASHIER: "ITEM_TEXT_NOTE_CASHIER"}
const RUSTLE: String = "res://assets/audio/papers/paper_turn_%d.wav"
const RUSTLE_DB: float = -8.0
const RUSTLE_REACH: float = 8.0
## The sheet on the door: its size (metres) and its place under the plate OPEN, in the plate's own space.
const SHEET: Vector2 = Vector2(0.3, 0.4)
const UNDER_THE_PLATE: Vector3 = Vector3(0.0, -0.71, 0.004)
const BIGGER: float = 1.25
## What the hand feels of it reaches this far out before the glass (metres): the leaf of the door is thicker than the sheet,
## and whoever looks at the paper wants the paper, not the door.
const BEFORE_THE_GLASS: float = 0.12
const PAPER: Color = Color(0.66, 0.63, 0.53)
const TAPE: Color = Color(0.5, 0.44, 0.3)
const INK: Color = Color(0.13, 0.12, 0.12)
const RED: Color = Color(0.42, 0.1, 0.07)
## Its lines from the top: the key, how high the line stands, the box of the letters.
const LINES: Array[Array] = [
	["NOTICE_MISSING", 0.155, Vector2(0.27, 0.05)], ["NOTICE_LIVESTOCK", 0.098, Vector2(0.27, 0.05)],
	["NOTICE_TAG", 0.03, Vector2(0.27, 0.05)], ["NOTICE_SEEN", -0.032, Vector2(0.27, 0.03)], ["NOTICE_ROAD", -0.064, Vector2(0.27, 0.03)],
	["NOTICE_KEEP_OFF", -0.108, Vector2(0.27, 0.036)], ["NOTICE_CALL", -0.152, Vector2(0.27, 0.03)],
]
const IN_RED: Array[String] = ["NOTICE_MISSING", "NOTICE_KEEP_OFF"]
## On the counter, flat, its top away from whoever comes to pay (the model's space).
const ON_COUNTER: Vector3 = Vector3(1581.62, 10.186, -100.45)
const NOTE_SCALE: float = 1.35

## The notice in the world, for whoever looks at it.
var notice: Node3D
var door: ShopDoor


static func create(station: Node3D, door: ShopDoor) -> ShopNotes:
	var made: ShopNotes = ShopNotes.new()
	made.name = "ShopNotes"
	made.door = door
	station.add_child(made)
	made._hang_the_notice()
	made._lay_the_note(station)
	return made


func _hang_the_notice() -> void:
	notice = Node3D.new()
	notice.name = "Notice"
	var plate: Node3D = door.plate()
	plate.get_parent().add_child(notice)
	notice.transform = Transform3D(plate.basis.orthonormalized().scaled(Vector3(BIGGER, BIGGER, 1.0)), plate.position + plate.basis.orthonormalized() * UNDER_THE_PLATE)
	FarmThings.box(notice, Vector3(SHEET.x, SHEET.y, 0.002), Vector3.ZERO, PAPER)
	for corner: Vector2 in [Vector2(-1.0, 1.0), Vector2(1.0, 1.0), Vector2(-1.0, -1.0)] as Array[Vector2]:
		var strip: MeshInstance3D = FarmThings.box(notice, Vector3(0.06, 0.018, 0.003), Vector3(corner.x * SHEET.x * 0.47, corner.y * SHEET.y * 0.48, 0.001), TAPE)
		strip.rotation.z = -PI / 4.0 * corner.x * corner.y
	for line: Array in LINES:
		FarmThings.written(notice, str(line[0]), Vector3(0.0, float(line[1]), 0.0025), line[2] as Vector2, RED if IN_RED.has(str(line[0])) else INK)
	_can_be_read(notice, Which.MISSING, Vector3(SHEET.x, SHEET.y, BEFORE_THE_GLASS), Vector3(0.0, 0.0, BEFORE_THE_GLASS * 0.5))


func _lay_the_note(station: Node3D) -> void:
	var note: Node3D = PsxMaterial.spawn(CASHIER_NOTE)
	note.name = "CashierNote"
	station.add_child(note)
	note.transform = Transform3D(Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP).rotated(Vector3.UP, 0.14).scaled(Vector3.ONE * NOTE_SCALE), ON_COUNTER)
	_can_be_read(note, Which.CASHIER, Vector3(0.18, 0.18, 0.05), Vector3(0.0, 0.075, 0.0))


func _can_be_read(paper: Node3D, which: Which, size: Vector3, middle: Vector3) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Paper"
	body.collision_layer = VehicleParts.LAYER
	body.collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = middle
	body.add_child(shape)
	paper.add_child(body)
	var use: Interactable = Graybox.add_interactable(body, "PROMPT_READ")
	use.hand = &"take"
	use.shows = paper
	# Only read: the host has nothing to decide.
	use.is_local = true
	use.interacted.connect(func(player: Player) -> void:
		_rustle(paper.global_position)
		player.show_message(TEXTS[which]))


func _rustle(at: Vector3) -> void:
	var speaker: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	speaker.stream = load(RUSTLE % randi_range(1, 2)) as AudioStream
	speaker.volume_db = RUSTLE_DB
	speaker.max_distance = RUSTLE_REACH
	speaker.bus = Settings.BUS_SFX
	speaker.finished.connect(speaker.queue_free)
	add_child(speaker)
	speaker.global_position = at
	speaker.play()
