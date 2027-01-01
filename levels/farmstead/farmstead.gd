extends Node3D
## Chapter 2 on the artist's farm (docs/chapters/ch2_farmstead.md, docs/story/SCRIPT_2026-12-22.md): the team rides in
## through the corn towards the lanterns, crawls through the gap in the fence, repairs the farmer's truck in his garage
## and drives out through the gate. Built in code on every peer, in the same order, with fixed node names.

const CHAPTER: int = 2
## The artist's ground stops a walker. These slabs right under it only close the pinholes between its triangles. They lie
## under the yard alone, thin enough to stay above the ceilings of the tunnels, and leave out every way down (x, z).
const SLAB_TOP: float = -0.35
const SLAB_THICK: float = 0.12
const SLAB_AREA: Rect2 = Rect2(-2.0, -112.0, 144.0, 116.0)
const WAYS_DOWN: Array[Rect2] = [
	# The cellar of the house, the basement of the slaughterhouse, the hatch of the hay barn, the hole in the cowshed.
	Rect2(50.0, -49.5, 25.5, 19.0), Rect2(77.5, -99.0, 17.0, 17.0), Rect2(17.0, -35.0, 4.5, 6.0), Rect2(36.5, -33.0, 4.5, 6.0),
	# The pit of the garage, the pit of the hangar, the hut of the shelter.
	Rect2(91.5, -71.5, 8.0, 3.0), Rect2(112.5, -23.0, 3.0, 10.5), Rect2(75.5, -79.0, 6.0, 8.0),
]
## Each of the pinholes of the ground round the yard (FarmsteadKit.PINHOLES) has a plate, this far under the ground.
const PLATE: float = 0.3
const PLATE_UNDER: float = 0.02
## The track that leaves the farm goes on through a gap in the artist's outer wall, past the end of the chapter
## (`marker_exit_end`). Invisible walls lead along both sides of it and close it (x, z).
const TRACK_WALL: Array[Vector2] = [
	Vector2(174.5, -91.5), Vector2(186.5, -109.0), Vector2(196.5, -122.0), Vector2(204.5, -134.0), Vector2(212.0, -146.5),
	Vector2(227.0, -138.5), Vector2(217.0, -120.0), Vector2(206.0, -104.0), Vector2(194.0, -89.5), Vector2(184.0, -78.5),
	Vector2(174.5, -69.0), Vector2(174.5, -59.5),
]
const TRACK_WALL_HEIGHT: float = 14.0
const TRACK_WALL_THICK: float = 0.4
const HIDE_HEIGHT: float = 1.7
## Under this table: a paper lies on it, so the spot ends below its top.
const LOW_HIDE: String = "hide_summer_kitchen_table"
const UNDER_TABLE: float = 0.7
## Hiding places of the map: marker -> which way one looks out (degrees) and how deep the place is: his face comes to its
## front. Under something low the front is further off, or one would see no more of him than his belt.
const HIDES: Dictionary[String, Vector2] = {
	"hide_barn_sacks": Vector2(90.0, 0.9), "hide_bedroom_wardrobe": Vector2(90.0, 0.5), "hide_closet": Vector2(270.0, 0.9),
	"hide_combine": Vector2(250.0, 0.9), "hide_cowshed_stall": Vector2(270.0, 0.9), "hide_garage_shelf": Vector2(270.0, 0.9),
	"hide_hayloft": Vector2(270.0, 0.9), "hide_haystack": Vector2(90.0, 0.9), "hide_pantry": Vector2(180.0, 0.9),
	"hide_ruined_room": Vector2(225.0, 0.9), "hide_silo": Vector2(180.0, 1.3), "hide_slaughter": Vector2(270.0, 0.9),
	"hide_under_stairs": Vector2(0.0, 2.3), "hide_drying_sheets": Vector2(180.0, 0.9), "hide_grandpa_wardrobe": Vector2(90.0, 0.5),
	"hide_hangar_bales": Vector2(180.0, 0.9), "hide_hangar_catwalk_end": Vector2(90.0, 0.9), "hide_hangar_tank": Vector2(270.0, 0.9),
	"hide_hangar_tyres": Vector2(180.0, 0.9), "hide_hangar_under_truck": Vector2(180.0, 1.4), "hide_nw_wardrobe": Vector2(90.0, 0.5),
	"hide_summer_kitchen_table": Vector2(180.0, 0.9), "hide_under_back_stair": Vector2(234.0, 0.9),
}
## On one's feet only in a wardrobe and up to the waist in the grain of the silo; flat under the truck and in the hay; huddled
## everywhere else.
const STANDS_IN: Array[String] = [
	"hide_bedroom_wardrobe", "hide_grandpa_wardrobe", "hide_nw_wardrobe", "hide_landing_wardrobe", "hide_silo",
]
const LIES_IN: Array[String] = ["hide_hangar_under_truck", "hide_hayloft", "hide_haystack"]
## So far from the artist's mark (the world): with the back to a wall, behind what stands there, out of the
## machine's iron, so near the edge of the truck that one sees his face.
const MOVED: Dictionary[String, Vector3] = {
	"hide_barn_sacks": Vector3(0.95, 0.0, -0.12), "hide_closet": Vector3(-0.2, 0.0, -0.7), "hide_combine": Vector3(0.05, 0.0, 0.6),
	"hide_drying_sheets": Vector3(-1.64, 0.0, 0.0), "hide_garage_shelf": Vector3(0.0, 0.0, 0.15), "hide_hangar_catwalk_end": Vector3(-0.25, 0.0, 0.0),
	"hide_hangar_tank": Vector3(0.7, 0.0, 0.05), "hide_hangar_tyres": Vector3(-0.4, 0.0, -0.8), "hide_hangar_under_truck": Vector3(0.0, 0.0, 0.5),
	"hide_pantry": Vector3(0.0, 0.0, -0.2), "hide_ruined_room": Vector3(-0.05, 0.0, -0.1), "hide_summer_kitchen_table": Vector3(0.7, 0.0, 0.0),
	"hide_under_stairs": Vector3(-0.3, 0.0, -0.2),
}
## Lower than the floor of the place (its own space): up to the neck in the grain.
const SEATS: Dictionary[String, Vector3] = {"hide_silo": Vector3(0.0, -0.55, 0.0)}
## Where one stands who comes out, and he who listens there (the place's own space): over the edge of the machine, before
## the hatch of the silo, on this side of the table, past the torn door. Everywhere else straight ahead (HideSpot).
const WAYS_OUT: Dictionary[String, Vector3] = {
	"hide_combine": Vector3(0.0, 0.0, -2.2), "hide_drying_sheets": Vector3(0.0, 0.0, -1.24),
	"hide_silo": Vector3(0.0, -0.06, -3.7), "hide_under_back_stair": Vector3(0.0, 0.0, -1.6),
}
## The map has bare ground there: a heap of hay to lie under, of the same hay as this piece of it.
const IN_HAY: Array[String] = ["hide_hayloft", "hide_haystack"]
const HAY_LIKE: String = "ug_cover_haybarn_hay"
## The wardrobes one can stand in: their doors close behind whoever hides there. The one on the landing has no mark.
const WARDROBES: Dictionary[String, String] = {
	"hide_bedroom_wardrobe": "house_bedroom_wardrobe", "hide_grandpa_wardrobe": "house_grandpa_wardrobe",
	"hide_nw_wardrobe": "house_nw_wardrobe",
}
## Somebody hid in the bedroom before them: so high over the foot of the door they cut what they had learned.
const SCRATCH_HIGH: float = 1.66
const LANDING_WARDROBE: Vector3 = Vector3(52.5, 3.6, -35.35)
## The parts of the truck: the item and the artist's place for it, one word for both (`part_spawn_<word>_01`; `_02` is
## the other place he drew for it).
const PARTS: Dictionary[String, String] = {
	"fuel_can": "pickup_fuel", "battery": "pickup_battery", "wheel": "pickup_wheel", "jack": "pickup_jack",
	"fanbelt": "pickup_belt", "key": "pickup_keys",
}
const SPARES: String = "res://game/items/flashlight_spares.gd"
const ITEM_LIFT: float = 0.12
## Where Arman hangs: the artist's mark (the height of the wrists, the middle between his two irons; the arm that is left is
## in the one on his right, the other iron is empty, and the hook holds his back), or a place reckoned from the two middle cages of the
## basement for a map without it: so far before their doors, so high over the floor, under a ceiling so high.
const FRIEND_MARK: String = "marker_arman_hang"
const FRIEND_IRON_ASIDE: float = 0.6
const FRIEND_ARM_ASIDE: float = 0.95
const FRIEND_CAGES: Array[String] = ["cage_drop_02", "cage_drop_03"]
const FRIEND_BEFORE_CAGES: float = 5.07
const FRIEND_WRIST: float = 2.0
const BASEMENT_CEILING: float = 2.7
## He is not quite square to them.
const FRIEND_YAW: float = PI + 0.22
## The artist's sackcloth in the barn (with a body under it in his older maps): ours lies there once it has been brought.
const SACKCLOTHS: Array[String] = ["prop_friend_body_covered", "prop_friend_sacking_empty"]
## The keys hang by the bedroom door. The top of their ring from inside, in the model's own space (it lies flat there).
const KEYS_LOOP: Vector3 = Vector3(0.0025, 0.001, 0.0325)
## The thresholds of the house are 0.4 m, more than anybody steps over: a board lies before the main and the north door.
const DOOR_STEPS: Array[AABB] = [
	AABB(Vector3(73.2, 0.1, -40.5), Vector3(0.45, 0.3, 1.4)), AABB(Vector3(66.4, 0.1, -59.4), Vector3(1.4, 0.3, 0.55)),
]
## The team's bikes stand at the start of the path through the corn, as many as there are players (TeamBikes).
const BIKE_COUNT: int = 4

