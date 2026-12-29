extends Node
## QA lab (not shipped): where on the farm can somebody stand that the farmer of chapter 2 cannot take them from?
##   godot --headless --fixed-fps 60 --path . res://tools/qa/farmer_perches.tscn -- OUT.json            (count them)
##   godot --headless --fixed-fps 60 --path . res://tools/qa/farmer_perches.tscn -- OUT.json play=0-20  (send him to them)
## Asking: `hides [nolinks]` (does his way lead to every hiding place), `way X Y Z X Y Z ...`, `look X0 X1 Z0 Z1`,
## `holes X0 X1 Z0 Z1` instead of OUT.json.
## Counting: a grid over the yard, every floor of every column a body fits on. From wherever his ways lead he takes whom
## his arms reach (`FarmsteadFarmer._can_reach`); what is left counts when a jump or a step leads there from the ground
## or from another such place. Playing: somebody stands there with a torch, he hunts them, and the lab waits.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const CELL: float = 0.3
const TOP: float = 9.0
const BOTTOM: float = -0.6
## A jump (0.9 m) and the toes over the edge; how far one gets with a run, landing no higher.
const RISE: float = 0.93
const LEAP: float = 3.6
const STEP: float = 0.22
const PLAY_SECONDS: float = 14.0

var _level: Node3D
var _player: Player
var _farmer: FarmsteadFarmer
var _space: PhysicsDirectSpaceState3D
## Column -> the heights of his ways there.
var _ways: Dictionary[Vector2i, PackedFloat32Array] = {}
## A place up there -> where one got there from.
var _came_from: Dictionary[Vector3i, Vector3] = {}


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	CutscenePlayer.enabled = false
	add_child(NoiseSystem.new())
	add_child(DeathDirector.new())
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	_player = PLAYER.instantiate() as Player
	add_child(_player)
	(_level.get(&"story") as Node).set_physics_process(false)
	_farmer = (_level.get(&"hunters") as FarmHunters).farmer
	for tick: int in 10:
		await get_tree().physics_frame
	_space = _level.get_world_3d().direct_space_state
	if args[0] == "hides":
		if args.has("nolinks"):
			for link: Node in _level.find_children("*", "NavigationLink3D", true, false):
				(link as NavigationLink3D).enabled = false
			for index: int in 30:
				await get_tree().physics_frame
		_show_hides()
	elif args[0] == "way":
		_show_ways(args.slice(1))
	elif args[0] == "holes":
		_look_for_holes(args.slice(1))
	elif args[0] == "look":
		_look_at(args.slice(1))
	elif args.size() > 1 and args[1].begins_with("play="):
		await _play(args[0], args[1].trim_prefix("play="))
	else:
		_count(args[0])
	get_tree().quit()


## The floors of a piece of the farm (x from, to, z from, to), each with a star where he walks.
func _look_at(args: PackedStringArray) -> void:
	_lay_out_his_ways()
	for z: int in range(roundi(args[2].to_float() / CELL), roundi(args[3].to_float() / CELL)):
		var told: String = ""
		for x: int in range(roundi(args[0].to_float() / CELL), roundi(args[1].to_float() / CELL)):
			var up: Array[String] = []
			for y: float in _floors_at(x * CELL, z * CELL):
				if y < 6.0:
					up.append("%.1f%s" % [y, "*" if _is_on_his_way(Vector3(x * CELL, y, z * CELL)) else ""])
			told += ("" if up.is_empty() else ",".join(up)).rpad(9)
		print("LOOK z %.1f: %s" % [z * CELL, told])


## Which rays along z get through (x from, to, z from, to), for so many heights over y 0: the holes in a wall.
func _look_for_holes(args: PackedStringArray) -> void:
	for step: int in 22:
		var y: float = 0.15 + step * 0.15
		var told: String = ""
		for x: int in range(roundi(args[0].to_float() * 10.0), roundi(args[1].to_float() * 10.0)):
			told += "." if _is_free(Vector3(x / 10.0, y, args[2].to_float()), Vector3(x / 10.0, y, args[3].to_float())) else "#"
		print("HOLE y %.2f %s" % [y, told])


