class_name FarmCrows
extends Node3D
## Three crows sleep on the edge of the slaughterhouse roof (docs/story/SCRIPT_2026-12-22.md): who runs up to it or
## shines a light at them drives them up, and the farmer comes to see who it was. They are back after a while.
## The host decides; every peer sees and hears the same flight.

## Host only: they have flown up here.
signal flew(at: Vector3)

const COUNT: int = 3
## The marks of the map lie in the middle of the roof, where nobody on the ground can see them: they sit on the
## parapet towards the yard instead, each where its mark is along the wall.
const PARAPET: Vector2 = Vector2(4.36, -88.0)
const SOUND: String = "res://assets/audio/sfx/synth/crows/crows_up.tres"
## A runner this near below them (metres on the ground), or a beam that meets them from as far as this.
const RUN_NEAR: float = 9.0
const LIGHT_FAR: float = 24.0
const BEAM_DEGREES: float = 13.0
## How far the noise carries for whoever listens.
const LOUD: float = 45.0
const FLY_SECONDS: float = 5.0
## They settle again after so long, and never while somebody is about.
const AWAY_SECONDS: float = 75.0
const SETTLE_CLEAR: float = 18.0
const BLACK: Color = Color(0.022, 0.022, 0.028)
const BEAK: Color = Color(0.06, 0.055, 0.05)

var is_up: bool = false

var _crows: Array[Node3D] = []
var _rest: Array[Transform3D] = []
var _flown: float = 0.0


static func create(level: Node3D, farm: Node3D) -> FarmCrows:
	var crows: FarmCrows = FarmCrows.new()
	crows.name = "RoofCrows"
	for index: int in COUNT:
		var mark: Node3D = farm.find_child("marker_crow_%02d" % (index + 1), true, false) as Node3D
		var crow: Node3D = _build(index)
		crow.position = Vector3(mark.global_position.x, PARAPET.x, PARAPET.y)
		crow.rotation.y = [0.4, 2.7, -0.6][index]
		crows._crows.append(crow)
		crows._rest.append(crow.transform)
		crows.add_child(crow)
	level.add_child(crows)
	return crows


func _ready() -> void:
	add_to_group(&"stateful")
	multiplayer.peer_connected.connect(func(peer: int) -> void:
		if multiplayer.is_server() and is_up:
			_apply_up.rpc_id(peer, true, true))


## Low poly like the rest: a body, a head with a beak, a tail and two wings that beat.
static func _build(index: int) -> Node3D:
	var crow: Node3D = Node3D.new()
	crow.name = "Crow%d" % (index + 1)
	_part(crow, Vector3(0.12, 0.13, 0.26), Vector3(0.0, 0.14, 0.0), 0.35, BLACK)
	_part(crow, Vector3(0.09, 0.09, 0.1), Vector3(0.0, 0.24, -0.15), 0.0, BLACK)
	_part(crow, Vector3(0.03, 0.03, 0.09), Vector3(0.0, 0.23, -0.24), -0.15, BEAK)
	_part(crow, Vector3(0.09, 0.02, 0.18), Vector3(0.0, 0.09, 0.2), 0.3, BLACK)
	for side: float in [-1.0, 1.0] as Array[float]:
		_part(crow, Vector3(0.015, 0.07, 0.015), Vector3(0.035 * side, 0.03, 0.02), 0.0, BEAK)
		var wing: Node3D = Node3D.new()
		wing.name = "WingL" if side < 0.0 else "WingR"
		wing.position = Vector3(0.06 * side, 0.18, 0.0)
		_part(wing, Vector3(0.36, 0.02, 0.18), Vector3(0.18 * side, 0.0, 0.03), 0.0, BLACK)
		crow.add_child(wing)
	_fold(crow)
	return crow


static func _part(parent: Node3D, size: Vector3, at: Vector3, pitch: float, colour: Color) -> void:
	Graybox.visual(parent, size, at, colour).rotation.x = pitch


