class_name TapeSampler
extends RefCounted
## Looks at the world for one sample of a recording (docs/story/NEW_MECHANICS.md M3): which `Filmable`s are in frame,
## how visible and how lit they are. Host only; the maths is `ClipScorer`.

const FLASHLIGHT_RANGE: float = 18.0
const FLASHLIGHT_HALF_ANGLE: float = 30.0
const HEADLIGHT_RANGE: float = 35.0
const HEADLIGHT_HALF_ANGLE: float = 40.0
const FLARE_RANGE: float = 8.0
const HEADLIGHT_GROUP: StringName = &"headlights"
const WORLD_MASK: int = 1
## A ray that ends this close to the subject's point is not blocked by the subject itself.
const SELF_HIT_SLACK: float = 0.7
## Rays go to these heights of the subject (top, middle, bottom).
const RAY_HEIGHTS: Array[float] = [0.9, 0.5, 0.1]


## `view` is the camera's transform; `ctx` carries: hfov (deg), zoom, night (bool), phone (bool), omega (deg/s),
## walking, vehicle, exclude (Array[RID] of the holder's bodies), now (host clock in seconds).
## Returns category -> {"q": float 0..1, "action": bool, "lit": bool, "angle": float}, the best subject of each category in frame.
static func sample(tree: SceneTree, view: Transform3D, ctx: Dictionary) -> Dictionary[int, Dictionary]:
	var found: Dictionary[int, Dictionary] = {}
	var forward: Vector3 = -view.basis.z
	for node: Node in tree.get_nodes_in_group(Filmable.GROUP):
		var subject: Filmable = node as Filmable
		if subject == null or not subject.active or not subject.is_inside_tree():
			continue
		var centre: Vector3 = subject.global_position + Vector3.UP * subject.height * 0.5
		var offset: Vector3 = centre - view.origin
		var distance: float = offset.length()
		if distance > ClipScorer.MAX_DISTANCE or distance < 0.3:
			continue
		var angle: float = rad_to_deg(forward.angle_to(offset))
		var field: float = float(ctx["hfov"])
		if not ClipScorer.in_frame(angle, field):
			continue
		var now: float = float(ctx.get("now", Time.get_ticks_msec() / 1000.0))
		var lit: bool = is_lit(tree, centre)
		var q: float = ClipScorer.sample_quality({
			"distance": distance, "angle": angle, "hfov": field, "height": subject.height,
			"clear_rays": clear_rays(subject, view.origin, ctx.get("exclude", []) as Array),
			"lit": lit, "night": bool(ctx["night"]), "omega": float(ctx["omega"]),
			"zoom": float(ctx["zoom"]), "walking": bool(ctx["walking"]), "vehicle": bool(ctx["vehicle"]),
			"phone": bool(ctx["phone"]),
		})
		var category: int = subject.category
		var entry: Dictionary = found.get(category, {"q": -1.0, "action": false, "lit": true, "angle": 180.0})
		if q > float(entry["q"]):
			entry["q"] = q
			entry["lit"] = lit
			entry["angle"] = angle
		entry["action"] = bool(entry["action"]) or (q > 0.0 and subject.in_action(now))
		found[category] = entry
	return found


## How many of the three rays from the camera to the subject reach it.
static func clear_rays(subject: Filmable, from: Vector3, exclude: Array) -> int:
	var space: PhysicsDirectSpaceState3D = subject.get_world_3d().direct_space_state
	var clear: int = 0
	var skip: Array[RID] = []
	for rid: Variant in exclude:
		if rid is RID:
			skip.append(rid as RID)
	var own: CollisionObject3D = _body_of(subject)
	if own != null:
		skip.append(own.get_rid())
	for fraction: float in RAY_HEIGHTS:
		var point: Vector3 = subject.global_position + Vector3.UP * subject.height * fraction
		var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, point, WORLD_MASK)
		ray.exclude = skip
		var hit: Dictionary = space.intersect_ray(ray)
		if hit.is_empty() or (hit["position"] as Vector3).distance_to(point) < SELF_HIT_SLACK:
			clear += 1
	return clear


## Lit by a lit area, a flashlight, a headlight or a burning hand flare.
static func is_lit(tree: SceneTree, point: Vector3) -> bool:
	for node: Node in tree.get_nodes_in_group(LitArea.GROUP):
		if (node as LitArea).contains(point):
			return true
	for node: Node in tree.get_nodes_in_group(&"players"):
		var player: Player = node as Player
		var lamp: SpotLight3D = player.get_node_or_null(^"%Flashlight") as SpotLight3D if player != null else null
		if lamp != null and in_cone(lamp, point, FLASHLIGHT_RANGE, FLASHLIGHT_HALF_ANGLE):
			return true
	for node: Node in tree.get_nodes_in_group(HEADLIGHT_GROUP):
		var headlight: Light3D = node as Light3D
		if headlight != null and in_cone(headlight, point, HEADLIGHT_RANGE, HEADLIGHT_HALF_ANGLE):
			return true
	for node: Node in tree.get_nodes_in_group(WorldItem.BURNING_GROUP):
		if node is Node3D and (node as Node3D).global_position.distance_to(point) <= FLARE_RANGE:
			return true
	return false


static func in_cone(lamp: Light3D, point: Vector3, reach: float, half_angle: float) -> bool:
	if not lamp.is_visible_in_tree():
		return false
	var offset: Vector3 = point - lamp.global_position
	if offset.length() > reach:
		return false
	return rad_to_deg((-lamp.global_basis.z).angle_to(offset)) <= half_angle


static func _body_of(node: Node) -> CollisionObject3D:
	var current: Node = node
	while current != null:
		if current is CollisionObject3D:
			return current as CollisionObject3D
		current = current.get_parent()
	return null
