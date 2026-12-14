class_name CutsceneLibrary
extends RefCounted
## Every scripted scene of the game as a CutsceneScript (docs/CUTSCENES.md). A scene is a pure function of
## its id and arguments, so every peer builds the same steps; arguments are the few world positions
## and names the host decides on. All sets are raw graybox: placeholder shapes, no new art.

const CH1_OPENING: StringName = &"ch1_opening"
const CH1_ARMAN_TAKEN: StringName = &"ch1_arman_taken"
const CH1_TO_CH2: StringName = &"ch1_to_ch2"
const CH2_TO_CH3: StringName = &"ch2_to_ch3"
const END_A: StringName = &"end_a"
const END_B: StringName = &"end_b"
const END_C: StringName = &"end_c"
const IDS: Array[StringName] = [CH1_OPENING, CH1_ARMAN_TAKEN, CH1_TO_CH2, CH2_TO_CH3, END_A, END_B, END_C]

const BELL: String = "res://assets/audio/sfx/cow_bell.wav"
const ARMAN_COLOUR: Color = Color(1.0, 0.78, 0.42)
const DRIVER_COLOUR: Color = Color(0.85, 0.8, 0.7)
const ANNOUNCER_COLOUR: Color = Color(0.75, 0.8, 0.85)
## The endings are staged far above the level so no level geometry gets into the shot.
const STAGE_LIFT: Vector3 = Vector3(0.0, 800.0, 0.0)


## Scenes registered by the chapters (`register`): id -> builder `func(args: Dictionary) -> CutsceneScript`.
static var _registered: Dictionary[StringName, Callable] = {}


## Adds (or replaces) a scene. Every chapter registers its own from its level's `_ready()` on every peer; registering
## the same builder again is harmless. A built-in id cannot be taken over.
static func register(id: StringName, builder: Callable) -> void:
	if IDS.has(id) or not builder.is_valid():
		push_error("CutsceneLibrary.register: %s is a built-in scene or the builder is invalid" % id)
		return
	_registered[id] = builder


static func unregister(id: StringName) -> void:
	_registered.erase(id)


static func is_registered(id: StringName) -> bool:
	return _registered.has(id)


## The scene `id`, or null if there is none.
static func build(id: StringName, args: Dictionary = {}) -> CutsceneScript:
	if _registered.has(id):
		return _registered[id].call(args) as CutsceneScript
	match id:
		CH1_OPENING:
			return _ch1_opening()
		CH1_ARMAN_TAKEN:
			return _ch1_arman_taken()
		CH1_TO_CH2:
			return _chapter_out(id, args, BELL, -10.0, 1.0, 0.0)
		CH2_TO_CH3:
			return _chapter_out(id, args, "synth:static", -14.0, 1.0, 0.0)
		END_A:
			return _end_a(args)
		END_B:
			return _end_b(args)
		END_C:
			return _end_c(args)
	return null


## The ending scene that goes with an ending letter (A, B or C).
static func ending_id(ending: StringName) -> StringName:
	match ending:
		&"B":
			return END_B
		&"C":
			return END_C
	return END_A


## How long a scene lasts (0 for an unknown scene).
static func seconds_of(id: StringName, args: Dictionary = {}) -> float:
	var built: CutsceneScript = build(id, args)
	return built.duration() if built != null else 0.0


# ---- chapter 1 -------------------------------------------------------------------------------

## Black card, the date and the meteor shower typed out, then the sunset road and Arman already on his bike.
static func _ch1_opening() -> CutsceneScript:
	var s: CutsceneScript = CutsceneScript.new(CH1_OPENING)
	s.fade(1.0, 0.0)
	s.camera(Vector3(6.0, 1.3, 8.0), Vector3(0.0, 1.2, -10.0), 0.0, 62.0)
	s.at(0.8).title("CUT_CH1_CARD_01", 2.2)
	s.at(4.8).title("CUT_CH1_CARD_02", 3.6)
	s.at(10.0).title("")
	s.at(10.0).fade(0.0, 1.6)
	s.at(10.0).camera(Vector3(3.5, 1.5, 3.0), Vector3(0.0, 1.3, -14.0), 5.0, 62.0)
	s.at(14.6).camera_back(1.4)
	s.at(16.2)
	return s


