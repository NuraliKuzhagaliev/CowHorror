extends "res://tools/qa/real_window.gd"
## Arman in the basement as he is seen by whoever wakes in each of the four cages, and from before the door of each: a
## picture of both and whether the game counts it as seeing him.
## (No node above the level may have "cage" in its name: ArmanRemains looks through whatever has.)
## godot --path . --resolution 1280x720 res://tools/qa/arman_cages.tscn -- OUT_FOLDER levels=14 quality=0

## Out of the cage, before its door.
const OUTSIDE: Vector3 = Vector3(0.5, 0.0, 1.0)


func _look_at_level(level: int, called: String) -> void:
	await _load_level(level)
	var farm: Node3D = _main.get_node(^"Screen/SubViewport/Level") as Node3D
	(farm.get(&"story") as Node).set_physics_process(false)
	var cages: FarmCages = farm.get(&"cages") as FarmCages
	var arman: ArmanRemains = farm.get(&"arman") as ArmanRemains
	arman.set_physics_process(false)
	var player: Player = get_tree().get_first_node_in_group(&"players") as Player
	for index: int in FarmCages.BASEMENT_COUNT:
		var cage: int = FarmCages.COUNT + index
		for place: Array in [["in", cages.bed(cage)], ["out", cages.door_at(cage) + OUTSIDE]]:
			# As the farmer lays them there: a respawn would help them out of the cage.
			player.put_down(place[1] as Vector3 + Vector3.UP * 0.1, 0.0)
			await _wait(0.8)
			var eyes: Transform3D = player.view_transform()
			var to: Vector3 = arman.body.bone_position(&"chest") - eyes.origin
			player.turn_view(wrapf(PathWalker.yaw_of(to) - PathWalker.yaw_of(-eyes.basis.z), -PI, PI), atan2(to.y, Vector2(to.x, to.z).length()) - player.get_pitch())
			await _wait(0.6)
			print("CAGE %d %s far %.1f in sight %s looks %s at %s" % [index + 1, place[0], player.global_position.distance_to(arman.global_position),
				arman._is_in_sight(player), arman._looks_at_him(player), player.global_position.snappedf(0.01)])
			await _shoot("arman_%d_%s_%s" % [index + 1, place[0], called])
