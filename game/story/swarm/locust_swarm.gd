class_name LocustSwarm
extends Node3D
## Chapter 1, the ride to the lone tree (the owner's idea of 2026-12-28): the steppe chirps louder and louder, then the old
## fence along the field bulges, bursts, and a river of locusts pours over the road down to the water. Nobody gets through:
## the bikes skid to a stop, the riders cower, the last boards come down. When it is over not one insect is heard any more,
## that night. They were not after anybody. They were running from something, and the road goes there.
##
## The host says when (`tick`); every peer reckons the same swarm from the same clock.

signal passed

enum State { WAITING, COMING, BURST, GONE }
## So long after them the hands on the bars are not what they were (Player.shaken_left, seconds).
const SHAKEN_FOR: float = 40.0

const NODE_NAME: String = "LocustSwarm"
## Where along the road (world x): under a lamp that burns, just past the sign of the farm, before the fog is thick.
const AT_X: float = -126.0
## The first singles and the swelling hum begin when he who leads is so near (metres), the fence groans at BREAKS_FROM.
const HEARD_FROM: float = 62.0
const BREAKS_FROM: float = 27.0
## He stops so far before it; the players are braked by themselves (metres from the middle of the stream).
const STANDS_OFF: float = 13.0
const NOBODY_NEARER: float = 10.5
## They brake so long before the fence gives way, and may ride again so long after it (seconds).
const BRAKES_AT: float = -1.2
const LASTS: float = 9.0
const FREE_AT: float = 12.6
## The one loose board falls in the silence.
const LAST_BOARD_AT: float = 14.2
const OVER_AT: float = 15.4
const HOLD_EVERY: float = 0.2
const HOLD_REACH: float = 70.0

const HALF_WIDE: float = 8.0
const FROM_TO: Vector2 = Vector2(26.0, -34.0)
const NEAR_ONES: int = 2400
const CLUMPS: int = 3200
## They pass between the riders: right through where one stands.
const STRAYS: int = 420
const HOPPERS: int = 420
const PUFFS: int = 110
const DEAD_ONES: int = 150
const LOCUST: Shader = preload("res://assets/shaders/locust.gdshader")
const CARD: Shader = preload("res://assets/shaders/locust_card.gdshader")
const HAZE: Shader = preload("res://assets/shaders/locust_haze.gdshader")
const CLUMP: Texture2D = preload("res://assets/swarm/locust_clump.png")
const PUFF: Texture2D = preload("res://assets/weather/textures/tex_fog_puff.png")
## The roar of the wings: full so near to the stream, gone so far off (metres).
const ROAR_DB: float = 3.0
const ROAR_REACH: float = 110.0
## What it does to a player so near: jolts of the camera, insects against the jacket.
const FELT_FROM: float = 30.0
const BURST_JOLT: float = 0.65
const TREMBLE: float = 0.42
const HIT_EVERY: Vector2 = Vector2(0.10, 0.42)
const PASS_EVERY: Vector2 = Vector2(0.25, 0.8)
const CRUNCH_EVERY: float = 0.55
## The lamp over it.
const LAMP: String = "light_s_l3_06"

var state: State = State.WAITING
## Seconds since the fence gave way; below 0 it is about to.
var clock: float = -INF
var fence: FenceBreak
## The middle of the road here.
var spot: Vector3

var _map: Node3D
var _space_heights: PackedFloat32Array = PackedFloat32Array()
var _layers: Array[ShaderMaterial] = []
var _swarm: Node3D
var _is_stirred: bool = false
var _dead: MultiMeshInstance3D
var _riders: Dictionary[Vehicle, LocustGuests] = {}
var _roar: AudioStreamPlayer3D
var _lamp: Light3D
var _lamp_energy: float = 0.0
var _hold_clock: float = 0.0
var _hit_in: float = 0.0
var _pass_in: float = 0.0
var _rolled: float = 0.0
var _last_at: Vector3 = Vector3.INF
var _done: Dictionary[StringName, bool] = {}


## `way` is the road (world points); the swarm crosses it at AT_X.
static func create(level: Node3D, map: Node3D, way: PackedVector3Array) -> LocustSwarm:
	var made: LocustSwarm = LocustSwarm.new()
	# Named before it is added: it has RPCs.
	made.name = NODE_NAME
	made._map = map
	level.add_child(made)
	made._stand_at(way)
	return made


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer)


