class_name FarmerNerves
extends Node
## Every peer, for its own player: what the body does when he stands before their hiding place (`VisitShow`) or lifts his
## lantern at them (`FarmerWary`). The heart grows loud and quick, the edges of the view dark; when he has let them be the
## breath goes out.

const HEART: AudioStream = preload("res://assets/audio/sfx/heart_close.wav")
## Beats a minute and loudness (dB) of the heart, from uneasy to beside oneself.
const BEAT: Vector2 = Vector2(82.0, 148.0)
const HEART_DB: Vector2 = Vector2(-20.0, -3.0)
const STRAIN_RATE: float = 0.35
## He looks at them, and comes a step nearer: the dark at the edges, and the fear in the heart.
const STARED_AT: Vector2 = Vector2(0.14, 0.35)
const NEARLY_SURE: Vector2 = Vector2(0.26, 0.75)
const RELIEF_SHAKE: float = 0.22

var farmer: FarmsteadFarmer

var _heart: AudioStreamPlayer
var _beat_in: float = 0.0
var _feels: Player


func _ready() -> void:
	_heart = AudioStreamPlayer.new()
	_heart.name = "Heart"
	_heart.stream = HEART
	_heart.bus = Settings.BUS_SFX
	add_child(_heart)


func _exit_tree() -> void:
	_stop()


func _process(delta: float) -> void:
	var player: Player = _own()
	var visited: bool = player != null and farmer.visit_show.is_felt_by(player)
	if player == null or player.is_dead or player.carrier != null or not (visited or farmer.stares_at(player)):
		_stop()
		return
	_feels = player
	_shade(true)
	var feels: Vector2 = STARED_AT if farmer.wary_level < FarmerWary.NEARLY else NEARLY_SURE
	if visited:
		feels = farmer.visit_show.strain_of(player, delta)
	player.hiding.is_listened_to = visited
	player.hiding.doubt = farmer.visit_show.doubt if visited else 0.0
	player.hiding.strain = move_toward(player.hiding.strain, feels.x, STRAIN_RATE * delta)
	_beat(delta, feels.y)


## He has let them be: only now one breathes out.
func relieve() -> void:
	var player: Player = _own()
	if player == null or player.is_dead:
		return
	player.shake(RELIEF_SHAKE)
	var breathing: Node = player.get_node_or_null(^"Breathing")
	if breathing != null:
		breathing.call(&"let_out")


func _beat(delta: float, fear: float) -> void:
	_beat_in -= delta
	if _beat_in > 0.0:
		return
	_beat_in = 60.0 / lerpf(BEAT.x, BEAT.y, fear)
	_heart.volume_db = lerpf(HEART_DB.x, HEART_DB.y, fear)
	_heart.pitch_scale = lerpf(0.94, 1.12, fear)
	_heart.play()


func _stop() -> void:
	if is_instance_valid(_feels):
		_shade(false)
		_feels.hiding.strain = 0.0
		_feels.hiding.is_listened_to = false
		_feels.hiding.doubt = 0.0
	_feels = null
	_beat_in = 0.0


## For whoever he looks at, and for them alone, his lantern throws shadows: into a wardrobe it falls through the gap only.
func _shade(on: bool) -> void:
	var lantern: Node3D = farmer.rig().lantern
	var light: Light3D = lantern.get_node_or_null(^"Light") as Light3D if lantern != null else null
	if light != null and light.shadow_enabled != on:
		light.shadow_enabled = on


func _own() -> Player:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node.is_multiplayer_authority():
			return node as Player
	return null
