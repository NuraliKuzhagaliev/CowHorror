class_name CowReveal
extends Node
## Chapter 1, scene 10 (docs/story/STORY_BIBLE.md, 5.4): they are at the bikes, and behind them a relay ticks: the street
## lamp that died over their heads on the way here comes on again. It lights empty asphalt. Hooves, one clank of a bell, and
## an ordinary cow walks into the light and stops. The bell stops, the lamp browns out, she has turned her head to them;
## then the lamp is dead. In the dark something breaks that has many joints. Three flashes, and in each of them she is
## something else and nearer: without a face; with claws out of her back; high up on them. Nothing. Then the red light
## swells on her, she screams, and the lamp bursts (stage 4 to 4.5).
## The host runs the clock (`tick`); every picture is one RPC that brings her body and its light together: a peer sets the
## body in the dark and lights the flash itself a moment later, so nobody ever sees a flash with the body before it.

signal finished
## Host: she stands there, an ordinary cow; and before it: the lamp burns again.
signal stood
signal lamp_is_back
## Host: the lamp over her bursts (its number, `RoadLamps`).
signal bursts(lamp: int)

## What is shown, one after another.
enum Picture { NONE, LAMP, DIP, FACE, CLAWS, OVER_THEM, NOTHING, RED, STANDS }

const TRANSFORM: AudioStream = preload("res://assets/audio/sfx/cow/cow_transform_1.wav")
## The breaking of her joints is heard from here on (seconds into the sound).
const TRANSFORM_FROM: float = 0.6
const FOG_SECONDS: float = 1.6
## The clock (seconds from the beginning): somebody sees that the lamp burns; she lows in the dark behind it; she comes;
## words for a cow; she stops and looks at them.
const LAMP_WORDS_AT: float = 0.7
const MOO_AT: float = 1.1
const COMES_AT: float = 1.3
const WORDS_AT: float = 3.0
const LOOKS_AT: float = 4.2
## The pictures and their times. FACE, CLAWS and OVER_THEM begin in the dark, their flash comes at the end of it.
const SCRIPT: Array[Array] = [
	[0.0, Picture.LAMP], [LOOKS_AT, Picture.DIP], [5.3, Picture.FACE], [6.16, Picture.CLAWS], [6.76, Picture.OVER_THEM],
	[7.4, Picture.NOTHING], [7.9, Picture.RED],
]
const BURSTS_AT: float = 8.7
const OVER_AT: float = 9.0
## The dark before each flash, and the flash (seconds).
const DARK_BEFORE: Dictionary[Picture, float] = {Picture.FACE: 0.7, Picture.CLAWS: 0.44, Picture.OVER_THEM: 0.44}
const FLASH: Dictionary[Picture, float] = {Picture.FACE: 0.16, Picture.CLAWS: 0.16, Picture.OVER_THEM: 0.2}
## Her body in each: the moment of the decay (`ZorkaCombat`), the length of her claws and how far she has come from where
## the cow stood (metres).
const DECAY: Dictionary[Picture, float] = {Picture.FACE: 2.75, Picture.CLAWS: 4.7, Picture.OVER_THEM: ZorkaCombat.TOTAL}
const LEGS: Dictionary[Picture, float] = {Picture.FACE: 0.0, Picture.CLAWS: 2.2, Picture.OVER_THEM: Zorka.GIANT_LEGS}
const NEARER: Dictionary[Picture, float] = {Picture.FACE: 0.0, Picture.CLAWS: 3.0, Picture.OVER_THEM: 6.0}
## But never so near to the first of them that no time is left to get into the saddle (`SteppeStory.CLOSE`).
const KEEPS_OFF: float = 16.0
## She walks these last metres into the light.
const STEPS_IN: float = 4.6
const WALKS: float = 1.7
## The eyes: how gently they are drawn round, how much they narrow (degrees) on the lamp and on her, and how high over the
## road they rest: on an ordinary cow, and in the dark they are led up to where her head will hang.
const SOFT: float = 0.9
const VIEW: float = 36.0
const VIEW_ON_HER: float = 25.0
const EYES_ON_COW: float = 1.6
const EYES_ON_HER: float = 3.0
## Nobody goes to meet her: whoever strays so far from the bikes stands still from then on; the others from LOOKS_AT on.
const STRAYS: float = 7.0
## The lamp over her burns bright and steady while she stands there, and a red glow lies on her claws.
const LAMP_HEIGHT: float = 7.6
const LAMP_COLOUR: Color = Color(1.0, 0.66, 0.34)
const LAMP_ENERGY: float = 13.0
const LAMP_FALLOFF: float = 0.6
## She stands in the cone of the street lamp, not beside it: so far from the artist's mark (the middle of the road) to it.
const UNDER_THE_LAMP: float = 0.75
## The light of the lamp on her face and chest, that one sees from the bikes what walks in there.
const WARM_ENERGY: float = 4.5
## Red is hers alone: no lamp of the game has this colour.
const GLOW_COLOUR: Color = Color(1.0, 0.2, 0.12)
const GLOW_ENERGY: float = 5.0
const GLOW_SECONDS: float = 0.25
## The brown-out: down, held, and back (seconds), and what is left of the light meanwhile.
const DIP: Vector3 = Vector3(0.08, 0.4, 0.26)
const DIP_LEFT: float = 0.08
## The flashes are cold and white, and on her alone; softer for whoever has the shaking of the camera turned down.
const FLASH_COLOUR: Color = Color(0.86, 0.92, 1.0)
const FLASH_ENERGY: float = 10.0
const FLASH_SOFT: float = 0.45
## It is the dead lamp that spits them: a snap of the wire, and for that moment the road below it is white too.
const SPIT_SOUND: String = "wire_spark"
const SPIT_DB: float = -2.0
const BUZZ_DB: float = 2.0
const BUZZ_REACH: float = 70.0
## When it is over she does not wait like a post: slowly, step by step, she comes on. Once she screams.
const COMES_ON: float = 0.4
const SCREAMS_AT: float = 5.0
const SHAKE: float = 0.35
const SHAKE_REACH: float = 60.0

