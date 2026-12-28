class_name ItemGrip
extends RefCounted
## How a hand holds one kind of item: where on the item the palm is, how the item is turned in the hand and where the
## hand is in front of the eyes. The palm points are fractions of the item model's own bounds (0 = the low end of that
## axis, 1 = the high end; for the item models -Z is the front, +Y the top), so a remade model keeps its grip.
## One table for every peer: the carrier and everybody watching place the item and the arm the same way.

enum Style {
	## One hand, in front of the body where its carrier can see it (most things).
	ONE_HAND,
	## The right hand on the grip and the left one further along (a long thing; nothing of the kind is in the game now).
	TWO_HANDS,
	## Carried by a handle in the right hand, the arm hanging at the side (a full canister, the ladder).
	HANG,
	## Hugged in both arms in front of the belly (the car battery, the wheel).
	HUG,
}

## How the fingers close on it.
enum Fingers {
	## Wrapped round a handle, a bottle, a torch: the knuckles along its long side.
	FIST,
	## Lying on the palm, the fingers under it and the thumb on its edge (a phone, a note, a box).
	FLAT,
	## Small things between the fingers and the thumb (keys, a matchbox, a battery).
	PINCH,
	## Hooked round a carrying handle, the thumb along it (a canister).
	HOOK,
}

## How a hand closes on a thing that was never baked: degrees per finger joint and per thumb joint.
const PLAIN: Dictionary[Fingers, Array] = {
	Fingers.FIST: [Vector3(60.0, 70.0, 40.0), Vector3(10.0, 25.0, 30.0)], Fingers.FLAT: [Vector3(8.0, 12.0, 8.0), Vector3(-10.0, 5.0, 5.0)],
	Fingers.PINCH: [Vector3(45.0, 48.0, 26.0), Vector3(10.0, 20.0, 25.0)], Fingers.HOOK: [Vector3(45.0, 90.0, 60.0), Vector3(10.0, 25.0, 30.0)],
}
## A thing this small is pinched; this flat (thinnest side over the middle one) lies on the palm.
const PINCH_SIZE: float = 0.075
const FLAT_RATIO: float = 0.5
## A long thing held level (a torch, a gun) is gripped with the knuckles tipped up this much, so the wrist stays
## straight behind it instead of bending down.
const LEVEL_TIP: float = deg_to_rad(32.0)
## A thing standing straighter than this (the rise of its long side) is held square, like a bottle.
const UPRIGHT: float = 0.9

## From a held item towards the eyes (back and up), for a flat hold.
const TO_EYES: Vector3 = Vector3(0.0, 0.6, 1.0)
## Where the right palm is in front of the eyes (metres: right, up, forward is -Z), for ONE_HAND and TWO_HANDS.
const HAND: Vector3 = Vector3(0.2, -0.27, -0.44)
## The innate flashlight is the torch model, held like the flashlight item.
const TORCH_MODEL: PackedScene = preload("res://game/items/data/models/flashlight.tscn")
const TORCH_KIND: StringName = &"flashlight"

