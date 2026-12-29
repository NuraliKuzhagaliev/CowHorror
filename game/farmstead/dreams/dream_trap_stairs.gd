class_name DreamTrapStairs
extends DreamTrap
## Under the bridge: a concrete stairwell down, as in a block of flats. However far one goes down, it is the same flight again:
## at every second landing the sleeper is lifted by a storey and does not see it. Who turns round is out after one flight.

const STOREY: float = 3.0
const STOREYS: int = 4
const FALLS_FROM: float = -40.0
## Half the well.
const INSIDE: Vector2 = Vector2(1.45, 3.0)
## The hole in the floor of its piece (x, z).
const OPENING: Rect2 = Rect2(-1.5, -3.1, 3.0, 6.0)
## The landing between two flights begins here.
const LANDING: float = -1.78
const LAMP: Color = Color(1.0, 0.76, 0.48)
## What stands on the next landings: nothing, a toy cow, the same turned to you, somebody with their face to the wall, blood.
enum Thing { NOTHING, COW, COW_TURNED, SOMEBODY, BLOOD }
const ORDER: Array[Thing] = [Thing.NOTHING, Thing.COW, Thing.COW_TURNED, Thing.NOTHING, Thing.SOMEBODY, Thing.BLOOD, Thing.NOTHING, Thing.COW_TURNED]

## How often the same flight has come again.
var loops: int = 0

var _well: Node3D
var _things: Array[Node3D] = []


func _takes() -> bool:
	var off: Vector3 = _in_piece()
	return off.is_finite() and absf(off.x) < INSIDE.x and absf(off.z) < INSIDE.y and off.y < -0.35


func _enter() -> void:
	loops = 0
	world.falls_from = FALLS_FROM
	_well = world.scenery.wells.get(DreamWorld.piece_of(world.walker.position)) as Node3D
	_things = [null, null, null, null]


func _hold(_delta: float) -> void:
	var off: Vector3 = _in_piece()
	if not is_instance_valid(_well) or not off.is_finite() or absf(off.x) > 1.6 or absf(off.z) > 3.2 or off.y > -0.2:
		world.falls_from = DreamWorld.FALL_DEPTH
		_let_go()
		return
	for index: int in STOREYS:
		_vanish_when_near(_things[index], index, off.y)
	if off.z < LANDING and off.y < -2.0 * STOREY - 1.0:
		_lift()


## From the landing of the third storey to that of the second: all looks the same.
func _lift() -> void:
	loops += 1
	world.walker.position.y += STOREY
	world.walker.reset_physics_interpolation()
	if is_instance_valid(_things[1]):
		_things[1].queue_free()
	_things[1] = _move(_things[2], 1)
	_things[2] = _move(_things[3], 2)
	_things[3] = _put(ORDER[loops % ORDER.size()])
	if loops % 3 == 2:
		world.sound.emit(&"whisper", world.walker.position + Vector3.DOWN * 3.0)


func _move(thing: Node3D, storey: int) -> Node3D:
	if is_instance_valid(thing):
		thing.position.y = -STOREY * storey
		return thing
	return null


func _put(what: Thing) -> Node3D:
	if what == Thing.NOTHING:
		return null
	var thing: Node3D = Node3D.new()
	thing.position = Vector3(0.75, -STOREY * 3.0, 2.45)
	_well.add_child(thing)
	if what == Thing.SOMEBODY:
		var somebody: DreamFigure = DreamFigure.shadow()
		somebody.rotation.y = PI
		somebody.name = "Somebody"
		thing.add_child(somebody)
		somebody.pace(0.0)
		return thing
	var build: DreamBuilder = DreamBuilder.new()
	if what == Thing.BLOOD:
		build.patch(Vector3(-0.6, 0.0, -0.1), 2.0, 1.1, 0.1, &"mat_blood_decal", 0.012)
	else:
		_toy_cow(build)
		thing.rotation.y = 0.6 if what == Thing.COW else 2.6
	world.show_built(build, thing)
	return thing


## White, on wheels.
static func _toy_cow(build: DreamBuilder) -> void:
	const HIDE: StringName = &"mat_fh_ceiling"
	build.box(Vector3(-0.07, 0.13, -0.16), Vector3(0.07, 0.28, 0.14), HIDE, 0.6, false)
	build.box(Vector3(-0.05, 0.23, -0.29), Vector3(0.05, 0.34, -0.16), HIDE, 0.6, false)
	build.box(Vector3(-0.085, 0.035, -0.19), Vector3(0.085, 0.055, 0.18), &"mat_wood_planks", 0.6, false)
	for leg: Vector2 in [Vector2(-0.05, -0.12), Vector2(0.05, -0.12), Vector2(-0.05, 0.1), Vector2(0.05, 0.1)]:
		build.box(Vector3(leg.x - 0.018, 0.05, leg.y - 0.018), Vector3(leg.x + 0.018, 0.14, leg.y + 0.018), HIDE, 0.6, false)
		build.box(Vector3(leg.x * 2.0 - 0.012, 0.0, leg.y - 0.035), Vector3(leg.x * 2.0 + 0.012, 0.07, leg.y + 0.035), &"dream_dark", 0.6, false)


## Whoever stands there is gone when one comes to that landing, with the light.
func _vanish_when_near(thing: Node3D, storey: int, feet: float) -> void:
	if is_instance_valid(thing) and thing.has_node(^"Somebody") and absf(feet + STOREY * storey) < 1.0:
		thing.free()
		_things[storey] = null
		world.go_dark(0.6)


# ---- the well --------------------------------------------------------------------------------------------------

