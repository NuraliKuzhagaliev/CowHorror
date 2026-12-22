extends Node
## godot --headless res://tools/maps/find_traps.tscn : places on and under the broken bridge one cannot leave, before and
## after its edge has fallen (model coordinates).

const AREA: AABB = AABB(Vector3(-25.0, -14.0, -1128.0), Vector3(105.0, 30.0, 54.0))


func _ready() -> void:
	var level: Node3D = (load("res://levels/riverside_road/riverside_road.tscn") as PackedScene).instantiate() as Node3D
	add_child(level)
	await _ticks(4)
	level.story.set_physics_process(false)
	_look(level, "whole", level.story.on_ground(RiversideStory.ROUTE_OVER))
	level.collapse._apply_state(BridgeCollapse.State.GONE, BridgeCollapse.plunge_seconds() + 1.0)
	await _ticks(4)
	_look(level, "edge gone", level.story.on_ground(RiversideStory.ROUTE_OVER.slice(8)))
	get_tree().quit()


func _look(level: Node3D, what: String, way: PackedVector3Array) -> void:
	var clock: int = Time.get_ticks_msec()
	var bounds: MapBounds = level.get_node(MapBounds.NODE_NAME) as MapBounds
	var found: PackedVector3Array = TrapFinder.traps(bounds, way, AREA)
	print("TRAPS %s: %d places, %d ms" % [what, found.size(), Time.get_ticks_msec() - clock])
	var spots: Dictionary[Vector3i, int] = {}
	for at: Vector3 in found:
		var spot: Vector3i = Vector3i(RiversideKit.to_model(at).snapped(Vector3(2.0, 1.0, 2.0)))
		spots[spot] = spots.get(spot, 0) + 1
	for spot: Vector3i in spots:
		print("  TRAP near model ", spot, " x", spots[spot])


func _ticks(count: int) -> void:
	for tick: int in count:
		await get_tree().physics_frame
