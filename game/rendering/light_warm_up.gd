class_name LightWarmUp
extends Node3D
## What a player takes out of the pocket in the dark (the phone with its lamp, the flashlight and its beam) is drawn once behind the first
## loading picture. Without it the first press of the light key in a game stood still for up to half a second on a machine that had never run it:
## at the end of the broken bridge, or wherever that press was (measured: tools/qa, `first_light`). With them goes one of every other kind of
## thing a hand can hold (HeldLook: Arman's camcorder has none of its own) and the wet hand on a door, whose shader is met only in the
## middle of a scare: `first_tape`, `first_fridge`.

## As long as the loading picture is sure to be there (LevelLoader.COVERED_FRAMES).
const FRAMES: int = 3
## Before the eyes, and no bigger than this share of itself.
const AHEAD: float = 0.5
const SMALL: float = 0.05
## Whatever is lit by a light that burns so low looks as it did; the card draws it like any other.
const ENERGY: float = 0.01
const KINDS: Array[StringName] = [ItemCatalog.PHONE, ItemCatalog.FLASHLIGHT, ItemCatalog.FLASHLIGHT_YELLOW, ItemCatalog.FLASHLIGHT_ARMY]
## Bottles and tins of thin glass and sheet metal (seen from both sides), the parts of the pickup (their pictures do not repeat), clear water.
const ONLY_HELD: Array[StringName] = [&"bottle", &"pickup_battery", ItemCatalog.WATER]

static var _is_done: bool = false

var _left: int = FRAMES


## Once in a run of the game: what the card has met it knows until the game is closed.
static func show_once(parent: Node) -> void:
	if _is_done or DisplayServer.get_name() == "headless":
		return
	_is_done = true
	parent.add_child(LightWarmUp.new())


func _ready() -> void:
	name = "LightWarmUp"
	for kind: StringName in KINDS:
		# As everybody else sees it; as its owner does, in the hand; and the phone before the face, with an angle of view of its own. A material makes
		# another shader of each.
		_add_model(kind)
		HeldLook.show(_add_model(kind), 0.0, HeldLook.NEAR)
		if kind == ItemCatalog.PHONE:
			HeldLook.show(_add_model(kind), PhonePose.angle_for(float(get_window().size.y)), HeldLook.NEAR)
	for kind: StringName in ONLY_HELD:
		HeldLook.show(_add_model(kind), 0.0, HeldLook.NEAR)
	WetPalm.on(self, Transform3D(Basis(Vector3.RIGHT, PI / 2.0).scaled(Vector3.ONE * SMALL), Vector3.FORWARD * AHEAD))
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.light_energy = ENERGY
	lamp.omni_range = PocketLight.RANGES[PocketLight.Kind.PHONE]
	add_child(lamp)
	var beam: SpotLight3D = SpotLight3D.new()
	beam.light_energy = ENERGY
	beam.spot_range = Flashlight.FULL_RANGE
	beam.shadow_enabled = true
	beam.light_projector = TorchBeam.picture(ItemCatalog.FLASHLIGHT)
	add_child(beam)
	_go_before_the_eyes()


func _add_model(kind: StringName) -> Node3D:
	var model: Node3D = ItemCatalog.data(kind).model.instantiate() as Node3D
	add_child(model)
	model.position = Vector3(0.0, 0.0, -AHEAD)
	model.scale = Vector3.ONE * SMALL
	var phone: PhoneLook = PhoneLook.inside(model)
	if phone != null:
		phone.dress(PhoneLook.case_of(0))
		phone.set_lamp(true)
	PsxMaterial.apply_to(model)
	if phone == null:
		for node: Node in model.find_children("*_lens", "MeshInstance3D", true, false):
			var glass: MeshInstance3D = node as MeshInstance3D
			glass.set_surface_override_material(0, Flashlight.glowing(glass))
	return model


func _go_before_the_eyes() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null:
		global_transform = camera.global_transform


func _process(_delta: float) -> void:
	_go_before_the_eyes()
	_left -= 1
	if _left < 0:
		queue_free()