## Per item file name (game/items/data/<name>.tres). Missing keys: see `_defaults`.
## style, hold (right palm in front of the eyes), turn (degrees, YXZ, of the item against the view), palm and left
## (fractions of the model bounds), faces and left_faces (where the palm faces, seen from the eyes; `faces` is mirrored for
## the left hand), along (which way the thumb points), fingers, aims (the item follows all of the look pitch, not a part of it).
## A torch or a tool held level lies in an upturned palm, the forearm coming from outside: the wrist stays straight.
const UPTURNED: Vector3 = Vector3(0.25, 0.97, 0.0)
## Which way the right forearm comes to a hand held up in front of the body, seen from the eyes (measured with
## tools/capture_holds.tscn): the fingers of a hand with a straight wrist point this way.
const FOREARM: Vector3 = Vector3(-0.28, 0.54, -0.79)
const TABLE: Dictionary[StringName, Dictionary] = {
	&"flashlight": {"palm": Vector3(0.5, 0.45, 0.72), "aims": true, "hold": Vector3(0.2, -0.25, -0.40)},
	&"flashlight_yellow": {"palm": Vector3(0.5, 0.45, 0.72), "aims": true, "hold": Vector3(0.2, -0.25, -0.40)},
	&"flashlight_army": {"palm": Vector3(0.5, 0.45, 0.72), "aims": true, "hold": Vector3(0.2, -0.25, -0.40)},
	&"bottle": {"palm": Vector3(0.5, 0.36, 0.5), "turn": Vector3(-8.0, 0.0, 0.0)},
	&"battery": {"palm": Vector3(0.5, 0.45, 0.5)},
	&"alarm_clock": {"fingers": Fingers.FIST, "along": Vector3.UP, "palm": Vector3(0.5, 0.42, 0.5), "turn": Vector3(10.0, 0.0, 0.0)},
	&"tape": {"fingers": Fingers.FIST, "palm": Vector3(1.0, 0.5, 0.5), "faces": Vector3(-1.0, 0.0, 0.0), "along": Vector3.UP},
	&"lighter": {"fingers": Fingers.PINCH, "palm": Vector3(0.5, 0.35, 0.5), "hold": Vector3(0.15, -0.19, -0.36)},
	&"bike_pump": {"fingers": Fingers.FIST, "palm": Vector3(0.4, 0.5, 0.5), "turn": Vector3(0.0, 55.0, 0.0)},
	&"water": {"palm": Vector3(0.5, 0.36, 0.5), "turn": Vector3(-8.0, 0.0, 0.0)},
	&"energy_drink": {"palm": Vector3(0.5, 0.42, 0.5), "turn": Vector3(-8.0, 0.0, 0.0)},
	&"stone": {"palm": Vector3(0.5, 0.35, 0.5)},
	&"firecrackers": {"palm": Vector3(0.5, 0.3, 0.6)},
	&"jack": {"fingers": Fingers.FIST, "along": Vector3.UP, "palm": Vector3(0.5, 0.65, 0.5), "hold": Vector3(0.2, -0.36, -0.42)},
	&"hose": {"palm": Vector3(0.5, 0.5, 0.5)},
	&"rotor": {"palm": Vector3(0.5, 0.3, 0.5)},
	&"petrol_can_small": {"palm": Vector3(0.5, 0.92, 0.5), "hold": Vector3(0.2, -0.33, -0.42)},
	&"camcorder": {"fingers": Fingers.FIST, "faces": Vector3(-1.0, 0.0, 0.0), "along": Vector3(0.0, 0.91, 0.4), "palm": Vector3(1.0, 0.45, 0.62), "hold": Vector3(0.16, -0.22, -0.42)},
	&"flare_pistol": {"fingers": Fingers.FIST, "along": Vector3(0.0, 0.94, -0.34), "palm": Vector3(0.5, 0.22, 0.78), "aims": true},
	&"hand_flare": {"palm": Vector3(0.5, 0.5, 0.65), "turn": Vector3(60.0, 0.0, 0.0)},
	&"walkie_talkie": {"palm": Vector3(0.5, 0.5, 0.74), "turn": Vector3(80.0, 0.0, 0.0), "hold": Vector3(0.18, -0.25, -0.40)},
	&"phone": {"fingers": Fingers.FIST, "along": Vector3(0.42, 0.907, 0.0), "faces": Vector3(-0.45, 0.0, 0.89), "palm": Vector3(0.5, 0.16, 0.5), "hold": Vector3(0.12, -0.2, -0.36)},
	&"arman_phone": {"palm": Vector3(0.5, 0.0, 0.6), "turn": Vector3(55.0, 0.0, 0.0), "hold": Vector3(0.14, -0.24, -0.38)},
	&"wrench": {"fingers": Fingers.FIST, "palm": Vector3(0.5, 0.5, 0.82), "turn": Vector3(55.0, 0.0, 0.0)},
	&"lug_wrench": {"fingers": Fingers.FIST, "palm": Vector3(0.5, 0.5, 0.85), "turn": Vector3(55.0, 0.0, 0.0)},
	&"wire_cutters": {"fingers": Fingers.FIST, "palm": Vector3(0.5, 0.5, 0.8), "turn": Vector3(55.0, 0.0, 0.0)},
	# A loop: held by its near edge.
	&"fan_belt": {"fingers": Fingers.FIST, "palm": Vector3(0.5, 0.5, 0.97), "turn": Vector3(40.0, 0.0, 0.0)},
	&"whistle": {"fingers": Fingers.PINCH, "palm": Vector3(0.5, 0.5, 0.5)},
	&"spark_plug": {"fingers": Fingers.PINCH, "palm": Vector3(0.5, 0.5, 0.5)},
	&"canister": {"style": Style.HANG, "palm": Vector3(0.5, 0.965, 0.61)},
	&"canister_empty": {"style": Style.HANG, "palm": Vector3(0.5, 0.965, 0.61)},
	# By the bar on its top, between the first two posts; the flat side to the leg.
	&"pickup_fuel": {"style": Style.HANG, "palm": Vector3(0.37, 0.975, 0.5), "turn": Vector3(0.0, 90.0, 0.0)},
	&"ladder": {"style": Style.HANG, "fingers": Fingers.FIST, "palm": Vector3(0.05, 0.5, 0.48)},
	&"car_battery": {"style": Style.HUG, "palm": Vector3(1.0, 0.55, 0.5), "left": Vector3(0.0, 0.55, 0.5)},
	&"pickup_battery": {"style": Style.HUG, "palm": Vector3(1.0, 0.45, 0.5), "left": Vector3(0.0, 0.45, 0.5)},
	&"pickup_wheel": {"style": Style.HUG, "palm": Vector3(1.0, 0.5, 0.5), "left": Vector3(0.0, 0.5, 0.5), "turn": Vector3(90.0, 0.0, 0.0)},
	&"pickup_jack": {"fingers": Fingers.FIST, "palm": Vector3(0.5, 0.5, 0.5), "turn": Vector3(0.0, 90.0, 0.0), "hold": Vector3(0.2, -0.33, -0.42)},
	&"pickup_belt": {"fingers": Fingers.FIST, "palm": Vector3(0.5, 0.5, 0.97), "turn": Vector3(40.0, 0.0, 0.0)},
	&"uaz_wheel": {"style": Style.HUG, "palm": Vector3(1.0, 0.5, 0.5), "left": Vector3(0.0, 0.5, 0.5), "turn": Vector3(90.0, 0.0, 0.0)},
}
## Small flat things (keys, notes, cards) are held face up, tipped towards the eyes as if being looked at.
const FLAT_HEIGHT: float = 0.03
const FLAT_TURN: Vector3 = Vector3(50.0, 0.0, 0.0)

