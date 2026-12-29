class_name FarmSack
extends StaticBody3D
## What the man with the sack carried into the barn (or dropped in the yard, when somebody came too near). Tied it looks
## like a body, and nobody gets the knots open. As soon as nobody looks he has come back for it: from then on only the
## sackcloth lies in the barn, empty and full of blood, with marks of something dragged away from it, and on a crate
## behind it stands a mug for everybody who came, each with a name in Arman's handwriting; the last one says ARMAN and is
## wet inside. Whose blood that is they learn in the basement (the owner, 2026-12-29).
##
## The host lays it down and decides when it is empty; the names are those of the players in the game when it was laid.

## Host: somebody looks at the empty cloth and the mugs for the first time.
signal read(player: Player)

const PLACE: Vector3 = Vector3(13.2, 0.02, -65.5)
## In the barn its open side looks at the lamp, away from the wall.
const PLACE_YAW: float = PI / 2.0 - 0.35
## The bundle: half its length, half its width on the ground, and its height at the thickest.
const HALF: Vector2 = Vector2(0.82, 0.3)
const HIGH: float = 0.37
const RIBS: int = 5
## A body in a sack, from the feet to the head: how high and how wide it is along its length. Feet, shins, knees, hips,
## belly, chest, shoulders, neck, head, the tied end.
const THICK: Array[float] = [0.3, 0.44, 0.4, 0.56, 0.8, 0.82, 1.0, 0.98, 0.56, 0.62, 0.5, 0.14]
const WIDE: Array[float] = [0.34, 0.46, 0.44, 0.52, 0.8, 0.78, 0.94, 1.0, 0.5, 0.5, 0.42, 0.1]
## Rope round it at these sections; undone, it is gone.
const ROPES: Array[int] = [2, 5, 8]
const ROPE: Color = Color(0.3, 0.23, 0.14)
## The cloth lies this far out on the floor when it is open, with folds in it.
const LIES: float = 0.62
const FOLD: float = 0.035
const TOUCH: Vector3 = Vector3(1.6, 0.55, 0.8)
## The crate behind the empty cloth and the mugs on it.
const CRATE: Vector3 = Vector3(0.82, 0.62, 0.36)
const CRATE_AT: Vector3 = Vector3(0.0, 0.0, -0.86)
const CRATE_WOOD: Color = Color(0.25, 0.18, 0.12)
const MUG_GAP: float = 0.135
## Blood on the empty cloth: offset, radius; and what was dragged away from it: from here so far, in so many smears.
const POOLS: Array[Array] = [[Vector3(0.2, 0.0, 0.05), 0.46], [Vector3(-0.35, 0.0, -0.1), 0.24], [Vector3(0.62, 0.0, 0.24), 0.16]]
const DRAGGED_FROM: Vector3 = Vector3(0.1, 0.0, 0.7)
const DRAGGED_BY: Vector3 = Vector3(-0.35, 0.0, 0.8)
const SMEARS: int = 4
const SMEAR: Vector2 = Vector2(0.34, 1.05)
## He has been back for it when nobody has looked, or been near, for so long (seconds). So near one would hear him, so far
## off one sees it, in so wide a view (the cosine).
const LOOK_EVERY: float = 0.5
const EMPTY_AFTER: float = 10.0
const HEARD_WITHIN: float = 6.0
const SEEN_WITHIN: float = 45.0
const SEEN_AHEAD: float = 0.5
## The eyes of whoever reads the names go to them for a moment (seconds; degrees of view).
const GAZE: Vector2 = Vector2(2.3, 36.0)
## What one finds at the tied sack, one after another, and on looking at the mugs again.
const TIED: Array[String] = ["FST_SACK_TIED", "FST_SACK_HEAVY"]
const AGAIN: Array[String] = ["FST_SACK_MARKS", "FST_SACK_COLD"]
const ARMAN: String = "N1_SPK_ARMAN"

