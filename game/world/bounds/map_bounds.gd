class_name MapBounds
extends Node3D
## Keeps a level impossible to break by walking (docs/MAP_RULES.md). Added by every level with `add_to`.
## Every peer builds the same invisible walls; the host alone watches players, vehicles and items and brings back
## whatever left the map, went into deep water or got stuck. Each peer shows its own player a hint near the edge.

## Host: a body was brought back, with the message key that was shown.
signal returned(body: Node3D, message_key: String)

const GROUP: StringName = &"map_bounds"
const NODE_NAME: String = "MapBounds"
const MSG_OUT: String = "MSG_OUT_OF_BOUNDS"
const MSG_WATER: String = "MSG_DEEP_WATER"
const MSG_STUCK: String = "MSG_UNSTUCK"
const HINT_KEY: String = "MSG_BOUNDS_EDGE"
## The host looks this often.
const CHECK_EVERY: float = 0.25
## After a return nothing is judged this long (the new pose has to arrive from its owner).
const GRACE_SECONDS: float = 2.0
## Nothing is judged this long after the level appears (bodies are still being moved to the spawn).
const START_QUIET_SECONDS: float = 1.0
## How far "I am stuck" and a freed body are moved at the least, and how often one may ask for it.
const UNSTUCK_STEP: float = 0.8
const SAFETY_AWAY: float = 12.0
const UNSTUCK_EVERY: float = 10.0
const MSG_UNSTUCK_WAIT: String = "MSG_UNSTUCK_WAIT"
const MSG_UNSTUCK_NOT_NOW: String = "MSG_UNSTUCK_NOT_NOW"
## Inside solid geometry this long = stuck.
const EMBEDDED_SECONDS: float = 2.0
## Remembered safe spots keep this far from the wall, from each other, and this many are kept.
const SAFE_EDGE: float = 1.5
const SAFE_SPACING: float = 2.0
const SAFE_HISTORY: int = 8
## A body that moved less than this while pushing has not got anywhere.
const STUCK_RADIUS: float = 0.35
const PUSH_EVERY: float = 0.4
const PUSH_TIMEOUT: float = 1.0
const BOXED_DIRECTIONS: int = 8
## Moved further than this between two looks = put there by the game (reload, story): old safe spots are dropped.
const JUMP: float = 20.0

@export var config: MapBoundsConfig

## The corners of the wall ring (world x, z).
var ring: PackedVector2Array = PackedVector2Array()
## The first ring and those of `extra_outlines`: a point is on the map when any of them holds it.
var rings: Array[PackedVector2Array] = []
var body: StaticBody3D
## Null on a map where falls are harmless.
var falls: FallWatch

var _check_clock: float = 0.0
var _quiet: float = START_QUIET_SECONDS
## By instance id of the player, vehicle or item.
var _grace: Dictionary[int, float] = {}
var _safe: Dictionary[int, Array] = {}
var _embedded: Dictionary[int, float] = {}
var _seen: Dictionary[int, Vector3] = {}
## Host, by peer id: seconds since that owner said it is pushing, and for how long it has stayed on one spot.
var _push_age: Dictionary[int, float] = {}
var _anchor: Dictionary[int, Vector3] = {}
var _anchor_time: Dictionary[int, float] = {}
var _push_clock: float = 0.0
## Host, by peer id: when they may say "I am stuck" again (ticks, ms).
var _unstuck_again: Dictionary[int, int] = {}
var _hint: CanvasLayer
var _hint_shade: ColorRect
var _hint_label: Label


## The one line a level needs, at the end of its `_ready`.
static func add_to(level: Node, bounds_config: MapBoundsConfig) -> MapBounds:
	var made: MapBounds = MapBounds.new()
	made.name = NODE_NAME
	made.config = bounds_config
	level.add_child(made)
	return made