var kind: StringName = &""
var style: Style = Style.ONE_HAND
var hold: Vector3 = HAND
var turn: Basis = Basis.IDENTITY
## Item-local palm points (`palm_left` is INF when the left hand stays free).
var palm: Vector3 = Vector3.ZERO
var palm_left: Vector3 = Vector3.INF
var aims: bool = false
## The model's bounds in the item's own space (the shape the hand closes on).
var bounds: AABB = AABB()
## How the fingers close (from the shape unless the table says).
var fingers: Fingers = Fingers.FIST
## Seen from level eyes: where each palm faces and which way the thumb points round the thing (zero: from its shape;
## mirrored for the left hand).
var palm_faces: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var along: Vector3 = Vector3.ZERO
var _hands: Array[HandGrip] = [null, null]


## The grip of an item, from its data's file name and its model's bounds in the item's own space.
static func make(item_kind: StringName, bounds: AABB) -> ItemGrip:
	var grip: ItemGrip = ItemGrip.new()
	grip.kind = item_kind
	var entry: Dictionary = TABLE.get(item_kind, _defaults(bounds))
	grip.style = int(entry.get("style", Style.ONE_HAND)) as Style
	grip.hold = entry.get("hold", HAND) as Vector3
	var degrees: Vector3 = entry.get("turn", Vector3.ZERO) as Vector3
	grip.turn = Basis.from_euler(Vector3(deg_to_rad(degrees.x), deg_to_rad(degrees.y), deg_to_rad(degrees.z)), EULER_ORDER_YXZ)
	grip.palm = _point(bounds, entry.get("palm", Vector3(0.5, 0.5, 0.5)) as Vector3)
	if entry.has("left"):
		grip.palm_left = _point(bounds, entry["left"] as Vector3)
	var faces: Vector3 = entry.get("faces", Vector3.ZERO) as Vector3
	grip.palm_faces = [entry.get("left_faces", Vector3(-faces.x, faces.y, faces.z)) as Vector3, faces]
	grip.along = entry.get("along", Vector3.ZERO) as Vector3
	grip.aims = bool(entry.get("aims", false))
	grip.bounds = bounds
	grip.fingers = int(entry.get("fingers", _fingers_for(bounds, grip.style))) as Fingers
	return grip


