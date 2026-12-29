class_name FarmCages
extends Node
## The cages in the barn and, after the team has been taken, in the basement of the slaughterhouse
## (docs/chapters/ch2_farmstead.md, "Being caught"). The farmer puts people in and bolts the door;
## a friend opens it from outside in a moment. From inside whoever is awake can work the bolt loose, loudly: slowly when
## nobody is left free, and twice as slowly while a friend could come. Whoever is out of a cage, by whatever way, is free: nothing of it stays with them but
## the tag on their wrist (`EarTag`), yellow after the first time, red after the second.

## The door has fallen shut behind this player, who sleeps now.
signal locked_in(player: Player)
## A prisoner wakes from the dream.
signal woke(player: Player)

const COUNT: int = 3
## The four in the basement come after those of the barn.
const BASEMENT_COUNT: int = 4
const OPEN_SECONDS: float = 3.0
const PRY_SECONDS: float = 12.0
## While somebody is free (the owner's decision of 2026-12-29).
const PRY_SLOW_SECONDS: float = 25.0
## The bolt gives by so many jerks from outside and shoves from inside: each is seen, and heard as far as its noise goes.
const OPEN_JERKS: int = 2
const PRY_SHOVES: int = 6
const PRY_SLOW_SHOVES: int = 12
const PRY_NOISE: float = 12.0
## The third time he gets somebody there is no cage.
const CATCHES: int = 2
const STAND: Vector3 = Vector3(0.0, 0.15, 0.0)
## Half of a cage (the artist's are 3.4 m wide and 2.8 m deep): further from its middle than this is outside.
const HALF: Vector3 = Vector3(1.75, 1.8, 1.5)
const BASEMENT_HALF: Vector3 = Vector3(0.95, 1.8, 0.95)
## In the small cages of the basement a body lies from corner to corner.
const BASEMENT_YAW: float = PI - 0.75
const LOOK_EVERY: float = 0.5
## A prisoner's stress never goes above this: the catch alone brings it to the top, a heart holds twelve seconds there,
## and the bolt takes as long. Only the third catch kills.
const STRESS_AT_MOST: float = 60.0
const TAG_META: StringName = &"ear_tag"
const TAG_DB: float = -6.0
## A friend's machine hears of the cage a moment later than the host: nobody counts as outside before that.
const SETTLE_MSEC: int = 2000
## Let out and awake, one is left alone for so long: he does not wait at the door of the cage.
const SPARED_MSEC: int = 8000

## Peer -> how often he got them since the last checkpoint.
var catches: Dictionary[int, int] = {}
## Host: whom he has let go of once already because of a bottle.
var _dropped: Dictionary[int, bool] = {}
## Peer -> cage, while the cage is shut.
var inside: Dictionary[int, int] = {}
## What he shows them below when they wake (none on a farm without a basement).
var key_scene: KeyShown
## Every peer: peer -> [EarTag.Colour, strokes on the board], for whoever wears a tag.
var tags: Dictionary[int, Array] = {}

## Who is put into a cage dreams (DreamDirector).
var dreams: DreamDirector
## Host: he brings people to the basement now, not to the barn any more.
var in_basement: bool = false

var _level: Node3D
var _doors: Array[Door] = []
var _at: PackedVector3Array = []
## Two for each cage: the bolt from outside, the bolt from inside.
var _bolts: Array[RepairPoint] = []
var _bars: Array[CageBolt] = []
var _look_in: float = 0.0
## Peer -> when they were put in (the host's clock).
var _since: Dictionary[int, int] = {}
## Peer -> when they were last seen shut in or asleep there (the host's clock).
var _held_at: Dictionary[int, int] = {}


static func create(level: Node3D, farm: Node3D) -> FarmCages:
	var cages: FarmCages = FarmCages.new()
	cages.name = "Cages"
	cages._level = level
	level.add_child(cages)
	for index: int in COUNT:
		cages._build(farm, "BarnCage%d" % (index + 1), "cage_barn_%02d" % (index + 1))
	for index: int in BASEMENT_COUNT:
		cages._build(farm, "BasementCage%d" % (index + 1), "cage_drop_%02d" % (index + 1))
	cages.dreams = DreamDirector.create(level)
	cages.dreams.woke.connect(cages._on_woke)
	return cages


