class_name RoadLamps
extends Node
## The street lamps along the steppe road, one by one: they die with a tick of the relay and a hum that falls, they come on
## again, and what is dark stays dark for the rest of the night. The host says which; every peer shows it, also one that
## joins late. (`SteppeChase` bursts them through this, `RoadEvents` lets them die.)

const NODE_NAME: String = "RoadLamps"
## The lamp of the bus stop is none of the row along the road: it has this number.
const BUS_STOP: int = 100
const BUS_STOP_LIGHT: String = "light_d_busstop_flicker"
const POSTS: String = "light_s_l3_*"
const LIT_META: StringName = &"lit_energy"
## A lamp dies in so long: two dips, then nothing (seconds). It is heard no further than this (metres): the far ones go
## without a sound.
const DIES_IN: float = 0.5
const DIE_SOUND: String = "lamp_die"
const ON_SOUND: String = "lamp_on"
const HEARD: float = 120.0
const LOUD_DB: float = 2.0
const LOUD_UNIT: float = 16.0
## With less than this share of its light a lamp has no halo any more.
const GLOWS_FROM: float = 0.3
## Coming on again it blinks at these times (seconds: on, off, on, off, on).
const BLINKS: Array[float] = [0.0, 0.07, 0.42, 0.5, 0.95]

## The light anchors of the model, along the road (the least x first); a lamp's halo and cone are the children of its light.
var posts: Array[Node3D] = []
## Every peer: the dark ones by their number.
var out: Dictionary[int, bool] = {}

var _bus_stop: Node3D


static func create(level: Node, map: Node3D) -> RoadLamps:
	var made: RoadLamps = RoadLamps.new()
	# Named before it is added: it has RPCs.
	made.name = NODE_NAME
	made._find(map)
	level.add_child(made)
	return made


func _find(map: Node3D) -> void:
	if map == null:
		return
	for node: Node in map.find_children(POSTS, "Node3D", true, false):
		if not node.find_children("*", "Light3D", true, false).is_empty():
			posts.append(node as Node3D)
	_bus_stop = map.find_child(BUS_STOP_LIGHT, true, false) as Node3D


func at(index: int) -> Node3D:
	if index == BUS_STOP:
		return _bus_stop
	return posts[index] if index >= 0 and index < posts.size() else null


## The lamp of the row nearest to this place along the road (world x).
func nearest_to(x: float) -> int:
	var best: int = -1
	for index: int in posts.size():
		if best < 0 or absf(posts[index].global_position.x - x) < absf(posts[best].global_position.x - x):
			best = index
	return best


# ---- the host -------------------------------------------------------------------------------------------------------

func go_out(index: int) -> void:
	if multiplayer.is_server() and at(index) != null and not out.has(index):
		_apply_dies.rpc(index)


func come_on(index: int) -> void:
	if multiplayer.is_server() and at(index) != null and out.has(index):
		_apply_comes_on.rpc(index)


## At once and without a sound (a checkpoint, a retry behind the black card).
func set_dark(indices: Array[int], dark: bool) -> void:
	if multiplayer.is_server():
		_apply_dark.rpc(PackedInt32Array(indices), dark)


func send_state(peer_id: int) -> void:
	if not out.is_empty():
		_apply_dark.rpc_id(peer_id, PackedInt32Array(out.keys()), true)


