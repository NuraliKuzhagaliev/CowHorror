class_name ItemInspect
extends Node3D
## Looking a thing over, close to the eyes: the mouse turns it, and once its label faces the camera E shows what the
## label says at the side. Only on the peer who looks: nobody else is told. A thing taken with E opens by itself the
## first time, if the player stands still (what is useful is in the hand already); X looks at the held thing again.
## A thing that only tells something (ItemData.is_lore) stays where it lay. The world goes on meanwhile, so the first
## step, jump or blow puts it away at once.

## Something opened, closed, turned its label to the camera, or its text was shown or hidden (InspectPanel).
signal changed

const ACTION: StringName = &"inspect"
## The model gets this share of the picture's height, within these distances from the eye (m).
const FILL: float = 0.42
const NEAR: float = 0.16
const FAR: float = 0.95
## The label is read from here on (the cosine between it and the line to the eye).
const READ_FROM: float = 0.7
## How far a thing is turned away from its label at first: something to turn for. A note begins almost readable.
const FIRST_TURN: float = 1.7
const FIRST_TURN_LORE: float = 0.35
## A taken thing that does not reach the hand within this time is not waited for any longer.
const EXPECT_SECONDS: float = 1.5
## After closing, the same press of E does nothing else.
const CLOSE_GRACE_MSEC: int = 250
const MOVE_FROM: float = 0.2
## Seconds from the hand (or from where it lies) before the eyes, and back.
const COME_SECONDS: float = 0.24
const GO_SECONDS: float = 0.15
## The light on the thing touches nothing else.
const LAYER: int = 1 << 18
const LIGHT_ENERGY: float = 0.5

var player: Player
var text_key: String = ""
var is_reading: bool = false

var _pivot: Node3D
var _label: Node3D
var _light: OmniLight3D
## What is looked at: what the player carries (closes when it is gone), or the thing that stays in the world.
var _item: WorldItem
var _source: Node3D
var _expected: WorldItem
var _expect_left: float = 0.0
var _seen: Dictionary[String, bool] = {}
## E must be let go once before it means something here.
var _armed: bool = false
var _was_readable: bool = false
var _closed_at: int = -CLOSE_GRACE_MSEC
## The way of the thing here: its holder moves from `_way_from` to nothing. And the thing on its way back, to `_going_to`.
var _way: Node3D
var _way_from: Transform3D = Transform3D.IDENTITY
var _way_left: float = 0.0
var _going: Node3D
var _going_model: Node3D
var _going_to: WorldItem
var _going_from: Transform3D = Transform3D.IDENTITY
var _going_left: float = 0.0


static func create(for_player: Player, camera: Camera3D) -> ItemInspect:
	var made: ItemInspect = ItemInspect.new()
	made.name = "Inspect"
	made.player = for_player
	camera.add_child(made)
	return made


func _ready() -> void:
	_light = OmniLight3D.new()
	_light.light_cull_mask = LAYER
	_light.light_energy = LIGHT_ENERGY
	_light.omni_range = 2.0
	_light.shadow_enabled = false
	_light.position = Vector3(-0.25, 0.25, 0.1)
	_light.visible = false
	add_child(_light)
	if not InputMap.has_action(ACTION):
		InputMap.add_action(ACTION)


func is_open() -> bool:
	return _pivot != null


## The E key belongs to the inspection, or did a moment ago.
func blocks_interaction() -> bool:
	return is_open() or Time.get_ticks_msec() - _closed_at < CLOSE_GRACE_MSEC


## The thing in the hand is shown before the eyes instead.
func shows(item: WorldItem) -> bool:
	return (is_open() and _item == item) or (_going != null and _going_to == item)


func is_readable() -> bool:
	return is_open() and text_key != "" and (_label == null or facing() > READ_FROM)


## The cosine between the label and the line from it to the eye: 1 is straight at the camera.
func facing() -> float:
	if _label == null:
		return 1.0
	# As it will be before the eyes, also while it is still on its way there.
	var place: Transform3D = _way.global_transform.affine_inverse() * _label.global_transform
	return place.basis.z.normalized().dot(-place.origin.normalized())


## The player pressed E on this item: it opens when it has reached the hand or, with the hand full, the backpack.
func expect(item: WorldItem) -> void:
	if _seen.has(item.data.resource_path) or not _is_free():
		return
	_expected = item
	_expect_left = EXPECT_SECONDS


func open_item(item: WorldItem) -> void:
	_seen[item.data.resource_path] = true
	if item.data.is_heavy or item.data.two_person:
		return
	if open_model(item.look_copy(), item.data.text_key, item if item.data.is_lore else null, item.look_place()) and not item.data.is_lore:
		_item = item


## Any model at all (it is freed on closing). `source` stays in the world and is hidden meanwhile. A child node named
## `*_label_anchor` (its +Z looks out of the label) says where the text is; without one it can be read from any side.
## `start`: where the model is now in the world; from there it comes before the eyes (not finite: it is there at once).
## False: not now.
func open_model(model: Node3D, key: String, source: Node3D = null, start: Transform3D = Transform3D(Basis.IDENTITY, Vector3.INF)) -> bool:
	if not _is_free():
		model.queue_free()
		return false
	close()
	_be_gone()
	text_key = key
	_source = source
	_way = Node3D.new()
	add_child(_way)
	_pivot = Node3D.new()
	_way.add_child(_pivot)
	_pivot.add_child(model)
	var bounds: AABB = ItemGrip.bounds_of(model)
	model.position = -(model.transform.basis * bounds.get_center())
	_pivot.position = Vector3(0.0, 0.0, -distance_for(model.transform.basis.get_scale().x * bounds.size.length()))
	var anchors: Array[Node] = model.find_children("*_label_anchor", "Node3D", true, false)
	_label = anchors[0] as Node3D if not anchors.is_empty() else null
	var out: Vector3 = (_pivot.global_basis.inverse() * _label.global_basis.z).normalized() if _label != null else Vector3.BACK
	var turned: float = FIRST_TURN_LORE if source != null else FIRST_TURN
	_pivot.basis = Basis(Vector3.UP, turned) * Basis(Quaternion(out, Vector3.BACK))
	for node: Node in model.find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).layers = 1 | LAYER
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _source != null:
		_source.visible = false
	_way_left = 0.0
	if start.origin.is_finite():
		_way_from = _holder_for(model, start)
		_way_left = 1.0
		_way.transform = _way_from
	_light.visible = true
	_armed = false
	_was_readable = is_readable()
	changed.emit()
	return true