func _ready() -> void:
	multiplayer.peer_disconnected.connect(_on_peer_left)
	multiplayer.peer_connected.connect(_send_state)


func _build(farm: Node3D, door_name: String, mark: String) -> void:
	var index: int = _doors.size()
	var door: Door = farm.get_node(door_name) as Door
	# He does not break his own cages: the prisoner would be free and still count as held.
	door.breakable_by_monsters = false
	_doors.append(door)
	var leaf: AABB = _leaf_of(door)
	var bar: CageBolt = CageBolt.on(door, leaf.end.x, leaf.end.z)
	_at.append(SteppeKit.marker(farm, mark))
	# The cages lie north of their doors.
	for from_inside: bool in [false, true]:
		var bolt: RepairPoint = RepairPoint.new()
		bolt.name = "Bolt%d%s" % [index + 1, "In" if from_inside else "Out"]
		bolt.prompt_key = "F2_PROMPT_PRY" if from_inside else "F2_PROMPT_UNBOLT"
		bolt.seconds = PRY_SECONDS if from_inside else OPEN_SECONDS
		bolt.assisted = true
		bolt.noise_radius = PRY_NOISE if from_inside else 5.0
		bolt.size = Vector3(1.0, 1.6, 0.15)
		bolt.position = door.global_position + Vector3(0.5, 1.1, -0.16 if from_inside else 0.26)
		_level.add_child(bolt)
		bolt.collision_layer = 0
		bolt.completed.connect(func(_player: Player) -> void: open(index))
		# Each side of the bolt is for whoever is on that side of the door.
		bolt.may_start = func(player: Player) -> bool: return (inside.get(player.get_multiplayer_authority(), -1) == index) == from_inside
		bolt.interactable().grip = bar.handle
		bolt.interactable().shows = bar
		_give_strokes(bolt, bar, PRY_SHOVES if from_inside else OPEN_JERKS)
		_bolts.append(bolt)
		_bars.append(bar)


## The bolt goes back in so many strokes, each seen and heard.
static func _give_strokes(bolt: RepairPoint, bar: CageBolt, strokes: int) -> void:
	var beats: Array[JobMotion.Beat] = JobMotion.rhythm("bolt_scrape", strokes, 0.5 / strokes, 1.0 - 0.5 / strokes)
	beats.append(JobMotion.beat(0.97, "bolt_clank"))
	var done: float = bolt.motion.share if bolt.motion != null else 0.0
	# What has been heard of it is not heard again.
	bolt.moves(func(share: float) -> void: bar.draw_out(JobMotion.stroked(share, strokes)), beats).share = done


## The leaf of a door in the door's own space.
static func _leaf_of(door: Door) -> AABB:
	var panel: Node3D = door.get_node(^"Panel") as Node3D
	var solid: BoxShape3D = (panel.get_node(^"CollisionShape3D") as CollisionShape3D).shape as BoxShape3D
	return AABB(panel.position - solid.size / 2.0, solid.size)


## In a shut cage, or asleep still in an open one: nobody's prey.
func is_held(peer: int) -> bool:
	return inside.has(peer) or dreams.is_asleep(peer)


## Host: held, or out of it and awake for a moment only: he does not take them again at once.
func is_spared(peer: int) -> bool:
	if is_held(peer):
		_held_at[peer] = Time.get_ticks_msec()
		return true
	return _held_at.has(peer) and Time.get_ticks_msec() - _held_at[peer] < SPARED_MSEC


func tag_of(peer: int) -> EarTag.Colour:
	return tags[peer][0] as EarTag.Colour if tags.has(peer) else EarTag.Colour.NONE


## So many strokes of chalk stand under their name.
func strokes_of(peer: int) -> int:
	return int(tags[peer][1]) if tags.has(peer) else 0


