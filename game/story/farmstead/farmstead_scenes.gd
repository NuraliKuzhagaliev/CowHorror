class_name FarmsteadScenes
extends RefCounted
## The scripted end of chapter 2, registered from the level's `_ready` on every peer.
##
## `COW_VS_FARMER` (owner's request of 2026-12-22): the team is out of the gate and looks back. The farmer stands in the
## gateway with his lantern; the cow walks in on four huge flesh legs, steps over the fence and they fight. He drags her
## by a leg, an arm of hers throws him across the yard, he comes again, two arms wind round him and lift him, and she
## swallows him feet first. Her body shakes, the flesh limbs go back into her and she stands up in her last form (S4).
## Then black, the engine and the rattle of the truck. The figures are `CowFarmerFight`, the timing `CowFarmerBeats`.
## `TO_VILLAGE` is the plain fade of before, kept for a level without the fight (a checkpoint that ends the chapter).

const TO_VILLAGE: StringName = &"f2_to_village"
const COW_VS_FARMER: StringName = &"f2_cow_vs_farmer"
const FIGHT: StringName = &"fight"
## The real farmer and the corn cow of the level: hidden for the scene and after it (he is eaten).
const FARMER_NODE: String = "Farmer"
const COW_NODE: String = "Zorka"
## The stage faces out of the farm: its -Z is world +X (the gate falls outwards, the truck drives east).
const STAGE_YAW: float = -PI / 2.0


static func register() -> void:
	CutsceneLibrary.register(TO_VILLAGE, Callable(FarmsteadScenes, "to_village"))
	CutsceneLibrary.register(COW_VS_FARMER, Callable(FarmsteadScenes, "cow_vs_farmer"))
	if not CutsceneProps.is_registered(CowFarmerFight.PROP):
		CutsceneProps.register_kind(CowFarmerFight.PROP, Callable(CowFarmerFight, "make"))


static func to_village(args: Dictionary) -> CutsceneScript:
	var origin: Vector3 = args.get("origin", Vector3.ZERO) as Vector3
	var scene: CutsceneScript = CutsceneScript.new(TO_VILLAGE)
	scene.takes_camera = false
	scene.skippable = false
	scene.at(0.0).fade(1.0, 2.0)
	_rattle(scene, 2.2, origin)
	scene.at(3.8)
	return scene


## `gate`: the middle of the gateway on the ground; `truck`: where the truck is when it starts (the rattle in the dark).
static func cow_vs_farmer(args: Dictionary) -> CutsceneScript:
	var gate: Vector3 = args.get("gate", Vector3.ZERO) as Vector3
	var truck: Vector3 = args.get("truck", gate + Vector3(20.0, 0.0, 0.0)) as Vector3
	var scene: CutsceneScript = CutsceneScript.new(COW_VS_FARMER)
	scene.skippable = true
	scene.takes_camera = true
	scene.at(0.0)
	scene.world(FARMER_NODE, "visible", false)
	scene.world(FARMER_NODE, "process_mode", Node.PROCESS_MODE_DISABLED)
	scene.world(COW_NODE, "visible", false)
	# Stopped too: a running corn cow would show herself again on the clients with her next pose.
	scene.world(COW_NODE, "process_mode", Node.PROCESS_MODE_DISABLED)
	scene.spawn(FIGHT, CowFarmerFight.PROP, gate, STAGE_YAW)
	_shots(scene, gate)
	_sounds(scene, gate)
	scene.at(29.0).fade(1.0, 1.5)
	_rattle(scene, 31.2, truck)
	scene.at(CowFarmerBeats.END)
	return scene


