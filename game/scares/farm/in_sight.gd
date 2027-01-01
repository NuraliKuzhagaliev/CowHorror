class_name InSight
extends RefCounted
## Who sees what on the farm: the host asks before something comes that nobody may see come.

## So near to the middle of the view (cosine).
const AHEAD: float = 0.62


## Whether this player has the point before their eyes, with nothing between.
static func sees(player: Player, at: Vector3, within: float, ahead: float = AHEAD) -> bool:
	var eyes: Transform3D = player.view_transform()
	var to: Vector3 = at - eyes.origin
	if player.is_dead or player.is_asleep or to.length() > within or (-eyes.basis.z).dot(to.normalized()) < ahead:
		return false
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(eyes.origin, at + Vector3.UP * 0.12, 1)
	return player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
