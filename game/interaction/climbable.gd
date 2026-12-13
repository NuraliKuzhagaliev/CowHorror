class_name Climbable
extends StaticBody3D
## A marked ledge: looking at it shows "[E] Climb" (docs/MOVEMENT_CONTROLS.md section 2).

const MAX_HEIGHT: float = 1.25

## With a boost from this spot, higher ledges can be climbed.
@export var boost: BoostSpot
## The top is searched for in front of the player, as far as the E ray reaches.
const SEARCH_STEP: float = 0.1
const SEARCH_LIMIT: float = 2.6
## How far past the edge to land.
const LANDING_INSET: float = 0.3


func _ready() -> void:
	var interactable: Interactable = get_node(^"Interactable") as Interactable
	# The climber moves their own body; a client must not ask the host to move a copy of it.
	interactable.is_local = true
	interactable.interacted.connect(_on_interacted)


func _on_interacted(player: Player) -> void:
	var forward: Vector3 = -player.global_basis.z
	var distance: float = SEARCH_STEP
	var reach: float = MAX_HEIGHT + (BoostSpot.EXTRA_HEIGHT if boost != null and boost.is_active else 0.0)
	while distance <= SEARCH_LIMIT:
		var edge: Variant = _top_at(player.global_position + forward * distance, player.global_position.y, reach)
		if edge != null:
			var inside: Variant = _top_at((edge as Vector3) + forward * LANDING_INSET, player.global_position.y, reach)
			var target: Vector3 = edge if inside == null else inside
			if player.fits_at(target):
				player.climb_to(target)
			return
		distance += SEARCH_STEP


## The point on top of this ledge above or below the given spot, or null.
func _top_at(spot: Vector3, feet_height: float, reach: float) -> Variant:
	var from: Vector3 = Vector3(spot.x, feet_height + reach + 0.5, spot.z)
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		from, Vector3(spot.x, feet_height + 0.1, spot.z), 1
	)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or hit["collider"] != self:
		return null
	var top: Vector3 = hit["position"]
	return top if top.y - feet_height <= reach else null