## The hinge of a cage's door, on the ground.
func door_at(cage: int) -> Vector3:
	return _doors[cage].global_position


## Where the next one is put down in this cage: beside those who are in it already.
func bed(cage: int) -> Vector3:
	var beside: float = 0.0 if is_below(cage) else 0.9 * inside.values().count(cage)
	return _at[cage] + STAND + Vector3(beside, 0.0, 0.0)


## Which way the one who is put down in this cage looks: at him, as he bolts the door.
func bed_yaw(cage: int) -> float:
	return BASEMENT_YAW if is_below(cage) else PI


## Whether this cage is one of those in the basement.
static func is_below(cage: int) -> bool:
	return cage >= COUNT


func has_below(peer: int) -> bool:
	return inside.has(peer) and is_below(inside[peer])


## Host: he got this player once more (since they last died or a checkpoint was loaded). True when it was one time too many.
func count_catch(peer: int) -> bool:
	catches[peer] = int(catches.get(peer, 0)) + 1
	return catches[peer] > CATCHES


## Host: he has let this one go on the way: it does not count. That works once.
func forgive(peer: int) -> void:
	catches[peer] = maxi(int(catches.get(peer, 0)) - 1, 0)
	_dropped[peer] = true


func was_dropped(peer: int) -> bool:
	return _dropped.has(peer)


func emptiest() -> int:
	var held: Array = inside.values()
	var first: int = COUNT if in_basement else 0
	var best: int = first
	for cage: int in range(first, first + (BASEMENT_COUNT if in_basement else COUNT)):
		if held.count(cage) < held.count(best):
			best = cage
	return best


## Host: he stands before it with somebody on his shoulder. Who sits in it already stays a prisoner.
func open_for(cage: int) -> void:
	_doors[cage].unbolt()


## Host: the door falls shut behind this player.
func shut_in(peer: int, cage: int) -> void:
	if not multiplayer.is_server():
		return
	_doors[cage].shut()
	_lock_up(peer, cage)
	# Whoever else stands in there (a friend who was just being let out) is a prisoner too.
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var other: Player = node as Player
		var who: int = other.get_multiplayer_authority()
		if not other.is_dead and other.carrier == null and not inside.has(who) and not is_outside(other.global_position, cage):
			_lock_up(who, cage)
	var player: Player = _player_of(peer)
	if player != null:
		dreams.sleep(peer)
		locked_in.emit(player)


## Host: this player sleeps already and wakes in a cage of the basement, however they got there.
func move_below(player: Player) -> void:
	var peer: int = player.get_multiplayer_authority()
	if inside.has(peer):
		var old: int = inside[peer]
		_apply_out.rpc(peer)
		if not inside.values().has(old):
			open(old)
	var cage: int = emptiest()
	_apply_laid.rpc(peer, bed(cage), bed_yaw(cage))
	shut_in(peer, cage)


@rpc("authority", "call_local", "reliable")
func _apply_laid(peer: int, at: Vector3, yaw: float) -> void:
	var player: Player = _player_of(peer)
	if player != null:
		player.put_down(at, yaw)


## Where he stands to look at the bolt of each cage.
func gates() -> Array[Vector3]:
	var places: Array[Vector3] = []
	for cage: int in _doors.size():
		places.append(door_at(cage) + FarmCarry.BEFORE_DOOR)
	return places


func _on_woke(player: Player, _how: StringName) -> void:
	if inside.has(player.get_multiplayer_authority()):
		woke.emit(player)


func _lock_up(peer: int, cage: int) -> void:
	_since[peer] = Time.get_ticks_msec()
	_held_at[peer] = _since[peer]
	_apply_shut_in.rpc(peer, cage)
	_tag(peer, true)


## Host: the tag for as often as he got them; the taking of them all counts as none, but nobody is left without one.
func _tag(peer: int, is_heard: bool) -> void:
	var times: int = mini(int(catches.get(peer, 0)), CATCHES)
	var colour: EarTag.Colour = EarTag.Colour.RED if times >= CATCHES else EarTag.Colour.YELLOW
	if tag_of(peer) != colour or strokes_of(peer) != times:
		_apply_tag.rpc(peer, colour, times, is_heard)


