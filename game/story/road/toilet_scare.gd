class_name ToiletScare
extends Node
## What the friend sees in the toilet of the petrol station (the owner, 2026-12-25): the bulb hardly glows, the small
## window over the bowl stands open, and limbs of the cow climb in at it, feel their way along the wall and the ceiling
## towards him, and are out of the window again a moment after he screams. Whoever has gone in with him sees it too; the others
## only hear it behind the shut door, and whoever goes in afterwards finds nothing. The host says when (RiversideStory); every peer plays the same by the
## seconds since then, and whoever joins later is told both.

enum State { AWAY, REACHING, PULLING_BACK }

## The artist's own five short tentacles are not used: these are the limbs she really has.
const ARTISTS: String = "event_wc_tentacles"
const LAMP: String = "light_d_azs_wc_flicker"
const LAMP_SHADE: String = "azs_wc_lamp_shade"
const CLAWS_SOUND: String = "toilet_claws"
const SOUND_REACH: float = 22.0
## The ways of the limbs (model coordinates): up the wall outside, in at the window (the third point), then along the
## ceiling past the lamp, along the left wall, and down over the bowl; all of them end by him.
const WINDOW: int = 2
const OVER_THE_CEILING: PackedVector3Array = [
	Vector3(1571.75, 8.6, -108.1), Vector3(1571.75, 11.3, -108.05), Vector3(1571.8, 11.68, -107.5), Vector3(1572.15, 11.86, -106.95),
	Vector3(1572.75, 11.88, -106.4), Vector3(1572.85, 11.75, -105.75), Vector3(1572.5, 11.2, -105.55),
]
const ALONG_THE_WALL: PackedVector3Array = [
	Vector3(1571.65, 8.6, -108.1), Vector3(1571.65, 11.2, -108.05), Vector3(1571.68, 11.58, -107.5), Vector3(1571.28, 11.4, -106.95),
	Vector3(1571.1, 11.05, -106.3), Vector3(1571.15, 10.95, -105.6), Vector3(1571.75, 10.75, -105.4),
]
const OVER_THE_BOWL: PackedVector3Array = [
	Vector3(1571.9, 8.6, -108.1), Vector3(1571.9, 11.2, -108.05), Vector3(1571.9, 11.58, -107.5), Vector3(1572.0, 11.5, -107.1),
	Vector3(1572.2, 11.0, -107.05),
	Vector3(1572.5, 10.6, -107.0), Vector3(1572.75, 10.35, -106.5), Vector3(1572.5, 10.45, -105.95),
]
const WAYS: Array[PackedVector3Array] = [OVER_THE_CEILING, ALONG_THE_WALL, OVER_THE_BOWL]
const LIMB_LENGTH: float = 4.2
const GIRTH: Array[float] = [0.85, 0.72, 0.65]
## When each limb comes in at the window, and how long it takes to reach him (seconds).
const COMES_AT: Array[float] = [0.7, 1.3, 1.9]
const REACH_SECONDS: float = 2.8
## They stop, feel, and go on: how often on the way, and how far they sway (metres).
const GROPES: float = 3.0
const SWAY: float = 0.09
const PULL_SECONDS: float = 0.8
## The bulb: always weak, and weaker while they are there. The night at the window shows the limbs.
const BULB: float = 0.7
const BULB_SAGS: float = 0.4
const NIGHT_AT: Vector3 = Vector3(1572.0, 11.3, -106.5)
const NIGHT_COLOUR: Color = Color(0.5, 0.6, 0.85)
const NIGHT_ENERGY: float = 0.45
const NIGHT_RANGE: float = 2.6

var state: State = State.AWAY
## Seconds in the state.
var clock: float = 0.0
var limbs: Array[FleshTentacle] = []

var _station: Node3D
var _lamp: LampFlicker
var _night: OmniLight3D
var _sound: AudioStreamPlayer3D
## How far they had come (seconds of REACHING) when they were startled.
var _startled_at: float = 0.0


static func create(level: Node, station: Node3D) -> ToiletScare:
	var made: ToiletScare = ToiletScare.new()
	made.name = "ToiletScare"
	made._station = station
	level.add_child(made)
	return made