var farm: Node3D
var spawn_point: Vector3 = Vector3(78.0, 1.7, 92.0)
var spawn_step: Vector3 = Vector3(1.0, 0.0, 0.0)
## Always night here.
var is_night: bool = true
var narrator: StoryNarrator
var pickup: FarmPickup
var hunters: FarmHunters
var cages: FarmCages
## His fourteen numbers, on the wall across from the cages.
var board: HerdBoard
## Wardrobes, drawers, lids and fridges.
var furniture: Openables
## The one in the kitchen, where the best food of the house is.
var fridge: FridgeStore
var carry: FarmCarry
var walk: SackWalk
## The lamps that go out, part after part.
var dusk: FarmDusk
## What he carried: it stays in the barn.
var sack: FarmSack
var heads: CarcassHeads
var crows: FarmCrows
## Arman, hung up in the basement.
var arman: ArmanRemains
var gate: YardGate
var garage_gate: GarageGate
var story: FarmsteadStory
## The taking, the basement, the tunnels and the key at his belt.
var under: FarmUnderground
## The storm, the stalled truck and the cow behind the gate.
var finale: FarmFinale
## The newspapers and the diary of the farmer.
var papers: Papers
## The two ways in and who is still outside (FarmFence).
var fence: FarmFence
## One for each of them: whoever rode here finds no others.
var bikes: TeamBikes
var parts: Dictionary[String, WorldItem] = {}
## What of it somebody has lost, and how it is found again.
var lost: LostThings
## Whoever lives in the house, and what else waits for them here.
var scares: FarmsteadScares


