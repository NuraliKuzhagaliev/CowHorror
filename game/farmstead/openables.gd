class_name Openables
extends Node3D
## Wardrobes, drawers, chests, lids and fridges of the artist's map that open and close with E (after his `openable.gd`).
## The moving pieces tell by their names what they do: `open_door_<id>_n110` turns by -110 degrees, `open_drawer_<id>_s39`
## slides out 39 cm, `open_lid_<id>_n75` tips up. What is stowed at a mark `loot_*` moves with its drawer and cannot be
## taken while the furniture is shut. The host decides; a checkpoint and whoever comes later get the state.
## A piece waits for the hand on its handle, goes with it, and is heard twice: when it gives and when it stands.
##   var furniture: Openables = Openables.create(level, model)   # in _ready(), on every peer
##   furniture.stow(item, "loot_house_fridge_02")
##   furniture.shelter(spot, "house_nw_wardrobe")                 # its doors close behind whoever hides there
## What the artist's map has lying in a piece (`find_<piece>_<word>`) is FarmFinds' business; it counts as something inside.
## For a scare that wants a door, a drawer or a lid to move by itself: `Poltergeist.of(level).move("house_sink_m", true)` (poltergeist.gd).

## A piece was moved (on every peer).
signal moved(part: Part)
## Host: somebody's hand has done it (after `moved`).
signal used(part: Part, player: Player)

enum State { SHUT, OPEN, AJAR }

const NODE_NAME: String = "Openables"
const SECONDS: Dictionary[StringName, float] = {&"door": 0.55, &"drawer": 0.42, &"lid": 0.6}
## Whoever hides behind the doors looks out through this much of a gap.
const GAP: float = 0.23
const DRAWN_TO_AFTER: float = 0.6
const FLUNG_SECONDS: float = 0.16
## The artist left some of them open: from this share on a piece counts as open.
const COUNTS_AS_OPEN: float = 0.4
const SOUND_REACH: float = 16.0
## Small furniture behind walls is not drawn from further away (metres): through a window nobody makes it out.
const SEEN_TO: float = 45.0
const SOUND_DB: float = -6.0
## What the furniture is made of, told by a word in its name: the sound when a piece gives, and when it stands (open, shut).
const MADE_OF: Dictionary[String, Array] = {
	"locker": ["locker_open", "", "locker_shut"], "fridge": ["fridge_open", "", "fridge_shut"], "freezer": ["freezer_open", "", "fridge_shut"],
}
const WOODEN: Dictionary[StringName, Array] = {
	&"door": ["cupboard_open", "", "cupboard_shut"], &"lid": ["chest_open", "", "chest_shut"], &"drawer": ["drawer_slide", "drawer_stop", "drawer_stop"],
}
## Less than the artist gave them (degrees, metres): farther, they go through a wall, a neighbour or what stands before them.
const LIMITS: Dictionary[String, float] = {
	"house_fridge_a": 88.0, "house_sink_l_b": 88.0, "house_wife_wardrobe_b": 88.0, "house_bedroom_wardrobe_b": 86.0, "house_grandpa_wardrobe_b": 96.0,
	"house_kid_wardrobe_b": 92.0, "house_sideboard_b": 76.0, "house_sideboard_c": 76.0, "garage_lockers_b": 80.0, "garage_lockers_c": 80.0,
	"hangar_lockers_b": 80.0, "hangar_lockers_c": 80.0, "slaughter_locker_b": 72.0,
}
## A piece that has no room while another is open: it stays where it is until that one is shut.
const WAITS: Dictionary[String, String] = {"house_sink_r_a": "house_fridge_a"}
## Pieces no hand opens, and what whoever tries is told; what comes of itself (`drift`) opens them.
const LOCKED: Dictionary[String, String] = {"house_wall_box_a": "MSG_WALL_BOX_LOCKED"}
const MSG_IN_THE_WAY: String = "MSG_LEAF_IN_THE_WAY"
## The artist's handles stand out from the front of a piece by the last so many metres.
const HANDLE_DEPTH: float = 0.012
const MSG_EMPTY: String = "MSG_NOTHING_INSIDE"
## An item this near to its mark lies in the furniture (again: a checkpoint, a hand).
const IN_PLACE: float = 0.75
const LAYER_SHUT: int = 1
## Open, it stops the hand and not the feet.
const LAYER_OPEN: int = 1 << 2
## Over the mouth of a chest, for the feet alone: nobody falls in when its lid is up, and nobody is shut in. The hand and things go through.
const COVER_LAYER: int = CityTraffic.CAR_LAYER
const COVER_THICK: float = 0.06