## The piece of the world with the well in it: a hole in the floor, a small house over it, storeys below. Open to +Z.
static func plan_piece(piece: DreamPiece, scenery: DreamScenery, floor_of: StringName) -> void:
	piece.then(func() -> void:
		_build_top(piece.build, scenery, piece.node, floor_of)
		var well: Node3D = Node3D.new()
		well.name = "Well"
		piece.node.add_child(well)
		scenery.wells[piece.place] = well)
	for index: int in STOREYS:
		piece.then(func() -> void: _add_storey(scenery.wells[piece.place], scenery, index))


static func _build_top(build: DreamBuilder, scenery: DreamScenery, node: Node3D, floor_of: StringName) -> void:
	const WALL: StringName = &"mat_bridge_old_concrete"
	for slab: Array in [[Vector3(-8.0, -0.3, -8.0), Vector3(8.0, 0.0, -3.1)], [Vector3(-8.0, -0.3, 2.9), Vector3(8.0, 0.0, 8.0)], [Vector3(-8.0, -0.3, -3.1), Vector3(-1.5, 0.0, 2.9)], [Vector3(1.5, -0.3, -3.1), Vector3(8.0, 0.0, 2.9)]]:
		build.box(slab[0], slab[1], floor_of, 3.0)
	for side: float in [-1.0, 1.0]:
		build.box(Vector3(side * 1.4, 0.0, -3.1), Vector3(side * 1.6, 2.6, 2.9), WALL, 3.0)
		build.limb(Vector3(side * 1.62, 0.0, 3.05), Vector3(side * 1.62, 2.6, 3.05), 0.05, 0.05, &"mat_metal_rust")
	build.box(Vector3(-1.4, 0.0, -3.1), Vector3(1.4, 2.6, -2.9), WALL, 3.0)
	build.box(Vector3(-1.75, 2.6, -3.25), Vector3(1.75, 2.85, 3.2), WALL, 3.0)
	build.box(Vector3(-0.1, 0.0, -1.7), Vector3(0.1, 2.6, 1.7), WALL, 3.0)
	build.box(Vector3(0.1, 0.0, 1.6), Vector3(1.4, 2.6, 1.75), WALL, 3.0)
	build.bulb(Vector3(-0.7, 2.6, 2.5), 0.14)
	scenery.lamp(node, Vector3(-0.7, 2.15, 2.5), LAMP, 0.8, 6.0)


static func _add_storey(well: Node3D, scenery: DreamScenery, index: int) -> void:
	var storey: Node3D = Node3D.new()
	storey.position.y = -STOREY * index
	well.add_child(storey)
	var parts: DreamBuilder = DreamBuilder.new()
	_build_storey(parts)
	# All storeys rot alike, or one would see the lift.
	parts.commit(storey, DreamKit.materials()).add_to_group(DreamWorld.ROTS_ALIKE)
	for at: Vector3 in [Vector3(-0.7, 2.3, 2.3), Vector3(0.0, 0.85, -2.5)]:
		if index > 0 or at.z < 0.0:
			scenery.lamp(storey, at, LAMP, 0.55, 4.2)


## The landing (y 0, at +Z), a flight down on the left, the landing at -1.5 (at -Z), a flight down on the right to the next one.
static func _build_storey(build: DreamBuilder) -> void:
	const WALL: StringName = &"mat_bridge_old_concrete"
	const STEPS: int = 9
	build.box(Vector3(-1.4, -0.2, 1.7), Vector3(1.4, 0.0, 2.9), WALL, 1.5)
	build.box(Vector3(-1.4, -1.7, -2.9), Vector3(1.4, -1.5, -1.7), WALL, 1.5)
	build.box(Vector3(-0.1, -STOREY, -1.7), Vector3(0.1, 0.0, 1.7), WALL, 3.0)
	for side: float in [-1.0, 1.0]:
		build.box(Vector3(side * 1.4, -STOREY, -3.1), Vector3(side * 1.6, 0.0, 2.9), WALL, 3.0)
		build.box(Vector3(-1.4, -STOREY, side * 2.9), Vector3(1.4, 0.0, side * 3.1), WALL, 3.0)
		# Painted panels, as in every stairwell.
		build.box(Vector3(side * 1.385, -STOREY, 1.7), Vector3(side * 1.4, -1.6, 2.9), &"mat_fh_wall_int", 2.7, false)
		var is_first: bool = side < 0.0
		var from: Vector2 = Vector2(-1.4, -0.1) if is_first else Vector2(0.1, 1.4)
		var top: float = 0.0 if is_first else -1.5
		var start: float = 1.7 if is_first else -1.7
		var way: float = -1.0 if is_first else 1.0
		for step: int in STEPS:
			var y: float = top - (step + 1) * 1.5 / STEPS
			var z: float = start + way * step * 3.4 / STEPS
			build.box(Vector3(from.x, y - 0.2, z), Vector3(from.y, y + 1.5 / STEPS, z + way * 0.012), WALL, 1.5, false)
			build.box(Vector3(from.x, y - 0.2, z), Vector3(from.y, y, z + way * 3.4 / STEPS), WALL, 1.5, false)
		# The feet go over a smooth ramp.
		build.ramp(Vector3(from.x, top, start), Vector3(from.y, top, start), Vector3(from.y, top - 1.5, start + way * 3.4), Vector3(from.x, top - 1.5, start + way * 3.4))
		var rail: float = from.x + 0.07 if is_first else from.y - 0.07
		build.limb(Vector3(rail, top + 0.87, start), Vector3(rail, top - 0.63, start + way * 3.4), 0.024, 0.024, &"mat_wood_planks")
	for at: Vector3 in [Vector3(-0.7, -0.2, 2.3), Vector3(0.0, -1.7, -2.5)]:
		build.bulb(at, 0.1, false)