## Every hiding place: how far from its front his way from the yard ends.
func _show_hides() -> void:
	var map: RID = (_level.get(&"hunters") as FarmHunters).farmer_map
	for node: Node in _level.find_children("*", "HideSpot", true, false):
		var spot: HideSpot = node as HideSpot
		var front: Vector3 = spot.exit_position()
		var ends: Vector3 = NavigationServer3D.map_get_path(map, FarmHunters.REST_AT, front, true)[-1]
		print("HIDE %s at %.1v: his way ends %.2f m from it" % [spot.name, front, ends.distance_to(front)])


## His way through some points (x y z each), leg by leg.
func _show_ways(args: PackedStringArray) -> void:
	var map: RID = (_level.get(&"hunters") as FarmHunters).farmer_map
	var points: PackedVector3Array = []
	for index: int in range(0, args.size() - 2, 3):
		points.append(Vector3(args[index].to_float(), args[index + 1].to_float(), args[index + 2].to_float()))
	print("WAY links %d, radius %.2f" % [NavigationServer3D.map_get_links(map).size(), NavigationServer3D.map_get_link_connection_radius(map)])
	for index: int in points.size():
		print("WAY nearest to %.2v is %.2v" % [points[index], NavigationServer3D.map_get_closest_point(map, points[index])])
		if index > 0:
			print("WAY there: ", NavigationServer3D.map_get_path(map, points[index - 1], points[index], true))


# ---- counting ----------------------------------------------------------------------------------------------------------

func _count(out: String) -> void:
	var began: int = Time.get_ticks_msec()
	_lay_out_his_ways()
	print("ways in %d columns, %d ms" % [_ways.size(), Time.get_ticks_msec() - began])
	var yard: Rect2 = FarmFence.YARD
	# Column -> heights where one can stand, and which of them he gets to.
	var high: Dictionary[Vector3i, Vector3] = {}
	var ground: Dictionary[Vector3i, Vector3] = {}
	var floors: int = 0
	for x: int in range(floori(yard.position.x / CELL), ceili(yard.end.x / CELL)):
		for z: int in range(floori(yard.position.y / CELL), ceili(yard.end.y / CELL)):
			for y: float in _floors_at(x * CELL, z * CELL):
				floors += 1
				var at: Vector3 = Vector3(x * CELL, y, z * CELL)
				var key: Vector3i = Vector3i(x, roundi(y * 20.0), z)
				if _is_on_his_way(at) or _takes_from_somewhere(at):
					ground[key] = at
				elif _fits(at):
					high[key] = at
	print("%d floors, he takes from %d, not from %d, %d ms" % [floors, ground.size(), high.size(), Time.get_ticks_msec() - began])
	# What is over his head, though his arms reach it, is a step on the way up too.
	var low: Dictionary[Vector3i, Vector3] = {}
	var over_him: Dictionary[Vector3i, bool] = {}
	for key: Vector3i in ground:
		if not _is_on_his_way(ground[key]) and ground[key].y - _nearest_way_under(ground[key]) > 0.9 and _fits(ground[key]):
			high[key] = ground[key]
			over_him[key] = true
		else:
			low[key] = ground[key]
	var reached: Dictionary[Vector3i, Vector3] = _climbed(low, high)
	print("one gets to %d of them, %d ms" % [reached.size(), Time.get_ticks_msec() - began])
	var out_of_reach: Dictionary[Vector3i, Vector3] = {}
	var above: Dictionary[Vector3i, Vector3] = {}
	for key: Vector3i in reached:
		if over_him.has(key):
			above[key] = reached[key]
		else:
			out_of_reach[key] = reached[key]
	var safe: Array[Array] = _heaps(out_of_reach)
	var taken: Array[Array] = _heaps(above)
	var file: FileAccess = FileAccess.open(out, FileAccess.WRITE)
	file.store_string(JSON.stringify({"safe": safe, "taken": taken}))
	file.close()
	print("SAFE from him: %d places" % safe.size())
	for heap: Array in safe:
		print("  SAFE at (%.1f, %.2f, %.1f) %d cells" % heap + " by " + _way_to(Vector3(heap[0], heap[1], heap[2]), reached))
	print("HIGH, but in his arms: %d places" % taken.size())
	for heap: Array in taken:
		print("  HIGH at (%.1f, %.2f, %.1f) %d cells" % heap)