static func _fold(crow: Node3D) -> void:
	for wing: Node3D in [crow.get_node(^"WingL"), crow.get_node(^"WingR")] as Array[Node3D]:
		var side: float = -1.0 if wing.name == &"WingL" else 1.0
		wing.rotation = Vector3(0.35, -1.35 * side, -0.9 * side)
		wing.scale = Vector3.ONE * 0.75


func _process(delta: float) -> void:
	if is_up:
		_flown += delta
		if _flown < FLY_SECONDS:
			_fly()
	if multiplayer.is_server():
		_watch()


## Host.
func _watch() -> void:
	if not is_up:
		for player: Player in Graybox.players(get_tree()):
			if not player.is_dead and _is_scared_by(player):
				_apply_up.rpc(true, false)
				NoiseSystem.report(middle(), LOUD, NoiseSystem.Kind.HERD)
				flew.emit(middle())
				return
	elif _flown > AWAY_SECONDS:
		for player: Player in Graybox.players(get_tree()):
			if _flat_to(player.global_position) < SETTLE_CLEAR:
				return
		_apply_up.rpc(false, true)


func _is_scared_by(player: Player) -> bool:
	if player.is_sprinting and _flat_to(player.global_position) < RUN_NEAR:
		return true
	var torch: Flashlight = player.get_node(^"%Flashlight") as Flashlight
	if not torch.is_on:
		return false
	for crow: Node3D in _crows:
		if is_in_beam(torch.global_transform, crow.global_position) and _is_seen_from(torch.global_position, crow.global_position):
			return true
	return false


static func is_in_beam(torch: Transform3D, at: Vector3) -> bool:
	var to: Vector3 = at - torch.origin
	return to.length() < LIGHT_FAR and (-torch.basis.z).angle_to(to) < deg_to_rad(BEAM_DEGREES)


func _is_seen_from(from: Vector3, at: Vector3) -> bool:
	var above: Vector3 = at + Vector3.UP * 0.2
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, above, 1)).is_empty()


func _flat_to(at: Vector3) -> float:
	var nearest: float = INF
	for rest: Transform3D in _rest:
		nearest = minf(nearest, Vector2(at.x - rest.origin.x, at.z - rest.origin.z).length())
	return nearest


func middle() -> Vector3:
	return _rest[1].origin


@rpc("authority", "call_local", "reliable")
func _apply_up(up: bool, quiet: bool) -> void:
	is_up = up
	_flown = FLY_SECONDS if quiet else 0.0
	for index: int in _crows.size():
		_crows[index].visible = not up or not quiet
		_crows[index].transform = _rest[index]
		_fold(_crows[index])
	if up and not quiet:
		var speaker: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		speaker.stream = load(SOUND) as AudioStream
		speaker.volume_db = 4.0
		speaker.unit_size = 8.0
		speaker.max_distance = 90.0
		speaker.bus = Settings.BUS_SFX
		speaker.finished.connect(speaker.queue_free)
		add_child(speaker)
		speaker.global_position = middle()
		speaker.play()


## Up and away over the field, each its own way.
func _fly() -> void:
	for index: int in _crows.size():
		var clock: float = _flown - index * 0.12
		if clock <= 0.0:
			continue
		var crow: Node3D = _crows[index]
		var way: Vector3 = Vector3([-0.75, 0.15, 0.9][index], 0.0, -1.0).normalized()
		crow.position = _rest[index].origin + way * (1.5 * clock + 1.1 * clock * clock) + Vector3.UP * (2.6 * clock + 0.35 * clock * clock)
		crow.rotation = Vector3(0.35, atan2(-way.x, -way.z), 0.0)
		var beat: float = sin(clock * 34.0) * 0.95
		for side: float in [-1.0, 1.0] as Array[float]:
			var wing: Node3D = crow.get_node(^"WingL" if side < 0.0 else ^"WingR") as Node3D
			wing.rotation = Vector3(0.0, 0.0, beat * side)
			wing.scale = Vector3.ONE * 1.25
		crow.visible = _flown < FLY_SECONDS - 0.1


func get_state() -> Dictionary:
	return {}


## Host: a checkpoint, they sit there again.
func set_state(_state: Dictionary) -> void:
	if multiplayer.is_server():
		_apply_up.rpc(false, true)