var is_laid: bool = false
## Only the cloth is left.
var is_empty: bool = false
## Host: somebody has read the names.
var is_read: bool = false
## Keys of the names on the mugs, Arman's last.
var names: Array[String] = []

var _cloth: Material
var _sheet: MeshInstance3D
var _rope: Node3D
var _left_behind: Node3D
var _use: Interactable
var _shape: CollisionShape3D
var _gaze: LookLock
var _look_in: float = 0.0
var _unseen_for: float = 0.0
var _looks: int = 0


static func create(level: Node3D, cloth: Material) -> FarmSack:
	var sack: FarmSack = FarmSack.new()
	sack.name = "FarmSack"
	sack._cloth = both_sides(cloth)
	level.add_child(sack)
	return sack


static func both_sides(cloth: Material) -> Material:
	return PsxMaterial.two_sided(cloth as ShaderMaterial) if cloth is ShaderMaterial else cloth


func _ready() -> void:
	add_to_group(&"stateful")
	multiplayer.peer_connected.connect(_send_state)
	collision_layer = 0
	collision_mask = 0
	_shape = CollisionShape3D.new()
	_shape.shape = BoxShape3D.new()
	add_child(_shape)
	_sheet = MeshInstance3D.new()
	_sheet.name = "Cloth"
	_sheet.material_override = _cloth
	add_child(_sheet)
	_rope = tie(_sheet)
	_use = Graybox.add_interactable(self, "FST_PROMPT_SACK")
	_use.hand = &"take"
	_use.shows = _sheet
	_use.interacted.connect(_on_used)
	_gaze = LookLock.create(self)
	_refresh()


## The floor under a place: a sack that is dropped falls onto it.
static func on_the_ground(near: Node3D, at: Vector3) -> Vector3:
	var down: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.2, at + Vector3.DOWN * 3.0, 1)
	var hit: Dictionary = near.get_world_3d().direct_space_state.intersect_ray(down)
	return hit["position"] as Vector3 + Vector3.UP * 0.01 if not hit.is_empty() else at


# ---- the host ----------------------------------------------------------------------------------------------------

## Host: it lies here from now on, with the names of those who are in the game.
func lay(at: Vector3, yaw: float) -> void:
	if multiplayer.is_server() and not is_laid:
		_unseen_for = 0.0
		_apply_laid.rpc(at, yaw, _who_is_here())


func _physics_process(delta: float) -> void:
	if not is_laid or is_empty or not multiplayer.is_server():
		return
	_look_in -= delta
	if _look_in > 0.0:
		return
	_look_in = LOOK_EVERY
	_unseen_for = 0.0 if _is_watched() else _unseen_for + LOOK_EVERY
	if _unseen_for >= EMPTY_AFTER:
		_apply_empty.rpc()


## Somebody is near it, or has it (or the place in the barn where the cloth will lie) before their eyes.
func _is_watched() -> bool:
	for player: Player in Graybox.players(get_tree()):
		for place: Vector3 in [global_position, PLACE] as Array[Vector3]:
			if player.is_asleep:
				continue
			var far: float = player.global_position.distance_to(place)
			if far <= HEARD_WITHIN and player.carrier == null and not _is_shut_in(player):
				return true
			var eyes: Transform3D = player.view_transform()
			var to: Vector3 = place + Vector3.UP * 0.3 - eyes.origin
			if far <= SEEN_WITHIN and (-eyes.basis.z).dot(to.normalized()) >= SEEN_AHEAD \
					and get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eyes.origin, eyes.origin + to, 1)).is_empty():
				return true
	return false


## A prisoner of the barn is always near: it is enough that they look away.
static func _is_shut_in(player: Player) -> bool:
	return player.has_meta(FarmCages.TAG_META) and player.global_position.distance_to(PLACE) <= HEARD_WITHIN * 2.0