## One door, drawer or lid.
class Part:
	extends RefCounted
	var index: int
	var node: MeshInstance3D
	var body: StaticBody3D
	var prompt: Interactable
	var kind: StringName
	## Degrees of a door or a lid, metres of a drawer.
	var reach: float
	var id: String
	## Where it is shut, in the model.
	var rest: Transform3D
	var state: State = State.SHUT
	## 0 shut, 1 open, as it stands now.
	var share: float = 0.0
	var tween: Tween
	## The sounds: it gives, it stands open, it stands shut.
	var sounds: Array = []

	func pose(to: float) -> void:
		share = to
		match kind:
			&"door":
				node.transform = Transform3D(rest.basis * Basis(Vector3.UP, deg_to_rad(reach * to)), rest.origin)
			&"lid":
				node.transform = Transform3D(rest.basis * Basis(Vector3.RIGHT, deg_to_rad(reach * to)), rest.origin)
			&"drawer":
				node.transform = Transform3D(rest.basis, rest.origin + rest.basis.z.normalized() * reach * to)


var parts: Array[Part] = []

var _model: Node3D
var _bodies: Dictionary[String, Node3D] = {}
## Item -> its mark; whether it lies there now.
var _stowed: Dictionary[WorldItem, Node3D] = {}
## The pieces that shut a mark away, by mark: names are compared once, not in every tick.
var _before: Dictionary[Node3D, Array] = {}
var _lies: Dictionary[WorldItem, bool] = {}
var _shelters: Dictionary[HideSpot, String] = {}
var _sheltering: Dictionary[HideSpot, bool] = {}
var _first: PackedByteArray = []
## What the map has lying in the furniture for good.
var _finds: Array[Node3D] = []


## `named`: only the pieces with such names (of a map where others move them).
static func create(level: Node3D, model: Node3D, named: String = "open_*") -> Openables:
	var made: Openables = Openables.new()
	made.name = NODE_NAME
	made._model = model
	level.add_child(made)
	made._find_parts(named)
	return made


func _ready() -> void:
	add_to_group(&"stateful")
	multiplayer.peer_connected.connect(_send_state)


func _cover(chest: MeshInstance3D) -> void:
	var around: AABB = chest.get_aabb()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(around.size.x, COVER_THICK, around.size.z)
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(around.get_center().x, around.end.y - COVER_THICK / 2.0, around.get_center().z)
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Cover"
	body.collision_layer = COVER_LAYER
	body.collision_mask = 0
	body.add_child(collision)
	chest.add_child(body)


# ---- the pieces ----------------------------------------------------------------------------------------------------

func _find_parts(named: String) -> void:
	for node: Node in _model.find_children("openable_*", "MeshInstance3D", true, false):
		_bodies[String(node.name).trim_prefix("openable_")] = node as Node3D
		(node as MeshInstance3D).visibility_range_end = SEEN_TO
	for node: Node in _model.find_children(named, "MeshInstance3D", true, false):
		var part: Part = read_part(node as MeshInstance3D)
		if part == null:
			continue
		part.index = parts.size()
		part.node.visibility_range_end = SEEN_TO
		_find_rest(part)
		_make_usable(part)
		parts.append(part)
		_first.append(part.state)
	for furniture: String in _bodies:
		if parts_of(furniture).any(func(part: Part) -> bool: return part.kind == &"lid" and part.reach < 0.0):
			_cover(_bodies[furniture] as MeshInstance3D)


## What the name says, null when it is no such piece.
static func read_part(node: MeshInstance3D) -> Part:
	var words: PackedStringArray = String(node.name).split("_")
	if words.size() < 4 or not SECONDS.has(StringName(words[1])):
		return null
	var last: String = words[words.size() - 1]
	var part: Part = Part.new()
	part.node = node
	part.kind = StringName(words[1])
	part.id = "_".join(words.slice(2, words.size() - 1))
	part.reach = float(last.substr(1)) * (0.01 if part.kind == &"drawer" else 1.0) * (-1.0 if last.begins_with("n") else 1.0)
	if LIMITS.has(part.id):
		part.reach = signf(part.reach) * LIMITS[part.id]
	part.rest = node.transform
	part.sounds = WOODEN[part.kind]
	for word: String in MADE_OF:
		if part.id.contains(word):
			part.sounds = MADE_OF[word]
	return part


