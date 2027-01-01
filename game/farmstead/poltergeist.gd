class_name Poltergeist
extends Node
## On the farm doors and furniture move by themselves (the owner, 2027-01-01). A wardrobe creaks open behind a back; every drawer of a unit
## slides out at once and not a sound; a door somebody left open slams; what no hand can open stands open when one looks again; a door far down
## the room is drawn shut and its lock turns; and once an evening the lockers of the hangar come open one after another, towards whoever looks.
##
## The host decides, seldom and never twice the same: minutes of nothing lie between two of them (`BETWEEN`), and the clock only runs while nothing
## else goes on (no chase, no line, no scare, and the farmer far). Nobody is ever pushed, locked in or locked out: a leaf that would meet
## somebody stays where it is, a piece somebody hides in as well, and the lock that turns is only heard. Where a piece stands afterwards is its
## own state (Openables, Door): whoever comes later and a checkpoint have it from there.
##
## A slam is heard by the farmer as far as one of a player's own (NoiseSystem.SLAM_RADIUS): he comes to look. So none falls while he is within
## `FARMER_FAR` of anybody.
##
## For a scare that wants a thing to move (host; it asks nothing of the evening, only whether somebody is in the way):
##     Poltergeist.of(level).move("house_sink_m", true)                                        # all drawers of a unit, in silence
##     Poltergeist.of(level).move("house_wife_wardrobe_a", true, 2.6, Poltergeist.Voice.CREAK)  # one leaf
##     Poltergeist.of(level).move("BedroomDoor", false, 0.12, Poltergeist.Voice.SLAM)           # a door of the house
## Names: the furniture or a single piece as in the model without `openable_` / `open_<kind>_` and the last part, or the door's node
## (FarmsteadKit.DOORS). False: there is no such thing, it stands so already, or somebody is in the way. `hold_off(seconds)` keeps it quiet round a scare.

## Every peer: a kind has come.
signal stirred(kind: Kind)

enum Kind { CREAK, DRAWERS, SLAM, STANDS_OPEN, DOOR_SHUTS, ROW }
enum Voice { SILENT, CREAK, SLAM, BANG, LOCK }

const NODE_NAME: String = "Poltergeist"
## Seconds of nothing before the next one, drawn anew each time; they pass so much faster while somebody of a team is alone.
const BETWEEN: Vector2 = Vector2(95.0, 240.0)
const ALONE_FASTER: float = 1.5
const ALONE_FROM: float = 12.0
## When the time has come and nothing fits, it is asked again so often.
const ASK_EVERY: float = 0.5
## So long after any scare, chase or scene nothing stirs.
const AFTER_ANYTHING: float = 30.0
const FARMER_FAR: float = 11.0
## The fridge is a scare of its own and lit; no kind may choose it.
const LEFT_ALONE: Array[String] = ["house_fridge"]
## Doors nothing of the story hangs on. He opens them himself when he comes by.
const DOORS: Array[String] = ["HouseDoor", "BedroomDoor", "RuinedRoomDoor", "CowshedDoor", "HouseNorthDoor", "HouseWestDoor"]
const LOCKERS: String = "hangar_lockers"

## How near (least, most) it comes to whoever it is meant for.
const CREAK_NEAR: Vector2 = Vector2(1.8, 7.0)
const DRAWERS_NEAR: Vector2 = Vector2(1.5, 6.5)
const SLAM_NEAR: Vector2 = Vector2(2.2, 11.0)
const UNSEEN_NEAR: Vector2 = Vector2(2.2, 12.0)
const SHUTS_NEAR: Vector2 = Vector2(3.5, 14.0)
const ROW_NEAR: Vector2 = Vector2(2.2, 9.0)
const SAME_FLOOR: float = 1.7
## Nobody's hands or head are so near to a piece that is thrown.
const CLEAR_OF: float = 1.3
## Out of the corner of an eye (cosine): less than that is behind a back.
const CORNER: float = 0.3
const DRAWERS_LEAST: int = 3

const CREAK_SECONDS: float = 2.9
const DRAWERS_SECONDS: float = 0.55
const THROWN: float = 0.12
const SHUTS_SECONDS: float = 3.6
const LOCK_AFTER: float = 0.5
## The lockers: the step between two of them, and how much louder each is than the one before.
const ROW_STEP: float = 0.62
const ROW_LOUDER: float = 2.5
const ROW_FROM_DB: float = -9.0

