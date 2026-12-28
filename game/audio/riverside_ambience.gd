class_name RiversideAmbience
extends Node
## The bed of sound under chapter 1 on the riverside maps, on every peer (local presentation, nothing is sent):
## a calm evening by the river before the time skip, the cold wind over dry fields and corn after it, and the rustle of
## stalks around the local rider while the team is led through the corn. Generated loops (AiSfx), on the Ambience bus,
## always crossfaded, never cut.

const DUSK: String = "amb_dusk_river"
const NIGHT: String = "amb_night_field"
const CORN: String = "amb_corn_ride"
## The gusts: a loop of wind swells whose level follows the strength of the wind that bends the plants (WindField), so
## the sound and the picture agree.
const WIND: String = "amb_wind_gusts"
## Bed levels (dB on the player; the files sit near -26 LUFS and the Ambience bus is 3 dB down).
const BED_DB: float = 0.0
## The corn rustle at a walk and at a full ride (m/s of the local player), and its pitch range.
const CORN_DB: Vector2 = Vector2(-14.0, -2.0)
const CORN_PITCH: Vector2 = Vector2(0.9, 1.1)
const CORN_FULL_SPEED: float = 6.0
const CORN_MIN_SPEED: float = 0.4
const SILENT_DB: float = -60.0
## The gust layer's level at a breeze and at the strongest gust (dB on the player).
const WIND_DB: Vector2 = Vector2(-40.0, -3.0)
## Below this wind strength the gust layer stays under the bed; at 1 it is full.
const WIND_FROM: float = 0.35
## How fast levels move (dB a second): beds swap over a few seconds, the rustle follows the rider quickly.
const BED_FADE_DB: float = 15.0
## The night holds its breath: with the cow this near to the local player the beds sink by so much.
const HUSH_FROM: float = 30.0
const HUSH_DB: float = -7.0
const CORN_FADE_DB: float = 60.0
## A level may let the air go dead (`hush_share`, 0 to 1): the beds sink to nothing quickly, and what is left is the
## pressure in one's own ears.
const DEAD: String = "amb_dead_air"
const DEAD_DB: float = -5.0
const DIES_DB: float = 38.0

var _level: Node
var _players: Dictionary[String, AudioStreamPlayer] = {}


static func create(level: Node) -> RiversideAmbience:
	var made: RiversideAmbience = RiversideAmbience.new()
	made.name = "RiversideAmbience"
	made._level = level
	level.add_child(made)
	return made


## The level (dB) of the gust layer for a wind strength (0..1).
static func wind_db(strength: float) -> float:
	return lerpf(WIND_DB.x, WIND_DB.y, smoothstep(WIND_FROM, 1.0, strength))


## Target levels (dB) of the dusk, night and corn loops for the time of day, the corn and the local rider's speed (m/s).
static func targets(night: bool, in_corn: bool, speed: float) -> Dictionary[String, float]:
	var corn: float = SILENT_DB
	if in_corn and speed > CORN_MIN_SPEED:
		corn = lerpf(CORN_DB.x, CORN_DB.y, clampf(speed / CORN_FULL_SPEED, 0.0, 1.0))
	return {DUSK: SILENT_DB if night else BED_DB, NIGHT: BED_DB if night else SILENT_DB, CORN: corn}


func _ready() -> void:
	for loop_name: String in [DUSK, NIGHT, CORN, WIND, DEAD]:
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
	wanted[WIND] = wind_db(WindField.strength_now())
	if rider != null and _cow_is_near(rider.global_position):
		for bed: String in [DUSK, NIGHT, WIND]:
			wanted[bed] = maxf(wanted[bed] + HUSH_DB, SILENT_DB)
	var hush: float = clampf(float(_level.call(&"hush_share")), 0.0, 1.0) if _level.has_method(&"hush_share") else 0.0
	wanted[DEAD] = lerpf(SILENT_DB, DEAD_DB, sqrt(hush))
	for bed: String in [DUSK, NIGHT, WIND]:
		wanted[bed] = lerpf(wanted[bed], SILENT_DB, hush)
	for loop_name: String in _players:
		var player: AudioStreamPlayer = _players[loop_name]
		var fade: float = CORN_FADE_DB if loop_name == CORN else (DIES_DB if hush > 0.0 else BED_FADE_DB)
		player.volume_db = move_toward(player.volume_db, wanted[loop_name], fade * delta)
		if loop_name == CORN:
			player.pitch_scale = lerpf(CORN_PITCH.x, CORN_PITCH.y, clampf(speed / CORN_FULL_SPEED, 0.0, 1.0))
		var audible: bool = player.volume_db > SILENT_DB + 0.5
		if audible and not player.playing:
			player.play()
		elif not audible and player.playing:
			player.stop()


func _in_corn() -> bool:
	return _level.has_method(&"is_leading_through_corn") and bool(_level.call(&"is_leading_through_corn"))


## A cow monster that is there (not the farmer) within `HUSH_FROM` metres.
func _cow_is_near(ear: Vector3) -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"monsters"):
		var cow: Zorka = node as Zorka
		if cow != null and cow.voice != null and cow.visible and cow.global_position.distance_to(ear) <= HUSH_FROM:
			return true
	return false


func _local_player() -> Player:
	for player: Player in Graybox.players(get_tree()):
		if player.is_multiplayer_authority():
			return player
	return null