## Where the hand takes a piece: the middle of the artist's handle, which stands out furthest from its front. Upright on
## a door, level on a drawer and a lid.
static func handle_of(part: Part) -> Transform3D:
	var points: PackedVector3Array = PackedVector3Array()
	for surface: int in part.node.mesh.get_surface_count():
		points.append_array(part.node.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX])
	var front: float = -INF
	for point: Vector3 in points:
		front = maxf(front, point.z)
	var around: AABB = AABB()
	var is_first: bool = true
	for point: Vector3 in points:
		if point.z < front - HANDLE_DEPTH:
			continue
		around = AABB(point, Vector3.ZERO) if is_first else around.expand(point)
		is_first = false
	return Transform3D(Basis.IDENTITY, around.get_center())


## The furniture a piece or a mark belongs to: the longest name that begins its own.
func furniture_of(id: String) -> String:
	var best: String = ""
	for body: String in _bodies:
		if (id == body or id.begins_with(body + "_")) and body.length() > best.length():
			best = body
	return best


## Some pieces stand open in the map already: where they are shut is told by the furniture they belong to.
func _find_rest(part: Part) -> void:
	var body: Node3D = _bodies.get(furniture_of(part.id)) as Node3D
	if body == null:
		return
	if part.kind == &"drawer":
		var out: float = (body.transform.affine_inverse() * part.node.transform.origin).z
		if out > 0.02:
			part.share = clampf(out / part.reach, 0.0, 1.0)
			part.rest.origin -= part.rest.basis.z.normalized() * out
	else:
		var turned: Vector3 = (body.transform.basis.inverse() * part.node.transform.basis).get_euler()
		var angle: float = rad_to_deg(turned.y if part.kind == &"door" else turned.x)
		if absf(angle) > 1.0:
			part.share = clampf(angle / part.reach, 0.0, 1.0)
			part.rest.basis = body.transform.basis
	part.state = State.OPEN if part.share > COUNTS_AS_OPEN else State.SHUT
	if part.state == State.SHUT:
		part.pose(0.0)


func _make_usable(part: Part) -> void:
	for node: Node in part.node.find_children("*", "StaticBody3D", true, false):
		part.body = node as StaticBody3D
	if part.body == null:
		push_error("Openables: '%s' cannot be touched" % part.node.name)
		return
	part.prompt = Graybox.add_interactable(part.body)
	part.prompt.hand = &"door"
	part.prompt.shows = part.node
	part.prompt.interacted.connect(_on_used.bind(part))
	part.prompt.grip = DoorHandle.on(part.node, DoorHandle.Kind.BAR if part.kind == &"door" else DoorHandle.Kind.RAIL, handle_of(part), true)
	_refresh(part)


func _refresh(part: Part) -> void:
	part.prompt.prompt_key = "PROMPT_CLOSE" if part.state == State.OPEN else "PROMPT_OPEN"
	part.body.collision_layer = LAYER_SHUT if part.state == State.SHUT else LAYER_OPEN


func parts_of(furniture: String) -> Array[Part]:
	return parts.filter(func(part: Part) -> bool: return furniture_of(part.id) == furniture)


# ---- opening and closing ---------------------------------------------------------------------------------------------

func _on_used(player: Player, part: Part) -> void:
	if not multiplayer.is_server():
		return
	if _is_sheltering(furniture_of(part.id)):
		if player != null:
			player.show_message("MSG_SPOT_FULL")
		return
	if is_in_the_way(part):
		if player != null:
			player.show_message(MSG_IN_THE_WAY)
		return
	var opens: bool = part.state != State.OPEN
	if opens and LOCKED.has(part.id):
		if player != null:
			player.show_message(LOCKED[part.id])
		_apply_refused.rpc(part.index)
		return
	_apply.rpc(part.index, State.OPEN if opens else State.SHUT, true)
	if opens and player != null and not _holds_anything(part):
		player.show_message(MSG_EMPTY)
		_apply_rummaged.rpc(part.index)
	used.emit(part, player)