func _ready() -> void:
	add_to_group(GROUP)
	if config == null or config.outline.size() < 3:
		push_error("MapBounds: no outline in %s" % get_path())
		set_physics_process(false)
		return
	ring = config.ring()
	rings = [ring]
	rings.append_array(config.extra_outlines)
	_build_walls()
	if config.lethal_fall > 0.0 or not config.deadly.is_empty():
		falls = FallWatch.new()
		falls.name = "FallWatch"
		falls.config = config
		add_child(falls)


# ---- questions ----------------------------------------------------------------------------

func contains(point: Vector3) -> bool:
	var flat: Vector2 = Vector2(point.x, point.z)
	return rings.any(func(one: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(flat, one))


## Flat distance from a point to the nearest wall.
func edge_distance(point: Vector3) -> float:
	var flat: Vector2 = Vector2(point.x, point.z)
	var best: float = INF
	for one: PackedVector2Array in rings:
		for index: int in one.size():
			var near: Vector2 = Geometry2D.get_closest_point_to_segment(flat, one[index], one[(index + 1) % one.size()])
			best = minf(best, flat.distance_to(near))
	return best


func is_out(point: Vector3) -> bool:
	return point.y < config.kill_y or not contains(point) or config.is_deadly(point)


## On the map, dry and not over an abyss: a body may be put down here.
func is_safe_place(point: Vector3) -> bool:
	return not is_out(point) and deep_water_at(point) == null


func deep_water_at(point: Vector3) -> MapWaterZone:
	for zone: MapWaterZone in config.water:
		if zone.is_too_deep(point):
			return zone
	return null


func _is_wet(point: Vector3) -> bool:
	for zone: MapWaterZone in config.water:
		if zone.is_wet(point):
			return true
	return false


# ---- walls --------------------------------------------------------------------------------

## One static body with a box per edge: its inner face is the ring, its thickness is outside.
func _build_walls() -> void:
	body = StaticBody3D.new()
	body.name = "Walls"
	body.collision_layer = 1
	body.collision_mask = 0
	body.add_to_group(GROUP)
	add_child(body)
	var bottom: float = config.kill_y - 2.0
	var height: float = config.wall_top - bottom
	var thick: float = config.wall_thickness
	for one: PackedVector2Array in rings:
		_wall_ring(one, bottom, height, thick)


func _wall_ring(ring_points: PackedVector2Array, bottom: float, height: float, thick: float) -> void:
	for index: int in ring_points.size():
		var from: Vector2 = ring_points[index]
		var to: Vector2 = ring_points[(index + 1) % ring_points.size()]
		var along: Vector2 = (to - from).normalized()
		var out: Vector2 = Vector2(-along.y, along.x)
		if Geometry2D.is_point_in_polygon((from + to) / 2.0 + out * 0.05, ring_points):
			out = -out
		# Only outward corners get longer boxes: at an inward corner the extra would stick into the map.
		var head: float = _corner_extra(ring_points, index)
		var tail: float = _corner_extra(ring_points, (index + 1) % ring_points.size())
		var centre: Vector2 = (from + to) / 2.0 + along * (tail - head) / 2.0 + out * thick / 2.0
		var shape: CollisionShape3D = CollisionShape3D.new()
		var box: BoxShape3D = BoxShape3D.new()
		box.size = Vector3(from.distance_to(to) + head + tail, height, thick)
		shape.shape = box
		shape.position = Vector3(centre.x, bottom + height / 2.0, centre.y)
		shape.rotation.y = atan2(-along.y, along.x)
		body.add_child(shape)


func _corner_extra(points: PackedVector2Array, corner: int) -> float:
	var here: Vector2 = points[corner]
	var before: Vector2 = points[(corner - 1 + points.size()) % points.size()]
	var after: Vector2 = points[(corner + 1) % points.size()]
	var turn: float = (here - before).angle_to(after - here)
	# Turning the same way as the ring runs: the corner points outwards.
	if turn * _signed_area(points) <= 0.0:
		return 0.0
	return minf(config.wall_thickness * tan(absf(turn) / 2.0), config.wall_thickness * 3.0)


func _signed_area(points: PackedVector2Array) -> float:
	var sum: float = 0.0
	for index: int in points.size():
		sum += points[index].cross(points[(index + 1) % points.size()])
	return sum / 2.0


# ---- every tick ---------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_own_player_tick(delta)
	if not multiplayer.is_server():
		return
	for peer: int in _push_age:
		_push_age[peer] += delta
	_quiet = maxf(_quiet - delta, 0.0)
	_check_clock += delta
	if _check_clock < CHECK_EVERY:
		return
	var passed: float = _check_clock
	_check_clock = 0.0
	for id: int in _grace.keys():
		_grace[id] -= passed
		if _grace[id] <= 0.0:
			_grace.erase(id)
	if _quiet > 0.0:
		return
	_watch_players(passed)
	_watch_vehicles()
	_watch_items()


func _mine(group: StringName) -> Array[Node]:
	var found: Array[Node] = []
	for node: Node in get_tree().get_nodes_in_group(group):
		# The same session only (a test runs a host and a client side by side in one tree).
		if node.multiplayer == multiplayer:
			found.append(node)
	return found


func _space() -> PhysicsDirectSpaceState3D:
	return get_world_3d().direct_space_state


## The level of the same session that the body is in, or null.
static func of(node: Node) -> MapBounds:
	for found: Node in node.get_tree().get_nodes_in_group(GROUP):
		if found is MapBounds and found.multiplayer == node.multiplayer:
			return found as MapBounds
	return null


## A body that the game itself moved far (to a checkpoint, by a story beat) starts its memory anew.
func _note_jump(id: int, at: Vector3) -> void:
	if _seen.has(id) and _seen[id].distance_to(at) > JUMP and not is_out(at) and deep_water_at(at) == null:
		_safe.erase(id)
	_seen[id] = at


# ---- players ------------------------------------------------------------------------------

func _watch_players(passed: float) -> void:
	if CutscenePlayer.is_any_running():
		_anchor.clear()
		_embedded.clear()
		return
	for node: Node in _mine(&"players"):
		var player: Player = node as Player
		if player == null or not player.is_inside_tree():
			continue
		var peer: int = player.get_multiplayer_authority()
		var id: int = player.get_instance_id()
		var ride: Vehicle = Vehicle.of_peer(peer, get_tree())
		if ride != null:
			# Getting off later, the nearest safe place is where the vehicle last was, not where they got on.
			var driven: Array = _safe.get(ride.get_instance_id(), [])
			if not driven.is_empty():
				_remember(id, driven.back() as Vector3)
			_seen[id] = player.global_position
		if _grace.has(id) or player.is_dead or ride != null or player.is_riding() or player.hiding.is_in_spot() or player.is_climbing or player.carrier != null or player.is_asleep:
			_anchor.erase(peer)
			_embedded.erase(id)
			continue
		var at: Vector3 = player.global_position
		_note_jump(id, at)
		var zone: MapWaterZone = deep_water_at(at)
		if config.is_deadly(at):
			continue
		if is_out(at):
			if at.y < config.kill_y:
				_bring_up(player)
			else:
				_return_player(player, MSG_OUT, _safe_spot(player, 0.0))
		elif zone != null:
			_return_player(player, MSG_WATER, zone.return_to if zone.has_return_point else _safe_spot(player, 0.0))
		elif _stuck_inside(player, id, passed) or _stuck_pushing(player, peer, passed):
			_return_player(player, MSG_STUCK, _way_out(player))
		elif _is_safe_footing(at, SAFE_EDGE) and player.fits_at(at):
			_remember(id, at)


## Who fell through the ground sees that it only seemed so (UnderMap) and is told nothing.
func _bring_up(player: Player) -> void:
	var peer: int = player.get_multiplayer_authority()
	if peer == multiplayer.get_unique_id() or multiplayer.get_peers().has(peer):
		_show_under_map.rpc_id(peer)
	_return_player(player, MSG_OUT, _safe_spot(player, 0.0), false)


@rpc("authority", "call_local", "reliable")
func _show_under_map() -> void:
	for node: Node in _mine(&"players"):
		var player: Player = node as Player
		if player != null and player.get_multiplayer_authority() == multiplayer.get_unique_id():
			UnderMap.play(get_parent(), player)


func _return_player(player: Player, message_key: String, to: Vector3, is_told: bool = true) -> void:
	var peer: int = player.get_multiplayer_authority()
	if peer != multiplayer.get_unique_id() and not multiplayer.get_peers().has(peer):
		return
	_grace[player.get_instance_id()] = GRACE_SECONDS
	_anchor.erase(peer)
	_embedded.erase(player.get_instance_id())
	Arrivals.moved(player, to)
	player.respawn.rpc_id(peer, to)
	if is_told:
		player.show_message(message_key)
	returned.emit(player, message_key)


## Host, developer mode: whoever cannot die goes back to the last safe place some steps away.
func bring_to_safety(player: Player) -> void:
	var ride: Vehicle = Vehicle.of_peer(player.get_multiplayer_authority(), get_tree())
	if ride != null:
		ride.release_rider(player.get_multiplayer_authority())
	_return_player(player, MSG_STUCK, _safe_spot(player, SAFETY_AWAY))


## Out of where they are stuck: the nearest free ground, else the last safe place they walked over.
func _way_out(player: Player) -> Vector3:
	return FreeSpot.beside(player, player.global_position, UNSTUCK_STEP, _safe_spot(player, SAFE_SPACING * 0.75))


## The newest remembered spot at least `away` metres from the body, else where the level starts.
func _safe_spot(player: Player, away: float) -> Vector3:
	var history: Array = _safe.get(player.get_instance_id(), [])
	for index: int in range(history.size() - 1, -1, -1):
		var spot: Vector3 = history[index]
		if spot.distance_to(player.global_position) >= away and player.fits_at(spot):
			return spot + Vector3.UP * 0.1
	return spawn_spot()


func spawn_spot() -> Vector3:
	var level: Node = get_parent()
	if level != null and level.get(&"spawn_point") is Vector3:
		return level.get(&"spawn_point") as Vector3
	return config.fallback_spawn


func _remember(id: int, at: Vector3) -> void:
	var history: Array = _safe.get_or_add(id, [])
	if not history.is_empty() and (history.back() as Vector3).distance_to(at) < SAFE_SPACING:
		return
	history.append(at)
	if history.size() > SAFE_HISTORY:
		history.pop_front()


## Solid level ground right under the feet, inside the walls with room to spare, and dry.
func _is_safe_footing(at: Vector3, edge: float) -> bool:
	if not contains(at) or at.y < config.kill_y or _is_wet(at) or edge_distance(at) < edge:
		return false
	return _has_ground(at)


func _has_ground(at: Vector3) -> bool:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.4, at + Vector3.DOWN * 0.4, 1)
	var hit: Dictionary = _space().intersect_ray(ray)
	if hit.is_empty() or (hit["normal"] as Vector3).y < 0.7:
		return false
	var floor_body: Object = hit["collider"]
	return floor_body is StaticBody3D and not floor_body is AnimatableBody3D