const FILES: String = "res://assets/audio/sfx/poltergeist/poltergeist_%s_%d.ogg"
## Voice -> [its file, how many takes, dB, how far it is heard].
const SOUNDS: Dictionary[Voice, Array] = {
	Voice.CREAK: ["creak", 3, -8.0, 16.0], Voice.SLAM: ["slam", 2, 3.0, 45.0], Voice.BANG: ["bang", 4, 2.0, 40.0], Voice.LOCK: ["lock", 1, -6.0, 18.0],
}


## What is going to move, and how.
class Plan:
	extends RefCounted
	var kind: Kind
	var parts: Array[Openables.Part] = []
	var door: Door
	var opens: bool = true


var _level: Node3D
var _furniture: Openables
var _director: ScareDirector
var _farmer: Node3D
var _doors: Array[Door] = []
var _streams: Dictionary[Voice, Array] = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Host.
var _next_in: float = 0.0
var _ask_in: float = 0.0
var _quiet_for: float = 0.0
var _last: int = -1
var _row_has_been: bool = false
## Host: what is still to come of the one that runs: [seconds from now, what].
var _steps: Array[Array] = []
## Host: pieces a hand has shut.
var _shut_by_hand: Dictionary[Openables.Part, bool] = {}


## On every peer, in the level's _ready(), after the furniture, the doors, the farmer and the scares.
static func create(level: Node3D, furniture: Openables, director: ScareDirector, farmer: Node3D) -> Poltergeist:
	var made: Poltergeist = Poltergeist.new()
	made.name = NODE_NAME
	made._level = level
	made._furniture = furniture
	made._director = director
	made._farmer = farmer
	level.add_child(made)
	return made


static func of(level: Node) -> Poltergeist:
	return level.get_node_or_null(NODE_NAME) as Poltergeist


func _ready() -> void:
	add_to_group(&"stateful")
	for node: Node in get_tree().get_nodes_in_group(Door.GROUP):
		if _level.is_ancestor_of(node) and DOORS.has(String(node.name)):
			_doors.append(node as Door)
	for voice: Voice in SOUNDS:
		var takes: Array = []
		for take: int in int(SOUNDS[voice][1]):
			takes.append(load(FILES % [SOUNDS[voice][0], take + 1]))
		_streams[voice] = takes
	_furniture.used.connect(func(part: Openables.Part, _player: Player) -> void:
		if part.state == Openables.State.SHUT:
			_shut_by_hand[part] = true
		else:
			_shut_by_hand.erase(part))
	_wait_again()


# ---- for others --------------------------------------------------------------------------------------------------------

## Host: this moves now, by itself; what it answers is told at the top.
func move(called: String, open: bool, seconds: float = DRAWERS_SECONDS, voice: Voice = Voice.SILENT, volume_db: float = 0.0) -> bool:
	if not multiplayer.is_server():
		return false
	for door: Door in _doors:
		if door.name == called:
			return _move_door(door, open, seconds, voice, volume_db)
	var pieces: Array[Openables.Part] = _furniture.parts.filter(func(part: Openables.Part) -> bool:
		return (part.id == called or _furniture.furniture_of(part.id) == called) and _may_go(part, open))
	if pieces.is_empty():
		return false
	_move_parts(pieces, open, seconds, voice, volume_db)
	return true


## Host: nothing of its own accord for so long.
func hold_off(seconds: float) -> void:
	_next_in = maxf(_next_in, seconds)
	_steps.clear()


# ---- when --------------------------------------------------------------------------------------------------------------

func _wait_again() -> void:
	_next_in = _rng.randf_range(BETWEEN.x, BETWEEN.y)


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	if not _director.is_free() or _is_farmer_near():
		_quiet_for = 0.0
		_steps.clear()
		return
	_run_steps(delta)
	_quiet_for += delta
	if _quiet_for < AFTER_ANYTHING or not _steps.is_empty():
		return
	_next_in -= delta * (ALONE_FASTER if _is_somebody_alone() else 1.0)
	_ask_in -= delta
	if _next_in <= 0.0 and _ask_in <= 0.0:
		_ask_in = ASK_EVERY
		stir()


func _is_farmer_near() -> bool:
	return is_instance_valid(_farmer) and _farmer.is_visible_in_tree() and _director.team().any(func(player: Player) -> bool:
		return player.global_position.distance_to(_farmer.global_position) < FARMER_FAR)