## The names on the mugs: everybody who plays, dead or alive, and Arman.
func _who_is_here() -> Array[String]:
	var found: Array[int] = []
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var character: int = (node as Player).character
		if not found.has(character):
			found.append(character)
	found.sort()
	var keys: Array[String] = []
	for character: int in found:
		keys.append(PlayerRegistry.CHARACTERS[character])
	keys.append(ARMAN)
	return keys


func _on_used(player: Player) -> void:
	if not multiplayer.is_server() or not is_laid:
		return
	var texts: Array[String] = AGAIN if is_empty else TIED
	if is_empty and not is_read:
		is_read = true
		_apply_looked_at.rpc(player.get_multiplayer_authority(), not _is_hunted(player))
		read.emit(player)
		return
	player.show_message(texts[_looks % texts.size()])
	_looks += 1
	_apply_looked_at.rpc(player.get_multiplayer_authority(), false)


## With the farmer after them nobody's eyes are held.
func _is_hunted(player: Player) -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"monsters"):
		var hunter: Zorka = node as Zorka
		if hunter != null and hunter.is_hunting() and hunter.global_position.distance_to(player.global_position) < 30.0:
			return true
	return false


# ---- every peer --------------------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_laid(at: Vector3, yaw: float, keys: Array) -> void:
	is_laid = true
	is_empty = false
	names.assign(keys)
	position = at
	rotation.y = yaw
	_refresh()


## Wherever it fell: the cloth lies in the barn now.
@rpc("authority", "call_local", "reliable")
func _apply_empty() -> void:
	is_empty = true
	_looks = 0
	position = PLACE
	rotation.y = PLACE_YAW
	_refresh()


@rpc("authority", "call_local", "reliable")
func _apply_looked_at(by: int, holds_eyes: bool) -> void:
	WorldSfx.play_at(self, "enamel_clink" if is_empty else "body_cloth", global_position + Vector3.UP * 0.1, -7.0, 1.05)
	if holds_eyes and by == multiplayer.get_unique_id():
		_gaze.hold_own(names_at(), GAZE.x, GAZE.y)


## The middle of the row of mugs (the world).
func names_at() -> Vector3:
	return to_global(CRATE_AT + Vector3(0.0, CRATE.y + FarmThings.MUG.y / 2.0, 0.0))


func _refresh() -> void:
	visible = is_laid
	collision_layer = VehicleParts.LAYER if is_laid else 0
	_use.prompt_key = "FST_PROMPT_MUGS" if is_empty else "FST_PROMPT_SACK"
	_sheet.mesh = sheet(1.0 if is_empty else 0.0, 1.0)
	_rope.visible = not is_empty
	# The sack itself, or the crate with the mugs on it: over the empty cloth one walks.
	var touch: Vector3 = TOUCH if not is_empty else CRATE + Vector3(0.06, 0.16, 0.06)
	(_shape.shape as BoxShape3D).size = touch
	_shape.position = Vector3.UP * touch.y / 2.0 + (CRATE_AT if is_empty else Vector3.ZERO)
	if is_empty == (_left_behind != null):
		return
	if is_empty:
		_leave_behind()
	else:
		_left_behind.queue_free()
		_left_behind = null


## The blood, the marks on the floor, the crate and the mugs in a row.
func _leave_behind() -> void:
	_left_behind = Node3D.new()
	_left_behind.name = "LeftBehind"
	add_child(_left_behind)
	for index: int in POOLS.size():
		KillVfx.pool(_left_behind, POOLS[index][0] as Vector3, float(POOLS[index][1]), 0.0, 31 + index)
	for index: int in SMEARS:
		var smear: Decal = KillVfx.pool(_left_behind, DRAGGED_FROM + DRAGGED_BY * index, SMEAR.x, 0.0, 47 + index)
		smear.size = Vector3(SMEAR.x, smear.size.y, SMEAR.y)
		smear.rotation.y = atan2(DRAGGED_BY.x, DRAGGED_BY.z) + 0.12 * (index % 2)
		smear.albedo_mix = 0.8 - 0.16 * index
	var crate: MeshInstance3D = FarmThings.box(_left_behind, CRATE, CRATE_AT + Vector3.UP * CRATE.y / 2.0, CRATE_WOOD)
	crate.name = "Crate"
	for board: int in 4:
		FarmThings.box(_left_behind, Vector3(CRATE.x + 0.02, 0.1, 0.012), CRATE_AT + Vector3(0.0, 0.08 + 0.15 * board, CRATE.z / 2.0 + 0.004), CRATE_WOOD.lightened(0.06 * (board + 1)))
	for index: int in names.size():
		var mug: Node3D = FarmThings.mug(names[index], names[index] == ARMAN)
		mug.name = "Mug%d" % index
		mug.position = CRATE_AT + Vector3((index - (names.size() - 1) / 2.0) * MUG_GAP, CRATE.y, 0.05 + 0.02 * (index % 2))
		mug.rotation.y = 0.09 * (index % 3 - 1)
		_left_behind.add_child(mug)