func _ready() -> void:
	PhoneMemory.it_is(PhoneMemory.AT_THE_FARM)
	FarmsteadScenes.register()
	FarmTalks.set_moods()
	farm = FarmsteadKit.place(self)
	# Some 90 m before the fence, where the field of the steppe ends: whoever begins the chapter here stands there.
	spawn_point = SteppeKit.marker(farm, "spawn_farm") + Vector3.UP * 0.3
	var cloth: Material = _take_sackcloth()
	_build_slabs()
	_build_track_walls()
	_build_door_step()
	fence = FarmFence.create(self, farm)
	_build_bikes()
	bikes = TeamBikes.create(self)
	bikes.follows_the_team = false
	SteppeNight.build_farm(self, SteppeNight.HEADING - FieldJoin.HALF_TURN)
	FieldJoin.add_steppe(self, farm)
	FarmAhead.create(self, farm, Transform3D.IDENTITY)
	narrator = StoryNarrator.new()
	narrator.name = "Narrator"
	add_child(narrator)
	pickup = FarmPickup.create(self, cloth)
	_build_parts()
	gate = YardGate.create(self, farm)
	garage_gate = GarageGate.create(self, farm)
	furniture = Openables.create(self, farm)
	_build_hides()
	TableCrawl.create(self, farm)
	_build_body_of_the_friend()
	hunters = FarmHunters.create(self, farm, FarmPickup.AT)
	HisLight.create(self, hunters.farmer, farm, narrator)
	cages = FarmCages.create(self, farm)
	board = HerdBoard.create(self, farm, cages)
	board.friend = arman
	carry = FarmCarry.create(self, hunters.farmer, cages)
	hunters.farmer.throat.watch_lamps(farm)
	heads = CarcassHeads.create(self, farm)
	crows = FarmCrows.create(self, farm)
	_build_spare_flashlights()
	var supplies: FarmSupplies = FarmSupplies.create(self, furniture)
	FarmLarder.create(self, furniture)
	FarmFinds.create(self, farm, furniture)
	WireSparks.create(self, farm)
	walk = SackWalk.new()
	walk.name = "SackWalk"
	add_child(walk)
	walk.load_sack(cloth)
	sack = FarmSack.create(self, cloth)
	dusk = FarmDusk.create(self, farm, pickup)
	fridge = FridgeStore.create(self, farm, furniture, supplies, dusk)
	finale = FarmFinale.create(self, farm, pickup.vehicle, hunters, narrator)
	story = FarmsteadStory.new()
	story.name = "Story"
	add_child(story)
	story.setup(self, narrator, {
		"pickup": pickup, "hunters": hunters, "cages": cages, "carry": carry, "walk": walk, "heads": heads, "crows": crows, "gate": gate,
		"garage_gate": garage_gate, "finale": finale, "sack": sack, "arman": arman, "board": board, "dusk": dusk,
	})
	StepLines.create(self, narrator, hunters.farmer)
	under = FarmUnderground.create(self, farm, story, {"pickup": pickup, "hunters": hunters, "cages": cages, "carry": carry})
	lost = LostThings.create(self, parts, {
		"story": story, "pickup": pickup, "cages": cages, "carry": carry, "farmer": hunters.farmer, "board": board, "belt": under.belt,
	})
	story.lost = lost
	arman.may_be_seen = func() -> bool: return story.phase != FarmsteadStory.Phase.BASEMENT or under.shown.has_turned_away()
	_build_first_checkpoint()
	FarmGapRule.create(self)
	StartKit.place(self, spawn_point + Vector3(2.0, 0.0, -1.0), CHAPTER)
	CutscenePlayer.ensure(self)
	RiversideAmbience.create(self)
	RoomLight.create(self, farm, RoomPlans.farm())
	BloodMarks.create(self, BloodPlaces.farm())
	LampShadows.create(self)
	LampHum.create(self)
	LampMoths.create(self, farm, ["light_s_farm_yard"])
	GroundSpots.create(self)
	AirDust.create(self)
	DreadDirector.create(self, story)
	scares = FarmsteadScares.create(self, farm, ScareDirector.create(self, story), story, hunters, furniture)
	Poltergeist.create(self, furniture, scares.director, hunters.farmer)
	add_child(RoomReverb.new())
	MapBounds.add_to(self, preload("res://levels/farmstead/bounds.tres"))
	papers = Papers.create(self, farm)
	papers.is_below_open = false
	under.ways_changed.connect(func(is_open: bool) -> void: papers.is_below_open = is_open)