## The body's lower half overlaps fixed level geometry and stays there.
func _stuck_inside(player: Player, id: int, passed: float) -> bool:
	var probe: CapsuleShape3D = CapsuleShape3D.new()
	probe.radius = 0.15
	probe.height = 0.5
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = probe
	query.collision_mask = 1
	query.transform = Transform3D(Basis(), player.global_position + Vector3.UP * 0.6)
	var inside: bool = false
	for hit: Dictionary in _space().intersect_shape(query, 8):
		var found: Object = hit["collider"]
		# Doors and vehicles move and push bodies themselves.
		if found is StaticBody3D and not found is AnimatableBody3D:
			inside = true
	# A hollow model (a pillar of the petrol station) touches nothing in its middle.
	if not inside and not FreeSpot.is_inside_a_model(player, player.global_position):
		_embedded.erase(id)
		return false
	_embedded[id] = float(_embedded.get(id, 0.0)) + passed
	return _embedded[id] >= EMBEDDED_SECONDS


## The owner keeps pushing, the body keeps its place, and it is boxed in or hanging over nothing.
func _stuck_pushing(player: Player, peer: int, passed: float) -> bool:
	if float(_push_age.get(peer, INF)) > PUSH_TIMEOUT:
		_anchor.erase(peer)
		return false
	var at: Vector3 = player.global_position
	if not _anchor.has(peer) or _anchor[peer].distance_to(at) > STUCK_RADIUS:
		_anchor[peer] = at
		_anchor_time[peer] = 0.0
		return false
	_anchor_time[peer] += passed
	return _anchor_time[peer] >= config.stuck_seconds and is_wedged(player)


