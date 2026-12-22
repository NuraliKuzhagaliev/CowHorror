class_name CowReveal
extends Node
## Chapter 1: she stands on the road behind the bikes, under a street lamp (docs/story/SCRIPT_2026-12-22.md, stage 4).
## The fog parts round her, nobody can look away, and before their eyes her red claws grow to five metres (stage 4.5).
## The host runs the clock (`tick`); every peer gets the fog, the held look, her body and the sounds by RPC.

signal finished

const THUNDER: String = "res://assets/audio/map_v15/thunder_far.wav"
const CREAK: String = "res://assets/audio/map_v15/bridge_creak.wav"
const FOG_SECONDS: float = 1.6
## From the beginning: her claws grow, and it is over.
const GROW_AT: float = 2.4
const OVER_AT: float = 5.4
const GROW_SECONDS: float = 1.8
## The view narrows to this on her (degrees): she stands thirty metres off.
const VIEW: float = 25.0
## The lamp over her burns bright and steady while she stands there, and a red glow lies on her claws.
const LAMP_HEIGHT: float = 7.6
const LAMP_COLOUR: Color = Color(1.0, 0.66, 0.34)
const LAMP_ENERGY: float = 7.0
const GLOW_COLOUR: Color = Color(1.0, 0.42, 0.3)
const GLOW_ENERGY: float = 3.0
## Goes on standing where she is and still counts as hunting (she never heals back to a plain cow).
const RESTLESS: float = 13.0
const SHAKE: float = 0.35
const SHAKE_REACH: float = 60.0

var is_running: bool = false
var is_done: bool = false
var clock: float = 0.0

var _cow: N1Zorka
var _stage: CowStage
var _fog: RoadFog
var _look: LookLock
var _narrator: StoryNarrator
var _stand: Vector3
var _gaze: Vector3
var _eyes: Vector3
var _grown: bool = false
var _lamp: SpotLight3D
var _glow: OmniLight3D


static func create(parent: Node, cow: N1Zorka, stage: CowStage, fog: RoadFog, look: LookLock, narrator: StoryNarrator, steppe: Node3D) -> CowReveal:
	var made: CowReveal = CowReveal.new()
	made.name = "CowReveal"
	made._cow = cow
	made._stage = stage
	made._fog = fog
	made._look = look
	made._narrator = narrator
	made._stand = SteppeKit.marker(steppe, "marker_cow_stage4")
	made._gaze = SteppeKit.marker(steppe, "marker_bikes_parked")
	made._eyes = SteppeKit.marker(steppe, "marker_cow_lock_look") + Vector3.DOWN * 0.9
	parent.add_child(made)
	return made


func _ready() -> void:
	_lamp = SpotLight3D.new()
	_lamp.name = "Lamp"
	_lamp.position = _stand + Vector3.UP * LAMP_HEIGHT
	_lamp.rotation.x = -PI / 2.0
	_lamp.spot_range = LAMP_HEIGHT * 2.0
	_lamp.spot_angle = 48.0
	_lamp.light_color = LAMP_COLOUR
	_lamp.light_energy = LAMP_ENERGY
	_lamp.visible = false
	add_child(_lamp)
	_glow = OmniLight3D.new()
	_glow.name = "Glow"
	# On the side of the bikes, from where they look.
	_glow.position = _stand + (_gaze - _stand).normalized() * 5.0 + Vector3.UP * 2.4
	_glow.omni_range = 14.0
	_glow.light_color = GLOW_COLOUR
	_glow.light_specular = 0.0
	_glow.light_energy = GLOW_ENERGY
	_glow.visible = false
	FigureLight.limit(_glow)
	add_child(_glow)


## Host.
func begin() -> void:
	if is_running or is_done:
		return
	is_running = true
	clock = 0.0
	_grown = false
	_show_her()
	_fog.clear_to(RoadFog.CLEAR_COW, FOG_SECONDS)
	_look.hold_on(_eyes, OVER_AT, VIEW)
	_narrator.cue(THUNDER, _stand + Vector3.UP * 4.0, 14.0, 1.0, 300.0)


## Host, every tick of the story from `begin` until the chase.
func tick(delta: float) -> void:
	keep_her()
	if not is_running:
		return
	clock += delta
	if clock >= GROW_AT and not _grown:
		_grown = true
		_cow.set_leg_length(Zorka.GIANT_LEGS, GROW_SECONDS)
		_cow.voice.speak(&"cow_roar")
		_narrator.cue(CREAK, _stand + Vector3.UP * 3.0, 12.0, 0.7, 160.0)
		_apply_shake.rpc()
	if clock >= OVER_AT:
		is_running = false
		is_done = true
		finished.emit()


## Host: as it is when it is over (a retry, a checkpoint; behind a black screen).
func show_done() -> void:
	is_running = false
	is_done = true
	_grown = true
	_show_her()
	_cow.set_leg_length(Zorka.GIANT_LEGS)
	_fog.clear_to(RoadFog.CLEAR_COW, 0.0)


## Host: she stays where she is and what she is until the chase takes her.
func keep_her() -> void:
	if (is_running or is_done) and _cow.visible:
		_cow.drive_to(_cow.global_position, RESTLESS)
		if not _cow.is_in_tentacle_form():
			_cow.set_combat(true, false)


func _show_her() -> void:
	_stage.cut_to(_stand, _gaze)
	_stage.let_go()
	_cow.combat_enabled = true
	_cow.set_combat(true, false)
	_apply_light.rpc(true)


## Host: the chase has her now, and the lamp is an ordinary one again (it bursts first).
func let_go() -> void:
	_apply_light.rpc(false)


func send_state(peer_id: int) -> void:
	_apply_light.rpc_id(peer_id, _lamp.visible)


@rpc("authority", "call_local", "reliable")
func _apply_light(on: bool) -> void:
	_lamp.visible = on
	_glow.visible = on
	if on:
		FigureLight.mark(_cow)


@rpc("authority", "call_local", "reliable")
func _apply_shake() -> void:
	for player: Player in Graybox.players(get_tree()):
		if player.is_multiplayer_authority():
			var near: float = 1.0 - clampf(player.global_position.distance_to(_stand) / SHAKE_REACH, 0.0, 1.0)
			player.shake(SHAKE * near)
