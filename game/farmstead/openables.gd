class_name Openables
extends Node3D
## Wardrobes, drawers, chests, lids and fridges of the artist's map that open and close with E (after his `openable.gd`).
## The moving pieces tell by their names what they do: `open_door_<id>_n110` turns by -110 degrees, `open_drawer_<id>_s39`
## slides out 39 cm, `open_lid_<id>_n75` tips up. What is stowed at a mark `loot_*` moves with its drawer and cannot be
## taken while the furniture is shut. The host decides; a checkpoint and whoever comes later get the state.
##   var furniture: Openables = Openables.create(level, model)   # in _ready(), on every peer
##   furniture.stow(item, "loot_house_fridge_02")
##   furniture.shelter(spot, "house_nw_wardrobe")                 # its doors close behind whoever hides there

## A piece was moved (on every peer).
signal moved(part: Part)

enum State { SHUT, OPEN, AJAR }

const NODE_NAME: String = "Openables"
const SECONDS: Dictionary[StringName, float] = {&"door": 0.55, &"drawer": 0.42, &"lid": 0.6}
## Whoever hides behind the doors looks out through this much of a gap.
const GAP: float = 0.14
## The artist left some of them open: from this share on a piece counts as open.
const COUNTS_AS_OPEN: float = 0.4
const SOUND_REACH: float = 16.0
const SOUND_DB: float = -6.0
## An item this near to its mark lies in the furniture (again: a checkpoint, a hand).
const IN_PLACE: float = 0.75
## A drawer the artist left open in a desk that is no `openable_*`: how far (metres).
const LEFT_OPEN: Dictionary[String, float] = {"house_desk_b": 0.15}
const LAYER_SHUT: int = 1
## Open, it stops the hand and not the feet.
const LAYER_OPEN: int = 1 << 2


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
var _lies: Dictionary[WorldItem, bool] = {}
var _shelters: Dictionary[HideSpot, String] = {}
var _sheltering: Dictionary[HideSpot, bool] = {}
var _first: PackedByteArray = []


static func create(level: Node3D, model: Node3D) -> Openables:
	var made: Openables = Openables.new()
	made.name = NODE_NAME
	made._model = model
	level.add_child(made)
	made._find_parts()
	return made


func _ready() -> void:
	add_to_group(&"stateful")
	multiplayer.peer_connected.connect(_send_state)


# ---- the pieces ----------------------------------------------------------------------------------------------------

func _find_parts() -> void:
	for node: Node in _model.find_children("openable_*", "MeshInstance3D", true, false):
		_bodies[String(node.name).trim_prefix("openable_")] = node as Node3D
	for node: Node in _model.find_children("open_*", "MeshInstance3D", true, false):
		var part: Part = read_part(node as MeshInstance3D)
		if part == null:
			continue
		part.index = parts.size()
		_find_rest(part)
		_make_usable(part)
		parts.append(part)
		_first.append(part.state)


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
	part.rest = node.transform
	return part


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
	if body == null and not LEFT_OPEN.has(part.id):
		return
	if part.kind == &"drawer":
		var out: float = LEFT_OPEN[part.id] if body == null else (body.transform.affine_inverse() * part.node.transform.origin).z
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
	part.prompt.interacted.connect(_on_used.bind(part))
	_refresh(part)


func _refresh(part: Part) -> void:
	part.prompt.prompt_key = "PROMPT_CLOSE" if part.state == State.OPEN else "PROMPT_OPEN"
	part.body.collision_layer = LAYER_SHUT if part.state == State.SHUT else LAYER_OPEN


func parts_of(furniture: String) -> Array[Part]:
	return parts.filter(func(part: Part) -> bool: return furniture_of(part.id) == furniture)


# ---- opening and closing ---------------------------------------------------------------------------------------------

func _on_used(_player: Player, part: Part) -> void:
	if multiplayer.is_server() and not _is_sheltering(furniture_of(part.id)):
		set_open(part, part.state != State.OPEN)


## Host only.
func set_open(part: Part, open: bool) -> void:
	_set_state_of(part, State.OPEN if open else State.SHUT)


func _set_state_of(part: Part, state: State) -> void:
	if multiplayer.is_server() and part.state != state:
		_apply.rpc(part.index, state)


@rpc("authority", "call_local", "reliable")
func _apply(index: int, state: State) -> void:
	if index < 0 or index >= parts.size():
		return
	var part: Part = parts[index]
	part.state = state
	_refresh(part)
	AiSfx.play_at(self, "drawer" if part.kind == &"drawer" else "cupboard", part.node.global_position, SOUND_DB, SOUND_REACH)
	if part.tween != null:
		part.tween.kill()
	part.tween = create_tween()
	part.tween.tween_method(part.pose, part.share, _share_of(state), SECONDS[part.kind]).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	moved.emit(part)


static func _share_of(state: State) -> float:
	return [0.0, 1.0, GAP][state]


# ---- hiding behind the doors -----------------------------------------------------------------------------------------

func shelter(spot: HideSpot, furniture: String) -> void:
	_shelters[spot] = furniture


func _is_sheltering(furniture: String) -> bool:
	return _shelters.keys().any(func(spot: HideSpot) -> bool: return _shelters[spot] == furniture and not spot.occupants.is_empty())


## Host: the doors close behind whoever got in, and open for whoever gets out.
func _tend_shelters() -> void:
	for spot: HideSpot in _shelters:
		var taken: bool = not spot.occupants.is_empty()
		if taken == bool(_sheltering.get(spot, false)):
			continue
		_sheltering[spot] = taken
		for part: Part in parts_of(_shelters[spot]):
			_set_state_of(part, State.AJAR if taken else State.OPEN)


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


## Whether what lies at the mark can be reached.
func is_ready(at: Node3D) -> bool:
	for part: Part in parts:
		if part.node == at.get_parent():
			return part.share > COUNTS_AS_OPEN
	var furniture: String = furniture_of(String(at.name).trim_prefix("loot_"))
	return parts.any(func(part: Part) -> bool: return furniture_of(part.id) == furniture and part.share > COUNTS_AS_OPEN)


func _physics_process(_delta: float) -> void:
	if multiplayer.is_server():
		_tend_shelters()
	for item: WorldItem in _stowed:
		if not is_instance_valid(item) or item.state != WorldItem.State.IN_WORLD:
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
	item.visible = ready_now
	item.collision_layer = WorldItem.LAYER if ready_now else 0


# ---- checkpoints and late peers --------------------------------------------------------------------------------------

func _states() -> PackedByteArray:
	var states: PackedByteArray = []
	for part: Part in parts:
		states.append(part.state)
	return states


func get_state() -> Dictionary:
	return {"open": Array(_states())}


## Host only.
func set_state(state: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	var saved: Array = state.get("open") if state.get("open") is Array else []
	var states: PackedByteArray = _first.duplicate()
	for index: int in mini(saved.size(), states.size()):
		if saved[index] is int or saved[index] is float:
			# Nobody hides behind a door after a checkpoint.
			states[index] = State.OPEN if int(saved[index]) == State.OPEN else State.SHUT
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
