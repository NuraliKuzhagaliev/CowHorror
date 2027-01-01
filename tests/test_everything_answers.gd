extends GutTest
## Goes through every thing of chapters 1 and 2 that says "[E]" and uses it as a player does (docs/UPGRADE_PLAN.md, stage 2):
## a hand has a gesture for it, something is heard, and something changes: the thing itself, what the player does or has,
## or they are told why not. What only a later step of the story opens is looked at as it is built: work that is held moves
## the thing and is heard while it goes on.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
## People are answered by the story itself (nobody speaks aloud in this game): here only somebody has to listen.
const TALK: String = "PROMPT_TALK"
## This bike stays with its tyre flat: it is walked, the others are ridden.
const FLAT_ONE: StringName = &"Bike0"
const LOCALES: Array[String] = ["en", "ru"]
## A thing answers within this (seconds): the hand gets there first.
const ANSWERS_IN: float = 1.0
## A sound counts for a thing this near to it (metres).
const EARSHOT: float = 7.0
const BIG_FAMILY: int = 60

var _level: Node3D
var _player: Player
var _told: Array[String] = []
var _sounds: Array[Node] = []


func before_all() -> void:
	CutscenePlayer.enabled = false


func after_all() -> void:
	CutscenePlayer.enabled = true


func test_the_petrol_station_answers() -> void:
	await _go_through("res://levels/riverside_road/riverside_road.tscn", 25)


func test_the_steppe_road_answers() -> void:
	await _go_through("res://levels/steppe_road/steppe_road.tscn", 4)


func test_the_farm_answers() -> void:
	await _go_through("res://levels/farmstead/farmstead.tscn", 130)


func _go_through(path: String, least: int) -> void:
	_level = add_child_autofree((load(path) as PackedScene).instantiate()) as Node3D
	_level.add_child(PaperReader.new())
	_level.add_child(Notebook.new())
	await wait_physics_frames(30)
	var story: Node = _level.get(&"story") as Node
	if story != null:
		story.set_physics_process(false)
	get_tree().node_added.connect(_on_node)
	var used: int = 0
	var silent: PackedStringArray = PackedStringArray()
	for node: Node in _level.find_children("*", "", true, false):
		# What was used before it may have taken it away.
		if not is_instance_valid(node):
			continue
		var use: Interactable = node as Interactable
		if use == null:
			continue
		var body: CollisionObject3D = use.get_parent() as CollisionObject3D
		# One nobody needs (TeamBikes) is not there for anybody.
		if body is Vehicle and (body as Vehicle).is_put_away:
			continue
		var called: String = "%s (%s)" % [_level.get_path_to(body), use.prompt_key]
		_look_at_the_words(use, called)
		assert_has(PlayerSync.GESTURES, Interactor.gesture_of(use), called + ": a hand knows what to do")
		if body.collision_layer == 0:
			_look_at_the_work(use, called)
			continue
		used += 1
		if use.prompt_key == TALK:
			assert_not_null((body.get_parent() as CashierNpc).talk, called + ": the story has given him his lines")
			continue
		var missing: String = await _use(use, body)
		if missing != "":
			silent.append(called + ": " + missing)
	get_tree().node_added.disconnect(_on_node)
	gut.p("%d things used in %s" % [used, path.get_file()])
	for line: String in silent:
		gut.p("  SILENT " + line)
	assert_gte(used, least, "all the things are there")
	assert_eq(silent.size(), 0, "\n".join(silent))


## What is written over it is written in both languages.
func _look_at_the_words(use: Interactable, called: String) -> void:
	assert_ne(use.prompt_key, "", called + ": says what E does")
	var spoken: String = TranslationServer.get_locale()
	for locale: String in LOCALES:
		TranslationServer.set_locale(locale)
		assert_ne(String(TranslationServer.translate(use.prompt_key)), use.prompt_key, "%s: has words in %s" % [called, locale])
	TranslationServer.set_locale(spoken)


## Not to be used yet: at least the work of it is drawn and heard.
func _look_at_the_work(use: Interactable, called: String) -> void:
	# His hand and the jacket: both hands are drawn by WristClasp, and only while he hangs there (test_bridge_hand).
	if use.kind == Interactable.Kind.TAP or use.owner is BridgeHand or use.get_parent().get_parent() is BridgeHand:
		return
	if use.get_parent() is BikeTyres:
		(use.get_parent() as BikeTyres).set_to(BikeTyres.State.FLAT)
	var motion: JobMotion = null
	for sibling: Node in use.get_parent().get_children():
		motion = sibling as JobMotion if sibling is JobMotion else motion
	assert_not_null(motion, called + ": moves while it is worked at")
	if use.get_parent() is BikeTyres and use.get_parent().get_parent().name != FLAT_ONE:
		(use.get_parent() as BikeTyres).set_to(BikeTyres.State.WHOLE)
	if motion != null:
		assert_gt(motion.beats.size(), 0, called + ": is heard while it is worked at")