## The road under the lamp: the origin in its middle, X the way the team rides, -Z to the river.
func _stand_at(way: PackedVector3Array) -> void:
	var at: Vector3 = way[0]
	var heading: Vector3 = Vector3.RIGHT
	for index: int in way.size() - 1:
		if way[index].x <= AT_X and way[index + 1].x > AT_X:
			at = way[index].lerp(way[index + 1], inverse_lerp(way[index].x, way[index + 1].x, AT_X))
			heading = ((way[index + 1] - way[index]) * Vector3(1.0, 0.0, 1.0)).normalized()
	spot = at
	global_transform = Transform3D(Basis(heading, Vector3.UP, heading.cross(Vector3.UP)), at)
	_measure_ground()
	fence = FenceBreak.create(self, global_transform, _map, height_at)
	_build_swarm()
	_build_dead()
	_build_sound()
	var anchor: Node3D = _map.find_child(LAMP, true, false) as Node3D
	_lamp = anchor.get_node_or_null(^"Light") as Light3D if anchor != null else null
	if _lamp != null:
		_lamp_energy = _lamp.light_energy
	_show_swarm(false)


## Nine heights of the ground under the stream, from where it rises to where it goes.
func _measure_ground() -> void:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	for index: int in 9:
		var here: Vector3 = global_transform * Vector3(0.0, 0.0, lerpf(FROM_TO.x, FROM_TO.y, index / 8.0))
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(here + Vector3.UP * 12.0, here + Vector3.DOWN * 25.0, 1))
		_space_heights.append((hit["position"] as Vector3).y - global_position.y if not hit.is_empty() else (_space_heights[index - 1] if index > 0 else 0.0))


## The height of the ground (space of this node) under a point of it.
func height_at(point: Vector3) -> float:
	var share: float = clampf(inverse_lerp(FROM_TO.x, FROM_TO.y, point.z), 0.0, 1.0) * 8.0
	var low: int = mini(int(share), 7)
	return lerpf(_space_heights[low], _space_heights[low + 1], share - low)


# ---- the host ---------------------------------------------------------------------------------------------------

## Host, every tick of the ride. `ahead` is how far he who leads still has to it along the road (metres).
func tick(delta: float, team: Array[Player], ahead: float) -> void:
	match state:
		State.WAITING:
			if ahead <= HEARD_FROM:
				_apply_coming.rpc()
		State.COMING:
			if ahead <= BREAKS_FROM:
				_apply_burst.rpc(-FenceBreak.GROANS)
		State.BURST:
			if is_blocking():
				_hold(delta, team)
			if clock >= OVER_AT:
				_apply_gone.rpc()
				passed.emit()


## Nobody rides on now, he who leads neither.
func is_blocking() -> bool:
	return state == State.BURST and clock >= BRAKES_AT and clock < FREE_AT


## From the first single insect until the silence after the last board.
func is_near() -> bool:
	return state in [State.COMING, State.BURST]


func is_over() -> bool:
	return state == State.GONE


## Host: a checkpoint behind it.
func skip() -> void:
	if multiplayer.is_server() and state != State.GONE:
		_apply_gone.rpc()


## Every bike that comes from the town's side is braked, whoever pedals; from the far side nobody comes.
func _hold(delta: float, team: Array[Player]) -> void:
	_hold_clock -= delta
	if _hold_clock > 0.0:
		return
	_hold_clock = HOLD_EVERY
	for player: Player in team:
		var bike: Vehicle = Vehicle.of_peer(player.get_multiplayer_authority(), get_tree())
		if bike == null:
			continue
		var x: float = to_local(player.global_position).x
		if absf(x) <= HOLD_REACH:
			bike.hold_back(0.0, global_basis.x * (1.0 if x < 0.0 else -1.0), false)


func _on_peer(peer_id: int) -> void:
	if not multiplayer.is_server():
		return
	match state:
		State.COMING:
			_apply_coming.rpc_id(peer_id)
		State.BURST:
			_apply_burst.rpc_id(peer_id, clock)
		State.GONE:
			_apply_gone.rpc_id(peer_id)


# ---- every peer --------------------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_coming() -> void:
	state = State.COMING
	_roar.play()