## A hand's fingers for this shape: hooked on a carried handle, pinching small things, flat under flat ones, a fist
## round the rest.
static func _fingers_for(box: AABB, grip_style: Style) -> Fingers:
	if grip_style == Style.HANG:
		return Fingers.HOOK
	if grip_style == Style.HUG:
		return Fingers.FLAT
	var sizes: Array[float] = [box.size.x, box.size.y, box.size.z]
	sizes.sort()
	if sizes[2] <= PINCH_SIZE:
		return Fingers.PINCH
	if sizes[0] < sizes[1] * FLAT_RATIO:
		return Fingers.FLAT
	return Fingers.FIST


## How a hand sits on this item, in the item's own space: baked on the real model (HandGrip), or a plain guess from its
## box for a thing that was never baked. The same on every peer.
func hand_grip(side: int) -> HandGrip:
	if _hands[side] == null:
		_hands[side] = HandGrip.of(kind, side)
	if _hands[side] == null:
		var guess: HandGrip = HandGrip.new()
		var axes: Array[Vector3] = hand_axes(side)
		guess.normal = axes[0]
		guess.thumb = axes[1]
		guess.contact = contact(palm if side == RigMeasure.RIGHT or not palm_left.is_finite() else palm_left, axes[0])
		guess.shape = HandRig.shape(PLAIN[fingers][0], PLAIN[fingers][1])
		_hands[side] = guess
	return _hands[side]


## Which way a hand's palm faces and which way its thumb side points (item space, unit vectors), for the item turned as it
## is in front of level eyes. A fist's knuckles run along the long side of the thing, the palm coming from the hand's own
## side; a flat hand is under the thing's broad face, its fingers pointing ahead.
func hand_axes(side: int) -> Array[Vector3]:
	var outward: Vector3 = Vector3.RIGHT if side == RigMeasure.RIGHT else Vector3.LEFT
	var ahead: Vector3 = Vector3.FORWARD
	var axes: Array[Vector3] = [turn.x, turn.y, turn.z]
	var sizes: Array[float] = [bounds.size.x, bounds.size.y, bounds.size.z]
	var normal: Vector3 = -outward
	var thumb: Vector3 = ahead
	match style:
		Style.HANG:
			# The arm hangs: the palm faces the thigh, the fingers point down and hook under the handle.
			thumb = ahead
		Style.HUG:
			# Held between two palms, the fingers ahead and a little down round its far side.
			thumb = (Vector3.UP * 0.9 + ahead * 0.35).normalized()
		_:
			if fingers == Fingers.FLAT:
				normal = axes[sizes.find(sizes.min())]
				normal *= signf(normal.dot(TO_EYES) + 0.0001)
				# The fingers go on from the forearm: the thumb's side is square to that, outwards.
				var way: Vector3 = side_way(FOREARM, side)
				way = (way - normal * way.dot(normal)).normalized()
				thumb = way.cross(normal)
				thumb *= signf(thumb.dot(outward) + 0.0001)
			else:
				# Round the long side, the palm coming from the hand's own side unless the table says where from.
				var right: bool = side == RigMeasure.RIGHT
				thumb = side_way(along, side) if along != Vector3.ZERO else axes[sizes.find(sizes.max())]
				var is_level: bool = absf(thumb.dot(Vector3.UP)) <= 0.5
				thumb *= signf(thumb.dot(ahead if is_level else Vector3.UP) + 0.0001)
				var faces: Vector3 = palm_faces[side]
				if faces != Vector3.ZERO:
					normal = faces
				elif is_level:
					normal = side_way(UPTURNED, side)
				normal = (normal - thumb * normal.dot(thumb)).normalized()
				if absf(thumb.dot(Vector3.UP)) < UPRIGHT:
					# A thing that is not upright lies slantwise in the fist, so the wrist stays straight behind it.
					var fingers_way: Vector3 = normal.cross(thumb) if right else thumb.cross(normal)
					thumb = thumb * cos(LEVEL_TIP) - fingers_way * sin(LEVEL_TIP)
	return [(turn.inverse() * normal).normalized(), (turn.inverse() * thumb).normalized()]


