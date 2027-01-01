extends RefCounted
## What a player sees for the first time on a machine that never ran the game (not shipped): the moments that used to stand still,
## each alone and soon reached, so that the slow frames of a run say what it was. Each run wants a user folder of its own that is empty
## (APPDATA=<new folder>): there the engine keeps the pipelines it has made. The driver of the graphics card keeps its own besides.
## `Scenarios` hands over `first_tape`, `first_fridge` (`until=shut`, `phone`, `bottle`: only that one), `first_storm`, `first_ride`.

const KITCHEN: Vector3 = Vector3(64.1, 0.7, -46.3)
const INTO_THE_FRIDGE: Vector3 = Vector3(65.2, 1.1, -47.4)

var bot: Node
var scenarios: RefCounted


## Arman's camera behind the tree is found and goes up before the face (the last metres of the ride come before it).
func tape() -> void:
	bot.until = "busy"
	await (scenarios.call(&"_steppe") as RefCounted).call(&"the_recording")


## Asel behind the fridge door: the door shut, the phone taken out while she is there, a bottle taken out instead.
func fridge() -> void:
	await bot.click("MENU_SOLO")
	await bot.wait(1.0)
	for way: String in ["shut", "phone", "bottle"]:
		if bot.until != "" and bot.until != way:
			continue
		await _farm()
		var story: FarmsteadStory = bot.story() as FarmsteadStory
		if story.phase < FarmsteadStory.Phase.LOOK:
			story._enter(FarmsteadStory.Phase.LOOK)
		bot.teleport(KITCHEN)
		await bot.wait(0.6)
		bot.look_at_point(INTO_THE_FRIDGE)
		await bot.wait(0.8)
		var scares: FarmsteadScares = bot.level().get(&"scares") as FarmsteadScares
		bot.tag("fridge " + way)
		if way == "bottle":
			var bottle: WorldItem = (bot.level().get(&"fridge") as FridgeStore).items["FridgeMilkBottle"]
			bot.look_at_point(bottle.global_position)
			await bot.wait(0.4)
			await bot.tap(&"interact")
			await bot.wait(1.0)
			if bot.player().inspect.is_open():
				await bot.tap(&"interact")
			bot.look_at_point(Vector3(61.5, 1.9, -43.0))
		else:
			await _shut_the_door()
			if way == "phone":
				await bot.tap_key(scenarios.call(&"_key_of", &"phone"))
		scenarios.call(&"_check", "she came (%s)" % way, await bot.wait_for(func() -> bool: return scares.director.playing() == AselFridge.ID, 2.5, "her"), "")
		await bot.wait_for(func() -> bool: return not scares.director.is_playing(), 12.0, "she has gone")
		await bot.wait(1.5)
		bot.tag("between")


## Out of the gate: the rain, and what the farmer and the cow do before the truck.
func storm() -> void:
	await scenarios.call(&"farm_gate")


## Over the bridge into the night ride, without the evening before it: some frames of Arman's are on his reel, as they always are.
func ride() -> void:
	await bot.click("MENU_SOLO")
	await bot.wait_for(func() -> bool: return bot.story() is RiversideStory and bot.player() != null, 60.0, "riverside level")
	await bot.wait(4.0)
	var s: RiversideStory = bot.story() as RiversideStory
	s.intro.end()
	await bot.wait(1.0)
	await bot.mount()
	# Arman films them for a while.
	await bot.go(Array(RiversideKit.ROUTE), 2.5, false, func() -> bool: return s.phase >= RiversideStory.Phase.FAR_RIDE, 25.0)
	s._enter(RiversideStory.Phase.SKIP)
	bot.tag("cut")
	await bot.wait_for(func() -> bool: return bot.story() is SteppeStory and (bot.story() as SteppeStory).phase == SteppeStory.Phase.RIDE, 40.0, "RIDE")
	await bot.wait(5.0)


func _farm() -> void:
	bot.main.call(&"_start_chapter", 2)
	await bot.wait(0.5)
	await bot.wait_for(func() -> bool: return bot.story() is FarmsteadStory and bot.player() != null and not (bot.main.get_node(^"UI/Loading") as Control).visible, 60.0, "farm level")
	await bot.wait(6.0)


func _shut_the_door() -> void:
	var door: Openables.Part = (bot.level().get(&"furniture") as Openables).parts_of(AselFridge.FURNITURE)[0]
	for height: float in [0.0, 0.25, -0.25, 0.45, -0.45]:
		bot.look_at_point(door.node.global_transform * Openables.handle_of(door).origin + Vector3.UP * height)
		await bot.wait(0.2)
		if bot._prompt() == "PROMPT_CLOSE":
			await bot.tap(&"interact")
			return