@rpc("authority", "call_local", "reliable")
func _apply_burst(from: float) -> void:
	if not is_finite(from):
		return
	state = State.BURST
	clock = clampf(from, -FenceBreak.GROANS, OVER_AT)
	_done.clear()
	if not _roar.playing:
		_roar.play()
	_show_swarm(true)


@rpc("authority", "call_local", "reliable")
func _apply_gone() -> void:
	var own: Player = _own()
	if state == State.BURST and own != null:
		own.shaken_left = maxf(own.shaken_left, SHAKEN_FOR)
	state = State.GONE
	clock = OVER_AT
	fence.finish()
	_show_swarm(false)
	_dead.visible = true
	_roar.stop()
	if _lamp != null:
		_lamp.light_energy = _lamp_energy
	for guests: LocustGuests in _riders.values() as Array[LocustGuests]:
		if is_instance_valid(guests):
			guests.leave()
	_riders.clear()


func _process(delta: float) -> void:
	match state:
		State.COMING:
			_swell()
		State.BURST:
			clock += delta
			_run(delta)
		State.GONE:
			_crunch()


## How loud the crickets and all the others sing on this peer (NightInsects): they swell with the hum, and are cut off.
func insect_share() -> float:
	match state:
		State.WAITING:
			return 1.0
		State.COMING:
			return 1.0 + 0.8 * (1.0 - clampf((_distance() - 12.0) / HEARD_FROM, 0.0, 1.0))
		State.BURST:
			return 1.8 if clock < -0.4 else 0.0
	return 0.0


## Before anything is seen: the hum behind the fence grows with every metre.
func _swell() -> void:
	var near: float = 1.0 - clampf((_distance() - 12.0) / (HEARD_FROM + 8.0), 0.0, 1.0)
	_roar.volume_db = lerpf(-42.0, -13.0, near)
	_roar.pitch_scale = lerpf(0.8, 0.95, near)
	_roar.position = Vector3(0.0, 1.0, FROM_TO.x * 0.8)


func _run(delta: float) -> void:
	fence.advance(clock, delta)
	for layer: ShaderMaterial in _layers:
		layer.set_shader_parameter(&"clock", clock)
		layer.set_shader_parameter(&"told_at", ShaderClock.now)
	if Settings.is_smooth():
		_stir()
	var thick: float = thickness(clock)
	_roar.position = Vector3(0.0, 1.5, lerpf(12.0, 0.0, smoothstep(-1.5, 0.4, clock)) - 22.0 * smoothstep(LASTS - 1.5, FREE_AT, clock))
	_roar.volume_db = lerpf(-13.0, ROAR_DB, clampf(thick, 0.0, 1.0)) if clock < LASTS - 2.0 else lerpf(-60.0, ROAR_DB, pow(thick, 0.35))
	_roar.pitch_scale = lerpf(0.92, 1.04, thick)
	_dim_the_lamp(thick)
	_at(&"groan", -FenceBreak.GROANS, func() -> void: _play("fence_groan", Vector3(0.0, 0.8, 5.5), 2.0))
	_at(&"skid", BRAKES_AT, _skid)
	_at(&"burst", 0.0, _burst)
	_at(&"tail", LASTS - 1.0, func() -> void: _play("swarm_tail", Vector3(0.0, 1.0, -18.0), 0.0))
	_at(&"board", LAST_BOARD_AT, func() -> void: _play("board_fall", Vector3(-3.0, 0.3, 3.0), -2.0))
	if clock > 0.35:
		_dead.visible = true
	_beset(delta, thick)


## The engine looks for the way things have come only where something stands elsewhere than a picture ago, and the insects
## are moved by their shader alone: each layer is shifted by a tenth of a millimetre and back.
func _stir() -> void:
	_is_stirred = not _is_stirred
	for many: Node in _swarm.get_children():
		var layer: MultiMeshInstance3D = many as MultiMeshInstance3D
		if layer != null:
			var shift: Vector3 = Vector3.UP * (0.0001 if _is_stirred else 0.0)
			RenderingServer.instance_set_transform(layer.get_instance(), layer.global_transform.translated(shift))


## 0..1: how much of the swarm is over the road now.
static func thickness(at: float) -> float:
	return smoothstep(-0.1, 0.9, at) * (1.0 - smoothstep(LASTS - 2.6, LASTS + 1.6, at))