var is_running: bool = false
var is_done: bool = false
var clock: float = 0.0
## Every peer: what is shown now, and whether she is lit in it (never longer than a flash in the dark part).
var picture: Picture = Picture.NONE
var is_lit: bool = false

var _cow: N1Zorka
var _stage: CowStage
var _fog: RoadFog
var _look: LookLock
var _narrator: StoryNarrator
var _lamps: RoadLamps
## The number of the lamp over her.
var _over_her: int = -1
var _stand: Vector3
var _gaze: Vector3
## Every peer: how much nearer she comes in all (metres); the host reckons it by where they stand.
var _comes: float = NEARER[Picture.OVER_THEM]
var _next: int = 0
var _said: Dictionary[float, bool] = {}
var _done_for: float = 0.0
var _held: Array[int] = []
var _lamp: SpotLight3D
var _glow: OmniLight3D
var _flash: OmniLight3D
var _warm: OmniLight3D
var _buzz: AudioStreamPlayer3D
var _runs: Tween
## Every peer: the screen is empty for it.
var _has_screen: bool = false


static func create(parent: Node, cow: N1Zorka, stage: CowStage, fog: RoadFog, look: LookLock, narrator: StoryNarrator, steppe: Node3D,
		lamps: RoadLamps) -> CowReveal:
	var made: CowReveal = CowReveal.new()
	made.name = "CowReveal"
	made._cow = cow
	made._stage = stage
	made._fog = fog
	made._look = look
	made._narrator = narrator
	made._lamps = lamps
	made._stand = SteppeKit.marker(steppe, "marker_cow_stage4")
	made._gaze = SteppeKit.marker(steppe, "marker_bikes_parked")
	made._over_her = lamps.nearest_to(made._stand.x)
	if lamps.at(made._over_her) != null:
		made._stand.z = lerpf(made._stand.z, lamps.at(made._over_her).global_position.z, UNDER_THE_LAMP)
	parent.add_child(made)
	return made