## The mesh he walks on, in the same grid; only what hangs together with his rounds.
func _lay_out_his_ways() -> void:
	var hunters: FarmHunters = _level.get(&"hunters") as FarmHunters
	var mesh: NavigationMesh = hunters.region.navigation_mesh
	var points: PackedVector3Array = mesh.vertices
	var heads: PackedInt32Array = []
	for index: int in points.size():
		heads.append(index)
	for index: int in mesh.get_polygon_count():
		var polygon: PackedInt32Array = mesh.get_polygon(index)
		for corner: int in polygon:
			heads[_head(heads, corner)] = _head(heads, polygon[0])
	var start: Vector3 = SteppeKit.marker(_level.get(&"farm") as Node3D, "marker_farmer_spawn")
	var leads: Dictionary[int, bool] = {}
	for index: int in mesh.get_polygon_count():
		var polygon: PackedInt32Array = mesh.get_polygon(index)
		var island: int = _head(heads, polygon[0])
		var middle: Vector3 = Vector3.ZERO
		for corner: int in polygon:
			middle += points[corner] / polygon.size()
		if not leads.has(island):
			var way: PackedVector3Array = NavigationServer3D.map_get_path(hunters.farmer_map, start, middle, true)
			leads[island] = not way.is_empty() and way[-1].distance_to(middle) < 0.4
		if leads[island]:
			_lay_out(points, polygon)


static func _head(heads: PackedInt32Array, index: int) -> int:
	while heads[index] != index:
		index = heads[index]
	return index


func _lay_out(points: PackedVector3Array, polygon: PackedInt32Array) -> void:
	for index: int in range(1, polygon.size() - 1):
		var a: Vector3 = points[polygon[0]]
		var b: Vector3 = points[polygon[index]]
		var c: Vector3 = points[polygon[index + 1]]
		var whole: float = (b.x - a.x) * (c.z - a.z) - (c.x - a.x) * (b.z - a.z)
		if absf(whole) < 0.0001:
			continue
		for x: int in range(ceili(minf(a.x, minf(b.x, c.x)) / CELL), floori(maxf(a.x, maxf(b.x, c.x)) / CELL) + 1):
			for z: int in range(ceili(minf(a.z, minf(b.z, c.z)) / CELL), floori(maxf(a.z, maxf(b.z, c.z)) / CELL) + 1):
				var px: float = x * CELL
				var pz: float = z * CELL
				var v: float = ((px - a.x) * (c.z - a.z) - (c.x - a.x) * (pz - a.z)) / whole
				var w: float = ((b.x - a.x) * (pz - a.z) - (px - a.x) * (b.z - a.z)) / whole
				if v < -0.001 or w < -0.001 or v + w > 1.001:
					continue
				var column: PackedFloat32Array = _ways.get(Vector2i(x, z), PackedFloat32Array())
				column.append(a.y + v * (b.y - a.y) + w * (c.y - a.y))
				_ways[Vector2i(x, z)] = column


func _is_on_his_way(at: Vector3) -> bool:
	for y: float in _ways.get(Vector2i(roundi(at.x / CELL), roundi(at.z / CELL)), PackedFloat32Array()):
		if absf(y - at.y) < 0.5:
			return true
	return false


func _nearest_way_under(at: Vector3) -> float:
	var best: float = -INF
	for x: int in range(-8, 9):
		for z: int in range(-8, 9):
			for y: float in _ways.get(Vector2i(roundi(at.x / CELL) + x, roundi(at.z / CELL) + z), PackedFloat32Array()):
				if y < at.y + 0.5:
					best = maxf(best, y)
	return best


## Whether there is a place on his ways from which he has them in his arms.
func _takes_from_somewhere(at: Vector3) -> bool:
	var middle: Vector2i = Vector2i(roundi(at.x / CELL), roundi(at.z / CELL))
	for x: int in range(-7, 8):
		for z: int in range(-7, 8):
			for y: float in _ways.get(middle + Vector2i(x, z), PackedFloat32Array()):
				var stands: Vector3 = Vector3((middle.x + x) * CELL, y, (middle.y + z) * CELL)
				var off: Vector2 = Vector2(at.x - stands.x, at.z - stands.z)
				# A little less than his arms: his ways end where they end.
				if off.length() > FarmsteadFarmer.ARMS - 0.2 or at.y - y > FarmsteadFarmer.ARMS_UP or y - at.y > FarmsteadFarmer.ARMS_DOWN:
					continue
				if _is_free(stands + Vector3.UP * 1.4, at + Vector3.UP * 1.1) or _is_free(stands + Vector3.UP * 2.6, at + Vector3.UP * 1.1):
					return true
	return false


func _is_free(from: Vector3, to: Vector3) -> bool:
	return _space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1, [_farmer.get_rid(), _player.get_rid()])).is_empty()