func _is_alone(player: Player) -> bool:
	return not _director.team().any(func(other: Player) -> bool:
		return other != player and not other.is_dead and other.global_position.distance_to(player.global_position) < ALONE_FROM)


## One who plays by himself always is: for him the minutes are as long as they are told.
func _is_somebody_alone() -> bool:
	return _director.team().size() > 1 and _targets().any(_is_alone)


## Whoever it may be meant for: on their feet and out in the open.
func _targets() -> Array[Player]:
	return _director.team().filter(func(player: Player) -> bool:
		return not player.is_dead and not player.is_asleep and player.carrier == null and not player.hiding.is_in_spot() and player.vehicle == null)


func _run_steps(delta: float) -> void:
	for step: Array in _steps:
		step[0] = float(step[0]) - delta
	while not _steps.is_empty() and float(_steps[0][0]) <= 0.0:
		((_steps.pop_front() as Array)[1] as Callable).call()


# ---- which one ---------------------------------------------------------------------------------------------------------

## Host: one of them comes now, if there is one that fits. The row of lockers goes first: it has one evening and one place.
func stir() -> bool:
	var kinds: Array = Kind.values().filter(func(kind: int) -> bool: return kind != _last and (kind != Kind.ROW or not _row_has_been))
	kinds.shuffle()
	if kinds.has(Kind.ROW):
		kinds.erase(Kind.ROW)
		kinds.push_front(Kind.ROW)
	var whom: Array[Player] = _targets()
	whom.shuffle()
	whom.sort_custom(func(a: Player, b: Player) -> bool: return _is_alone(a) and not _is_alone(b))
	for kind: Kind in kinds:
		for player: Player in whom:
			if play(kind, player):
				return true
	return false


## Host: this kind, for this player, now; false when nothing near them fits.
func play(kind: Kind, player: Player) -> bool:
	var plan: Plan = _plan(kind, player)
	if plan == null:
		return false
	_last = kind
	_row_has_been = _row_has_been or kind == Kind.ROW
	_wait_again()
	match kind:
		Kind.CREAK:
			_move_parts(plan.parts, true, CREAK_SECONDS, Voice.CREAK)
		Kind.DRAWERS:
			_move_parts(plan.parts, true, DRAWERS_SECONDS, Voice.SILENT)
		Kind.STANDS_OPEN:
			_move_parts(plan.parts, true, 0.0, Voice.SILENT)
		Kind.SLAM:
			if plan.door != null:
				_move_door(plan.door, false, THROWN, Voice.SLAM)
			else:
				_move_parts(plan.parts, false, THROWN, Voice.SLAM)
		Kind.DOOR_SHUTS:
			_move_door(plan.door, false, SHUTS_SECONDS, Voice.SILENT)
			_steps.append([SHUTS_SECONDS + LOCK_AFTER, _turn_lock.bind(plan.door)])
		Kind.ROW:
			for index: int in plan.parts.size():
				var one: Array[Openables.Part] = [plan.parts[index]]
				_steps.append([ROW_STEP * index, _move_parts.bind(one, true, THROWN, Voice.BANG, ROW_FROM_DB + ROW_LOUDER * index)])
	if kind == Kind.SLAM or kind == Kind.ROW:
		# A fright: the deck of scares keeps its distance from it, and has lost nothing by it.
		_director.rhythm.note(ScareRhythm.Kind.ODD, ScareRhythm.Way.NONE, &"", false)
	_apply_stirred.rpc(kind)
	return true


func _plan(kind: Kind, player: Player) -> Plan:
	var plan: Plan = Plan.new()
	plan.kind = kind
	match kind:
		Kind.CREAK:
			_add_one(plan, func(part: Openables.Part) -> bool:
				return (part.kind == &"door" and not Openables.LOCKED.has(part.id) and _may_go(part, true)
					and _is_by(player, part, CREAK_NEAR) and not _is_seen(before(part)) and _is_same_room(player, before(part))))
		Kind.DRAWERS:
			plan.parts = _drawers_for(player)
		Kind.STANDS_OPEN:
			_add_one(plan, func(part: Openables.Part) -> bool:
				return ((Openables.LOCKED.has(part.id) or _shut_by_hand.has(part)) and _may_go(part, true)
					and _is_by(player, part, UNSEEN_NEAR) and not _is_seen(before(part))))
		Kind.SLAM:
			plan.door = _door_for(player, SLAM_NEAR, false)
			if plan.door == null:
				_add_one(plan, func(part: Openables.Part) -> bool:
					return (part.kind != &"drawer" and _may_go(part, false) and _is_by(player, part, SLAM_NEAR) and _is_clear_of(before(part))
						and _is_same_room(player, before(part))))
		Kind.DOOR_SHUTS:
			plan.door = _door_for(player, SHUTS_NEAR, true)
		Kind.ROW:
			plan.parts = _row_for(player)
	return plan if plan.door != null or not plan.parts.is_empty() else null