## 1.3: Arman at the tree line sees a cow, a bell rings once, and he is gone. No monster is shown: the
## flashlight he drops is all that is left (the story hides him afterwards and leaves the torch in the grass).
static func _ch1_arman_taken() -> CutsceneScript:
	var gap: Vector3 = Vector3(-10.0, 0.0, -1473.0)
	var far: Vector3 = Vector3(-10.0, 0.0, -1487.0)
	var s: CutsceneScript = CutsceneScript.new(CH1_ARMAN_TAKEN)
	# Through the gap in the windbreak (x -12 to -8), where he walks off.
	s.camera(Vector3(-10.0, 1.5, -1452.0), Vector3(-10.0, 1.2, -1487.0), 0.0, 45.0)
	# The torch that lies in the grass from now on is not there yet: Arman still has it.
	s.world("PropFlashlight", "visible", false)
	s.spawn(&"arman", &"arman", gap, 0.0, {"torch": true})
	s.npc(&"arman", &"play", {"anim": &"walk"})
	s.npc(&"arman", &"move", {"to": far, "seconds": 4.0})
	s.camera(Vector3(-10.0, 1.4, -1464.0), Vector3(-10.0, 1.1, -1487.0), 9.0, 30.0)
	s.at(1.5).subtitle("C1_SPK_ARMAN", "C1_ARM_016", 3.4, ARMAN_COLOUR)
	s.at(4.0).npc(&"arman", &"play", {"anim": &"idle"})
	s.npc(&"arman", &"turn", {"yaw": 0.6, "seconds": 1.2})
	s.at(4.8).subtitle("C1_SPK_ARMAN", "C1_ARM_017", 4.2, ARMAN_COLOUR)
	s.at(9.0).sound(BELL, far + Vector3(0.0, 1.0, -6.0), -2.0, 1.0, 120.0)
	s.at(9.6).npc(&"arman", &"fall")
	s.at(10.3).world("PropFlashlight", "visible", true)
	s.at(11.0).fade(1.0, 1.2)
	s.at(12.4).camera_back(0.0)
	s.at(12.5).npc(&"arman", &"free")
	s.at(12.6).fade(0.0, 1.2)
	s.at(13.9)
	return s


## 1 to 2 and 2 to 3: a fade to black over the end of the ride; the camera stays in the player's hands.
static func _chapter_out(id: StringName, args: Dictionary, sound: String, volume_db: float, pitch: float, delay: float) -> CutsceneScript:
	var s: CutsceneScript = CutsceneScript.new(id)
	s.takes_camera = false
	s.skippable = false
	var origin: Vector3 = args.get("origin", Vector3.ZERO) as Vector3
	s.at(delay + 0.3).sound(sound, origin + Vector3(-10.0, 1.0, 0.0), volume_db, pitch, 80.0)
	s.at(delay).fade(1.0, 2.2)
	s.at(delay + 2.6)
	return s


# ---- the endings (docs/SCRIPT.md section 9) ------------------------------------------------------------

## A, "Dawn": the car stops, a cattle truck pulls up, the driver talks, the eye in the slats blinks, black, the bell.
static func _end_a(args: Dictionary) -> CutsceneScript:
	var car: Vector3 = args.get("car", Vector3.ZERO) as Vector3
	var truck: Vector3 = car + Vector3(4.0, 0.0, 14.0)
	var eye: Vector3 = truck + Vector3(-1.38, 1.8, 1.2)
	var speaker: String = String(args.get("speaker", "CUT_SPK_YOU"))
	var colour: Color = args.get("colour", Color.WHITE) as Color
	var line: String = "CUT_END_A_SOLO_01" if bool(args.get("solo", false)) else "CUT_END_A_GRP_01"
	var s: CutsceneScript = CutsceneScript.new(END_A)
	s.camera(car + Vector3(-8.0, 1.5, -5.0), car + Vector3(2.0, 1.4, 10.0), 0.0, 60.0)
	s.camera(car + Vector3(-3.0, 1.3, 4.0), car.lerp(truck, 0.6) + Vector3(0.0, 1.5, 0.0), 6.0, 55.0)
	s.at(6.5).subtitle("CUT_SPK_DRIVER", "CUT_END_A_DRV_01", 4.5, DRIVER_COLOUR)
	s.at(11.5).subtitle(speaker, line, 3.0, colour)
	s.at(15.0).subtitle("CUT_SPK_DRIVER", "CUT_END_A_DRV_02", 6.5, DRIVER_COLOUR)
	s.at(22.0).spawn(&"eye", &"eye", eye, -PI / 2.0)
	s.camera(eye + Vector3(-3.4, 0.0, 0.3), eye, 0.0, 40.0)
	s.at(23.2).npc(&"eye", &"blink")
	s.at(24.6).fade(1.0, 0.4)
	s.at(25.4).sound(BELL, eye, 0.0, 1.0, 200.0)
	s.at(27.4)
	return s