func _ready() -> void:
	_lamp = SpotLight3D.new()
	_lamp.name = "Lamp"
	_lamp.position = _stand + Vector3.UP * LAMP_HEIGHT
	_lamp.rotation.x = -PI / 2.0
	_lamp.spot_range = LAMP_HEIGHT * 2.0
	_lamp.spot_angle = 34.0
	_lamp.light_color = LAMP_COLOUR
	_lamp.light_energy = LAMP_ENERGY
	_lamp.spot_attenuation = LAMP_FALLOFF
	# Her claws lie across the road as shadows, up to the wheels of whoever stands there.
	_lamp.add_to_group(LampTable.CASTS_FIRST)
	_lamp.visible = false
	add_child(_lamp)
	_buzz = AudioStreamPlayer3D.new()
	_buzz.name = "Buzz"
	_buzz.stream = AiSfx.loop("lamp_buzz_loop")
	_buzz.bus = Settings.BUS_SFX
	_buzz.volume_db = BUZZ_DB
	_buzz.unit_size = 6.0
	_buzz.max_distance = BUZZ_REACH
	_buzz.area_mask = 1
	_lamp.add_child(_buzz)
	_glow = _light_on_her("Glow", GLOW_COLOUR, GLOW_ENERGY, 14.0)
	_flash = _light_on_her("Flash", FLASH_COLOUR, FLASH_ENERGY, 18.0)
	_warm = _light_on_her("Warm", LAMP_COLOUR, WARM_ENERGY, 7.5)
	_warm.position = _stand + _to_them() * 3.4 + Vector3.UP * 3.4


## A light that nothing takes but she herself.
func _light_on_her(called: String, colour: Color, energy: float, reach: float) -> OmniLight3D:
	var light: OmniLight3D = OmniLight3D.new()
	light.name = called
	light.omni_range = reach
	light.light_color = colour
	light.light_specular = 0.0
	light.light_energy = energy
	light.visible = false
	FigureLight.limit(light)
	add_child(light)
	return light


## Where she is in a picture: so much nearer to the bikes than the cow stood.
func place_in(shown: Picture) -> Vector3:
	return _stand + _to_them() * minf(float(NEARER.get(shown, INF)), _comes)


func _to_them() -> Vector3:
	return ((_gaze - _stand) * Vector3(1.0, 0.0, 1.0)).normalized()


# ---- the host -------------------------------------------------------------------------------------------------------

func begin() -> void:
	if is_running or is_done:
		return
	is_running = true
	clock = 0.0
	_next = 0
	_said.clear()
	_held.clear()
	_cow.combat_enabled = false
	_cow.set_combat(false, false)
	_cow.set_leg_length(0.0)
	_stage.cut_to(_stand - _to_them() * STEPS_IN, _gaze)
	_stage.let_go()
	_fog.clear_to(RoadFog.CLEAR_COW, FOG_SECONDS)
	_look.hold_on(_stand + Vector3.UP * EYES_ON_COW, OVER_AT, VIEW, SOFT)
	_only_speech.rpc(true)
	if not _lamps.out.has(_over_her):
		_lamps.set_dark([_over_her], true)
	_lamps.come_on(_over_her)
	_run_the_script()


## Every tick of the story from `begin` until the chase.
func tick(delta: float) -> void:
	if not is_running:
		keep_her(delta)
		return
	clock += delta
	_stay_what_she_is()
	_hold_who_strays()
	if _once(LAMP_WORDS_AT):
		lamp_is_back.emit()
	if _once(MOO_AT):
		_narrator.cue(StoryNarrator.MOO, _stand - _to_them() * STEPS_IN + Vector3.UP * 2.0, 4.0, 0.9, 300.0)
	if clock >= COMES_AT and picture == Picture.LAMP:
		_cow.drive_to(_stand, WALKS)
	if _once(WORDS_AT - 0.7):
		_cow.voice.speak(&"cow_bell")
	if _once(WORDS_AT):
		stood.emit()
	_run_the_script()
	if _once(BURSTS_AT):
		bursts.emit(_over_her)
	if clock >= OVER_AT:
		_end()