func _floors_at(x: float, z: float) -> PackedFloat32Array:
	var found: PackedFloat32Array = []
	var from: float = TOP
	for tries: int in 8:
		var hit: Dictionary = _space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, from, z), Vector3(x, BOTTOM, z), 1, [_player.get_rid()]))
		if hit.is_empty():
			break
		var y: float = (hit["position"] as Vector3).y
		if (hit["normal"] as Vector3).y > 0.7 and (found.is_empty() or found[-1] - y > 0.3):
			found.append(y)
		from = y - 0.05
	return found


## What of `high` one gets to, by steps and jumps from the ground or from another such place. First roughly, then with the
## body itself.
func _climbed(ground: Dictionary[Vector3i, Vector3], high: Dictionary[Vector3i, Vector3]) -> Dictionary[Vector3i, Vector3]:
	return _spread(ground, _spread(ground, high, _seems_near), _jumps)


func _spread(ground: Dictionary[Vector3i, Vector3], high: Dictionary[Vector3i, Vector3], leads: Callable) -> Dictionary[Vector3i, Vector3]:
	var columns: Dictionary[Vector2i, Array] = {}
	for key: Vector3i in high:
		if not columns.has(Vector2i(key.x, key.z)):
			columns[Vector2i(key.x, key.z)] = []
		columns[Vector2i(key.x, key.z)].append(key)
	var reached: Dictionary[Vector3i, Vector3] = {}
	var open: Array[Vector3i] = []
	for key: Vector3i in high:
		var from: Vector3 = _ground_beside(high[key], ground, leads)
		if from.is_finite():
			_came_from[key] = from
			reached[key] = high[key]
			open.append(key)
	while not open.is_empty():
		var from: Vector3i = open.pop_back()
		var wide: int = ceili(LEAP / CELL) if _is_edge(from, columns) else 2
		for x: int in range(-wide, wide + 1):
			for z: int in range(-wide, wide + 1):
				for key: Vector3i in columns.get(Vector2i(from.x + x, from.z + z), []):
					if not reached.has(key) and bool(leads.call(high[from], high[key])):
						_came_from[key] = high[from]
						reached[key] = high[key]
						open.append(key)
	return reached


static func _is_edge(key: Vector3i, columns: Dictionary[Vector2i, Array]) -> bool:
	for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var beside: Array = columns.get(Vector2i(key.x, key.z) + way, [])
		if not beside.any(func(one: Vector3i) -> bool: return absi(one.y - key.y) < 8):
			return true
	return false


## The place on his ways one gets up here from, or INF.
func _ground_beside(at: Vector3, ground: Dictionary[Vector3i, Vector3], leads: Callable) -> Vector3:
	var middle: Vector3i = Vector3i(roundi(at.x / CELL), 0, roundi(at.z / CELL))
	for x: int in range(-3, 4):
		for z: int in range(-3, 4):
			for rise: int in range(-19, 40):
				var from: Vector3 = ground.get(Vector3i(middle.x + x, roundi(at.y * 20.0) + rise, middle.z + z), Vector3.INF)
				if from.is_finite() and bool(leads.call(from, at)):
					return from
	return Vector3.INF


## On a stair the next step is in the way of a body that stands on this one.
func _fits(at: Vector3) -> bool:
	return _player.fits_at(at) or _player.fits_at(at + Vector3.UP * STEP)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _seems_near(from: Vector3, to: Vector3) -> bool:
	if to.y - from.y > RISE or _flat(from, to) > (LEAP if to.y <= from.y + 0.3 else LEAP * 0.5):
		return false
	var over: float = maxf(from.y, to.y) + 0.5
	return _is_free(Vector3(from.x, over, from.z), Vector3(to.x, over, to.z))


## The player's own body goes up, across and down there.
func _jumps(from: Vector3, to: Vector3) -> bool:
	if not _seems_near(from, to) or not _fits(from):
		return false
	var at: Transform3D = Transform3D(Basis.IDENTITY, from + Vector3.UP * (0.03 if _player.fits_at(from) else STEP))
	var rise: float = maxf(to.y - from.y, 0.0) + (0.1 if _flat(from, to) < 0.7 else RISE - maxf(to.y - from.y, 0.0))
	var over: Vector3 = Vector3(to.x - from.x, 0.0, to.z - from.z)
	if _player.test_move(at, Vector3.UP * rise) or _player.test_move(at.translated(Vector3.UP * rise), over):
		return false
	var landing: KinematicCollision3D = KinematicCollision3D.new()
	var above: Transform3D = at.translated(Vector3.UP * rise + over)
	return _player.test_move(above, Vector3.DOWN * 6.0, landing) and absf(above.origin.y + landing.get_travel().y - to.y) < 0.15


