class_name YardGate
extends RammedGate
## The main gate of the farm (the map of 2026-12-25): two tall leaves of wrought iron under a chain. There is no lock and
## no key: the truck rams it, the first hit bends the leaves, the second tears the chain. The way in for people on foot
## stays the gap in the fence.

const HITS: int = 2
const RAM_SPEED: float = 2.5
const RAM_DAMAGE: float = 5.0
const SIZE: Vector3 = Vector3(0.16, 4.4, 6.0)
const NOISE: float = 60.0
const CRASH_REACH: float = 160.0


static func create(level: Node3D, farm: Node3D) -> YardGate:
	var gate: YardGate = YardGate.new()
	gate.name = "Gate"
	gate.min_speed = RAM_SPEED
	gate.damage = RAM_DAMAGE
	gate.hits_needed = HITS
	gate.noise = NOISE
	# Off the farm: the truck never catches a leaf.
	gate._ways = [-1.0, 1.0]
	gate.position = SteppeKit.marker(farm, "marker_main_gate_ram")
	gate._build(farm, "main_gate_leaf", "main_gate_chain", SIZE)
	level.add_child(gate)
	return gate


func _crash() -> void:
	AiSfx.play_at(self, "gate_burst" if is_broken else "gate_ram", global_position + Vector3.UP * 2.0, 6.0, CRASH_REACH)