func _add_one(plan: Plan, fits: Callable) -> void:
	var found: Array[Openables.Part] = _furniture.parts.filter(func(part: Openables.Part) -> bool:
		return not LEFT_ALONE.has(_furniture.furniture_of(part.id)) and bool(fits.call(part)))
	if not found.is_empty():
		plan.parts = [found[_rng.randi() % found.size()]]


func _drawers_for(player: Player) -> Array[Openables.Part]:
	var units: Dictionary[String, Array] = {}
	for part: Openables.Part in _furniture.parts:
		if part.kind == &"drawer" and _may_go(part, true) and _is_by(player, part, DRAWERS_NEAR) and _is_same_room(player, before(part)):
			(units.get_or_add(_furniture.furniture_of(part.id), []) as Array).append(part)
	var full: Array = units.keys().filter(func(unit: String) -> bool: return units[unit].size() >= DRAWERS_LEAST)
	var drawers: Array[Openables.Part] = []
	if not full.is_empty():
		drawers.assign(units[full[_rng.randi() % full.size()]])
	return drawers


func _door_for(player: Player, near: Vector2, before_the_eyes: bool) -> Door:
	var found: Array[Door] = _doors.filter(func(door: Door) -> bool:
		var at: Vector3 = doorway(door)
		var far: float = player.global_position.distance_to(at)
		return (door.is_wide() and not door.is_locked and far > near.x and far < near.y and absf(player.global_position.y + 1.0 - at.y) < SAME_FLOOR
			and not door.leaf_meets_somebody(door.lean(), 0.0) and _is_clear_of(at) and (not before_the_eyes or InSight.sees(player, at, near.y))))
	return found[_rng.randi() % found.size()] if not found.is_empty() else null


## From the far end to the near one; most of them have to be shut, and whoever it is meant for looks that way.
func _row_for(player: Player) -> Array[Openables.Part]:
	var row: Array[Openables.Part] = _furniture.parts_of(LOCKERS).filter(func(part: Openables.Part) -> bool: return _may_go(part, true))
	if row.size() < DRAWERS_LEAST or not _is_by(player, row[0], ROW_NEAR) or not InSight.sees(player, before(row[0]), ROW_NEAR.y + 2.0, CORNER):
		return []
	row.sort_custom(func(a: Openables.Part, b: Openables.Part) -> bool:
		return before(a).distance_squared_to(player.global_position) > before(b).distance_squared_to(player.global_position))
	return row


# ---- what is in the way ------------------------------------------------------------------------------------------------

func _may_go(part: Openables.Part, open: bool) -> bool:
	return (part.state == Openables.State.OPEN) != open and part.state != Openables.State.AJAR and not _furniture.is_in_the_way(part) \
			and not _furniture.is_hidden_in(_furniture.furniture_of(part.id))


## A hand before the middle of a piece as it is shut (world): what has to be seen for the piece to be seen.
static func before(part: Openables.Part) -> Vector3:
	var shut: Transform3D = (part.node.get_parent() as Node3D).global_transform * part.rest
	return shut * part.node.mesh.get_aabb().get_center() + shut.basis.z.normalized() * 0.3


## The middle of the way through a door, wherever its leaf stands now (world).
static func doorway(door: Door) -> Vector3:
	var shut: Transform3D = Transform3D(Basis(Vector3.UP, door.rotation.y - door.lean()), door.position)
	return (door.get_parent() as Node3D).global_transform * shut * Vector3(Door.PANEL_LENGTH / 2.0, Door.HANDLE_HEIGHT, 0.0)


func _is_by(player: Player, part: Openables.Part, near: Vector2) -> bool:
	var at: Vector3 = before(part)
	var far: float = player.global_position.distance_to(at)
	return far > near.x and far < near.y and absf(player.global_position.y + 1.0 - at.y) < SAME_FLOOR


