extends Node3D
## Chapter 2 on the artist's farm (docs/chapters/ch2_farmstead.md, docs/story/SCRIPT_2026-12-16.md): the team comes out
## of the corn at the hole in the fence, repairs the farmer's truck and drives out through the gate. Built in code on
## every peer, in the same order, with fixed node names.

const CHAPTER: int = 2
## The artist's ground stops a walker. These slabs right under it only close the pinholes between its triangles; they
## leave out the two places that go deeper: the cellar of the house and the basement of the slaughterhouse (x, z).
const SLAB_TOP: float = -0.35
const SLABS: Array[Rect2] = [
	Rect2(-31.0, -141.0, 81.0, 182.0), Rect2(50.0, -141.0, 25.5, 91.5), Rect2(50.0, -30.5, 25.5, 71.5),
	Rect2(75.5, -141.0, 2.0, 182.0), Rect2(77.5, -141.0, 17.0, 42.0), Rect2(77.5, -82.0, 17.0, 123.0),
	Rect2(94.5, -141.0, 81.5, 182.0),
]
## The track that leaves the farm goes on through a gap in the artist's outer wall. The chapter ends before it, so a
## walker is stopped here, flush with that wall so that nobody gets behind it.
const TRACK_END: AABB = AABB(Vector3(174.6, -1.0, -112.0), Vector3(0.5, 12.0, 64.0))
## Hiding places of the map: marker -> which way one looks out (degrees) and how deep the place is.
const HIDES: Dictionary[String, Vector2] = {
	"hide_barn_sacks": Vector2(90.0, 0.9), "hide_bedroom_wardrobe": Vector2(90.0, 0.9), "hide_closet": Vector2(90.0, 0.9),
	"hide_combine": Vector2(90.0, 0.9), "hide_cowshed_stall": Vector2(270.0, 0.9), "hide_garage_shelf": Vector2(270.0, 0.9),
	"hide_hayloft": Vector2(270.0, 0.9), "hide_haystack": Vector2(90.0, 0.9), "hide_pantry": Vector2(180.0, 0.9),
	"hide_ruined_room": Vector2(225.0, 0.9), "hide_silo": Vector2(180.0, 1.3), "hide_slaughter": Vector2(270.0, 0.9),
	"hide_under_stairs": Vector2(270.0, 0.9),
}
## Pieces of the map that are things of the game: the item lies where the artist put the piece.
const PARTS: Dictionary[String, String] = {
	"item_battery": "car_battery", "item_spare_wheel_spot": "uaz_wheel", "item_jack": "jack", "item_fanbelt": "fan_belt",
	"item_keyring": "car_keys",
}
const ITEM_LIFT: float = 0.12
## The keys hang by the bedroom door: a peg in the wall holds them (and holds them again after a checkpoint).
const PEG: Vector3 = Vector3(0.16, 0.02, 0.14)
const GATE_WIDTH: float = 6.0
## The threshold of the house is 0.4 m, more than anybody steps over: a board lies before it.
const DOOR_STEP: AABB = AABB(Vector3(73.2, 0.1, -40.5), Vector3(0.45, 0.3, 1.4))
const FADE_SECONDS: float = 0.4

var farm: Node3D
var spawn_point: Vector3 = Vector3(76.0, 0.4, 9.0)
var spawn_step: Vector3 = Vector3(1.0, 0.0, 0.0)
## Always night here.
var is_night: bool = true
var narrator: StoryNarrator
var pickup: FarmPickup
var hunters: FarmHunters
var cages: FarmCages
var walk: SackWalk
var heads: CarcassHeads
var gate: VehicleBreakable
var story: FarmsteadStory
var parts: Dictionary[String, WorldItem] = {}

var _black: ColorRect
var _title: Label


func _ready() -> void:
	FarmsteadScenes.register()
	farm = FarmsteadKit.place(self)
	spawn_point = SteppeKit.marker(farm, "spawn_farm") + Vector3(-1.5, 0.3, 0.0)
	var cloth: Material = (farm.find_child("prop_friend_body_covered", true, false) as MeshInstance3D).get_active_material(0)
	_build_slabs()
	_build_door_step()
	SteppeNight.build(self)
	_build_card()
	narrator = StoryNarrator.new()
	narrator.name = "Narrator"
	add_child(narrator)
	pickup = FarmPickup.create(self, FarmsteadKit.take(farm, "vehicle_pickup_placeholder"), cloth)
	_build_parts()
	_build_gate()
	_build_hides()
	_build_body_of_the_friend()
	hunters = FarmHunters.create(self, farm, FarmPickup.AT)
	cages = FarmCages.create(self, farm)
	heads = CarcassHeads.create(self, farm)
	walk = SackWalk.new()
	walk.name = "SackWalk"
	add_child(walk)
	walk.load_sack(cloth)
	story = FarmsteadStory.new()
	story.name = "Story"
	add_child(story)
	story.setup(self, narrator, {
		"pickup": pickup, "hunters": hunters, "cages": cages, "walk": walk, "heads": heads, "gate": gate,
	})
	_build_first_checkpoint()
	StartKit.place(self, spawn_point + Vector3(2.0, 0.0, -1.0), CHAPTER)
	CutscenePlayer.ensure(self)
	RiversideAmbience.create(self)
	DreadDirector.create(self, story)
	add_child(RoomReverb.new())
	MapBounds.add_to(self, preload("res://levels/farmstead/bounds.tres"))


## What RiversideAmbience asks: nobody is led through the corn here.
func is_leading_through_corn() -> bool:
	return false