## Every peer: it is locked, and only gives a little under the hand.
@rpc("authority", "call_local", "unreliable")
func _apply_refused(index: int) -> void:
	if index < 0 or index >= parts.size():
		return
	var feels: Tween = create_tween()
	feels.tween_interval(Door.HAND_SECONDS)
	feels.tween_callback(func() -> void: WorldSfx.play_at(self, "lib:door_locked", parts[index].node.global_position, SOUND_DB, 1.2, SOUND_REACH))


## Another leaf stands where this one has to go.
func is_in_the_way(part: Part) -> bool:
	return parts.any(func(other: Part) -> bool: return other.id == WAITS.get(part.id, "") and (other.share > 0.0 or other.state == State.OPEN))


## Whether something lies in the piece, or behind it when it is a door or a lid.
func _holds_anything(part: Part) -> bool:
	if _finds.any(func(find: Node3D) -> bool: return _shutting(find).has(part)):
		return true
	for item: WorldItem in _stowed:
		if not is_instance_valid(item) or not _lies.get(item, false):
			continue
		var at: Node3D = _stowed[item]
		if at.get_parent() == part.node or (part.kind != &"drawer" and furniture_of(String(at.name).trim_prefix("loot_")) == furniture_of(part.id)):
			return true
	return false


## Host only.
func set_open(part: Part, open: bool) -> void:
	_set_state_of(part, State.OPEN if open else State.SHUT)


func _set_state_of(part: Part, state: State) -> void:
	if multiplayer.is_server() and part.state != state:
		_apply.rpc(part.index, state, false)


## Every peer: a hand feels about in it, once it is open, and finds nothing.
@rpc("authority", "call_local", "unreliable")
func _apply_rummaged(index: int) -> void:
	if index < 0 or index >= parts.size():
		return
	var part: Part = parts[index]
	var feels: Tween = part.node.create_tween()
	feels.tween_interval(Door.HAND_SECONDS + SECONDS[part.kind])
	feels.tween_callback(func() -> void:
		if part.state == State.OPEN:
			WorldSfx.play_at(self, "rummage_empty", part.node.global_position, SOUND_DB - 6.0, 1.0, SOUND_REACH * 0.6))


@rpc("authority", "call_local", "reliable")
func _apply(index: int, state: State, by_hand: bool) -> void:
	if index < 0 or index >= parts.size():
		return
	var part: Part = parts[index]
	part.state = state
	_refresh(part)
	if part.tween != null:
		part.tween.kill()
	part.tween = create_tween()
	if by_hand:
		part.tween.tween_interval(Door.HAND_SECONDS)
	if state != State.SHUT or part.kind == &"drawer":
		part.tween.tween_callback(_hear.bind(part, 0))
	var from: float = part.share
	var to: float = _share_of(state)
	var way: Callable = func(time: float) -> void: part.pose(lerpf(from, to, _swing(part.kind, to > from, time)))
	part.tween.tween_method(way, 0.0, 1.0, SECONDS[part.kind])
	part.tween.tween_callback(_hear.bind(part, 2 if state == State.SHUT else 1))
	moved.emit(part)


## How far a piece has come at a share of its time: a door or a lid is let go when it opens and comes softly to a stop;
## a drawer and everything that shuts goes on to where something stops it.
static func _swing(kind: StringName, opens: bool, time: float) -> float:
	if opens and kind != &"drawer":
		return Door.swing_share(time, true)
	return time * time * (1.7 - 0.7 * time)


func _hear(part: Part, which: int) -> void:
	WorldSfx.play_at(self, str(part.sounds[which]), part.node.global_position, SOUND_DB, 1.0, SOUND_REACH)


static func _share_of(state: State) -> float:
	return [0.0, 1.0, GAP][state]


# ---- by itself ---------------------------------------------------------------------------------------------------------

## Every peer: no hand is on it, and it goes all the same (Poltergeist). Without a sound: that is up to whoever moves it. Under a
## quarter of a second it is thrown; slower, it comes as an old hinge comes, by fits and starts.
func drift(part: Part, open: bool, seconds: float) -> void:
	part.state = State.OPEN if open else State.SHUT
	_refresh(part)
	if part.tween != null:
		part.tween.kill()
	part.tween = create_tween()
	var from: float = part.share
	var to: float = 1.0 if open else 0.0
	var way: Callable = func(time: float) -> void: part.pose(lerpf(from, to, time * time if seconds < 0.25 else creep(time)))
	part.tween.tween_method(way, 0.0, 1.0, maxf(seconds, 0.01))
	moved.emit(part)