# ---- the cloth ---------------------------------------------------------------------------------------------------

## The bundle as it is carried: the same cloth, tied.
static func bundle(cloth: Material) -> MeshInstance3D:
	var tied: MeshInstance3D = MeshInstance3D.new()
	tied.name = "Sack"
	tied.mesh = sheet(0.0, 1.0)
	tied.material_override = both_sides(cloth)
	tie(tied)
	return tied


## The rope round the bundle, a few straight pieces to each turn.
static func tie(tied: Node3D) -> Node3D:
	var rope: Node3D = Node3D.new()
	rope.name = "Rope"
	for section: int in ROPES:
		for half: float in [1.0, -1.0]:
			for rib: int in RIBS - 1:
				var from: Vector3 = _point(section, rib, half, 0.0) * 1.03
				var to: Vector3 = _point(section, rib + 1, half, 0.0) * 1.03
				var piece: MeshInstance3D = FarmThings.box(rope, Vector3(0.022, 0.022, from.distance_to(to) + 0.012), (from + to) / 2.0, ROPE)
				piece.basis = Basis.looking_at(to - from, Vector3.RIGHT)
	tied.add_child(rope)
	return rope


## Two halves of one cloth that meet at the top; `share` of the way each has slid down its side and lies on the floor.
static func sheet(share: float, side: float) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	var sections: int = THICK.size()
	for half: float in [1.0, -1.0]:
		# The near half goes first, the far one follows it.
		var gone: float = smoothstep(0.0, 0.85, share) if half == side else smoothstep(0.2, 1.0, share)
		for section: int in sections - 1:
			for rib: int in RIBS - 1:
				var corners: Array[Vector3] = [
					_point(section, rib, half, gone), _point(section + 1, rib, half, gone),
					_point(section + 1, rib + 1, half, gone), _point(section, rib + 1, half, gone),
				]
				var marks: Array[Vector2] = [
					Vector2(section, rib), Vector2(section + 1, rib), Vector2(section + 1, rib + 1), Vector2(section, rib + 1),
				]
				for corner: int in [0, 1, 2, 0, 2, 3] if half < 0.0 else [0, 2, 1, 0, 3, 2]:
					tool.set_uv(marks[corner] * Vector2(0.17, 0.16) + Vector2(0.0, 0.5 * (1.0 - half)))
					tool.add_vertex(corners[corner])
	# What it all lies on.
	for section: int in sections - 1 if share > 0.0 else 0:
		for corner: Vector2 in [Vector2(0, -1), Vector2(0, 1), Vector2(1, 1), Vector2(0, -1), Vector2(1, 1), Vector2(1, -1)] as Array[Vector2]:
			tool.set_uv(Vector2(section + corner.x, corner.y * 1.8) * Vector2(0.15, 0.16))
			tool.add_vertex(Vector3(lerpf(-HALF.x, HALF.x, (section + corner.x) / (sections - 1.0)), 0.008, corner.y * HALF.y * 0.9))
	tool.generate_normals()
	return tool.commit()