## The way up there, from the ground.
func _way_to(at: Vector3, cells: Dictionary[Vector3i, Vector3]) -> String:
	var words: PackedStringArray = []
	for tries: int in 400:
		words.append("(%.1f, %.2f, %.1f)" % [at.x, at.y, at.z])
		var key: Vector3i = Vector3i(roundi(at.x / CELL), roundi(at.y * 20.0), roundi(at.z / CELL))
		if not cells.has(key):
			break
		at = _came_from[key]
	words.reverse()
	var told: PackedStringArray = []
	for index: int in words.size():
		if index < 6 or index % maxi(words.size() / 8, 1) == 0 or index == words.size() - 1:
			told.append(words[index])
	return " > ".join(told)


## Cells side by side make one place: its middle cell and how many there are.
func _heaps(cells: Dictionary[Vector3i, Vector3]) -> Array[Array]:
	var left: Dictionary[Vector3i, Vector3] = cells.duplicate()
	var found: Array[Array] = []
	while not left.is_empty():
		var first: Vector3i = left.keys()[0]
		var heap: Array[Vector3] = [left[first]]
		left.erase(first)
		var next: int = 0
		while next < heap.size():
			var at: Vector3 = heap[next]
			next += 1
			for key: Vector3i in left.keys():
				if absf(left[key].y - at.y) < 0.5 and _flat(left[key], at) < CELL * 2.3:
					heap.append(left[key])
					left.erase(key)
		var middle: Vector3 = Vector3.ZERO
		for at: Vector3 in heap:
			middle += at / heap.size()
		heap.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_to(middle) < b.distance_to(middle))
		found.append([heap[0].x, heap[0].y, heap[0].z, heap.size()])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[3] > b[3])
	return found


# ---- playing -----------------------------------------------------------------------------------------------------------

func _play(from: String, which: String) -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from))
	var all: Array = []
	for kind: String in ["safe", "taken"]:
		for heap: Array in data[kind]:
			all.append([kind, Vector3(heap[0], heap[1], heap[2]), int(heap[3])])
	var carry: FarmCarry = _level.get(&"carry") as FarmCarry
	var hunters: FarmHunters = _level.get(&"hunters") as FarmHunters
	for index: int in range(which.get_slice("-", 0).to_int(), mini(which.get_slice("-", 1).to_int(), all.size())):
		var at: Vector3 = all[index][1]
		_player.global_position = at + Vector3.UP * 0.05
		_player.velocity = Vector3.ZERO
		(_player.get_node(^"%Flashlight") as Flashlight).is_on = true
		hunters.wake_farmer(_place_near(at, 7.0))
		await get_tree().physics_frame
		_farmer.selector.current = 1
		_farmer._last_known = at
		_farmer._enter(Zorka.State.CHASE, 0.0)
		var clock: float = 0.0
		while clock < PLAY_SECONDS and not carry.is_on():
			await get_tree().physics_frame
			clock += 1.0 / 60.0
		var slid: float = _player.global_position.distance_to(at)
		print("PLAY %d %s (%.1f, %.2f, %.1f) %d cells: %s after %.1f s, he at %.1v %s, they moved %.1f m" % [
			index, all[index][0], at.x, at.y, at.z, all[index][2], "CAUGHT" if carry.is_on() else "NOT", clock, _farmer.global_position,
			Zorka.State.keys()[_farmer.state], slid if not carry.is_on() else 0.0])
		if carry.is_on():
			_farmer.let_go()
			carry.drop()
		(_level.get(&"cages") as FarmCages).reset()
		await get_tree().physics_frame


func _place_near(at: Vector3, metres: float) -> Vector3:
	var best: Vector3 = FarmHunters.REST_AT
	for node: Node in get_tree().get_nodes_in_group(FarmFarmer.POINTS):
		var point: Vector3 = (node as Node3D).global_position
		if point.distance_to(at) > metres and point.distance_to(at) < best.distance_to(at) and point.y > -1.0:
			best = point
	return best + Vector3.UP * 0.05