## How far a hinge nobody pushes has come at a share of its time: it starts late, sticks twice and lets go again.
static func creep(time: float) -> float:
	return clampf(smoothstep(0.0, 1.0, time) - 0.028 * sin(time * TAU * 2.0) * sin(time * PI), 0.0, 1.0)


## Whether somebody hides in it, or behind its doors.
func is_hidden_in(furniture: String) -> bool:
	return _is_sheltering(furniture)


# ---- hiding behind the doors -----------------------------------------------------------------------------------------

func shelter(spot: HideSpot, furniture: String) -> void:
	_shelters[spot] = furniture


func is_shelter(spot: HideSpot) -> bool:
	return _shelters.has(spot)


## The middle of the gap that the doors leave to whoever hides behind them (the world, as high as they are hung), or INF.
func gap_of(spot: HideSpot) -> Vector3:
	var edges: Vector3 = Vector3.ZERO
	var leaves: int = 0
	for part: Part in parts_of(str(_shelters.get(spot, ""))):
		if part.kind != &"door":
			continue
		var leaf: AABB = part.node.mesh.get_aabb()
		var free_edge: float = leaf.end.x if absf(leaf.end.x) > absf(leaf.position.x) else leaf.position.x
		edges += part.node.global_transform * Vector3(free_edge, 0.0, leaf.get_center().z)
		leaves += 1
	return edges / leaves if leaves > 0 else Vector3.INF


## Every peer: a hand lies on the doors somebody hides behind: they give this much further (a share of their way).
func nudge(spot: HideSpot, by: float) -> void:
	if not _shelters.has(spot):
		return
	for part: Part in parts_of(_shelters[spot]):
		if part.state == State.AJAR and (part.tween == null or not part.tween.is_running()):
			part.pose(GAP + by)


## Host: the doors somebody hides behind are torn open.
func fling(spot: HideSpot) -> void:
	if not multiplayer.is_server() or not _shelters.has(spot):
		return
	for part: Part in parts_of(_shelters[spot]):
		_apply_flung.rpc(part.index)


@rpc("authority", "call_local", "reliable")
func _apply_flung(index: int) -> void:
	if index < 0 or index >= parts.size():
		return
	var part: Part = parts[index]
	part.state = State.OPEN
	_refresh(part)
	if part.tween != null:
		part.tween.kill()
	part.tween = create_tween()
	part.tween.tween_method(part.pose, part.share, 1.0, FLUNG_SECONDS).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	moved.emit(part)


## Host: the leaf on that side of a wardrobe somebody hides in (+1 to the right of whoever stands in it) swings open by itself, or is
## drawn to again. Whoever hides there stays hidden: that is the hiding place's, not the door's.
func swing_leaf(spot: HideSpot, side: float, open: bool) -> void:
	var leaf: Part = null
	for part: Part in parts_of(str(_shelters.get(spot, ""))):
		if part.kind == &"door" and (spot.global_transform.affine_inverse() * part.node.global_position).x * side > 0.0:
			leaf = part
	if leaf != null:
		_set_state_of(leaf, State.OPEN if open else State.AJAR)


func _is_sheltering(furniture: String) -> bool:
	return _shelters.keys().any(func(spot: HideSpot) -> bool: return _shelters[spot] == furniture and not spot.occupants.is_empty())


## Host: the doors close behind whoever got in, and open for whoever gets out.
func _tend_shelters() -> void:
	for spot: HideSpot in _shelters:
		var taken: bool = not spot.occupants.is_empty()
		if taken == bool(_sheltering.get(spot, false)):
			continue
		_sheltering[spot] = taken
		# Shut ones open for whoever steps in, and are drawn to behind them.
		for part: Part in parts_of(_shelters[spot]):
			_set_state_of(part, State.OPEN)
		if taken:
			get_tree().create_timer(DRAWN_TO_AFTER, false, true).timeout.connect(_draw_to.bind(spot))


func _draw_to(spot: HideSpot) -> void:
	if is_instance_valid(spot) and not spot.occupants.is_empty():
		for part: Part in parts_of(_shelters[spot]):
			_set_state_of(part, State.AJAR)


