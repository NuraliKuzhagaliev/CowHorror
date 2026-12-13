class_name HandFlares
extends RefCounted
## How the monsters meet a burning hand flare (docs/GDD.md 9.2 and 9.3 [SHOULD], MECHANICS_AUDIT MA-32):
## the cow keeps 3 m away from it, the farmer is drawn to its light. Pure helpers over the group
## `WorldItem.BURNING_GROUP`; the monsters call them from their brain.

## The cow will not come closer than this to a burning flare.
const COW_KEEP_AWAY: float = 3.0
## The farmer notices a flare burning this near (its light, not its noise).
const FARMER_DRAW_RANGE: float = 35.0


## The nearest burning flare to `from` within `within` metres (horizontal), or null.
static func nearest(tree: SceneTree, from: Vector3, within: float) -> WorldItem:
	var best: WorldItem
	var best_gap: float = within
	for node: Node in tree.get_nodes_in_group(WorldItem.BURNING_GROUP):
		var flare: WorldItem = node as WorldItem
		if flare == null or not flare.is_burning():
			continue
		var gap: float = Vector2(flare.global_position.x - from.x, flare.global_position.z - from.z).length()
		if gap <= best_gap:
			best_gap = gap
			best = flare
	return best


## A horizontal velocity that keeps the cow out of the circle: the part of `velocity` towards the flare
## is removed, and inside the circle she is pushed straight out at `speed`.
static func repelled_velocity(velocity: Vector3, at: Vector3, flare_at: Vector3, speed: float) -> Vector3:
	var away: Vector3 = Vector3(at.x - flare_at.x, 0.0, at.z - flare_at.z)
	var gap: float = away.length()
	if gap >= COW_KEEP_AWAY:
		return velocity
	var out: Vector3 = away.normalized() if gap > 0.01 else Vector3.BACK
	var result: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	var towards: float = result.dot(-out)
	if towards > 0.0:
		result += out * towards
	if gap < COW_KEEP_AWAY - 0.3:
		result = out * speed
	return Vector3(result.x, velocity.y, result.z)