func _ready() -> void:
	var artists: Node3D = _station.find_child(ARTISTS, true, false) as Node3D
	if artists != null:
		artists.visible = false
	for index: int in WAYS.size():
		var limb: FleshTentacle = FleshTentacle.create(LIMB_LENGTH)
		limb.name = "Limb%d" % index
		limb.girth = GIRTH[index]
		add_child(limb)
		limbs.append(limb)
	var anchor: Node = _station.find_child(LAMP, true, false)
	_lamp = anchor.get_node_or_null(^"Light") as LampFlicker if anchor != null else null
	if _lamp != null:
		_lamp.strength = BULB
		# It is the only light in there, and the limbs throw their shadows on the tiles.
		_lamp.add_to_group(LampTable.CASTS_FIRST)
		var shade: MeshInstance3D = _station.find_child(LAMP_SHADE, true, false) as MeshInstance3D
		if shade != null:
			# They climb along the ceiling, over the edge of the shade: it must not hide them.
			shade.layers = LampTable.SHADE_LAYER
	_night = OmniLight3D.new()
	_night.name = "NightAtTheWindow"
	_night.light_color = NIGHT_COLOUR
	_night.omni_range = NIGHT_RANGE
	_night.visible = false
	add_child(_night)
	_night.global_position = _station.to_global(NIGHT_AT)
	multiplayer.peer_connected.connect(_on_peer)
	_show()


## The middle of the window (world).
func window() -> Vector3:
	return _station.to_global(WAYS[0][WINDOW])


# ---- the host ---------------------------------------------------------------------------------------------

## Host: he is alone in there.
func begin() -> void:
	if multiplayer.is_server():
		_apply_state.rpc(int(State.REACHING), 0.0, 0.0)


## Host: he has screamed.
func pull_back() -> void:
	if multiplayer.is_server() and state == State.REACHING:
		_apply_state.rpc(int(State.PULLING_BACK), 0.0, clock)


func _on_peer(peer_id: int) -> void:
	if multiplayer.is_server() and state != State.AWAY:
		_apply_state.rpc_id(peer_id, int(state), clock, _startled_at)


# ---- every peer -------------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_state(next: int, seconds: float, startled_at: float) -> void:
	state = next as State
	clock = seconds
	_startled_at = startled_at
	if is_instance_valid(_sound):
		_sound.queue_free()
	if state == State.REACHING and seconds < 1.0:
		_sound = AiSfx.play_at(self, CLAWS_SOUND, window(), 2.0, SOUND_REACH)
	_show()


func _physics_process(delta: float) -> void:
	if state == State.AWAY:
		return
	clock += delta
	if state == State.PULLING_BACK and clock >= PULL_SECONDS:
		state = State.AWAY
	_show()


## How much of its way inside a limb has come (0 at the window, 1 by him) after so many seconds.
static func share_at(index: int, seconds: float) -> float:
	var t: float = clampf((seconds - COMES_AT[index]) / REACH_SECONDS, 0.0, 1.0)
	# In pushes: quick, then slow while it feels the wall. Never back.
	return t - sin(t * TAU * GROPES) / (TAU * GROPES)


func _show() -> void:
	var is_there: bool = state != State.AWAY
	_night.visible = is_there
	if _lamp != null:
		_lamp.strength = BULB_SAGS if is_there else BULB
	if not is_there:
		for limb: FleshTentacle in limbs:
			limb.visible = false
		return
	var came: float = clock if state == State.REACHING else _startled_at
	var left: float = 1.0 if state == State.REACHING else 1.0 - pow(clock / PULL_SECONDS, 2.0)
	_night.light_energy = NIGHT_ENERGY * smoothstep(0.0, COMES_AT[0], came) * left
	for index: int in limbs.size():
		var share: float = share_at(index, came) * left
		limbs[index].clock = came + clock
		if share <= 0.0:
			limbs[index].visible = false
		else:
			limbs[index].lay(_line(index, share))


## The centre line of a limb that has come so far, swaying more the nearer to its tip (world).
func _line(index: int, share: float) -> PackedVector3Array:
	var way: PackedVector3Array = WAYS[index]
	var to_window: float = PathWalker.length(way.slice(0, WINDOW + 1))
	var reaches: float = lerpf(to_window, PathWalker.length(way), share)
	var line: PackedVector3Array = []
	var steps: int = 16
	for step: int in steps + 1:
		var along: float = reaches * step / steps
		var at: Vector3 = PathWalker.point_at(way, along)
		var free: float = clampf((along - to_window - 0.3) / 1.5, 0.0, 1.0)
		var beat: float = clock * 2.6 + index * 2.1 - along * 2.2
		at += Vector3(sin(beat), 0.7 * cos(beat * 1.3), 0.5 * sin(beat * 0.7)) * SWAY * free
		line.append(_station.to_global(at))
	return line