## Nobody hands anything over here (PlaceRules).
func is_calm() -> bool:
	return false


## What RiversideAmbience asks: the last of the tall corn, on the way in from the steppe.
func is_leading_through_corn() -> bool:
	var ride: FieldRide = get_node_or_null(NodePath(FieldRide.NODE_NAME)) as FieldRide
	return ride != null and ride.is_on_the_way() and ride.is_in_tall_corn()


func _build_slabs() -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Slabs"
	for slab: Rect2 in slabs(SLAB_AREA, WAYS_DOWN):
		_add_slab(body, slab, SLAB_TOP)
	add_child(body)
	StepSurface.mark(body, StepSurface.MAP, StepSurface.FARM_GRID)
	var heights: PackedFloat32Array = FarmsteadKit.pinhole_heights(farm, SLAB_TOP)
	for index: int in FarmsteadKit.PINHOLES.size():
		var hole: Vector2 = FarmsteadKit.PINHOLES[index]
		_add_slab(body, Rect2(hole - Vector2.ONE * PLATE / 2.0, Vector2.ONE * PLATE), heights[index] - PLATE_UNDER)


static func _add_slab(body: StaticBody3D, slab: Rect2, top: float) -> void:
	_add_box(body, AABB(Vector3(slab.position.x, top - SLAB_THICK, slab.position.y), Vector3(slab.size.x, SLAB_THICK, slab.size.y)))