## He wires it on while they fall asleep.
@rpc("authority", "call_local", "reliable")
func _apply_tag(peer: int, colour: EarTag.Colour, times: int, is_heard: bool) -> void:
	tags[peer] = [colour, times]
	var player: Player = _player_of(peer)
	if player == null:
		return
	_wear_tags()
	if is_heard and player.is_multiplayer_authority():
		var heard: AudioStreamPlayer = AudioStreamPlayer.new()
		heard.stream = WorldSfx.stream("tag_wire")
		heard.volume_db = TAG_DB
		heard.bus = Settings.BUS_SFX
		heard.finished.connect(heard.queue_free)
		add_child(heard)
		heard.play()
	elif is_heard:
		WorldSfx.play_at(self, "tag_wire", player.global_position + Vector3.UP * 0.4, -2.0)


## Every peer: he stands before the bars with the key, or is still on his way up: nobody looks at their own wrist.
func is_he_seen_first() -> bool:
	return is_instance_valid(key_scene) and key_scene.is_on()


## Every peer: whoever has a tag wears it, also with a body that was made anew.
func _wear_tags() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		var colour: EarTag.Colour = tag_of(player.get_multiplayer_authority())
		var worn: EarTag = player.get_meta(TAG_META, null) as EarTag if player.has_meta(TAG_META) and is_instance_valid(player.get_meta(TAG_META)) else null
		if worn != null and colour == EarTag.Colour.NONE:
			worn.queue_free()
			player.remove_meta(TAG_META)
		elif worn != null:
			worn.show_colour(colour)
		elif colour != EarTag.Colour.NONE:
			var tag: EarTag = EarTag.on(player, colour)
			player.set_meta(TAG_META, tag)
			if tag != null:
				tag.waits = is_he_seen_first


## The farm is left behind: nobody wears it on.
func _exit_tree() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node.has_meta(TAG_META):
			if is_instance_valid(node.get_meta(TAG_META)):
				(node.get_meta(TAG_META) as Node).queue_free()
			node.remove_meta(TAG_META)


@rpc("authority", "call_local", "reliable")
func _apply_shut_in(peer: int, cage: int) -> void:
	inside[peer] = cage
	_start_over(cage)
	_show_bolts()
	Sfx.play_at(self, "slam_metal", door_at(cage) + Vector3(0.5, 1.2, 0.0), 3.0, 0.9, 45.0)


## Host: the cage is open and whoever was in it is free.
func open(cage: int) -> void:
	if multiplayer.is_server():
		_apply_opened.rpc(cage)
		_doors[cage].unbolt()


@rpc("authority", "call_local", "reliable")
func _apply_opened(cage: int) -> void:
	for peer: int in inside.keys():
		if inside[peer] == cage:
			inside.erase(peer)
	_start_over(cage)
	_show_bolts()


## Nothing is done yet at the bolt of this cage.
func _start_over(cage: int) -> void:
	for index: int in 2:
		_bolts[cage * 2 + index].interactable().start_over()
		_bolts[cage * 2 + index].motion.share = 0.0


@rpc("authority", "call_local", "reliable")
func _apply_out(peer: int) -> void:
	inside.erase(peer)
	_show_bolts()


func _physics_process(delta: float) -> void:
	_look_in -= delta
	if _look_in > 0.0:
		return
	_look_in = LOOK_EVERY
	_wear_tags()
	# Who is free changes without a word from here: the last friend is caught, dies or leaves.
	_show_bolts()
	if multiplayer.is_server():
		for peer: int in _held_at:
			is_spared(peer)
		_let_go_of_those_outside()
		_forgive_the_dead()
		_steady_their_hearts()


func _steady_their_hearts() -> void:
	if StressDirector.current == null:
		return
	for peer: int in inside:
		var over: float = StressDirector.current.value_of(peer) - STRESS_AT_MOST
		if over > 0.0:
			StressDirector.current.relieve(peer, over)


