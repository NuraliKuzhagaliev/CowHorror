class_name ZoneRoute
extends RefCounted
## Patrol and backstage points of one monster, filtered by the zones it may use right now.
## A point is a Marker3D in the monster's group with the metadata "zone" (docs/chapters/ch4_mechanics.md section 5).


## The points of the group inside the allowed zones; an empty zone list allows every point.
static func points(tree: SceneTree, group: StringName, zones: Array[StringName]) -> Array[Node3D]:
	var found: Array[Node3D] = []
	for node: Node in tree.get_nodes_in_group(group):
		var point: Node3D = node as Node3D
		if zones.is_empty() or zones.has(StringName(point.get_meta(&"zone", &""))):
			found.append(point)
	return found


static func nearest(candidates: Array[Node3D], to: Vector3, fallback: Vector3) -> Vector3:
	var best: Vector3 = fallback
	var best_gap: float = INF
	for point: Node3D in candidates:
		var gap: float = point.global_position.distance_to(to)
		if gap < best_gap:
			best_gap = gap
			best = point.global_position
	return best


## The point whose nearest player is the farthest away.
static func farthest_from_players(tree: SceneTree, candidates: Array[Node3D], fallback: Vector3) -> Vector3:
	var best: Vector3 = fallback
	var best_gap: float = -1.0
	for point: Node3D in candidates:
		var gap: float = INF
		for node: Node in tree.get_nodes_in_group(&"players"):
			gap = minf(gap, point.global_position.distance_to((node as Node3D).global_position))
		if gap > best_gap:
			best_gap = gap
			best = point.global_position
	return best


## A backstage point no player can see, as far from them as possible (the cow's own rule, with our group).
static func hidden_point(monster: Node3D, group: StringName, fallback: Vector3) -> Vector3:
	var tree: SceneTree = monster.get_tree()
	var best: Vector3 = fallback
	var best_score: float = -INF
	for node: Node in tree.get_nodes_in_group(group):
		var spot: Vector3 = (node as Node3D).global_position
		var nearest_player: float = INF
		var seen: bool = false
		for body: Node in tree.get_nodes_in_group(&"players"):
			var player: Node3D = body as Node3D
			nearest_player = minf(nearest_player, spot.distance_to(player.global_position))
			var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
				spot + Vector3.UP * 1.4, player.global_position + Vector3.UP * 1.2, 1
			)
			if monster.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
				seen = true
		var score: float = nearest_player - (1000.0 if seen else 0.0)
		if score > best_score:
			best_score = score
			best = spot
	return best
