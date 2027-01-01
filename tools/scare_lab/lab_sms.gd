extends ScareLabPlace
## What friends at home write, on the screen of the phone: in the game's own line, in the inbox, the ready words, and behind the tree
## the answer that is not sent. `two`: two players, the others at home are the other two. `ru`: in Russian.


func run() -> void:
	if lab.has("ru"):
		TranslationServer.set_locale("ru")
	await lab.open(RiversideStory.LEVEL_INDEX)
	var story: RiversideStory = lab.level.get(&"story") as RiversideStory
	story.intro.end()
	story.set_physics_process(false)
	story.talk.stop()
	lab.level.call(&"set_night", true)
	lab.level.call(&"cover", false, 0.0)
	lab.stand(lab.own, RiversideKit.to_world(Vector3(1569.0, 9.25, -93.0)), RiversideKit.to_world(Vector3(1577.0, 10.2, -97.0)))
	if lab.has("two"):
		var beside: Player = lab.friend(lab.own.global_position + Vector3(1.2, 0.0, -1.5), 3)
		beside.set_physics_process(false)
	var friends: AbsentFriends = lab.level.get_node(NodePath(AbsentFriends.NODE_NAME)) as AbsentFriends
	friends.set_physics_process(false)
	var team: Array[Player] = Graybox.players(lab.get_tree())
	print("LAB at home: ", AbsentFriends.of(team))
	for moment: AbsentFriends.Moment in AbsentFriends.Moment.values():
		friends._write(moment, team)
		await lab.wait(1.0)
		await lab.shot("%d_%s" % [moment, str(AbsentFriends.Moment.find_key(moment)).to_lower()])
		await lab.wait(3.0)
	var light: PocketLight = lab.own.pocket_light
	light.read(true)
	await lab.wait(2.0)
	var ui: PhoneUi = (light.get_node(^"PhoneScreen") as PhoneScreen).ui
	ui.open(PhoneMail.new())
	ui.open(PhoneMail.Box.of(true))
	await lab.wait(0.4)
	await lab.shot("4_inbox")
	ui.press(&"ok")
	await lab.wait(0.4)
	await lab.shot("5_message")
	ui.press(&"ok")
	await lab.wait(0.4)
	await lab.shot("6_ready")
	light.read(false)
	await lab.wait(1.5)
	ui.memory.unanswered = AbsentFriends.waits_for_an_answer(ui.memory, team)
	light.read(true)
	await lab.wait(1.0)
	ui.bars = 0
	await lab.shot("7_sending")
	await lab.wait(1.2)
	await lab.shot("8_not_sent")
