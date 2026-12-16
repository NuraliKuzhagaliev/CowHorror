class_name ItemGrip
extends RefCounted
## How a hand holds one kind of item: where on the item the palm is, how the item is turned in the hand and where the
## hand is in front of the eyes. The palm points are fractions of the item model's own bounds (0 = the low end of that
## axis, 1 = the high end; for the item models -Z is the front, +Y the top), so a remade model keeps its grip.
## One table for every peer: the carrier and everybody watching place the item and the arm the same way.

enum Style {
	## One hand, in front of the body where its carrier can see it (most things).
	ONE_HAND,
	## The right hand on the grip and the left one further along (the shotgun).
	TWO_HANDS,
	## Carried by a handle in the right hand, the arm hanging at the side (a full canister, the ladder).
	HANG,
	## Hugged in both arms in front of the belly (the car battery, the wheel).
	HUG,
}

## How the fingers close on it (a hand of the human rig; the older rig has no fingers).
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

## Finger and thumb bend (degrees) per Fingers; a FIST closes less round a thick thing (FIST_THICK at THICK metres).
const CURL: Dictionary[Fingers, Vector2] = {
	Fingers.FIST: Vector2(95.0, 45.0), Fingers.FLAT: Vector2(22.0, -20.0),
	Fingers.PINCH: Vector2(55.0, 40.0), Fingers.HOOK: Vector2(100.0, 15.0),
}
const FIST_THICK: Vector2 = Vector2(55.0, 30.0)
const THIN: float = 0.03
const THICK: float = 0.12
## The palm's skin is this far out from the palm bone: the item touches the skin, not the bone.
const SKIN: float = 0.008
## A thing this small is pinched; this flat (thinnest side over the middle one) lies on the palm.
const PINCH_SIZE: float = 0.075
const FLAT_RATIO: float = 0.5
## A long thing held level (a torch, a gun) is gripped with the knuckles tipped up this much, so the wrist stays
## straight behind it instead of bending down.
const LEVEL_TIP: float = deg_to_rad(38.0)

## Where the right palm is in front of the eyes (metres: right, up, forward is -Z), for ONE_HAND and TWO_HANDS.
const HAND: Vector3 = Vector3(0.2, -0.27, -0.44)
## The innate flashlight is the torch model, held like the flashlight item.
const TORCH_MODEL: PackedScene = preload("res://assets/models/items/flashlight.glb")
const TORCH_KIND: StringName = &"flashlight"