func _build_track_walls() -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "TrackWalls"
	for index: int in TRACK_WALL.size() - 1:
		var along: Vector2 = TRACK_WALL[index + 1] - TRACK_WALL[index]
		var middle: Vector2 = TRACK_WALL[index] + along / 2.0
		_add_box(body, AABB(Vector3.ZERO, Vector3(along.length() + TRACK_WALL_THICK, TRACK_WALL_HEIGHT, TRACK_WALL_THICK)))
		var shape: CollisionShape3D = body.get_child(index) as CollisionShape3D
		shape.position = Vector3(middle.x, TRACK_WALL_HEIGHT / 2.0 - 3.0, middle.y)
		shape.rotation.y = -along.angle()
	add_child(body)


## An area without its holes, as rectangles side by side.
static func slabs(whole: Rect2, holes: Array[Rect2]) -> Array[Rect2]:
	var left: Array[Rect2] = [whole]
	for hole: Rect2 in holes:
		var next: Array[Rect2] = []
		for area: Rect2 in left:
			next.append_array(_around(area, hole))
		left = next
	return left


static func _around(area: Rect2, hole: Rect2) -> Array[Rect2]:
	var cut: Rect2 = area.intersection(hole)
	if not cut.has_area():
		return [area]
	var parts_left: Array[Rect2] = [
		Rect2(area.position, Vector2(cut.position.x - area.position.x, area.size.y)),
		Rect2(Vector2(cut.end.x, area.position.y), Vector2(area.end.x - cut.end.x, area.size.y)),
		Rect2(Vector2(cut.position.x, area.position.y), Vector2(cut.size.x, cut.position.y - area.position.y)),
		Rect2(Vector2(cut.position.x, cut.end.y), Vector2(cut.size.x, area.end.y - cut.end.y)),
	]
	return parts_left.filter(func(part: Rect2) -> bool: return part.has_area())


## A child of the farm, so that the farmer's navigation counts it in.
func _build_door_step() -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "DoorStep"
	StepSurface.mark(body, &"wood")
	farm.add_child(body)
	for step: AABB in DOOR_STEPS:
		_add_box(body, step)
		Graybox.visual(body, step.size, step.get_center(), Color(0.2, 0.16, 0.12))


static func _add_box(body: StaticBody3D, box: AABB) -> void:
	var shape: CollisionShape3D = CollisionShape3D.new()
	var form: BoxShape3D = BoxShape3D.new()
	form.size = box.size
	shape.shape = form
	shape.position = box.get_center()
	body.add_child(shape)