## She hunts nobody yet, and left alone she would heal back to a plain cow (`Zorka._update_combat`).
func _stay_what_she_is() -> void:
	_cow._alone_for = 0.0


## How far she can come and still leave them KEEPS_OFF metres.
func _room_before_them() -> float:
	var room: float = NEARER[Picture.OVER_THEM]
	for player: Player in Graybox.players(get_tree()):
		room = minf(room, (player.global_position - _stand).dot(_to_them()) - KEEPS_OFF)
	return maxf(room, 0.0)


## Whether this moment has just come (it comes once).
func _once(at: float) -> bool:
	if clock < at or _said.has(at):
		return false
	_said[at] = true
	return true


func _run_the_script() -> void:
	while _next < SCRIPT.size() and clock >= float(SCRIPT[_next][0]):
		var shown: Picture = SCRIPT[_next][1] as Picture
		_next += 1
		_show_picture(shown)


func _show_picture(shown: Picture) -> void:
	if shown == Picture.FACE:
		_comes = _room_before_them()
	match shown:
		Picture.DIP:
			_cow.hold()
			_hold_everybody()
			_look.hold_on(_stand + Vector3.UP * EYES_ON_COW, OVER_AT - clock, VIEW_ON_HER, SOFT)
		Picture.FACE, Picture.CLAWS, Picture.OVER_THEM:
			_cow.combat_enabled = true
			_stage.cut_to(place_in(shown), _gaze)
			_stage.let_go()
			if shown == Picture.CLAWS:
				_look.hold_on(place_in(Picture.OVER_THEM) + Vector3.UP * EYES_ON_HER, OVER_AT - clock, VIEW_ON_HER, 0.4)
		Picture.RED:
			_cow.voice.speak(&"cow_roar")
	_apply_picture.rpc(int(shown), _comes)


func _end() -> void:
	is_running = false
	is_done = true
	_done_for = 0.0
	_apply_picture.rpc(int(Picture.STANDS), _comes)
	_only_speech.rpc(false)
	_hold_feet.rpc(false)
	finished.emit()


## As it is when it is over (a retry, a checkpoint; behind a black screen).
func show_done() -> void:
	is_running = false
	is_done = true
	_done_for = 0.0
	# They stand at the bikes again.
	_comes = NEARER[Picture.OVER_THEM]
	_stage.cut_to(place_in(Picture.OVER_THEM), _gaze)
	_stage.let_go()
	_cow.combat_enabled = true
	_cow.set_combat(true, false)
	_cow.set_leg_length(Zorka.GIANT_LEGS)
	_apply_picture.rpc(int(Picture.STANDS), _comes)
	_lamps.set_dark([_over_her], true)
	_fog.clear_to(RoadFog.CLEAR_COW, 0.0)


## Until the chase takes her she comes on at them, slowly, and never heals back to a plain cow.
func keep_her(delta: float = 0.0) -> void:
	if not is_done or not _cow.visible:
		return
	_stay_what_she_is()
	if not _cow.is_in_tentacle_form():
		_cow.set_combat(true, false)
	var before: float = _done_for
	_done_for += delta
	if before < SCREAMS_AT and _done_for >= SCREAMS_AT:
		_cow.voice.speak(&"cow_roar")
	_cow.drive_to(_gaze, COMES_ON)


## The chase has her now.
func let_go() -> void:
	_apply_picture.rpc(int(Picture.NONE), _comes)


func send_state(peer_id: int) -> void:
	if picture != Picture.NONE:
		_apply_picture.rpc_id(peer_id, int(picture), _comes)
	if is_running:
		_only_speech.rpc_id(peer_id, true)
		if clock >= LOOKS_AT:
			_hold_feet.rpc_id(peer_id, true)