## B, "Ashes": the glow behind the car, a TV news voice over black, then the scorched cow on the kurgan.
static func _end_b(args: Dictionary) -> CutsceneScript:
	var car: Vector3 = args.get("car", Vector3.ZERO) as Vector3
	var stage: Vector3 = car + STAGE_LIFT
	var s: CutsceneScript = CutsceneScript.new(END_B)
	s.camera(car + Vector3(-6.0, 1.6, -5.0), car + Vector3(0.0, 4.0, 40.0), 0.0, 60.0)
	s.camera(car + Vector3(-5.0, 1.8, -1.0), car + Vector3(0.0, 6.0, 40.0), 4.0, 50.0)
	s.at(4.0).fade(1.0, 1.5)
	s.at(5.5).sound("synth:static", car, -8.0, 1.0, 40.0)
	s.at(5.5).subtitle("CUT_SPK_ANNOUNCER", "CUT_END_B_TV_01", 7.0, ANNOUNCER_COLOUR)
	s.at(12.5).subtitle("CUT_SPK_ANNOUNCER", "CUT_END_B_TV_02", 5.0, ANNOUNCER_COLOUR)
	s.at(18.0).spawn(&"ground", &"ground", stage + Vector3(0.0, -0.5, 0.0), 0.0, {"colour": Color(0.09, 0.08, 0.06)})
	s.spawn(&"kurgan", &"mound", stage + Vector3(0.0, 0.0, 0.0))
	# Side on (yaw 90 degrees), so that the shape reads as a cow and not as a box.
	s.spawn(&"cow", &"cow_shape", stage + Vector3(0.0, 6.0, 0.0), PI / 2.0, {"colour": Color(0.05, 0.035, 0.03), "scale": 3.0})
	s.spawn(&"dusk", &"backdrop", stage + Vector3(0.0, 30.0, -70.0), 0.0)
	s.camera(stage + Vector3(-3.0, 3.0, 40.0), stage + Vector3(0.0, 10.0, 0.0), 0.0, 40.0)
	s.at(18.1).fade(0.0, 1.5)
	s.at(18.1).camera(stage + Vector3(2.0, 3.0, 30.0), stage + Vector3(0.0, 10.5, 0.0), 6.0, 34.0)
	s.at(22.0).sound(BELL, stage + Vector3(0.0, 8.0, 0.0), 0.0, 0.85, 400.0)
	s.at(25.0).fade(1.0, 1.0)
	s.at(26.5)
	return s


## C, "The Truth": the steppe at night under falling stars and a far cowbell (the desk close-ups are cut:
## the epilogue cards that follow say what the evidence did).
static func _end_c(args: Dictionary) -> CutsceneScript:
	var car: Vector3 = args.get("car", Vector3.ZERO) as Vector3
	var stage: Vector3 = car + STAGE_LIFT
	var s: CutsceneScript = CutsceneScript.new(END_C)
	s.camera(car + Vector3(-6.0, 1.6, -5.0), car + Vector3(0.0, 1.8, 30.0), 0.0, 60.0)
	s.fade(1.0, 1.4)
	s.at(1.6).spawn(&"ground", &"ground", stage + Vector3(0.0, -0.5, 0.0), 0.0, {"colour": Color(0.03, 0.04, 0.025)})
	s.camera(stage + Vector3(0.0, 1.7, 0.0), stage + Vector3(0.0, 3.0, -200.0), 0.0, 58.0)
	# A fixed seed: every peer puts the same stars in the same places.
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 2006
	for index: int in 28:
		var spot: Vector3 = stage + Vector3(random.randf_range(-260.0, 260.0), random.randf_range(15.0, 230.0), -300.0)
		s.spawn(StringName("dot%d" % index), &"dot", spot)
	s.at(1.7).fade(0.0, 1.4)
	s.at(1.7).camera(stage + Vector3(0.0, 1.7, 0.0), stage + Vector3(0.0, 90.0, -160.0), 9.0, 58.0)
	for index: int in 3:
		var from: Vector3 = stage + Vector3(-90.0 + index * 55.0, 85.0 + index * 12.0, -170.0)
		var star_id: StringName = StringName("star%d" % index)
		s.at(3.2 + index * 2.6).spawn(star_id, &"star", from, 0.5)
		s.npc(star_id, &"move", {"to": from + Vector3(70.0, -34.0, 0.0), "seconds": 0.9})
		s.at(4.3 + index * 2.6).npc(star_id, &"free")
	s.at(11.5).sound(BELL, stage + Vector3(0.0, 4.0, -300.0), -4.0, 0.75, 600.0)
	s.at(13.8).fade(1.0, 1.2)
	s.at(15.2)
	return s
