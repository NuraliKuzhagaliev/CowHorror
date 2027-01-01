class_name MusicDirector
extends Node
## The score: a low drone that never stops (but for an evening that has none: a level with `is_without_drone`), a chase layer that fades in as the cow closes in
## or hunts the local player, and the barn's ambience. Every peer works out its own tension
## from the cow's replicated state, so clients hear it too.

## CC0 recordings (assets/audio/CREDITS.md): a dark drone that never stops, a tense layer for
## the chase and the hall's own ambience.
const DRONE: AudioStreamOggVorbis = preload("res://assets/audio/music/lib/drone_cavern.ogg")
const CHASE: AudioStreamOggVorbis = preload("res://assets/audio/music/lib/chase_infestation.ogg")
const AMBIENCE: AudioStreamOggVorbis = preload("res://assets/audio/music/lib/ambience_hall.ogg")

## Beyond this distance (metres) the cow adds no tension.
const FAR: float = 30.0
## Inside this distance the tension is at its highest, even while she is only wandering.
const NEAR: float = 6.0
const FADE_PER_SECOND: float = 0.35
const SILENT_DB: float = -60.0
## A scene in this group is played almost without music: the score goes down to QUIET_LEVEL (linear) while it lasts.
const QUIET: StringName = &"quiet_scene"
const QUIET_LEVEL: float = 0.25
## One in this group has no music at all, and it is gone at once.
const SILENCE: StringName = &"scene_without_music"
const SILENCE_PER_SECOND: float = 2.5
## The drone comes with the night, slowly, and is gone sooner than it came (a share a second).
const DRONE_COMES: float = 0.12
const DRONE_GOES: float = 0.8

var tension: float = 0.0

var _drone: AudioStreamPlayer
var _chase: AudioStreamPlayer
var _ambience: AudioStreamPlayer
var _smooth: float = 0.0
## 1 inside a level that says `ambience_hall = true` (the barn), 0 outdoors; follows without a pop.
var _hall: float = 0.0
## 1 the score as it is, QUIET_LEVEL in a quiet scene.
var _score: float = 1.0
## 1 the drone as it is, 0 where the level wants none.
var _dark: float = 1.0
## The room behind the main menu: nobody is in it, and it has no hum, also not in the moment before the first level.
var _room_behind: int = 0


## 0 calm, 1 being hunted. `chasing` is the cow's hunting states; `distance` is metres to her (or INF).
static func tension_for(distance: float, chasing: bool) -> float:
	var closeness: float = clampf((FAR - distance) / (FAR - NEAR), 0.0, 1.0)
	return maxf(closeness * (1.0 if chasing else 0.45), 0.0 if not chasing else 0.7)


## How loud each layer is (linear 0..1) at this tension.
static func layer_levels(value: float) -> Dictionary[StringName, float]:
	return {
		&"drone": lerpf(0.55, 1.0, value),
		&"chase": clampf((value - 0.35) / 0.65, 0.0, 1.0) ** 1.5,
		&"ambience": lerpf(1.0, 0.35, value),
	}


func _ready() -> void:
	_drone = _make_player(DRONE, Settings.BUS_MUSIC)
	_chase = _make_player(CHASE, Settings.BUS_MUSIC)
	_ambience = _make_player(AMBIENCE, Settings.BUS_AMBIENCE)
	if get_tree().get_first_node_in_group(SILENCE) != null:
		_score = 0.0
	_apply(0.0)


func _process(delta: float) -> void:
	_smooth = move_toward(_smooth, _measure(), FADE_PER_SECOND * delta)
	tension = _smooth
	_hall = move_toward(_hall, 1.0 if in_hall() else 0.0, FADE_PER_SECOND * 2.0 * delta)
	var is_dark: bool = has_drone()
	_dark = move_toward(_dark, 1.0 if is_dark else 0.0, (DRONE_COMES if is_dark else DRONE_GOES) * delta)
	if get_tree().get_first_node_in_group(MenuStage.GROUP) != null:
		_room_behind = _level_id()
		_dark = 0.0
	if get_tree().get_first_node_in_group(SILENCE) != null:
		_score = move_toward(_score, 0.0, SILENCE_PER_SECOND * delta)
	else:
		_score = move_toward(_score, QUIET_LEVEL if get_tree().get_first_node_in_group(QUIET) != null else 1.0, delta)
	_apply(_smooth)


## True when the level that is loaded wants the echoing hall ambience (levels set `ambience_hall`).
func in_hall() -> bool:
	var level: Node = get_node_or_null(^"../Screen/SubViewport/Level")
	return level != null and level.get(&"ambience_hall") == true


## False while the level says that nothing is wrong yet (the sunset by the river: only the river, the tyres, the chain).
func has_drone() -> bool:
	var level: Node = get_node_or_null(^"../Screen/SubViewport/Level")
	if _room_behind != 0 and _room_behind == _level_id():
		return false
	return level == null or not level.has_method(&"is_without_drone") or not bool(level.call(&"is_without_drone"))


func _level_id() -> int:
	var level: Node = get_node_or_null(^"../Screen/SubViewport/Level")
	return level.get_instance_id() if level != null else 0


func _measure() -> float:
	var me: Player = _local_player()
	if me == null or me.is_dead:
		return 0.0
	var best: float = 0.0
	for node: Node in get_tree().get_nodes_in_group(&"monsters"):
		var cow: Zorka = node as Zorka
		if cow == null or cow.state == Zorka.State.BACKSTAGE:
			continue
		var distance: float = me.global_position.distance_to(cow.global_position)
		var hunting: bool = cow.state in [Zorka.State.CHASE, Zorka.State.WINDUP, Zorka.State.CHARGE, Zorka.State.RECOVER] and distance < FAR
		best = maxf(best, tension_for(distance, hunting))
	return best


func _local_player() -> Player:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node.is_multiplayer_authority():
			return node as Player
	return null


func _apply(value: float) -> void:
	var levels: Dictionary[StringName, float] = layer_levels(value)
	_drone.volume_db = _to_db(levels[&"drone"] * 0.5 * _score * _dark)
	_chase.volume_db = _to_db(levels[&"chase"] * 0.7 * _score)
	_ambience.volume_db = _to_db(levels[&"ambience"] * 0.6 * _hall)


func _make_player(stream: AudioStreamOggVorbis, bus: StringName) -> AudioStreamPlayer:
	var looped: AudioStreamOggVorbis = stream.duplicate() as AudioStreamOggVorbis
	looped.loop = true
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.stream = looped
	player.bus = bus
	add_child(player)
	player.play()
	return player


static func _to_db(linear: float) -> float:
	return SILENT_DB if linear <= 0.0001 else maxf(linear_to_db(linear), SILENT_DB)