## The camera: [start, from-position, from-look, to-position, to-look, glide seconds, fov], in the stage's space.
const SHOTS: Array = [
	[0.0, Vector3(2.4, 2.6, 5.6), Vector3(0.0, 2.8, -8.0), Vector3(2.6, 2.6, 5.4), Vector3(-14.0, 5.0, -12.0), 1.2, 65.0],
	[CowFarmerBeats.APPROACH + 0.4, Vector3(4.0, 2.2, -12.0), Vector3(-22.0, 5.0, -18.0), Vector3(3.0, 2.0, -10.0), Vector3(-10.0, 5.0, -6.0), 4.2, 60.0],
	[CowFarmerBeats.OVER_FENCE, Vector3(3.0, 0.8, 1.5), Vector3(-6.0, 6.0, 0.0), Vector3(3.0, 0.8, 1.5), Vector3(-5.0, 5.0, 6.0), 2.2, 80.0],
	[CowFarmerBeats.FACE_OFF + 0.3, Vector3(9.0, 2.8, 5.0), Vector3(-2.5, 3.5, 4.5), Vector3(8.5, 2.6, 3.5), Vector3(-0.5, 3.0, 2.5), 3.4, 62.0],
	[CowFarmerBeats.WRAP - 0.3, Vector3(7.0, 1.6, 1.2), Vector3(-2.0, 3.5, 4.5), Vector3(7.0, 1.7, 1.4), Vector3(-3.5, 7.5, 5.5), 3.2, 70.0],
	[CowFarmerBeats.SWALLOW - 0.1, Vector3(3.4, 9.1, 8.9), Vector3(-4.1, 9.4, 5.9), Vector3(3.0, 8.9, 8.6), Vector3(-4.1, 8.7, 5.9), 4.6, 32.0],
	[CowFarmerBeats.GONE + 0.4, Vector3(2.0, 2.2, 1.6), Vector3(-5.2, 3.5, 6.8), Vector3(1.6, 2.0, 1.8), Vector3(-5.2, 2.6, 6.8), 3.4, 65.0],
]


static func _shots(scene: CutsceneScript, gate: Vector3) -> void:
	for shot: Array in SHOTS:
		scene.at(float(shot[0]))
		scene.camera(_world(gate, shot[1] as Vector3), _world(gate, shot[2] as Vector3), 0.0, float(shot[6]))
		scene.camera(_world(gate, shot[3] as Vector3), _world(gate, shot[4] as Vector3), float(shot[5]), float(shot[6]))
	# The last look back from the road: she stands in the gate.
	scene.at(CowFarmerBeats.NEW_BODY + 1.2)
	# Close behind the truck, high enough to see over the weeds by the road (where the truck itself is does not matter).
	var eyes: Vector3 = _world(gate, Vector3(-1.0, 3.4, -11.0))
	scene.camera(eyes, _world(gate, Vector3(-3.5, 2.6, 4.5)), 0.0, 40.0)
	scene.camera(eyes, _world(gate, Vector3(-1.0, 2.8, 1.4)), 2.6, 34.0)


static func _sounds(scene: CutsceneScript, gate: Vector3) -> void:
	for cue: Array in CowFarmerBeats.SOUNDS:
		scene.at(float(cue[0])).sound(String(cue[1]), _world(gate, _place(StringName(cue[2]), float(cue[0]))), float(cue[3]), float(cue[4]), 90.0)
	var take: int = 0
	for step: Array in CowFarmerBeats.touchdowns(CowFarmerBeats.FACE_OFF + 1.0):
		take = take % 5 + 1
		scene.at(float(step[0])).sound(CowFarmerBeats.STEP_SOUND % take, _world(gate, step[1] as Vector3), 2.0, 0.55, 80.0)


## Where a sound of the scene comes from (the stage's space).
static func _place(where: StringName, t: float) -> Vector3:
	var cow: Vector3 = CowFarmerBeats.cow_frame(t).origin
	match where:
		&"cow":
			return cow + Vector3.UP * 5.0
		&"mouth":
			return cow + Vector3.UP * 8.0
		&"farmer":
			return CowFarmerBeats.farmer_ground(t) + Vector3.UP * 2.0
		&"lantern":
			return CowFarmerFight.LANTERN_LANDS
		&"gate":
			return Vector3.UP
	return Vector3.UP


## The engine and the rattle of the back in the dark.
static func _rattle(scene: CutsceneScript, from: float, at: Vector3) -> void:
	scene.at(from).sound("hit_metal", at + Vector3(1.0, 0.6, 0.0), -6.0, 0.8, 30.0)
	scene.at(from + 0.9).sound("hit_metal", at + Vector3(1.0, 0.6, 0.0), -9.0, 0.7, 30.0)


static func _world(gate: Vector3, local: Vector3) -> Vector3:
	return CowFarmerBeats.to_world(gate, STAGE_YAW, local)