## The parts of the truck lie where the artist drew them, and cannot be lost.
func _build_parts() -> void:
	var keeper: KeyItemKeeper = KeyItemKeeper.new()
	keeper.name = "Keeper"
	keeper.out_of_reach = func(at: Vector3) -> bool: return at.y < -5.0 or FarmsteadRules.corn_at(at) != FarmsteadRules.Corn.SAFE
	add_child(keeper)
	for part: String in PARTS:
		var item: WorldItem = StartKit.WORLD_ITEM.instantiate() as WorldItem
		item.name = "Part" + part.to_pascal_case()
		item.data = N2Items.data(PARTS[part])
		item.position = SteppeKit.marker(farm, "part_spawn_%s_01" % part) + Vector3.UP * ITEM_LIFT
		add_child(item)
		if part == "key":
			item.hang(_on_the_nail(item.data))
		keeper.guard(item)
		parts[PARTS[part]] = item
	_lay_the_spanner(keeper)


## The spanner of the farmer lies behind the bare hub, where he dropped it.
func _lay_the_spanner(keeper: KeyItemKeeper) -> void:
	var spanner: WorldItem = StartKit.WORLD_ITEM.instantiate() as WorldItem
	spanner.name = "Spanner"
	spanner.data = N2Items.data(FarmPickup.SPANNER)
	spanner.transform = pickup.vehicle.transform * Transform3D(Basis(Vector3.UP, 0.8), FarmPickup.SPANNER_AT)
	add_child(spanner)
	keeper.guard(spanner)
	parts[FarmPickup.SPANNER] = spanner


## The bunch of keys on the artist's nail: its ring over the nail, the keys down.
func _on_the_nail(keys: ItemData) -> Transform3D:
	var nail: MeshInstance3D = farm.find_child("farm_house_key_nail", true, false) as MeshInstance3D
	var iron: AABB = nail.global_transform * nail.get_aabb()
	var down: Basis = Basis(Vector3.RIGHT, -PI / 2.0)
	var over: Vector3 = Vector3(iron.get_center().x, iron.end.y, lerpf(iron.position.z, iron.end.z, 0.65))
	return Transform3D(down, over - down * (KEYS_LOOP + Vector3.UP * keys.model_lift()))


## One by one, where the team goes anyway, as the old ones die (`FlashlightSpares`, which comes with the items of the new
## script; without it the kit's flashlights are all there is).
func _build_spare_flashlights() -> void:
	if ResourceLoader.exists(SPARES):
		(load(SPARES) as GDScript).call(&"create", self, FarmsteadKit.spare_flashlights(farm))


func _build_hides() -> void:
	for mark: String in HIDES:
		var spot: HideSpot = _hide(mark, SteppeKit.marker(farm, mark), HIDES[mark], UNDER_TABLE if mark == LOW_HIDE else HIDE_HEIGHT)
		if WARDROBES.has(mark):
			furniture.shelter(spot, WARDROBES[mark])
			HideCover.hang_clothes(spot)
	var landing: HideSpot = _hide("hide_landing_wardrobe", LANDING_WARDROBE, Vector2(270.0, 0.5))
	furniture.shelter(landing, "house_landing_wardrobe")
	HideCover.hang_clothes(landing)
	WoodScratch.in_wardrobe(furniture, WARDROBES["hide_bedroom_wardrobe"], "HIM_SCRATCH_WARDROBE", SCRATCH_HIGH)