## By anybody, out of the corner of an eye.
func _is_seen(at: Vector3) -> bool:
	return _director.team().any(func(player: Player) -> bool: return InSight.sees(player, at, 25.0, CORNER))


func _is_same_room(player: Player, at: Vector3) -> bool:
	return InSight.sees(player, at, 25.0, -1.1)


func _is_clear_of(at: Vector3) -> bool:
	return not _director.team().any(func(player: Player) -> bool:
		return Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length() < CLEAR_OF and absf(player.global_position.y - at.y) < 2.2)


# ---- moving ------------------------------------------------------------------------------------------------------------

func _move_parts(pieces: Array[Openables.Part], open: bool, seconds: float, voice: Voice, volume_db: float = 0.0) -> void:
	var numbers: PackedInt32Array = []
	for part: Openables.Part in pieces:
		if _may_go(part, open):
			numbers.append(part.index)
	if not numbers.is_empty():
		_apply_parts.rpc(numbers, open, seconds, voice, volume_db)
		_make_noise(before(_furniture.parts[numbers[0]]), voice)


func _move_door(door: Door, open: bool, seconds: float, voice: Voice, volume_db: float = 0.0) -> bool:
	if door.is_locked or (door.is_wide() if open else not door.is_open) or (not open and door.leaf_meets_somebody(door.lean(), 0.0)):
		return false
	# Thrown, it crashes as under a shoulder (Door), and what is heard here lies under that.
	door.swing(open, door.middle() + door.global_basis.z, Door.SLAM_SECONDS if voice == Voice.SLAM else maxf(seconds, 0.05))
	_apply_heard.rpc(voice, doorway(door), volume_db, 0.0)
	_make_noise(doorway(door), voice)
	return true


func _turn_lock(door: Door) -> void:
	if not door.is_open:
		_apply_heard.rpc(Voice.LOCK, doorway(door), 0.0, 0.0)


func _make_noise(at: Vector3, voice: Voice) -> void:
	if voice == Voice.SLAM or voice == Voice.BANG:
		NoiseSystem.report(at, NoiseSystem.SLAM_RADIUS, NoiseSystem.Kind.DOOR)


@rpc("authority", "call_local", "reliable")
func _apply_stirred(kind: int) -> void:
	stirred.emit(kind as Kind)


@rpc("authority", "call_local", "reliable")
func _apply_parts(numbers: PackedInt32Array, open: bool, seconds: float, voice: int, volume_db: float) -> void:
	var at: Vector3 = Vector3.INF
	for number: int in numbers:
		if number < 0 or number >= _furniture.parts.size():
			continue
		_furniture.drift(_furniture.parts[number], open, seconds)
		at = before(_furniture.parts[number])
	if at.is_finite():
		# What is thrown shut is heard when it meets its frame; what is thrown open, when it goes.
		_hear(voice as Voice, at, volume_db, seconds if voice == Voice.SLAM else 0.0)


@rpc("authority", "call_local", "reliable")
func _apply_heard(voice: int, at: Vector3, volume_db: float, after: float) -> void:
	_hear(voice as Voice, at, volume_db, after)


func _hear(voice: Voice, at: Vector3, volume_db: float, after: float) -> void:
	if not _streams.has(voice):
		return
	var heard: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	heard.stream = _streams[voice].pick_random() as AudioStream
	heard.volume_db = float(SOUNDS[voice][2]) + volume_db + (ScareSounds.SOFT_DB if ScareKit.is_soft() and voice in [Voice.SLAM, Voice.BANG] else 0.0)
	heard.pitch_scale = randf_range(0.94, 1.05)
	heard.unit_size = 5.0
	heard.max_distance = float(SOUNDS[voice][3])
	heard.bus = AudioMix.SCARE if voice in [Voice.SLAM, Voice.BANG] else AudioMix.SFX
	heard.finished.connect(heard.queue_free)
	add_child(heard)
	heard.global_position = at
	if after > 0.0:
		get_tree().create_timer(after, false, true).timeout.connect(heard.play)
	else:
		heard.play()


# ---- a saved game ------------------------------------------------------------------------------------------------------

func get_state() -> Dictionary:
	return {"row_has_been": _row_has_been}


## Host only. After a checkpoint the minutes begin anew.
func set_state(state: Dictionary) -> void:
	if multiplayer.is_server():
		_row_has_been = _row_has_been or str(state.get("row_has_been", false)) == "true"
		hold_off(BETWEEN.x)