# ---- every peer -----------------------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_dies(index: int) -> void:
	var lamp: Node3D = at(index)
	if lamp == null:
		return
	out[index] = true
	_hear(DIE_SOUND, lamp)
	for light: Light3D in lights_of(lamp):
		_hold(light, true)
		var full: float = light.light_energy
		var dips: Tween = light.create_tween()
		dips.tween_property(light, ^"light_energy", full * 0.15, 0.05)
		dips.tween_property(light, ^"light_energy", full * 1.25, 0.07)
		dips.tween_property(light, ^"light_energy", 0.0, DIES_IN - 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		dips.tween_callback(func() -> void:
			_hold(light, false)
			light.visible = false
			glow(lamp, false))


@rpc("authority", "call_local", "reliable")
func _apply_comes_on(index: int) -> void:
	var lamp: Node3D = at(index)
	if lamp == null:
		return
	out.erase(index)
	_hear(ON_SOUND, lamp)
	for light: Light3D in lights_of(lamp):
		_hold(light, true)
	var blinks: Tween = lamp.create_tween()
	for step: int in BLINKS.size():
		if step > 0:
			blinks.tween_interval(BLINKS[step] - BLINKS[step - 1])
		blinks.tween_callback(_light.bind(lamp, step % 2 == 0))


func _hear(sound: String, lamp: Node3D) -> void:
	var speaker: AudioStreamPlayer3D = AiSfx.play_at(self, sound, lamp.global_position, LOUD_DB, HEARD)
	if speaker != null:
		speaker.unit_size = LOUD_UNIT


@rpc("authority", "call_local", "reliable")
func _apply_dark(indices: PackedInt32Array, dark: bool) -> void:
	for index: int in indices:
		if at(index) != null:
			put(index, not dark)


## Every peer: a lamp lit or dark as it stands, without a flash or a sound.
func put(index: int, lit: bool) -> void:
	var lamp: Node3D = at(index)
	if lit:
		out.erase(index)
	else:
		out[index] = true
	for light: Light3D in lights_of(lamp):
		_hold(light, lit)
		if lit and light is LampFlicker:
			(light as LampFlicker).let_go()
	_light(lamp, lit)


static func _light(lamp: Node3D, lit: bool) -> void:
	for light: Light3D in lights_of(lamp):
		light.visible = lit
	glow(lamp, lit)


static func lights_of(lamp: Node3D) -> Array[Light3D]:
	var found: Array[Light3D] = []
	found.assign(lamp.find_children("*", "Light3D", true, false))
	return found


## Whole or without any light of its own, and no flicker of its own.
static func _hold(light: Light3D, lit: bool) -> void:
	if light is LampFlicker:
		(light as LampFlicker).hold(lit)
		return
	if not light.has_meta(LIT_META):
		light.set_meta(LIT_META, light.light_energy)
	light.light_energy = float(light.get_meta(LIT_META)) if lit else 0.0


## Every peer: a lamp that burns gives only this share of its light for the moment; its halo, its cone and its glass go
## with it when little is left.
func shine(index: int, share: float) -> void:
	var lamp: Node3D = at(index)
	if lamp == null:
		return
	for light: Light3D in lights_of(lamp):
		_hold(light, true)
		light.light_energy *= share
		for shown: Node in light.find_children("*", "MeshInstance3D", false, false):
			(shown as MeshInstance3D).visible = share > GLOWS_FROM
	glow(lamp, share > GLOWS_FROM)


## Every peer: it burst; nothing of it burns or buzzes any more (`SteppeChase`).
func burst(index: int) -> void:
	out[index] = true
	for light: Light3D in lights_of(posts[index]):
		_hold(light, true)
	glow(posts[index], false)


## The glass of the lamp itself (the emissive surface of the artist's mesh) lit or dark.
static func glow(lamp: Node3D, lit: bool) -> void:
	var mesh: MeshInstance3D = lamp.get_parent() as MeshInstance3D
	if mesh == null or mesh.mesh == null or mesh.mesh.get_surface_count() < 2:
		return
	var glass: StandardMaterial3D = mesh.get_active_material(1) as StandardMaterial3D
	if glass == null:
		return
	if mesh.get_surface_override_material(1) == null:
		glass = glass.duplicate() as StandardMaterial3D
		mesh.set_surface_override_material(1, glass)
	glass.emission_energy_multiplier = 1.0 if lit else 0.0
	glass.albedo_color = Color.WHITE if lit else Color(0.08, 0.08, 0.09)