# ---- what lies inside ------------------------------------------------------------------------------------------------

func mark(called: String) -> Node3D:
	return _model.find_child(called, true, false) as Node3D


## Lays the item at a mark `loot_*`. On every peer, before the first tick.
func stow(item: WorldItem, called: String) -> void:
	var at: Node3D = mark(called)
	if at == null:
		push_error("Openables: no mark '%s'" % called)
		return
	_stowed[item] = at
	_lies[item] = true
	_hold(item, at)


## Every peer: something of the map's own lies in a piece, and always will (`find_*`).
func keeps(find: Node3D) -> void:
	_finds.append(find)


## How far the piece that shuts a mark away has come (the furthest of them, when there are several).
func gap_before(at: Node3D) -> float:
	if not _before.has(at):
		_before[at] = _shutting(at)
	var widest: float = 0.0
	for part: Part in _before[at]:
		widest = maxf(widest, part.share)
	return widest


## Whether what lies at the mark can be reached.
func is_ready(at: Node3D) -> bool:
	return gap_before(at) > COUNTS_AS_OPEN


## The piece the mark lies in, else every piece of its furniture.
func _shutting(at: Node3D) -> Array[Part]:
	for part: Part in parts:
		if part.node == at.get_parent():
			return [part]
	var furniture: String = furniture_of(String(at.name).trim_prefix("loot_").trim_prefix("find_"))
	return parts.filter(func(part: Part) -> bool: return furniture_of(part.id) == furniture)


func _physics_process(_delta: float) -> void:
	if multiplayer.is_server():
		_tend_shelters()
	for item: WorldItem in _stowed:
		if not is_instance_valid(item) or item.state != WorldItem.State.IN_WORLD or item.dormant:
			_lies[item] = false
			continue
		var at: Node3D = _stowed[item]
		if not _lies[item]:
			_lies[item] = item.global_position.distance_to(at.global_position) < IN_PLACE
		if _lies[item]:
			_hold(item, at)


## Nothing falls about in a drawer: the item keeps to its mark, and shut away it is neither seen nor touched.
func _hold(item: WorldItem, at: Node3D) -> void:
	var frame: Transform3D = at.global_transform if at.is_inside_tree() else at.transform
	var place: Transform3D = Transform3D(Basis(Vector3.UP, frame.basis.get_euler().y), frame.origin + Vector3.UP * item.data.size.y / 2.0)
	if not item.freeze:
		item.freeze = true
	if not item.is_inside_tree():
		item.transform = place
		return
	if not item.global_transform.is_equal_approx(place):
		item.global_transform = place
	var ready_now: bool = is_ready(at)
	var layer: int = WorldItem.LAYER if ready_now else 0
	if item.visible != ready_now:
		item.visible = ready_now
	if item.collision_layer != layer:
		item.collision_layer = layer


# ---- checkpoints and late peers --------------------------------------------------------------------------------------

func _states() -> PackedByteArray:
	var states: PackedByteArray = []
	for part: Part in parts:
		states.append(part.state)
	return states


## By name: the map gains pieces, and a number would mean another one in the next version.
func get_state() -> Dictionary:
	var open: Array = []
	for part: Part in parts:
		if part.state == State.OPEN:
			open.append(part.id)
	return {"open": open}


## Host only.
func set_state(state: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	var saved: Array = state.get("open") if state.get("open") is Array else []
	var states: PackedByteArray = _first.duplicate()
	# A save of an older version has numbers here: it gets the furniture as the map has it.
	if state.has("open") and saved.all(func(id: Variant) -> bool: return id is String):
		for part: Part in parts:
			# Nobody hides behind a door after a checkpoint.
			states[part.index] = State.OPEN if saved.has(part.id) else State.SHUT
	_apply_all.rpc(states)


func _send_state(peer: int) -> void:
	if multiplayer.is_server():
		_apply_all.rpc_id(peer, _states())


@rpc("authority", "call_local", "reliable")
func _apply_all(states: PackedByteArray) -> void:
	for index: int in mini(states.size(), parts.size()):
		var part: Part = parts[index]
		if states[index] > State.AJAR:
			continue
		part.state = states[index] as State
		if part.tween != null:
			part.tween.kill()
		part.pose(_share_of(part.state))
		_refresh(part)
