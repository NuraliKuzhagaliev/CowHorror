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
	return grip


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