## Who has died and is raised again starts from nothing.
func _forgive_the_dead() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var peer: int = node.get_multiplayer_authority()
		if (node as Player).is_dead:
			catches.erase(peer)
			if tags.has(peer):
				_tag(peer, false)


## A prisoner who is not in the cage any more (pushed through, moved by the story, dead) is nobody's prisoner.
func _let_go_of_those_outside() -> void:
	for peer: int in inside.keys():
		if Time.get_ticks_msec() - int(_since.get(peer, 0)) < SETTLE_MSEC:
			continue
		var player: Player = _player_of(peer)
		if player == null or player.is_dead or is_outside(player.global_position, inside[peer]):
			var cage: int = inside[peer]
			_apply_out.rpc(peer)
			if not inside.values().has(cage):
				open(cage)


func is_outside(point: Vector3, cage: int) -> bool:
	var off: Vector3 = (point - _at[cage]).abs()
	var half: Vector3 = BASEMENT_HALF if is_below(cage) else HALF
	return off.x > half.x or off.y > half.y or off.z > half.z


## Whether somebody could come and open: alive, awake, in no cage and not on his shoulder.
func is_anybody_free() -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if not player.is_dead and not player.is_asleep and player.carrier == null and not inside.has(player.get_multiplayer_authority()):
			return true
	return false


func _show_bolts() -> void:
	var is_slow: bool = is_anybody_free()
	for index: int in _bolts.size():
		_bolts[index].collision_layer = VehicleParts.LAYER if inside.values().has(floori(index / 2.0)) else 0
		var seconds: float = PRY_SLOW_SECONDS if is_slow else PRY_SECONDS
		if index % 2 == 1 and _bolts[index].seconds != seconds:
			# What has been done stays done; only the rest goes faster or slower.
			_bolts[index].seconds = seconds
			_bolts[index].interactable().hold_seconds = seconds
			_give_strokes(_bolts[index], _bars[index], PRY_SLOW_SHOVES if is_slow else PRY_SHOVES)


## Host: a checkpoint was loaded: nobody is held and nobody was caught yet.
func reset() -> void:
	catches.clear()
	_dropped.clear()
	_held_at.clear()
	for peer: int in tags.keys():
		_tag(peer, false)
	dreams.reset()
	# All of them: the save may have been made while one was shut.
	for cage: int in _doors.size():
		if inside.values().has(cage) or _doors[cage].is_locked:
			open(cage)


## Host: who wears a tag (their characters: a peer has another number in the next game). For the save.
func tagged() -> Array[int]:
	var found: Array[int] = []
	for peer: int in tags:
		var player: Player = _player_of(peer)
		if player != null:
			found.append(player.character)
	return found


## Host: after `reset`: whoever wore one when the game was saved wears it again, the yellow one: no catch counts any more.
func tag_again(characters: Variant) -> void:
	if not multiplayer.is_server() or not characters is Array:
		return
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		# Numbers of a JSON file come back as floats.
		for character: Variant in characters as Array:
			if (character is float or character is int) and is_equal_approx(float(character), player.character):
				_tag(player.get_multiplayer_authority(), false)


func _on_peer_left(peer: int) -> void:
	var cage: int = inside.get(peer, -1)
	inside.erase(peer)
	catches.erase(peer)
	tags.erase(peer)
	_held_at.erase(peer)
	_dropped.erase(peer)
	_show_bolts()
	# Nobody is left in it to work the bolt; a friend may stand inside.
	if cage >= 0 and not inside.values().has(cage):
		open(cage)


func _send_state(peer: int) -> void:
	if multiplayer.is_server():
		_apply_all.rpc_id(peer, inside, tags)


@rpc("authority", "reliable")
func _apply_all(held: Dictionary, worn: Dictionary) -> void:
	inside.assign(held)
	tags.assign(worn)
	_wear_tags()
	_show_bolts()


func _player_of(peer: int) -> Player:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node.get_multiplayer_authority() == peer:
			return node as Player
	return null