## "I am stuck" in the pause menu of this peer.
func ask_unstuck() -> void:
	_request_unstuck.rpc_id(1)


## Host: whoever says they are stuck is put on the nearest free ground, on the same side of the walls, so it is no way
## to skip ahead. Not in somebody's hands, dead, asleep, hidden or in a scene, and not again at once.
@rpc("any_peer", "call_local", "reliable")
func _request_unstuck() -> void:
	if not multiplayer.is_server():
		return
	var peer: int = multiplayer.get_remote_sender_id()
	for node: Node in _mine(&"players"):
		var player: Player = node as Player
		if player == null or player.get_multiplayer_authority() != peer:
			continue
		if not may_be_freed(player):
			player.show_message(MSG_UNSTUCK_NOT_NOW)
		elif Time.get_ticks_msec() < int(_unstuck_again.get(peer, 0)):
			player.show_message(MSG_UNSTUCK_WAIT)
		else:
			_unstuck_again[peer] = Time.get_ticks_msec() + int(UNSTUCK_EVERY * 1000.0)
			var ride: Vehicle = Vehicle.of_peer(peer, get_tree())
			if ride != null:
				ride.release_rider(peer)
			_return_player(player, MSG_STUCK, _way_out(player))
		return


func may_be_freed(player: Player) -> bool:
	if player.is_dead or player.carrier != null or player.is_asleep or player.hiding.is_in_spot() or CutscenePlayer.is_any_running():
		return false
	if DeathDirector.current != null and DeathDirector.current.is_going_back():
		return false
	var ride: Vehicle = Vehicle.of_peer(player.get_multiplayer_authority(), get_tree())
	return ride == null or ride.can_exit()