func _hold_everybody() -> void:
	_hold_feet.rpc(true)


## Whoever walks off towards the lamp stands still, before she is upon them.
func _hold_who_strays() -> void:
	for player: Player in Graybox.players(get_tree()):
		var peer: int = player.get_multiplayer_authority()
		if not _held.has(peer) and (_gaze - player.global_position).dot(_to_them()) > STRAYS:
			_held.append(peer)
			_hold_feet.rpc_id(peer, true)


# ---- every peer -----------------------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_picture(index: int, comes: float) -> void:
	if index < 0 or index >= Picture.size() or not is_finite(comes):
		return
	picture = index as Picture
	_comes = clampf(comes, 0.0, NEARER[Picture.OVER_THEM])
	if _runs != null:
		_runs.kill()
	_flash.visible = false
	_glow.visible = picture in [Picture.RED, Picture.STANDS]
	_glow.light_energy = GLOW_ENERGY
	_set_seen(not DARK_BEFORE.has(picture) and picture != Picture.NOTHING)
	match picture:
		Picture.LAMP:
			FigureLight.mark(_cow)
			_rim(false)
			if StressDirector.current != null:
				StressDirector.current.clear_eyes(OVER_AT + 1.0)
			_blink_on()
		Picture.DIP:
			_brown_out()
			if _cow.form != null:
				_cow.form.cue(ZorkaClips.Intent.ALERT)
		Picture.FACE, Picture.CLAWS, Picture.OVER_THEM:
			_put_out_the_lamp(picture == Picture.FACE)
			_change_her()
		Picture.RED:
			_swell_red()
		Picture.STANDS, Picture.NONE:
			_put_out_the_lamp(false)
			_rim(true)


## Her body for this picture, set in the dark; then the flash.
func _change_her() -> void:
	if picture == Picture.FACE:
		_hear_her_break()
	_cow._set_decay_here(DECAY[picture], 0)
	_cow._apply_leg_length(LEGS[picture], 0.05)
	FigureLight.mark(_cow)
	_flash.position = place_in(picture) + _to_them() * 6.0 + Vector3(0.0, 3.4, 2.0)
	_flash.light_energy = FLASH_ENERGY * (FLASH_SOFT if Settings.camera_shake < 0.5 else 1.0)
	_runs = create_tween()
	_runs.tween_interval(DARK_BEFORE[picture])
	_runs.tween_callback(_strike.bind(true))
	_runs.tween_interval(FLASH[picture])
	_runs.tween_callback(_strike.bind(false))


func _strike(lit: bool) -> void:
	_flash.visible = lit
	_lamp.visible = lit
	_lamp.light_color = FLASH_COLOUR
	_lamp.light_energy = LAMP_ENERGY * (FLASH_SOFT if Settings.camera_shake < 0.5 else 1.0)
	_set_seen(lit)
	if lit:
		AiSfx.play_at(self, SPIT_SOUND, _lamp.global_position, SPIT_DB, RoadLamps.HEARD)
	if lit and picture == Picture.FACE and _cow.form != null and multiplayer.is_server():
		# The flesh of her face comes off the bone in this very moment (Zorka makes the piece that falls).
		_cow.form.face_fell.emit()
	if lit and _cow.fallen_face() != null:
		FigureLight.mark(_cow.fallen_face())


## In the dark she is not there at all: no torch finds her, and no eye glows.
func _set_seen(seen: bool) -> void:
	is_lit = seen
	if _cow.form != null:
		_cow.form.visible = seen


## The strong lamp over the empty road blinks with the street lamp that hangs there (`RoadLamps.come_on`).
func _blink_on() -> void:
	_lamp.light_energy = LAMP_ENERGY
	_lamp.light_color = LAMP_COLOUR
	_runs = create_tween()
	for step: int in RoadLamps.BLINKS.size():
		if step > 0:
			_runs.tween_interval(RoadLamps.BLINKS[step] - RoadLamps.BLINKS[step - 1])
		_runs.tween_callback(_burn.bind(step % 2 == 0))
	_runs.tween_callback(_buzz.play)