func _hide(called: String, at: Vector3, way: Vector2, height: float = HIDE_HEIGHT) -> HideSpot:
	var spot: HideSpot = HideSpot.new()
	spot.name = called.to_pascal_case()
	spot.bare = true
	spot.size = Vector3(0.9, height, way.y)
	spot.hide_as(HideSpot.Pose.STAND if STANDS_IN.has(called) else (HideSpot.Pose.LIE if LIES_IN.has(called) else HideSpot.Pose.HUDDLE))
	spot.position = at + MOVED.get(called, Vector3.ZERO)
	spot.rotation_degrees.y = way.x
	spot.seat = SEATS.get(called, Vector3.ZERO)
	spot.way_out = WAYS_OUT.get(called, Vector3.ZERO)
	var use: Interactable = Graybox.add_interactable(spot)
	add_child(spot)
	if IN_HAY.has(called):
		var heap: HayHeap = HayHeap.make((farm.find_child(HAY_LIKE, true, false) as MeshInstance3D).get_active_material(0), called.hash())
		spot.add_child(heap)
		use.shows = heap
	var cover: HideCover = HideCover.dress(spot, called, farm)
	if cover != null:
		use.shows = cover
	return spot


## The artist's sackcloth goes; its material stays in use for the sack and the pickup.
func _take_sackcloth() -> Material:
	for called: String in SACKCLOTHS:
		var sheet: MeshInstance3D = farm.find_child(called, true, false) as MeshInstance3D
		if sheet != null:
			var cloth: Material = sheet.get_active_material(0)
			sheet.get_parent().remove_child(sheet)
			sheet.queue_free()
			return cloth
	push_error("Farmstead: the map has no sackcloth")
	return null


## Arman, dead, by one wrist on a chain, opposite the cages in the basement of the slaughterhouse. Nobody comes there before
## the farmer brings them.
func _build_body_of_the_friend() -> void:
	var floor_y: float = SteppeKit.marker(farm, FRIEND_CAGES[0]).y
	if farm.find_child(FRIEND_MARK, true, false) != null:
		var iron: Vector3 = SteppeKit.marker(farm, FRIEND_MARK) + Vector3.RIGHT * FRIEND_IRON_ASIDE
		arman = ArmanRemains.create(self, iron, floor_y, PI, 0.0, FRIEND_ARM_ASIDE)
	else:
		var middle: Vector3 = (SteppeKit.marker(farm, FRIEND_CAGES[0]) + SteppeKit.marker(farm, FRIEND_CAGES[1])) / 2.0
		arman = ArmanRemains.create(self, middle + Vector3(0.0, FRIEND_WRIST, FRIEND_BEFORE_CAGES), floor_y, FRIEND_YAW, BASEMENT_CEILING - FRIEND_WRIST)
	arman.looked_at.connect(func(_player: Player) -> void: story.find_body(arman.body.bone_position(&"chest")))


## The world position of the gap under the fence (FarmGapRule, the monsters' 60 s rule).
var gap_point: Vector3:
	get:
		return SteppeKit.marker(farm, "marker_fence_crawl_out")


## True while `point` is outside the fence (in the corn).
func is_outside_fence(point: Vector3) -> bool:
	return not FarmFence.is_inside(point)


## True at the gap itself, not in the corn on the way to it (FarmGapRule: the minute runs from there).
func is_near_gap(point: Vector3) -> bool:
	return FarmFence.is_near_gap(point)


## The team's bikes, for riders and for whoever begins the chapter here (SeamlessCut puts riders in their saddles).
func _build_bikes() -> void:
	for index: int in BIKE_COUNT:
		var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
		bike.name = "Bike%d" % index
		# As fast as on the roads before (without it a bike does 14 m/s: they were at the fence at once).
		bike.max_speed = SteppeStory.RIDE_SPEED * VehicleRules.FRIEND_LEAD
		bike.position = SteppeKit.marker(farm, "marker_arrive_bike_%02d" % (index + 1)) + Vector3.UP * 0.2
		add_child(bike)


func _build_first_checkpoint() -> void:
	var point: GatedCheckpoint = GatedCheckpoint.new()
	# Not while she runs them past it: the story takes it as soon as they are at the fence.
	point.arm(not story.is_in_the_field())
	point.name = "Checkpoint0"
	point.checkpoint_id = FarmsteadStory.FIRST_CHECKPOINT
	point.level_index = FarmsteadStory.LEVEL_INDEX
	point.size = Vector3(7.0, 2.0, 5.0)
	point.position = spawn_point
	add_child(point)