## Walking into a wall or a dead end is not being stuck: every direction has to be shut, or there is no ground.
func is_wedged(player: Player) -> bool:
	var at: Vector3 = player.global_position
	# A teammate under the feet (layer 2) is ground too.
	var down: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.4, at + Vector3.DOWN * 0.4, 3, [player.get_rid()])
	if _space().intersect_ray(down).is_empty():
		return true
	var from: Transform3D = player.global_transform
	var step: Vector3 = Vector3.UP * player.step_height
	if not player.test_move(from, step):
		from = from.translated(step)
	var shut: int = 0
	for index: int in 8:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * index / 8.0) * STUCK_RADIUS
		if player.test_move(from, way):
			shut += 1
	return shut >= BOXED_DIRECTIONS


# ---- the owner's side ---------------------------------------------------------------------

func _own_player_tick(delta: float) -> void:
	var own: Player = null
	for node: Node in _mine(&"players"):
		if node is Player and node.is_multiplayer_authority() and not (node as Player).is_dead:
			own = node as Player
	_update_hint(own)
	_push_clock -= delta
	if own == null or _push_clock > 0.0 or own.input_locked or own.vehicle != null or own.hiding.is_in_spot():
		return
	if Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back").is_zero_approx():
		return
	_push_clock = PUSH_EVERY
	report_push()


## Says that this peer's player is pressing a movement key (the host cannot see the keys).
func report_push() -> void:
	if multiplayer.is_server():
		_push_age[multiplayer.get_unique_id()] = 0.0
	else:
		_receive_push.rpc_id(1)


