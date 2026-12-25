class_name PaperSight
extends RefCounted
## Test helper: does the ray of the use button hit a paper from these eyes?

const RAY_MASK: int = 5


static func sees(body: StaticBody3D, eyes: Vector3, reach: float) -> bool:
	var at: Vector3 = body.global_transform * Vector3(0.0, 0.05, 0.0)
	if eyes.distance_to(at) > reach:
		return false
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(eyes, at, RAY_MASK)
	ray.collide_with_areas = true
	return body.get_world_3d().direct_space_state.intersect_ray(ray).get("collider") == body