## A point of the cloth: `rib` 0 at the ground edge, the last one at the ridge where the halves are tied together.
static func _point(section: int, rib: int, half: float, gone: float) -> Vector3:
	var along: float = float(section) / (THICK.size() - 1)
	var x: float = lerpf(-HALF.x, HALF.x, along)
	var up: float = float(rib) / (RIBS - 1)
	var thick: float = THICK[section]
	var lump: float = sin(section * 2.7 + rib * 1.9 + half) * (0.006 if ROPES.has(section) else 0.018)
	if ROPES.has(section):
		thick *= 0.86
	var turn: float = up * PI / 2.0
	var tied: Vector3 = Vector3(x, sin(turn) * (HIGH * thick + lump), half * cos(turn) * (HALF.y * WIDE[section] + lump))
	# On the floor: out from under the things, in folds, wider at the ends where nothing holds it.
	var wave: float = absf(sin(section * 1.7 + rib * 2.3)) * FOLD * (0.4 + up)
	var out: Vector3 = Vector3(x * (1.0 + 0.1 * up), 0.006 + wave, half * (HALF.y * 0.86 + up * LIES * (0.86 + 0.14 * sin(section * 2.1 + half))))
	# It swings over on its way down, not through what is in it.
	return tied.lerp(out, gone) + Vector3(0.0, sin(gone * PI) * 0.16 * up, half * sin(gone * PI) * 0.1 * up)


# ---- checkpoints and late joiners --------------------------------------------------------------------------------

func get_state() -> Dictionary:
	return {"laid": is_laid, "empty": is_empty, "read": is_read, "at": [position.x, position.y, position.z], "yaw": rotation.y, "names": names}


func set_state(state: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	_looks = 0
	_unseen_for = 0.0
	_apply_state.rpc(checked(state))


## What a save says of it, as far as it can be true: a save is a file, and anybody can write into it. In saves of before
## 2026-12-29 the sack could be untied: `open` says so.
static func checked(state: Dictionary) -> Dictionary:
	var at: Array[float] = []
	var place: Variant = state.get("at")
	if place is Array and (place as Array).size() == 3:
		for part: Variant in place as Array:
			if _is_number(part):
				at.append(float(part))
	var yaw: Variant = state.get("yaw")
	var known: Array[String] = []
	var said: Variant = state.get("names")
	if said is Array:
		for key: Variant in said as Array:
			var is_known: bool = key is String and (PlayerRegistry.CHARACTERS.has(key as String) or key as String == ARMAN)
			if is_known and not known.has(key as String):
				known.append(key as String)
	return {
		"laid": str(state.get("laid", false)) == "true", "empty": str(state.get("empty", false)) == "true" or str(state.get("open", false)) == "true",
		"read": str(state.get("read", false)) == "true", "at": at if at.size() == 3 else [PLACE.x, PLACE.y, PLACE.z] as Array[float],
		"yaw": float(yaw) if _is_number(yaw) else PLACE_YAW, "names": known,
	}


static func _is_number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value))


@rpc("authority", "call_local", "reliable")
func _apply_state(state: Dictionary) -> void:
	var at: Array = state.get("at", [0.0, 0.0, 0.0]) as Array
	is_laid = str(state.get("laid", false)) == "true"
	is_empty = is_laid and str(state.get("empty", false)) == "true"
	is_read = is_empty and str(state.get("read", false)) == "true"
	if at.size() == 3:
		position = Vector3(float(at[0]), float(at[1]), float(at[2]))
	rotation.y = float(state.get("yaw", 0.0))
	if is_empty:
		position = PLACE
		rotation.y = PLACE_YAW
	names.clear()
	for key: Variant in state.get("names", []) as Array:
		names.append(str(key))
	if _left_behind != null:
		_left_behind.free()
		_left_behind = null
	_refresh()


func _send_state(peer: int) -> void:
	if multiplayer.is_server() and is_laid:
		_apply_state.rpc_id(peer, get_state())