@rpc("any_peer", "call_remote", "unreliable")
func _receive_push() -> void:
	if multiplayer.is_server():
		_push_age[multiplayer.get_remote_sender_id()] = 0.0


## 0 far from the wall, 1 against it.
func hint_strength(point: Vector3) -> float:
	if config.edge_warning <= 0.0:
		return 0.0
	return clampf(1.0 - edge_distance(point) / config.edge_warning, 0.0, 1.0)


func _update_hint(own: Player) -> void:
	var strength: float = 0.0 if own == null else hint_strength(own.global_position)
	if _hint == null:
		if strength <= 0.0:
			return
		_build_hint()
	_hint.visible = strength > 0.0
	_hint_shade.color.a = strength * 0.55
	_hint_label.modulate.a = clampf(strength * 2.0, 0.0, 1.0)


func _build_hint() -> void:
	_hint = CanvasLayer.new()
	_hint.name = "EdgeHint"
	add_child(_hint)
	_hint_shade = ColorRect.new()
	_hint_shade.color = Color(0.0, 0.0, 0.0, 0.0)
	_hint_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hint.add_child(_hint_shade)
	_hint_label = Label.new()
	_hint_label.text = HINT_KEY
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	# Below the crosshair, above the item bar.
	_hint_label.anchor_top = 0.55
	_hint_label.anchor_bottom = 0.8
	_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint_label.add_theme_constant_override(&"outline_size", 4)
	_hint_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.add_child(_hint_label)


# ---- vehicles and items -------------------------------------------------------------------

func _watch_vehicles() -> void:
	for node: Node in _mine(&"vehicles"):
		var ride: Vehicle = node as Vehicle
		if ride == null or not ride.is_inside_tree() or ride.is_wrecked or ride.is_pushed() or _grace.has(ride.get_instance_id()):
			continue
		var id: int = ride.get_instance_id()
		var at: Vector3 = ride.global_position
		_note_jump(id, at)
		var zone: MapWaterZone = deep_water_at(at)
		if not is_out(at) and zone == null:
			# The first look keeps where the level put it.
			if not _safe.has(id) or _is_safe_footing(at, SAFE_EDGE * 2.0):
				_remember(id, at)
			continue
		var history: Array = _safe.get(id, [])
		# The ground of the newest place may have fallen in meanwhile.
		while history.size() > 1 and not _has_ground(history.back() as Vector3):
			history.pop_back()
		var to: Vector3 = history.back() if not history.is_empty() else spawn_spot()
		if zone != null and zone.has_return_point:
			to = zone.return_to
		_grace[id] = GRACE_SECONDS
		var riders: Array[int] = ride.occupants.duplicate()
		# A client's body is still out there for a moment after its seat is taken away: do not judge it.
		for player: Node in _mine(&"players"):
			if riders.has(player.get_multiplayer_authority()):
				_grace[player.get_instance_id()] = GRACE_SECONDS
		ride.return_to(to + Vector3.UP * 0.3)
		for player: Node in _mine(&"players"):
			if riders.has(player.get_multiplayer_authority()):
				(player as Player).show_message(MSG_WATER if zone != null else MSG_OUT)
		returned.emit(ride, MSG_WATER if zone != null else MSG_OUT)


func _watch_items() -> void:
	for node: Node in _mine(WorldItem.GROUP):
		var item: WorldItem = node as WorldItem
		if item == null or item.state != WorldItem.State.IN_WORLD or item.dormant:
			continue
		var id: int = item.get_instance_id()
		var at: Vector3 = item.global_position
		_note_jump(id, at)
		if not is_out(at) and deep_water_at(at) == null:
			if item.linear_velocity.length_squared() < 0.04 and not _is_wet(at):
				_safe[id] = [at]
			continue
		var history: Array = _safe.get(id, [])
		var to: Vector3 = history[0] if not history.is_empty() else item.home
		if is_out(to) or deep_water_at(to) != null:
			to = spawn_spot()
		item.put_back(to + Vector3.UP * 0.2)
		returned.emit(item, MSG_OUT)