## Once, when the clock has come to `when`; not for somebody who joins long after it.
func _at(what: StringName, when: float, does: Callable) -> void:
	if clock < when or _done.has(what):
		return
	_done[what] = true
	if clock < when + 1.0:
		does.call()


func _burst() -> void:
	_play("fence_burst", Vector3(0.0, 1.0, 4.0), 5.0)
	Vfx.burst(self, global_transform * Vector3(0.0, 0.6, 4.5), Color(0.42, 0.36, 0.27), 34, 11.0, 0.10, 9.0, 1.6)
	_jolt(BURST_JOLT)


## The own tyres scream, the own breath stops.
func _skid() -> void:
	for player: Player in Graybox.players(get_tree()):
		var bike: Vehicle = Vehicle.of_peer(player.get_multiplayer_authority(), get_tree())
		if bike != null and absf(bike.speed) > 1.5 and absf(to_local(player.global_position).x) < HOLD_REACH:
			AiSfx.play_at(self, "bike_brake", player.global_position, -3.0, 25.0)
	_jolt(0.2)


## Insects on whoever stands before it: against the jacket, past the ear, on the handlebar.
func _beset(delta: float, thick: float) -> void:
	_seat_guests(thick)
	var own: Player = _own()
	if own == null or thick < 0.15:
		return
	var share: float = thick * (1.0 - clampf((_distance() - 8.0) / FELT_FROM, 0.0, 1.0))
	if share <= 0.02:
		return
	own.tremble(TREMBLE * sqrt(share))
	_hit_in -= delta * share
	if _hit_in <= 0.0:
		_hit_in = randf_range(HIT_EVERY.x, HIT_EVERY.y)
		var eyes: Vector3 = own.view_transform().origin
		AiSfx.play_at(self, "locust_hit", eyes + Vector3(randf_range(-0.6, 0.6), randf_range(-0.7, 0.2), randf_range(-0.6, 0.6)), randf_range(-14.0, -5.0), 9.0)
	_pass_in -= delta * share
	if _pass_in <= 0.0:
		_pass_in = randf_range(PASS_EVERY.x, PASS_EVERY.y)
		AiSfx.play_at(self, "locust_pass", own.view_transform().origin + Vector3(randf_range(-1.0, 1.0), randf_range(-0.2, 0.5), randf_range(-1.0, 1.0)), randf_range(-12.0, -4.0), 10.0)


## Some of them sit down on every bike that stands there, crawl over the bars and the hands, and leave one by one.
func _seat_guests(thick: float) -> void:
	if clock < 1.2 or clock > LASTS or thick < 0.4:
		return
	for node: Node in get_tree().get_nodes_in_group(&"vehicles"):
		var bike: Vehicle = node as Vehicle
		if bike == null or bike.multiplayer != multiplayer or bike.kind != Vehicle.Kind.BIKE or _riders.has(bike):
			continue
		if absf(to_local(bike.global_position).x) < 26.0:
			_riders[bike] = LocustGuests.sit_down(bike, LASTS + 1.5 - clock)


## Dead ones lie on the road for good, and the tyres and the shoes go over them.
func _crunch() -> void:
	var own: Player = _own()
	if own == null:
		return
	var here: Vector3 = to_local(own.global_position)
	if not _last_at.is_finite() or absf(here.x) > HALF_WIDE * 1.6 or absf(here.z) > 4.0:
		_last_at = here
		return
	_rolled += Vector2(here.x - _last_at.x, here.z - _last_at.z).length()
	_last_at = here
	if _rolled >= CRUNCH_EVERY:
		_rolled = 0.0
		AiSfx.play_at(self, "locust_crunch", own.global_position, randf_range(-13.0, -7.0), 9.0)


func _dim_the_lamp(thick: float) -> void:
	if _lamp == null:
		return
	var time: float = GameClock.msec() * 0.001
	var flutter: float = 0.5 + 0.5 * sin(time * 23.0) * sin(time * 9.7) * sin(time * 41.0)
	_lamp.light_energy = _lamp_energy * lerpf(1.0, 0.45 + 0.65 * flutter, thick)


func _jolt(amount: float) -> void:
	var own: Player = _own()
	if own != null:
		own.shake(amount * (1.0 - clampf((_distance() - 10.0) / (FELT_FROM * 2.0), 0.0, 1.0)))


