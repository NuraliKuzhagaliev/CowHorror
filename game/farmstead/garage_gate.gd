class_name GarageGate
extends RammedGate
## The gate of the garage, chained from outside (docs/story/SCRIPT_2026-12-22.md, "The engine and the gates"): the truck
## rams it three times.

const HITS: int = 3
## There are only two or three metres to pick up speed in.
const RAM_SPEED: float = 1.6
const RAM_DAMAGE: float = 5.0
const SIZE: Vector3 = Vector3(0.16, 2.7, 5.0)


static func create(level: Node3D, farm: Node3D) -> GarageGate:
	var gate: GarageGate = GarageGate.new()
	gate.name = "GarageGate"
	gate.min_speed = RAM_SPEED
	gate.damage = RAM_DAMAGE
	gate.hits_needed = HITS
	gate.position = SteppeKit.marker(farm, "marker_gate_ram_center")
	gate._build(farm, "gate_leaf", "farm_garage_gate_chain", SIZE)
	level.add_child(gate)
	return gate