func close() -> void:
	if not is_open():
		return
	_go_back()
	_way = null
	_pivot = null
	_label = null
	_item = null
	_source = null
	_light.visible = false
	is_reading = false
	text_key = ""
	_closed_at = Time.get_ticks_msec()
	changed.emit()


## Where the holder of a model must be for the model to be at `place` in the world.
func _holder_for(model: Node3D, place: Transform3D) -> Transform3D:
	return global_transform.affine_inverse() * place * _way_of(model).affine_inverse()


func _way_of(model: Node3D) -> Transform3D:
	return (model.get_parent() as Node3D).transform * model.transform


## The thing goes back into the hand, or to where it lay, while the world goes on.
func _go_back() -> void:
	var home: WorldItem = null
	if is_instance_valid(_item):
		home = _item
	elif is_instance_valid(_source):
		home = _source as WorldItem
	if home == null or not home.is_inside_tree() or home.state == WorldItem.State.CONSUMED:
		if is_instance_valid(_source):
			_source.visible = true
		_way.queue_free()
		return
	_going = _way
	_going_model = _pivot.get_child(0) as Node3D
	_going_to = home
	_going_from = _way.transform
	_going_left = 1.0


func _be_gone() -> void:
	if _going == null:
		return
	if is_instance_valid(_going_to) and _going_to.state == WorldItem.State.IN_WORLD:
		_going_to.visible = true
	_going.queue_free()
	_going = null
	_going_to = null


func _process(delta: float) -> void:
	if _way != null and _way_left > 0.0:
		_way_left = maxf(_way_left - delta / COME_SECONDS, 0.0)
		_way.transform = _way_from.interpolate_with(Transform3D.IDENTITY, smoothstep(0.0, 1.0, 1.0 - _way_left))
	if _going == null:
		return
	_going_left -= delta / GO_SECONDS
	if _going_left <= 0.0 or not is_instance_valid(_going_to) or not _going_to.is_inside_tree():
		_be_gone()
		return
	var home: Transform3D = _going_to.look_place()
	if not home.origin.is_finite():
		# It is in no hand yet: down and out of the picture.
		home = global_transform * Transform3D(Basis.IDENTITY, Vector3(0.1 if _going_to.data.tool != ItemData.Tool.TORCH else -0.1, -0.5, -0.35))
	_going.transform = _going_from.interpolate_with(_holder_for(_going_model, home), smoothstep(0.0, 1.0, 1.0 - _going_left))


## How far from the eye a thing of this size is held.
static func distance_for(size: float) -> float:
	return clampf(size / (2.0 * tan(deg_to_rad(75.0) / 2.0) * FILL), NEAR, FAR)


## The mouse (or the right stick) turns it, about the axes of the picture. Radians.
func turn(by: Vector2) -> void:
	if is_open():
		_pivot.basis = (Basis(Vector3.UP, by.x) * Basis(Vector3.RIGHT, by.y) * _pivot.basis).orthonormalized()


## E: the text appears beside a readable label; pressed again, or with nothing to read, it is put away.
func press() -> void:
	if is_readable() and not is_reading:
		is_reading = true
		changed.emit()
	else:
		close()


func _physics_process(delta: float) -> void:
	_wait_for_the_item(delta)
	if not is_open():
		if InputMap.has_action(ACTION) and Input.is_action_just_pressed(ACTION) and _is_free() and not NotebookPanel.blocks_interaction():
			var held: WorldItem = player.inventory.held_item()
			if held == null and player.flashlight.is_out:
				held = player.flashlight.item
			if held != null:
				open_item(held)
		return
	if not _is_free() or not _is_there() or _is_moving():
		close()
		return
	if is_readable() != _was_readable:
		_was_readable = not _was_readable
		is_reading = is_reading and _was_readable
		changed.emit()
	if not Input.is_action_pressed(&"interact"):
		_armed = true
	elif _armed:
		_armed = false
		press()


func _wait_for_the_item(delta: float) -> void:
	if _expected == null:
		return
	_expect_left -= delta
	if not is_instance_valid(_expected) or _expect_left <= 0.0 or _is_moving():
		_expected = null
	elif player.inventory.carries(_expected) and not player.animator.is_taking(_expected):
		var item: WorldItem = _expected
		_expected = null
		open_item(item)


## The player still has the thing, or it still lies where it was.
func _is_there() -> bool:
	if _source != null:
		return is_instance_valid(_source) and _source.is_inside_tree()
	return _item == null or (is_instance_valid(_item) and player.inventory.carries(_item))


func _is_moving() -> bool:
	return (
		Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back").length() > MOVE_FROM
		or Input.is_action_pressed(&"jump") or Vector2(player.velocity.x, player.velocity.z).length() > 1.0
	)


func _is_free() -> bool:
	return not (
		player.is_dead or player.input_locked or player.vehicle != null or player.carrier != null or player.down_left > 0.0
		or player.is_climbing or player.hiding.is_in_spot() or BackpackPanel.is_open or CutscenePlayer.is_any_running()
	)
