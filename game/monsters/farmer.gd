class_name Farmer
extends Zorka
## Grigory Kremen, the farmer (docs/GDD.md section 7.2): 2.5 m of bare grey hulk. He reuses the
## cow's brain (sight, noise, chase, hiding checks) but is slow, lunges instead of charging,
## opens doors, breaks locked ones, and hums an old farm song while he walks.

const FARMER_MODEL: PackedScene = preload("res://assets/models/creatures/farmer.glb")
## The model is 2.58 m tall; he stands 2.5 m.
const MODEL_SCALE: float = 0.97
const FARMER_SPEED_SCALE: float = 0.6
const LUNGE_MIN_RANGE: float = 1.8
const LUNGE_MAX_RANGE: float = 4.5
const LUNGE_SPEED: float = 6.0
## How far ahead he reaches for a door (metres).
const DOOR_REACH: float = 1.8
## Breaking a locked door takes this long, standing still and loud.
const BREAK_SECONDS: float = 1.2
## Stooping through a doorway slows him for this long.
const DUCK_SECONDS: float = 1.0
const DUCK_SPEED: float = 0.5
const HUM_EVERY: float = 7.0
## Of the cow's flare stun, how much works on him.
const FLARE_STUN_SHARE: float = 0.6
const SOUND_FILES: Dictionary[String, String] = {
	"bell": "res://assets/audio/sfx/farmer_hum.wav",
	"bellow": "res://assets/audio/sfx/cow_bellow.wav",
	"breath": "res://assets/audio/sfx/cow_breath.wav",
}

var doors_broken: int = 0

var _busy: float = 0.0
var _ducking: float = 0.0
var _hum_clock: float = 0.0


func _ready() -> void:
	speed_scale = FARMER_SPEED_SCALE
	charge_min_range = LUNGE_MIN_RANGE
	charge_max_range = LUNGE_MAX_RANGE
	charge_speed = LUNGE_SPEED
	super._ready()
	_agent.radius = 0.5
	_agent.height = 2.6


## He shrugs a flare off sooner than the cow does.
func on_stunned(seconds: float) -> void:
	super.on_stunned(seconds * FLARE_STUN_SHARE)


func _physics_process(delta: float) -> void:
	_busy = maxf(_busy - delta, 0.0)
	_ducking = maxf(_ducking - delta, 0.0)
	if multiplayer.is_server() and _busy <= 0.0 and state != State.BACKSTAGE:
		_handle_doors()
	super._physics_process(delta)


## The brain asks to walk; a door being broken holds him still, a low doorway slows him.
func _walk_to(goal: Vector3, speed: float, delta: float) -> void:
	if _busy > 0.0:
		return
	super._walk_to(goal, speed * (DUCK_SPEED if _ducking > 0.0 else 1.0), delta)


## Opens the closed door he is walking into, breaking it if it is locked.
func _handle_doors() -> void:
	var forward: Vector3 = -global_basis.z
	for node: Node in get_tree().get_nodes_in_group(Door.GROUP):
		var door: Door = node as Door
		if door == null or door.is_open:
			continue
		var offset: Vector3 = door.global_position - global_position
		offset.y = 0.0
		if offset.length() > DOOR_REACH or offset.normalized().dot(forward) < 0.2:
			continue
		var was_locked: bool = door.is_locked
		if door.monster_open(global_position, true):
			_ducking = DUCK_SECONDS
			if was_locked:
				doors_broken += 1
				_busy = BREAK_SECONDS
			return


## His voice: the hum while he walks about unaware, a roar before a lunge, heavy breathing hunting.
func _update_audio(delta: float) -> void:
	if state != _audio_state:
		_audio_state = state
		if state in [State.ALERT, State.WINDUP]:
			_play("bellow", 0.6)
	if state == State.BACKSTAGE:
		return
	_hum_clock -= delta
	if state in [State.PATROL, State.INVESTIGATE, State.SEARCH] and _hum_clock <= 0.0:
		_hum_clock = HUM_EVERY
		_play("bell")
	_breath_clock -= delta
	if is_hunting() and _breath_clock <= 0.0:
		_breath_clock = BREATH_EVERY
		_play("breath", 0.7)


func _make_player(sound: String) -> AudioStreamPlayer3D:
	var player: AudioStreamPlayer3D = super._make_player(sound)
	player.stream = load(SOUND_FILES[sound]) as AudioStream
	return player


func _build_body() -> void:
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(0.9, 2.5, 0.9)
	shape.shape = box
	shape.position.y = 1.25
	add_child(shape)
	var model: Node3D = PsxMaterial.spawn(FARMER_MODEL, MODEL_SCALE)
	add_child(model)
	LimbAnimator.attach(model, self, LimbAnimator.Kind.BIPED)
	if OS.is_debug_build():
		_label = Label3D.new()
		_label.position = Vector3(0.0, 3.0, 0.0)
		_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_label.no_depth_test = true
		_label.font_size = 48
		add_child(_label)
