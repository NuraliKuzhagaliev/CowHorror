extends ScareLabPlace
## The ambushes (docs/SCARES.md, section 8), each in its real place: somebody walks there as one does, and it has them; nothing is started by hand.
## `friend`: the one who walks is somebody else, and one looks on.

const EYES: float = 1.62

var scares: FarmsteadScares
var victim: Player
## What whoever looks on keeps their eyes on.
var _watched: Vector3 = Vector3.INF


func run() -> void:
	await lab.open(FarmsteadStory.LEVEL_INDEX)
	scares = lab.level.get(&"scares") as FarmsteadScares
	var story: FarmsteadStory = lab.level.get(&"story") as FarmsteadStory
	story.set_physics_process(false)
	story.phase = FarmsteadStory.Phase.LOOK
	victim = lab.own
	if lab.has("friend"):
		victim = lab.friend(Vector3(60.0, 0.2, -70.0))
		_lit(victim)
	_lit(lab.own)
	lab.own.set_physics_process(false)
	await lab.wait(1.0)
	scares.ambushes._age = scares.ambushes.settles
	ScareDirector.rhythm._last_hit = -INF
	scares.ambushes.struck.connect(func(id: String) -> void:
		lab.hit_at = lab.clock
		print("LAB hit at %.2f (%s)" % [lab.clock, id]))
	await call("_" + String(lab.words[0]))
	print("LAB evening %s" % [ScareDirector.evening])


static func _lit(player: Player) -> void:
	(player.get_node(^"%Flashlight") as Flashlight).is_on = true


## On foot from place to place, looking at a point (INF: where they go). Ends early when `until` says so.
func _walk(way: Array[Vector3], look: Vector3 = Vector3.INF, speed: float = 1.9, until: Callable = Callable()) -> void:
	for to: Vector3 in way:
		while victim.global_position.distance_to(to) > 0.02:
			if until.is_valid() and bool(until.call()):
				return
			await lab.get_tree().process_frame
			var delta: float = lab.get_process_delta_time()
			victim.global_position = victim.global_position.move_toward(to, speed * delta)
			lab.turn(victim, look if look.is_finite() else to + (to - victim.global_position).normalized() + Vector3.UP * (EYES - 0.1), 3.0, delta)


func _turn(to: Vector3, seconds: float, rate: float = 3.0) -> void:
	var left: float = seconds
	while left > 0.0:
		await lab.get_tree().process_frame
		left -= lab.get_process_delta_time()
		lab.turn(victim, to, rate, lab.get_process_delta_time())


func _begun(id: String) -> bool:
	return ScareDirector.has_been(id)


## Waits for the hit and says when it was; films through to the end.
func _film(id: String, seconds: float) -> void:
	for tick: int in 1800:
		if _begun(id):
			break
		await lab.get_tree().process_frame
	print("LAB begun at %.2f (%s)" % [lab.clock, scares.director.playing()])
	await lab.wait(seconds)


func _look_on(from: Vector3, to: Vector3) -> void:
	if victim != lab.own:
		lab.stand(lab.own, from, to)
		if not _watched.is_finite():
			(lab.get_tree() as SceneTree).process_frame.connect(func() -> void: lab.look(lab.own, _watched))
		_watched = to


func _carcass() -> void:
	var bench: Vector3 = Vector3(88.1, 0.1, -95.3)
	lab.stand(victim, Vector3(86.8, 0.1, -88.9), Vector3(87.9, 1.3, -92.5))
	_look_on(Vector3(85.0, 0.1, -90.4), Vector3(87.9, 1.5, -92.6))
	await lab.wait(1.0)
	await _walk([Vector3(87.1, 0.1, -92.4), bench], bench + Vector3(0.0, 0.9, -1.5))
	await _turn(bench + Vector3(0.0, 0.8, -1.0), 0.8)
	await _turn(Vector3(87.6, 1.4, -91.0), 1.2)
	await _walk([Vector3(87.7, 0.1, -92.9)], Vector3(87.3, 1.6, -89.0), 1.6, _begun.bind(FourthCarcass.ID))
	await _film(FourthCarcass.ID, 5.0)


func _letter() -> void:
	var lockers: Vector3 = Vector3(114.5, 1.25, -6.6)
	lab.stand(victim, Vector3(111.0, 0.1, -12.0), lockers)
	_look_on(Vector3(112.3, 0.1, -9.4), Vector3(114.8, 1.5, -8.5))
	await lab.wait(0.8)
	await _walk([Vector3(114.9, 0.1, -8.3)], lockers)
	await _turn(Vector3(114.3, 1.25, -6.6), 2.6, 1.5)
	await _turn(Vector3(115.1, 1.25, -6.6), 2.4, 1.5)
	if not lab.has("still"):
		await _turn(victim.global_position + Vector3(-1.5, EYES, -3.0), 1.0, 3.2)
	await _film(YourLetter.ID, 5.5)
	await _turn(Vector3(114.9, 1.2, -6.6), 1.6, 3.0)
	await lab.shot("left")


func _fitting() -> void:
	lab.stand(victim, Vector3(68.6, 3.62, -37.0), TheFitting.GLASS)
	_look_on(Vector3(69.9, 3.62, -37.6), TheFitting.GLASS)
	await lab.wait(0.8)
	await _walk([Vector3(70.95, 3.62, -36.75)], TheFitting.GLASS, 1.5)
	await _film(TheFitting.ID, 9.0)
	await lab.shot("left")


func _bed() -> void:
	lab.stand(victim, Vector3(65.6, 3.62, -42.6), Vector3(62.4, 4.1, -43.6))
	_look_on(Vector3(66.2, 3.62, -43.4), Vector3(63.0, 4.0, -43.8))
	await lab.wait(0.8)
	lab.own.set_physics_process(true)
	await _walk([Vector3(63.25, 3.62, -43.45)], Vector3(62.4, 4.15, -43.6), 1.7)
	await _film(UnderTheBed.ID, 5.0)


func _runs() -> void:
	lab.stand(victim, Vector3(66.0, 0.2, -64.0), Vector3(84.0, 1.5, -90.0))
	_look_on(Vector3(60.0, 0.2, -66.0), Vector3(69.0, 1.5, -66.0))
	var card: HeRuns = scares.ambushes.cards[4] as HeRuns
	await _walk([Vector3(69.0, 0.2, -70.0)], Vector3(84.0, 1.5, -90.0))
	for tick: int in 900:
		if card._stands:
			break
		await lab.get_tree().process_frame
	print("LAB he stands at %s" % card.he.global_position)
	await lab.wait(1.6)
	await _turn(card.he.global_position + Vector3.UP * 1.5, 1.4, 1.6)
	while not _begun(HeRuns.ID):
		await lab.get_tree().process_frame
	# Whoever looks at him first is the one he runs to: whoever looks on does so only now.
	_watched = (victim.global_position + card.he.global_position) * 0.5 + Vector3.UP
	await _film(HeRuns.ID, 9.0)