func _burn(lit: bool) -> void:
	_lamp.visible = lit
	_warm.visible = lit


## The lamp gives up for a moment and comes back with one stutter: when it is back, she looks at them.
func _brown_out() -> void:
	_burn(true)
	_shine(1.0)
	_runs = create_tween()
	_runs.tween_method(_shine, 1.0, DIP_LEFT, DIP.x)
	_runs.tween_interval(DIP.y)
	_runs.tween_method(_shine, DIP_LEFT, 0.7, DIP.z * 0.35)
	_runs.tween_method(_shine, 0.7, 0.45, DIP.z * 0.2)
	_runs.tween_method(_shine, 0.45, 1.0, DIP.z * 0.45)


## How much of its light the lamp gives now, the street lamp itself with it.
func _shine(share: float) -> void:
	_lamp.light_energy = LAMP_ENERGY * share
	_warm.light_energy = WARM_ENERGY * share
	_lamps.shine(_over_her, share)


func _put_out_the_lamp(is_heard: bool) -> void:
	_burn(false)
	_buzz.stop()
	if is_heard:
		_lamps.put(_over_her, false)
		AiSfx.play_at(self, RoadLamps.DIE_SOUND, _lamp.global_position, RoadLamps.LOUD_DB, RoadLamps.HEARD)


func _hear_her_break() -> void:
	var speaker: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	speaker.stream = TRANSFORM
	speaker.bus = Settings.BUS_SFX
	speaker.volume_db = 5.0
	speaker.unit_size = 14.0
	speaker.max_distance = 160.0
	speaker.area_mask = 1
	speaker.finished.connect(speaker.queue_free)
	add_child(speaker)
	speaker.global_position = place_in(Picture.CLAWS) + Vector3.UP * 2.0
	speaker.play(TRANSFORM_FROM)


## The red goes with her as she comes on.
func _process(_delta: float) -> void:
	if _glow.visible:
		_glow.position = _cow.global_position + _to_them() * 5.0 + Vector3.UP * 2.4


func _swell_red() -> void:
	_glow.light_energy = 0.0
	_runs = create_tween()
	_runs.tween_property(_glow, ^"light_energy", GLOW_ENERGY, GLOW_SECONDS)
	_shake()


func _shake() -> void:
	for player: Player in Graybox.players(get_tree()):
		if player.is_multiplayer_authority():
			var near: float = 1.0 - clampf(player.global_position.distance_to(_stand) / SHAKE_REACH, 0.0, 1.0)
			player.shake(SHAKE * near)


## The weak cold light that the story hangs beside her: not while this lamp and these flashes have her.
func _rim(on: bool) -> void:
	var rim: Light3D = _cow.get_node_or_null(^"Rim") as Light3D
	if rim != null:
		rim.visible = on


## Its own player stays where they are while she changes.
@rpc("authority", "call_local", "reliable")
func _hold_feet(on: bool) -> void:
	for player: Player in Graybox.players(get_tree()):
		if player.is_multiplayer_authority():
			player.feet_locked = on


## Nothing on the screen but what is said, and no red throb of fear at its edges: the red is hers.
@rpc("authority", "call_local", "reliable")
func _only_speech(on: bool) -> void:
	_has_screen = on
	if on:
		add_to_group(StressFx.SHARP_GROUP)
	elif is_in_group(StressFx.SHARP_GROUP):
		remove_from_group(StressFx.SHARP_GROUP)
	for node: Node in get_tree().get_nodes_in_group(CutscenePlayer.HUD_GROUP):
		if node is Hud:
			(node as Hud).only_speech(on)


func _exit_tree() -> void:
	_hold_feet(false)
	if _has_screen:
		_only_speech(false)
