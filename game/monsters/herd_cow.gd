class_name HerdCow
extends Node3D
## One of the herd (docs/GDD.md section 9.4): stands in her stall, turns her head to follow
## players within 8 m, and moos when a player within 4 m runs, shines a light in her face or
## throws something near her. The moo is a 30 m noise that draws Zorka.

const FOLLOW_RANGE: float = 8.0
const ALARM_RANGE: float = 4.0
const MOO_RADIUS: float = 30.0
const MOO_COOLDOWN: float = 8.0
const TURN_RATE: float = 2.0
const FAR_RANGE: float = 30.0
const FAR_LOOK_SECONDS: float = 0.4
## Facing a flashlight: the beam points at her within this angle.
const LIGHT_CONE: float = deg_to_rad(25.0)

## The number on her ear tag (puzzle P7 reads it).
@export var ear_tag: int = 0

var _head: Node3D
var _voice: AudioStreamPlayer3D
## How many times she has mooed (for tests).
var moo_count: int = 0
var _next_moo: float = 0.0
var _clock: float = 0.0
var _toss: float = 0.0
var _next_look: float = 0.0


## Whether this player alarms a cow; offset points from the player to the cow: close enough and doing something loud or rude.
static func alarms(offset: Vector3, is_sprinting: bool, light_on: bool, light_direction: Vector3) -> bool:
	if offset.length() > ALARM_RANGE:
		return false
	if is_sprinting:
		return true
	return light_on and light_direction.angle_to(offset) <= LIGHT_CONE


func _ready() -> void:
	add_to_group(&"herd_cows")
	_build_body()
	_voice = AudioStreamPlayer3D.new()
	_voice.stream = load("res://assets/audio/sfx/cow_moo.wav") as AudioStream
	_voice.bus = Settings.BUS_SFX
	_voice.unit_size = 8.0
	_voice.max_distance = 50.0
	_voice.position = Vector3(0.0, 1.3, -1.2)
	add_child(_voice)
	if multiplayer.is_server() and NoiseSystem.current != null:
		NoiseSystem.current.noise_made.connect(_on_noise)


func _process(delta: float) -> void:
	_clock += delta
	_next_look -= delta
	if _next_look > 0.0:
		return
	# With nobody anywhere near she only looks up now and then.
	if _toss <= 0.0 and _nearest_player(FAR_RANGE) == null:
		_next_look = FAR_LOOK_SECONDS
		return
	var nearest: Player = _nearest_player(FOLLOW_RANGE)
	if nearest != null:
		var to: Vector3 = nearest.global_position - _head.global_position
		var wanted: float = clampf(angle_difference(global_rotation.y, atan2(-to.x, -to.z)), -1.2, 1.2)
		_head.rotation.y = rotate_toward(_head.rotation.y, wanted, TURN_RATE * delta)
	_toss = maxf(_toss - delta, 0.0)
	_head.rotation.x = -0.5 * _toss
	if multiplayer.is_server() and _clock >= _next_moo:
		for node: Node in get_tree().get_nodes_in_group(&"players"):
			var player: Player = node as Player
			if player.is_dead:
				continue
			var flashlight: Flashlight = player.get_node(^"%Flashlight") as Flashlight
			var beam: Vector3 = -player.view_transform().basis.z
			if alarms(global_position - player.global_position, player.is_sprinting, flashlight.is_on, beam) and _is_nearest_cow_to(player.global_position):
				_moo(player.get_multiplayer_authority())
				break


## A bottle or stone thrown near her counts as well.
func _on_noise(at: Vector3, _radius: float, kind: int, source_peer: int) -> void:
	if kind == NoiseSystem.Kind.ITEM and _clock >= _next_moo and global_position.distance_to(at) <= ALARM_RANGE and _is_nearest_cow_to(at):
		_moo(source_peer)


func _moo(source_peer: int) -> void:
	_next_moo = _clock + MOO_COOLDOWN
	_apply_moo.rpc()
	NoiseSystem.report(global_position, MOO_RADIUS, NoiseSystem.Kind.HERD, source_peer)


@rpc("authority", "call_local", "reliable")
func _apply_moo() -> void:
	_toss = 0.8
	moo_count += 1
	_voice.play()


func _is_nearest_cow_to(point: Vector3) -> bool:
	var mine: float = global_position.distance_to(point)
	for node: Node in get_tree().get_nodes_in_group(&"herd_cows"):
		if node != self and (node as Node3D).global_position.distance_to(point) < mine:
			return false
	return true


func _nearest_player(within: float) -> Player:
	var best: Player
	var best_gap: float = within
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var gap: float = (node as Node3D).global_position.distance_to(global_position)
		if gap < best_gap and not (node as Player).is_dead:
			best_gap = gap
			best = node as Player
	return best


## The herd's models, one per coat; MODEL_SCALE makes them ordinary cow size.
const MODELS: Array[PackedScene] = [
	preload("res://assets/models/creatures/herd_cow_0.glb"), preload("res://assets/models/creatures/herd_cow_1.glb"),
	preload("res://assets/models/creatures/herd_cow_2.glb"), preload("res://assets/models/creatures/herd_cow_3.glb"),
	preload("res://assets/models/creatures/herd_cow_4.glb"),
]
const MODEL_SCALE: float = 0.85

## Coat colours of the herd (the colours of the models, kept for reference and tests): white, cream, grey, brown, red-brown.
const COATS: Array[Color] = [
	Color(0.8, 0.76, 0.7), Color(0.78, 0.7, 0.52), Color(0.55, 0.55, 0.56), Color(0.42, 0.3, 0.22), Color(0.5, 0.24, 0.16),
]

## -1 picks a variant from the cow's name, so each cow keeps her colour on every peer.
var variant: int = -1


static func coat_colour(index: int) -> Color:
	return COATS[absi(index) % COATS.size()]


func _build_body() -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(1.2, 1.5, 2.4)
	shape.shape = box
	shape.position.y = 0.75
	body.add_child(shape)
	add_child(body)
	var model: Node3D = PsxMaterial.spawn(MODELS[absi(variant if variant >= 0 else str(name).hash()) % MODELS.size()], MODEL_SCALE)
	add_child(model)
	LimbAnimator.attach(model, self, LimbAnimator.Kind.QUADRUPED)
	# The head is its own node so it can turn to follow a player.
	_head = Node3D.new()
	add_child(_head)
	var head: Node3D = model.find_child("Head", true, false) as Node3D
	if head != null:
		_head.position = model.position + head.position * MODEL_SCALE
		head.get_parent().remove_child(head)
		head.position = Vector3.ZERO
		head.scale = Vector3.ONE * MODEL_SCALE
		_head.add_child(head)
