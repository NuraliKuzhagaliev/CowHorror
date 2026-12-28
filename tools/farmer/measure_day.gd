extends Node3D
## How long a round of the farmer's day takes when he walks all of it, for one player, and what one sees of it from where.
## Not shipped. godot --headless --path . res://tools/farmer/measure_day.tscn

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const LIMIT: float = 420.0
const EYES: Dictionary[String, Vector3] = {
	"window upstairs, east": Vector3(70.9, 5.2, -50.6), "hayloft": Vector3(15.0, 5.0, -35.0), "garage back door": Vector3(88.6, 1.6, -69.6),
}


func _ready() -> void:
	add_child(NoiseSystem.new())
	add_child(DeathDirector.new())
	var level: Node3D = LEVEL.instantiate() as Node3D
	add_child(level)
	(level.get(&"story") as Node).set_physics_process(false)
	var player: Player = PLAYER.instantiate() as Player
	add_child(player)
	player.global_position = Vector3(76.0, 0.1, 20.0)
	for i: int in 5:
		await get_tree().physics_frame
	var hunters: FarmHunters = level.get(&"hunters") as FarmHunters
	var farmer: FarmsteadFarmer = hunters.farmer
	hunters.wake_farmer(FarmHunters.REST_AT)
	farmer.keep_day(true)
	farmer.work_begun.connect(func(job: FarmerDay.Job) -> void: print("%6.1f s  %s" % [farmer._clock, FarmerDay.Job.find_key(job)]))
	Engine.time_scale = 4.0
	Engine.physics_ticks_per_second = 240
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var seen: Dictionary[String, int] = {}
	var ticks: int = 0
	while farmer._clock < LIMIT and farmer.day.rounds < 1:
		await get_tree().physics_frame
		farmer.day.strolls = false
		ticks += 1
		for from: String in EYES:
			var face: Vector3 = farmer.to_global(farmer.rig().face())
			if space.intersect_ray(PhysicsRayQueryParameters3D.create(EYES[from], face, 1)).is_empty():
				seen[from] = seen.get(from, 0) + 1
	for from: String in EYES:
		print("%s: in sight %d %% of the round" % [from, roundi(100.0 * seen.get(from, 0) / ticks)])
	get_tree().quit()
