class_name RoomPlans
extends RefCounted
## Where the rooms of the artist's maps are (RoomLight). The numbers are the inner faces of the walls, measured with rays
## (tools/maps/light_views.gd, `walls=`), and a finger more. A building with a slanting roof is two or three boxes of one
## name, one on the other: together they are one room. The first that fits is taken, so what lies inside another stands first.

const FARM: Array[Array] = [
	# Name, from (x, y, z), to (x, y, z), share of the light of the open air, dust, cold.
	["cellar", Vector3(47.1, -3.0, -57.9), Vector3(71.95, 0.42, -32.05), 0.11, 0.6, true],
	["house_ground", Vector3(47.05, 0.42, -57.95), Vector3(71.95, 3.44, -32.05), 0.16, 0.6, false],
	["house_up", Vector3(47.05, 3.44, -57.95), Vector3(71.95, 6.34, -32.05), 0.18, 0.7, false],
	["barn", Vector3(9.0, -0.1, -72.5), Vector3(23.0, 3.1, -63.5), 0.18, 0.9, false],
	["barn", Vector3(9.0, 3.1, -71.3), Vector3(23.0, 4.2, -64.7), 0.18, 0.9, false],
	["barn", Vector3(9.0, 4.2, -69.5), Vector3(23.0, 5.2, -66.5), 0.18, 0.9, false],
	["hayloft", Vector3(10.0, -0.1, -34.5), Vector3(24.2, 4.6, -25.5), 0.24, 1.0, false],
	["cowshed", Vector3(32.1, -0.1, -37.98), Vector3(43.9, 3.4, -4.1), 0.18, 0.8, false],
	["cowshed_loft", Vector3(34.2, 3.4, -37.98), Vector3(41.8, 5.4, -4.1), 0.12, 1.0, false],
	["garage", Vector3(89.0, -0.1, -72.9), Vector3(98.98, 3.35, -66.52), 0.15, 0.6, false],
	["hangar", Vector3(99.9, -0.1, -29.9), Vector3(134.0, 3.6, -6.1), 0.28, 0.8, false],
	["hangar", Vector3(99.9, 3.6, -28.8), Vector3(134.0, 7.0, -7.2), 0.28, 0.8, false],
	["hangar", Vector3(99.9, 7.0, -25.6), Vector3(134.0, 10.5, -10.4), 0.28, 0.8, false],
	["slaughterhouse", Vector3(80.05, -0.1, -96.9), Vector3(91.95, 3.9, -88.0), 0.15, 0.3, true],
	["shelter_hut", Vector3(76.95, -0.6, -78.4), Vector3(79.05, 2.32, -71.95), 0.2, 0.5, false],
	["underground", Vector3(-5.0, -9.0, -115.0), Vector3(145.0, -0.6, 6.0), 0.13, 0.5, true],
]
## In the coordinates of the model, which lies turned in the world (RiversideKit).
const STATION: Array[Array] = [
	["toilet", Vector3(1570.95, 9.1, -107.28), Vector3(1573.92, 12.6, -104.45), 0.1, 0.15, false],
	["shop", Vector3(1570.95, 9.1, -107.28), Vector3(1584.7, 12.6, -97.8), 1.0, 0.15, false],
]


static func farm() -> Array[RoomLight.Room]:
	var made: Array[RoomLight.Room] = []
	for plan: Array in FARM:
		made.append(_room(plan))
	return made


static func station() -> Array[RoomLight.Room]:
	var made: Array[RoomLight.Room] = []
	for plan: Array in STATION:
		var room: RoomLight.Room = _room(plan)
		var middle: Vector3 = RiversideKit.to_world(room.box.get_center())
		room.box.position = middle - room.box.size * 0.5
		room.yaw = -RiversideKit.TURN
		made.append(room)
	return made


static func _room(plan: Array) -> RoomLight.Room:
	var from: Vector3 = plan[1]
	var to: Vector3 = plan[2]
	return RoomLight.Room.new(plan[0], AABB(from, to - from), plan[3], plan[4], plan[5])