func _build_slabs() -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Slabs"
	for slab: Rect2 in SLABS:
		_add_box(body, AABB(Vector3(slab.position.x, SLAB_TOP - 0.4, slab.position.y), Vector3(slab.size.x, 0.4, slab.size.y)))
	_add_box(body, TRACK_END)
	add_child(body)


## A child of the farm, so that the farmer's navigation counts it in.
func _build_door_step() -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "DoorStep"
	_add_box(body, DOOR_STEP)
	farm.add_child(body)
	Graybox.visual(body, DOOR_STEP.size, DOOR_STEP.get_center(), Color(0.2, 0.16, 0.12))


static func _add_box(body: StaticBody3D, box: AABB) -> void:
	var shape: CollisionShape3D = CollisionShape3D.new()
	var form: BoxShape3D = BoxShape3D.new()
	form.size = box.size
	shape.shape = form
	shape.position = box.get_center()
	body.add_child(shape)


## The parts of the truck lie where the artist drew them, and cannot be lost.
func _build_parts() -> void:
	for piece: String in ["item_spare_wheel", "prop_jack", "prop_fanbelt"]:
		FarmsteadKit.take(farm, piece).free()
	var keeper: KeyItemKeeper = KeyItemKeeper.new()
	keeper.name = "Keeper"
	keeper.out_of_reach = func(at: Vector3) -> bool: return at.y < -5.0 or FarmsteadRules.corn_at(at) != FarmsteadRules.Corn.SAFE
	add_child(keeper)
	var peg: StaticBody3D = StaticBody3D.new()
	peg.name = "KeyPeg"
	peg.position = SteppeKit.marker(farm, "item_keyring") + Vector3.DOWN * 0.02
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = PEG
	shape.shape = box
	peg.add_child(shape)
	add_child(peg)
	Graybox.visual(peg, PEG, Vector3.ZERO, Color(0.2, 0.15, 0.11))
	for mark: String in PARTS:
		var item: WorldItem = StartKit.WORLD_ITEM.instantiate() as WorldItem
		item.name = mark.to_pascal_case()
		item.data = N2Items.data(PARTS[mark])
		item.position = SteppeKit.marker(farm, mark) + Vector3.UP * ITEM_LIFT
		add_child(item)
		keeper.guard(item)
		parts[PARTS[mark]] = item


## The chained gate: the truck goes through it. It falls outwards (+X), so its own X runs along the fence.
func _build_gate() -> void:
	var lock: MeshInstance3D = FarmsteadKit.take(farm, "prop_gate_padlock")
	lock.free()
	gate = VehicleBreakable.new()
	gate.name = "Gate"
	gate.transform = Transform3D(Basis(Vector3.UP, PI / 2.0), SteppeKit.marker(farm, "marker_gate_lock") * Vector3(1.0, 0.0, 1.0) + Vector3(0.4, 0.0, 0.0))
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(GATE_WIDTH, 2.2, 0.15)
	shape.shape = box
	shape.position.y = 1.1
	gate.add_child(shape)
	for side: float in [-1.0, 1.0]:
		var leaf: MeshInstance3D = FarmsteadKit.take(farm, "farm_gate_left" if side < 0.0 else "farm_gate_right")
		# A leaf runs from its hinge along +X: from each post towards the middle.
		leaf.position.x = GATE_WIDTH / 2.0 * side
		leaf.rotation.y = 0.0 if side < 0.0 else PI
		gate.add_child(leaf)
	add_child(gate)


func _build_hides() -> void:
	for mark: String in HIDES:
		var spot: HideSpot = HideSpot.new()
		spot.name = mark.to_pascal_case()
		spot.bare = true
		spot.size = Vector3(0.9, 1.7, HIDES[mark].y)
		spot.position = SteppeKit.marker(farm, mark)
		spot.rotation_degrees.y = HIDES[mark].x
		Graybox.add_interactable(spot)
		add_child(spot)


## Arman under the sackcloth, in the barn with the cages.
func _build_body_of_the_friend() -> void:
	var at: Vector3 = SteppeKit.marker(farm, "marker_friend_body")
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "FriendBody"
	body.collision_layer = VehicleParts.LAYER
	body.position = at + Vector3.UP * 0.25
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(1.9, 0.5, 0.9)
	shape.shape = box
	body.add_child(shape)
	add_child(body)
	Graybox.add_interactable(body, "F2_PROMPT_SACK").interacted.connect(func(_player: Player) -> void: story.find_body(at))


func _build_first_checkpoint() -> void:
	var point: GatedCheckpoint = GatedCheckpoint.new()
	point.name = "Checkpoint0"
	point.checkpoint_id = "cp2_0"
	point.level_index = FarmsteadStory.LEVEL_INDEX
	point.size = Vector3(7.0, 2.0, 5.0)
	point.position = spawn_point
	add_child(point)


# ---- the dark ------------------------------------------------------------------------------------------------

func _build_card() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "Card"
	add_child(layer)
	_black = ColorRect.new()
	_black.color = Color(0.0, 0.0, 0.0, 0.0)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_black)
	_title = Label.new()
	_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.modulate.a = 0.0
	layer.add_child(_title)


## This peer only: the screen is black for `seconds` with a line on it, then comes back.
func blackout(key: String, seconds: float) -> void:
	_title.text = tr(key)
	var tween: Tween = create_tween()
	tween.tween_property(_black, "color:a", 1.0, FADE_SECONDS)
	tween.tween_property(_title, "modulate:a", 1.0, 0.3)
	tween.tween_interval(maxf(seconds - FADE_SECONDS, 0.1))
	tween.tween_property(_title, "modulate:a", 0.0, 0.3)
	tween.tween_property(_black, "color:a", 0.0, 1.2)
