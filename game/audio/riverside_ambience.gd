class_name RiversideAmbience
extends Node
## The bed of sound under chapter 1 on the riverside maps, on every peer (local presentation, nothing is sent):
## a calm evening by the river before the time skip, the cold wind over dry fields and corn after it, and the rustle of
## stalks around the local rider while the team is led through the corn. Generated loops (AiSfx), on the Ambience bus,
## always crossfaded, never cut.

const DUSK: String = "amb_dusk_river"
const NIGHT: String = "amb_night_field"
const CORN: String = "amb_corn_ride"
## Bed levels (dB on the player; the files sit near -26 LUFS and the Ambience bus is 3 dB down).
const BED_DB: float = 0.0
## The corn rustle at a walk and at a full ride (m/s of the local player), and its pitch range.
const CORN_DB: Vector2 = Vector2(-14.0, -2.0)
const CORN_PITCH: Vector2 = Vector2(0.9, 1.1)
const CORN_FULL_SPEED: float = 6.0
const CORN_MIN_SPEED: float = 0.4
const SILENT_DB: float = -60.0
## How fast levels move (dB a second): beds swap over a few seconds, the rustle follows the rider quickly.
const BED_FADE_DB: float = 15.0
const CORN_FADE_DB: float = 60.0

var _level: Node
var _players: Dictionary[String, AudioStreamPlayer] = {}


static func create(level: Node) -> RiversideAmbience:
	var made: RiversideAmbience = RiversideAmbience.new()
	made.name = "RiversideAmbience"
	made._level = level
	level.add_child(made)
	return made


## Target levels (dB) of the three loops for the time of day, the corn and the local rider's speed (m/s).
static func targets(night: bool, in_corn: bool, speed: float) -> Dictionary[String, float]:
	var corn: float = SILENT_DB
	if in_corn and speed > CORN_MIN_SPEED:
		corn = lerpf(CORN_DB.x, CORN_DB.y, clampf(speed / CORN_FULL_SPEED, 0.0, 1.0))
	return {DUSK: SILENT_DB if night else BED_DB, NIGHT: BED_DB if night else SILENT_DB, CORN: corn}


func _ready() -> void:
	for loop_name: String in [DUSK, NIGHT, CORN]:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.name = loop_name.to_pascal_case()
		player.stream = AiSfx.loop(loop_name)
		player.bus = Settings.BUS_AMBIENCE
		player.volume_db = SILENT_DB
		add_child(player)
		_players[loop_name] = player


func _process(delta: float) -> void:
	var night: bool = bool(_level.get(&"is_night"))
	var speed: float = 0.0
	var rider: Player = _local_player()
	if rider != null:
		speed = Vector2(rider.velocity.x, rider.velocity.z).length()
		var bike: Vehicle = Vehicle.of_peer(rider.get_multiplayer_authority(), get_tree())
		if bike != null:
			speed = absf(bike.speed)
	var wanted: Dictionary[String, float] = targets(night, _in_corn(), speed)
	for loop_name: String in _players:
		var player: AudioStreamPlayer = _players[loop_name]
		var fade: float = CORN_FADE_DB if loop_name == CORN else BED_FADE_DB
		player.volume_db = move_toward(player.volume_db, wanted[loop_name], fade * delta)
		if loop_name == CORN:
			player.pitch_scale = lerpf(CORN_PITCH.x, CORN_PITCH.y, clampf(speed / CORN_FULL_SPEED, 0.0, 1.0))
		var audible: bool = player.volume_db > SILENT_DB + 0.5
		if audible and not player.playing:
			player.play()
		elif not audible and player.playing:
			player.stop()


func _in_corn() -> bool:
	var story: Variant = _level.get(&"story")
	if not is_instance_valid(story) or not story is RiversideStory:
		return false
	var chase: RoadChase = (story as RiversideStory).chase
	return chase != null and chase.is_leading()


func _local_player() -> Player:
	for player: Player in Graybox.players(get_tree()):
		if player.is_multiplayer_authority():
			return player
	return null