func _play(sound: String, at: Vector3, volume_db: float) -> void:
	AiSfx.play_at(self, sound, global_transform * at, volume_db, ROAR_REACH)


func _distance() -> float:
	var own: Player = _own()
	return absf(to_local(own.global_position).x) if own != null else INF


func _own() -> Player:
	for player: Player in Graybox.players(get_tree()):
		if player.multiplayer == multiplayer and player.is_multiplayer_authority():
			return player
	return null


# ---- how it is built ----------------------------------------------------------------------------------------------

func _build_swarm() -> void:
	_swarm = Node3D.new()
	_swarm.name = "Swarm"
	add_child(_swarm)
	var card: QuadMesh = QuadMesh.new()
	card.size = Vector2.ONE
	_layer("Near", LocustMesh.mesh(), LOCUST, NEAR_ONES, {&"wide": HALF_WIDE * 1.1, &"size": 2.3, &"speed": 15.0})
	_layer("Strays", LocustMesh.mesh(), LOCUST, STRAYS, {&"wide": 6.5, &"aside": -HALF_WIDE - 5.0, &"size": 1.7, &"speed": 13.0, &"high": 3.2})
	_layer("Hoppers", LocustMesh.mesh(), LOCUST, HOPPERS, {&"wide": HALF_WIDE * 1.5, &"size": 1.9, &"speed": 6.5, &"hops": 26.0})
	_layer("Clumps", card, CARD, CLUMPS, {&"clump": CLUMP, &"high": 6.4, &"size": 1.5})
	_layer("Haze", card, HAZE, PUFFS, {&"puff": PUFF, &"speed": 12.0, &"high": 5.0})


func _layer(layer_name: String, mesh: Mesh, shader: Shader, count: int, numbers: Dictionary[StringName, Variant]) -> void:
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = shader
	paint.set_shader_parameter(&"lasts", LASTS)
	paint.set_shader_parameter(&"from_to", FROM_TO)
	paint.set_shader_parameter(&"wide", HALF_WIDE)
	paint.set_shader_parameter(&"ground", _space_heights)
	for key: StringName in numbers:
		paint.set_shader_parameter(key, numbers[key])
	_layers.append(paint)
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = count
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = hash(layer_name)
	for index: int in count:
		many.set_instance_transform(index, Transform3D.IDENTITY)
		many.set_instance_custom_data(index, Color(dice.randf(), dice.randf(), dice.randf(), dice.randf()))
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.name = layer_name
	node.multimesh = many
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-HALF_WIDE * 2.5, -14.0, FROM_TO.y - 4.0), Vector3(HALF_WIDE * 5.0, 26.0, FROM_TO.x - FROM_TO.y + 8.0))
	_swarm.add_child(node)


## What is left of them on the asphalt.
func _build_dead() -> void:
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = LocustMesh.mesh()
	many.instance_count = DEAD_ONES
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 90
	for index: int in DEAD_ONES:
		var at: Vector3 = Vector3(dice.randfn(0.0, HALF_WIDE * 0.6), 0.0, dice.randf_range(-3.0, 3.6))
		at.y = height_at(at) + 0.012
		var lies: Basis = Basis(Vector3.UP, dice.randf() * TAU) * Basis(Vector3.BACK, dice.randf_range(-0.5, 0.5) + (PI if dice.randf() < 0.55 else 0.0))
		many.set_instance_transform(index, Transform3D(lies.scaled(Vector3.ONE * dice.randf_range(1.2, 1.7)), at))
	_dead = MultiMeshInstance3D.new()
	_dead.name = "Dead"
	_dead.multimesh = many
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.roughness = 1.0
	_dead.material_override = paint
	_dead.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dead.visibility_range_end = 45.0
	_dead.visible = false
	add_child(_dead)


func _build_sound() -> void:
	_roar = AudioStreamPlayer3D.new()
	_roar.name = "Roar"
	_roar.stream = AiSfx.loop("swarm_roar")
	_roar.unit_size = 14.0
	_roar.max_distance = ROAR_REACH
	_roar.volume_db = -60.0
	_roar.bus = Settings.BUS_SFX
	_roar.area_mask = 1
	add_child(_roar)


func _show_swarm(on: bool) -> void:
	_swarm.visible = on