## Per item file name (game/items/data/<name>.tres). Missing keys: see `_defaults`.
## style, hold (right palm in front of the eyes), turn (degrees, YXZ, of the item against the view), palm and left
## (fractions of the model bounds), aims (the item follows all of the look pitch, not a part of it).
const TABLE: Dictionary[StringName, Dictionary] = {
	&"flashlight": {"palm": Vector3(0.5, 0.45, 0.72), "aims": true, "hold": Vector3(0.2, -0.25, -0.40)},
	&"bottle": {"palm": Vector3(0.5, 0.36, 0.5), "turn": Vector3(-8.0, 0.0, 0.0)},
	&"battery": {"palm": Vector3(0.5, 0.45, 0.5)},
	&"alarm_clock": {"palm": Vector3(0.5, 0.3, 0.5), "turn": Vector3(10.0, 180.0, 0.0)},
	&"stone": {"palm": Vector3(0.5, 0.35, 0.5)},
	&"firecrackers": {"palm": Vector3(0.5, 0.3, 0.6)},
	&"jack": {"palm": Vector3(0.5, 0.95, 0.5), "hold": Vector3(0.2, -0.36, -0.42)},
	&"hose": {"palm": Vector3(0.5, 0.5, 0.5)},
	&"rotor": {"palm": Vector3(0.5, 0.3, 0.5)},
	&"shell": {"palm": Vector3(0.5, 0.3, 0.5)},
	&"petrol_can_small": {"palm": Vector3(0.5, 0.92, 0.5), "hold": Vector3(0.2, -0.33, -0.42)},
	&"camcorder": {"palm": Vector3(1.0, 0.45, 0.62), "hold": Vector3(0.16, -0.22, -0.42)},
	&"shotgun": {
		"style": Style.TWO_HANDS, "palm": Vector3(0.5, 0.25, 0.7), "left": Vector3(0.5, 0.3, 0.42), "aims": true,
		"hold": Vector3(0.12, -0.27, -0.27),
	},
	&"flare_pistol": {"palm": Vector3(0.5, 0.22, 0.78), "aims": true},
	&"hand_flare": {"palm": Vector3(0.5, 0.5, 0.65), "turn": Vector3(25.0, 0.0, 0.0)},
	&"walkie_talkie": {"palm": Vector3(0.5, 0.5, 0.4), "turn": Vector3(-80.0, 0.0, 0.0), "hold": Vector3(0.18, -0.25, -0.40)},
	&"phone": {"palm": Vector3(0.5, 0.0, 0.6), "turn": Vector3(55.0, 0.0, 0.0), "hold": Vector3(0.14, -0.24, -0.38)},
	&"arman_phone": {"palm": Vector3(0.5, 0.0, 0.6), "turn": Vector3(55.0, 0.0, 0.0), "hold": Vector3(0.14, -0.24, -0.38)},
	&"wrench": {"palm": Vector3(0.5, 0.5, 0.82), "turn": Vector3(15.0, 0.0, 0.0)},
	&"lug_wrench": {"palm": Vector3(0.5, 0.5, 0.85), "turn": Vector3(15.0, 0.0, 0.0)},
	&"wire_cutters": {"palm": Vector3(0.5, 0.5, 0.8), "turn": Vector3(15.0, 0.0, 0.0)},
	&"canister": {"style": Style.HANG, "palm": Vector3(0.5, 1.0, 0.5)},
	&"canister_empty": {"style": Style.HANG, "palm": Vector3(0.5, 1.0, 0.5)},
	&"ladder": {"style": Style.HANG, "palm": Vector3(0.0, 0.5, 0.5)},
	&"car_battery": {"style": Style.HUG, "palm": Vector3(1.0, 0.55, 0.5), "left": Vector3(0.0, 0.55, 0.5)},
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


## Which way a hand's palm faces and which way its thumb points (world unit vectors), holding this item turned
## `item` while its holder looks along `view`. A fist's knuckles run along the long side of the thing, the palm
## coming from the hand's own side; a flat hand is under the thing's broad face, away from the eyes. The same on
## every peer: it only reads the item's turn and the view.
func hand_axes(side: int, item: Basis, view: Basis) -> Array[Vector3]:
	var outward: Vector3 = view.x if side == RigMeasure.RIGHT else -view.x
	var up: Vector3 = view.y
	var axes: Array[Vector3] = [item.x.normalized(), item.y.normalized(), item.z.normalized()]
	var sizes: Array[float] = [bounds.size.x, bounds.size.y, bounds.size.z]
	var longest: int = sizes.find(sizes.max())
	var thinnest: int = sizes.find(sizes.min())
	var normal: Vector3
	var thumb: Vector3
	match style:
		Style.HANG:
			# Hooked on the handle on top, the palm against the handle's side, the thumb forward along it.
			normal = -outward
			thumb = -view.z
		Style.HUG:
			normal = -outward
			thumb = -view.z
		_:
			if fingers == Fingers.FLAT or (fingers == Fingers.PINCH and sizes[thinnest] < sizes[longest] * FLAT_RATIO):
				# Under the broad face: the palm pushes towards the eyes through the thing.
				normal = axes[thinnest]
				if normal.dot(_to_eyes(view)) < 0.0:
					normal = -normal
				thumb = -outward
			else:
				# Round the long side, the palm coming from the hand's own side.
				thumb = axes[longest]
				if absf(thumb.dot(up)) > 0.5:
					thumb *= signf(thumb.dot(up))
				else:
					thumb *= signf(thumb.dot(-view.z) + 0.0001)
					thumb = thumb.rotated(thumb.cross(up).normalized(), -LEVEL_TIP) if thumb.cross(up).length() > 0.01 else thumb
				normal = -outward - thumb * (-outward).dot(thumb)
	return [normal.normalized(), thumb.normalized()]


## The direction from a held item towards the eyes (the view's back and up), for a flat hold.
static func _to_eyes(view: Basis) -> Vector3:
	return (view.z + view.y * 0.6).normalized()


## The point on the item's surface (item space) the palm touches when the palm faces `normal` (item space), round
## the grip point `at`: the thing's skin on the palm's side, plus the palm's own skin.
func contact(at: Vector3, normal: Vector3) -> Vector3:
	if style == Style.HANG or style == Style.HUG:
		# A handle or an edge: the table's point is already where the hand closes.
		return at
	var half: Vector3 = bounds.size / 2.0
	var depth: float = absf(normal.x) * half.x + absf(normal.y) * half.y + absf(normal.z) * half.z
	var centre: Vector3 = bounds.get_center()
	# The grip point lies on the item's middle line; the palm sits on its surface, a skin away.
	var middle: Vector3 = at + (centre - at).dot(normal) * normal
	return middle - normal * (depth + SKIN)


## How far a point (item space) is outside the item's box; negative inside it (how deep).
func surface_distance(point: Vector3) -> float:
	var outside: float = (point - point.clamp(bounds.position, bounds.end)).length()
	if outside > 0.0:
		return outside
	var to_low: Vector3 = point - bounds.position
	var to_high: Vector3 = bounds.end - point
	return -minf(minf(minf(to_low.x, to_low.y), to_low.z), minf(minf(to_high.x, to_high.y), to_high.z))


## Finger and thumb bend in radians for this grip.
func curl() -> Vector2:
	var degrees: Vector2 = CURL[fingers]
	if fingers == Fingers.FIST:
		var thick: float = minf(minf(bounds.size.x, bounds.size.y), bounds.size.z)
		degrees = degrees.lerp(FIST_THICK, clampf((thick - THIN) / (THICK - THIN), 0.0, 1.0))
	return Vector2(deg_to_rad(degrees.x), deg_to_rad(degrees.y))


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


## The bounds of a model's meshes in the model's own space.
static func bounds_of(model: Node3D) -> AABB:
	var box: AABB = AABB()
	var first: bool = true
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		var to_model: Transform3D = Transform3D.IDENTITY
		var walk: Node = mesh
		while walk != model and walk is Node3D:
			to_model = (walk as Node3D).transform * to_model
			walk = walk.get_parent()
		var part: AABB = to_model * mesh.get_aabb()
		box = part if first else box.merge(part)
		first = false
	return box