## Uses it once; "" when it answers, else what was missing.
func _use(use: Interactable, body: CollisionObject3D) -> String:
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.character = 1
	var place: Vector3 = use.grip.global_position if is_instance_valid(use.grip) else _middle(body)
	_player.position = place + Vector3(0.0, -0.9, 0.0) + _aside(body, place)
	_level.add_child(_player)
	_player.set_physics_process(false)
	_told.clear()
	_player.message_requested.connect(func(key: String) -> void: _told.append(key))
	await wait_physics_frames(2)
	var reach: float = (_player.get_node(^"%Interactor") as Interactor)._distance_to(body)
	if reach > Interactor.MAX_REQUEST_DISTANCE:
		_put_back(body)
		return "a guest is told no: %.1f m away for the host" % reach
	if _talk() != null:
		_talk().stop()
	var family: Array[Node3D] = _family(use, body)
	var before: Array = _state(family)
	_sounds.clear()
	var point: RepairPoint = body as RepairPoint
	if use.kind == Interactable.Kind.TAP:
		use.interact(_player)
	else:
		if point != null:
			point.seconds = 0.3
		use.set_holding(_player, true)
	var heard: bool = false
	var changed: bool = false
	var frames: int = int(ANSWERS_IN * Engine.physics_ticks_per_second)
	while frames > 0 and not (heard and changed):
		frames -= 1
		await get_tree().physics_frame
		heard = heard or _is_heard(place)
		changed = changed or not _told.is_empty() or _state(family) != before
	if not heard:
		gut.p("    ? place %s now %s jump %s told %s" % [_player.animator.get(&"_place"), _player.global_position.snappedf(0.1), (_player.animator.get(&"_go_from") as Vector3).snappedf(0.1), _told])
	_put_back(body)
	if not heard:
		return "nothing is heard" if changed else "nothing happens"
	return "" if changed else "nothing changes"


## The middle of its shape: a body baked into the map stands at the map's own middle.
static func _middle(body: CollisionObject3D) -> Vector3:
	for node: Node in body.get_children():
		var shape: CollisionShape3D = node as CollisionShape3D
		if shape != null and shape.shape != null:
			return shape.global_transform * shape.shape.get_debug_mesh().get_aabb().get_center()
	return body.global_position


## A step away from it, on the side it is used from.
static func _aside(body: Node3D, place: Vector3) -> Vector3:
	var out: Vector3 = (place - body.global_position) * Vector3(1.0, 0.0, 1.0)
	if out.length() > 5.0:
		out = Vector3.ZERO
	return (out.normalized() if out.length() > 0.05 else Vector3.BACK) * 0.8


## What belongs to it: its own nodes, what lights up with it, what its handle is on, and its neighbours in a small family.
static func _family(use: Interactable, body: Node3D) -> Array[Node3D]:
	var found: Array[Node3D] = [body]
	var roots: Array[Node] = [body]
	if is_instance_valid(use.shows):
		roots.append(use.shows)
	if is_instance_valid(use.grip):
		roots.append(use.grip.get_parent())
	if body.get_parent().get_child_count() < BIG_FAMILY and body.get_parent() is Node3D:
		roots.append(body.get_parent())
	for root: Node in roots:
		if root is Node3D and not found.has(root):
			found.append(root as Node3D)
		for child: Node in root.find_children("*", "Node3D", true, false):
			if not child is Player and not found.has(child):
				found.append(child as Node3D)
	return found


func _state(family: Array[Node3D]) -> Array:
	var now: Array = [
		_player.hiding.is_in_spot(), _player.vehicle, _player.inventory.model.held(), _player.input_locked, _player.feet_locked,
		_player.get_child_count(), PaperReader.is_open(), _said(), _talk() == null or _talk().is_over(),
	]
	for node: Node3D in family:
		if is_instance_valid(node):
			now.append(node.global_transform.origin.snapped(Vector3.ONE * 0.002))
			now.append(node.global_transform.basis.get_euler().snapped(Vector3.ONE * 0.01))
			now.append(node.visible)
	return now


## How many lines the story has said so far.
func _said() -> int:
	var story: Node = _level.get(&"story") as Node
	var narrator: StoryNarrator = story.get(&"narrator") as StoryNarrator if story != null else null
	return narrator.heard.size() if narrator != null else 0


## What they say to each other about it: the story stands still here, so a talk that has begun stays on its first line.
func _talk() -> Conversation:
	var story: Node = _level.get(&"story") as Node
	return story.get(&"_talk") as Conversation if story != null else null


func _on_node(node: Node) -> void:
	if node is AudioStreamPlayer3D or node is AudioStreamPlayer:
		_sounds.append(node)


func _is_heard(place: Vector3) -> bool:
	if PaperReader.is_open() and (PaperReader.current.get(&"_speaker") as AudioStreamPlayer).playing:
		return true
	for sound: Variant in _sounds:
		if not is_instance_valid(sound):
			continue
		if sound is AudioStreamPlayer and (sound as AudioStreamPlayer).stream != null:
			return true
		var near: AudioStreamPlayer3D = sound as AudioStreamPlayer3D
		if near != null and near.stream != null and near.is_inside_tree() and near.global_position.distance_to(place) < EARSHOT:
			return true
	return false


func _put_back(body: CollisionObject3D) -> void:
	if body is Vehicle:
		(body as Vehicle)._free_seat_of(1)
	for node: Node in get_tree().get_nodes_in_group(WorldItem.GROUP):
		var item: WorldItem = node as WorldItem
		if item != null and item.state == WorldItem.State.HELD and item.holder_id == 1:
			item.release(item.home, Vector3.ZERO)
	PaperReader.close_page()
	_player.free()
	for speaker: Node in get_tree().get_nodes_in_group(Sfx.GROUP):
		speaker.queue_free()
