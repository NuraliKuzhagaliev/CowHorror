extends ScareLabPlace
## S8, the fridge: they open it, look in and shut it; Asel is behind the door. Nothing is started by hand: the door does it.

const STANDS: Vector3 = Vector3(64.15, 0.65, -46.75)
const INSIDE: Vector3 = Vector3(65.3, 1.45, -47.25)
const LEVEL: int = FarmsteadStory.LEVEL_INDEX
const COMES_FROM: Vector3 = Vector3(62.6, 0.65, -44.9)


func run() -> void:
	await lab.open(LEVEL)
	var scares: FarmsteadScares = lab.level.get(&"scares") as FarmsteadScares
	var story: FarmsteadStory = lab.level.get(&"story") as FarmsteadStory
	story.set_physics_process(false)
	story.phase = FarmsteadStory.Phase.LOOK
	lab.level.call(&"cover", false, 0.0)
	(lab.own.get_node(^"%Flashlight") as Flashlight).is_on = true
	scares.on_farm = FarmScareRules.NUMBERS[&"fridge_after"] + 1.0
	scares.signs.noticed = {0: true, 3: true}
	ScareDirector.rhythm.advance(1200.0)
	var furniture: Openables = lab.level.get(&"furniture") as Openables
	var door: Openables.Part = furniture.parts_of(AselFridge.FURNITURE)[0]
	lab.stand(lab.own, COMES_FROM, INSIDE)
	lab.own.set_physics_process(false)
	await lab.wait(1.5)
	var clock: float = 0.0
	while clock < 1.8:
		await lab.get_tree().process_frame
		var delta: float = lab.get_process_delta_time()
		clock += delta
		lab.own.global_position = lab.own.global_position.move_toward(STANDS, 1.4 * delta)
		lab.turn(lab.own, INSIDE, 2.0, delta)
	lab.own.set_physics_process(true)
	furniture._on_used(lab.own, door)
	await lab.wait(2.6)
	furniture._on_used(lab.own, door)
	print("LAB plays '%s'" % scares.director.playing())
	await lab.wait(0.75)
	await lab.shot("face")
	await lab.wait(7.0)
