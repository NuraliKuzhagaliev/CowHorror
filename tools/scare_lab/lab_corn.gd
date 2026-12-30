extends ScareLabPlace
## Arman's phone inside her: a quiet ride through the corn, past the metre where it rings by itself; with `loud` the rider is loud from
## three seconds after it has begun, until it breaks off and the claw comes down. For the ear of the film (loudness.py).

const QUIET: float = 2.6

var story: SteppeStory
var _place: float = 34.0
var _speed: float = QUIET
var _is_riding: bool = false


func run() -> void:
	await lab.open(SteppeStory.LEVEL_INDEX)
	story = lab.level.get(&"story") as SteppeStory
	for tick: int in 60:
		if story.events._loss != null:
			break
		await lab.wait(0.1)
	story.set_physics_process(false)
	var phone: PhoneInHer = PhoneInHer.near(lab.own)
	_step(0.0)
	if lab.has("only"):
		for bus: StringName in [AudioMix.SFX, AudioMix.AMBIENCE, AudioMix.MUSIC, AudioMix.VOICE]:
			AudioServer.set_bus_mute(AudioServer.get_bus_index(bus), true)
	if lab.has("mute"):
		phone._voice.volume_db = -80.0
	await lab.wait(1.5)
	story.field.side_of_ride = 1.0
	story.field.begin([lab.own], true)
	lab.get_tree().physics_frame.connect(func() -> void: _step(1.0 / Engine.physics_ticks_per_second))
	_is_riding = true
	while not phone.is_ringing and _place < 90.0:
		await lab.wait(0.1)
	print("LAB hit at %.2f, metre %.0f, she %.1f m off" % [lab.clock, _place, _off()])
	await lab.shot("0_rings")
	await lab.wait(3.0)
	await lab.shot("1_rings")
	print("LAB voice %s at %.1f, %s, %.1f dB, paused %s, bus %s, can %s" % [phone._voice.playing, phone._voice.get_playback_position(), phone._voice.global_position - lab.own.global_position, phone._voice.volume_db, phone._voice.stream_paused, phone._voice.bus, phone._voice.can_process()])
	if lab.has("loud"):
		_speed = FieldHunt.FULL
	while phone.is_ringing:
		await lab.wait(0.05)
	print("LAB over at %.2f, metre %.0f, act %d, closeness %.2f, she %.1f m off" % [lab.clock, _place, story.field.act, story.field.hunt.closeness, _off()])
	await lab.shot("2_over")
	await lab.wait(1.0)
	await lab.shot("3_after")
	await lab.wait(2.0)


func _off() -> float:
	return lab.own.global_position.distance_to(story.cow.global_position)


func _step(delta: float) -> void:
	if not is_instance_valid(lab.own):
		return
	if not is_finite(story.field.bar) or story.field.bar > _place + 2.0:
		_place += _speed * delta
	var at: Vector3 = story.field.ground(Vector2(_place, 0.3)) + Vector3.UP * 0.05
	lab.own.global_position = at
	lab.own.velocity = Vector3.ZERO
	lab.look(lab.own, at + story.field.route.way_at(_place) * 10.0 + Vector3.UP * 1.3)
	if _is_riding:
		story.field.tick(delta, [lab.own])
