extends Node
## What the team sees just before and just after every cut between two places: standing (S) and from the saddle (B).
## godot --path . --resolution 960x540 res://tools/maps/seam_view.tscn -- OUT_PREFIX [evening|night|steppe|farm ...]

const STANDING: float = 1.65
const SADDLE: float = 1.45
const RIVERSIDE: String = "res://levels/riverside_road/riverside_road.tscn"
const STEPPE: String = "res://levels/steppe_road/steppe_road.tscn"
const FARM: String = "res://levels/farmstead/farmstead.tscn"

var _camera: Camera3D
var _prefix: String
var _level: Node3D


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_prefix = args[0]
	var wanted: PackedStringArray = args.slice(1)
	_camera = Camera3D.new()
	_camera.far = 900.0
	_camera.fov = 75.0
	add_child(_camera)
	if wanted.is_empty() or wanted.has("evening") or wanted.has("night"):
		await _open(RIVERSIDE)
		if wanted.is_empty() or wanted.has("evening"):
			await _evening()
		if wanted.is_empty() or wanted.has("night"):
			_level.set_night(true)
			await _night()
	if wanted.is_empty() or wanted.has("steppe"):
		await _open(STEPPE)
		await _steppe()
	if wanted.is_empty() or wanted.has("farm"):
		await _open(FARM)
		await _farm()
	get_tree().quit()


func _open(path: String) -> void:
	if _level != null:
		_level.free()
	_level = (load(path) as PackedScene).instantiate() as Node3D
	add_child(_level)
	_level.story.set_physics_process(false)
	await _wait(1.5)


func _evening() -> void:
	var ride: PackedVector3Array = RiversideKit.ROUTE
	await _shot("ev1_B_z90", _on(ride, 90.0, SADDLE), _on(ride, 30.0, 1.4))
	await _shot("ev2_B_z60", _on(ride, 60.0, SADDLE), _on(ride, 5.0, 1.4))
	await _shot("ev3_S_z22", _on(ride, 22.0, STANDING), _on(ride, 0.0, 1.6))
	await _shot("ev4_S_wall", _on(ride, 14.0, STANDING), _on(ride, 14.0, 1.5) + Vector3(2.0, 0.0, -20.0))
	await _shot("ev5_S_river", _on(ride, 16.0, STANDING), _on(ride, 16.0, 0.4) + Vector3(20.0, 0.0, -14.0))
	await _shot("ev6_S_town", _on(ride, 16.0, STANDING), _on(ride, 16.0, 2.2) + Vector3(-18.0, 0.0, -14.0))
	await _shot("ev7_high", _on(ride, 60.0, 30.0), _on(ride, 0.0, 0.0) + Vector3(0.0, 0.0, -60.0))


func _night() -> void:
	var start: Vector3 = RiversideKit.to_world(RiversideKit.FAR_SPAWN_LOCAL)
	await _shot("ni1_B_arrive", start + Vector3(0.0, SADDLE, 0.0), start + Vector3(0.0, 1.2, -30.0))
	await _shot("ni2_S_back", start + Vector3(0.0, STANDING, 0.0), start + Vector3(0.0, 1.4, 30.0))
	var road: PackedVector3Array = RiversideStory.ROUTE_ROAD
	await _shot("ni3_B_road", _far(road[-2], SADDLE), _far(road[-1], 1.2))
	await _shot("ni4_S_cut", _far(road[-1], STANDING), _far(road[-1] + Vector3(40.0, 0.0, 3.0), 1.4))
	await _shot("ni5_S_cut_right", _far(road[-1], STANDING), _far(road[-1] + Vector3(20.0, 0.0, 30.0), 1.0))
	await _shot("ni6_S_cut_left", _far(road[-1], STANDING), _far(road[-1] + Vector3(20.0, 0.0, -30.0), 1.0))


func _steppe() -> void:
	var start: Vector3 = _mark("spawn_loc03")
	await _shot("st1_B_arrive", start + Vector3(0.0, SADDLE, 0.0), start + Vector3(30.0, 1.2, 0.0))
	await _shot("st2_S_back", start + Vector3(0.0, STANDING, 0.0), start + Vector3(-30.0, 1.4, 0.0))
	# In the game the fog has become the farm's by the time they are there.
	(_level.story.fog as RoadFog).hand_over(0.1)
	await _wait(1.0)
	await _field("st", FieldJoin.TO_FARM.affine_inverse())


## The same places of the field in either level (x, z of the farm's map; where one looks): before, at and after the cut.
func _field(prefix: String, to_level: Transform3D) -> void:
	var at: Array[Vector3] = [Vector3(78.0, 0.0, 285.0), Vector3(78.0, 0.0, 262.0), Vector3(79.0, 0.0, 240.0)]
	for index: int in at.size():
		var eye: Vector3 = _on_ground(to_level * at[index]) + Vector3.UP * SADDLE
		for way: Array in [["ahead", Vector3(0.0, 0.0, -20.0)], ["back", Vector3(0.0, 0.0, 20.0)], ["left", Vector3(-20.0, 0.0, -6.0)], ["right", Vector3(20.0, 0.0, -6.0)]]:
			await _shot("%s_field%d_%s" % [prefix, index, way[0]], eye, eye + to_level.basis * (way[1] as Vector3))
		await _shot("%s_field%d_high" % [prefix, index], eye + Vector3.UP * 5.0, eye + to_level.basis * Vector3(0.0, 0.0, -40.0))


func _on_ground(at: Vector3) -> Vector3:
	var hit: Dictionary = _level.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(at + Vector3.UP * 8.0, at + Vector3.DOWN * 8.0, 1))
	return hit["position"] as Vector3 if not hit.is_empty() else at


func _farm() -> void:
	var start: Vector3 = _level.spawn_point
	await _shot("fa1_S_arrive", start + Vector3.UP * STANDING, start + Vector3(0.0, 1.4, -20.0))
	await _shot("fa2_S_back", start + Vector3.UP * STANDING, start + Vector3(0.0, 1.4, 20.0))
	await _shot("fa3_S_left", start + Vector3.UP * STANDING, start + Vector3(-20.0, 1.4, -6.0))
	await _field("fa", Transform3D.IDENTITY)


func _mark(name_of: String) -> Vector3:
	return SteppeKit.marker(_level.steppe, name_of)


func _far(local: Vector3, lift: float) -> Vector3:
	return RiversideKit.to_world(local) + Vector3.UP * lift


## The point of the way at this world z, `lift` above it.
func _on(way: PackedVector3Array, z: float, lift: float) -> Vector3:
	for index: int in way.size() - 1:
		if way[index].z >= z and way[index + 1].z <= z:
			return way[index].lerp(way[index + 1], (way[index].z - z) / (way[index].z - way[index + 1].z)) + Vector3.UP * lift
	return way[way.size() - 1] + Vector3.UP * lift


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(name_of: String, from: Vector3, to: Vector3) -> void:
	_camera.global_position = from
	_camera.look_at(to)
	_camera.make_current()
	_camera.reset_physics_interpolation()
	await _wait(0.25)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	print("%s fps %d draws %d" % [name_of, Engine.get_frames_per_second(),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	get_viewport().get_texture().get_image().save_png("%s%s.png" % [_prefix, name_of])