## A way seen from the eyes for one hand: the right hand's, mirrored for the left one.
static func side_way(way: Vector3, side: int) -> Vector3:
	return way if side == RigMeasure.RIGHT else Vector3(-way.x, way.y, way.z)


## The point on the item's surface (item space) the palm touches when the palm faces `normal` (item space), round
## the grip point `at`: the thing's skin on the palm's side.
func contact(at: Vector3, normal: Vector3) -> Vector3:
	if style == Style.HANG or style == Style.HUG:
		# A handle or an edge: the table's point is already where the hand closes.
		return at
	var half: Vector3 = bounds.size / 2.0
	var depth: float = absf(normal.x) * half.x + absf(normal.y) * half.y + absf(normal.z) * half.z
	var centre: Vector3 = bounds.get_center()
	# The grip point lies on the item's middle line; the palm sits on its surface.
	var middle: Vector3 = at + (centre - at).dot(normal) * normal
	return middle - normal * depth


## How far a point (item space) is outside the item's box; negative inside it (how deep).
func surface_distance(point: Vector3) -> float:
	var outside: float = (point - point.clamp(bounds.position, bounds.end)).length()
	if outside > 0.0:
		return outside
	var to_low: Vector3 = point - bounds.position
	var to_high: Vector3 = bounds.end - point
	return -minf(minf(minf(to_low.x, to_low.y), to_low.z), minf(minf(to_high.x, to_high.y), to_high.z))


## The grip of an item in the world.
static func of_item(item: WorldItem) -> ItemGrip:
	return make(kind_of(item.data), item.model_bounds())


## The innate flashlight's torch, held like the flashlight item.
static func torch(bounds: AABB) -> ItemGrip:
	return make(TORCH_KIND, bounds)


## The file name of an item's data: `bottle` for game/items/data/bottle.tres.
static func kind_of(data: ItemData) -> StringName:
	if data == null or data.resource_path == "":
		return &""
	return StringName(data.resource_path.get_file().get_basename())


## Anything not in the table: flat things face up towards the eyes, the rest upright with the palm round the middle.
static func _defaults(bounds: AABB) -> Dictionary:
	if bounds.size.y < FLAT_HEIGHT:
		return {"palm": Vector3(0.5, 0.0, 0.6), "turn": FLAT_TURN, "hold": Vector3(0.14, -0.24, -0.38)}
	return {"palm": Vector3(0.5, 0.4, 0.5)}


static func _point(bounds: AABB, fraction: Vector3) -> Vector3:
	return bounds.position + bounds.size * fraction


## True when both hands hold it.
func two_handed() -> bool:
	return style == Style.TWO_HANDS or style == Style.HUG


## True when the item is held up in front of the eyes (placed from the view, not from the body).
func in_view() -> bool:
	return style == Style.ONE_HAND or style == Style.TWO_HANDS


## A piece that hangs, bends or only glows: no hand closes on it, it does not count for the shape.
static func is_loose(piece: StringName) -> bool:
	return CamcorderLook.LOOSE.has(piece) or String(piece).match(PhoneLook.LOOSE) or piece == PhoneLook.HALO_NAME


## The bounds of a model's meshes in the model's own space.
static func bounds_of(model: Node3D) -> AABB:
	var box: AABB = AABB()
	var first: bool = true
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if is_loose(mesh.name):
			continue
		var to_model: Transform3D = Transform3D.IDENTITY
		var walk: Node = mesh
		while walk != model and walk is Node3D:
			to_model = (walk as Node3D).transform * to_model
			walk = walk.get_parent()
		var part: AABB = to_model * mesh.get_aabb()
		box = part if first else box.merge(part)
		first = false
	return box
