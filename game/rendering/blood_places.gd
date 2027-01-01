class_name BloodPlaces
extends RefCounted
## Where the old blood lies (BloodMarks) and why. Level coordinates.


## The farm. Everything here has one cause: he brings them in through the yard, hangs them in the slaughterhouse and keeps
## the last of them below. In the house somebody tried to get away from him, on all fours.
static func farm() -> Array[BloodMarks.Mark]:
	var made: Array[BloodMarks.Mark] = []
	_house(made)
	_slaughterhouse(made)
	_yard(made)
	return made


## The station, in the coordinates of its model. Nobody speaks of it: a smear goes in under the toilet's door, a dark place on
## the road is where a truck hit something, and at the end of the broken bridge somebody has held on before.
static func station() -> Array[BloodMarks.Mark]:
	var made: Array[BloodMarks.Mark] = BloodMarks.trail([Vector3(1572.5, 10.2, -101.6), Vector3(1572.3, 10.2, -103.5)])
	made.append(BloodMarks.on_floor(BloodMarks.Kind.POOL, Vector3(1522.0, 11.5, -81.0), 60.0, 1.5))
	made.append_array(BloodMarks.trail([Vector3(1521.0, 11.5, -81.0), Vector3(1511.5, 11.5, -80.0)]))
	made.append(BloodMarks.on_floor(BloodMarks.Kind.SLIDE, Vector3(1503.1, 11.0, -2.9), 6.0, 1.1))
	made.append(BloodMarks.on_floor(BloodMarks.Kind.SLIDE, Vector3(1503.7, 11.0, -3.0), -9.0, 1.1))
	return made


## The steppe road: something heavy was dragged over it, off into the corn, again and again, the nearer the tree the fresher.
## `road`: the middle of it, from where they get on to the tree.
static func steppe(road: PackedVector3Array) -> Array[BloodMarks.Mark]:
	var made: Array[BloodMarks.Mark] = []
	var whole: float = PathWalker.length(road)
	for share: float in [0.16, 0.42, 0.62, 0.8, 0.93]:
		var at: Vector3 = PathWalker.point_at(road, whole * share) + Vector3.UP * 2.5
		var on: Vector3 = PathWalker.point_at(road, whole * share + 2.0) + Vector3.UP * 2.5 - at
		var over: Vector3 = on.cross(Vector3.UP).normalized()
		made.append_array(BloodMarks.trail([at - over * 2.4, at + on + over * 2.6]))
		made.append(BloodMarks.on_floor(BloodMarks.Kind.POOL, at - over * 2.2, share * 720.0, 1.3))
	return made


static func _house(made: Array[BloodMarks.Mark]) -> void:
	# In at the door, along the corridor, down through the hatch in the kitchen: who was pulled down there held on.
	made.append_array(BloodMarks.trail([Vector3(71.8, 1.4, -40.0), Vector3(66.9, 1.4, -40.2)]))
	made.append_array(BloodMarks.trail([Vector3(64.9, 1.4, -42.6), Vector3(63.4, 1.4, -44.2)]))
	made.append(BloodMarks.on_floor(BloodMarks.Kind.SLIDE, Vector3(64.05, 1.4, -44.75), -75.0))
	made.append(BloodMarks.on_floor(BloodMarks.Kind.SLIDE, Vector3(64.05, 1.4, -44.1), -100.0, 1.0))
	made.append(BloodMarks.on_wall(BloodMarks.Kind.HAND, Vector3(63.1, 1.25, -40.1), 180.0, 1.0, -12.0, true))
	# The bath, the big room, the stairs.
	made.append(BloodMarks.on_wall(BloodMarks.Kind.DRIPS, Vector3(49.6, 2.0, -40.0), 90.0, 1.4))
	made.append(BloodMarks.on_wall(BloodMarks.Kind.SPATTER, Vector3(67.0, 2.0, -52.5), -90.0, 1.3))
	made.append(BloodMarks.on_floor(BloodMarks.Kind.POOL, Vector3(69.9, 1.4, -52.0), 20.0))
	made.append(BloodMarks.on_wall(BloodMarks.Kind.SLIDE, Vector3(49.6, 2.0, -54.0), 90.0, 1.1, 8.0))
	made.append(BloodMarks.on_wall(BloodMarks.Kind.SLIDE, Vector3(49.6, 2.1, -53.4), 90.0, 1.1, -6.0, true))
	# Upstairs: out of the bedroom by the feet. In the nursery the hands are small.
	made.append_array(BloodMarks.trail([Vector3(62.5, 4.4, -40.1), Vector3(56.0, 4.4, -40.0)]))
	# Somebody small goes along the corridor with a hand on the wall, higher and higher, and the last one is on the ceiling.
	var high: Array[float] = [4.6, 4.75, 5.05, 5.5, 6.0]
	for index: int in high.size():
		made.append(BloodMarks.on_wall(BloodMarks.Kind.HAND, Vector3(63.1 - index * 0.7, high[index], -40.0), 180.0, 0.8, 14.0 * index, index % 2 == 1))
	made.append(BloodMarks.on_ceiling(BloodMarks.Kind.HAND, Vector3(59.6, 5.0, -39.6), 90.0, 0.8))
	made.append(BloodMarks.on_wall(BloodMarks.Kind.SPATTER, Vector3(60.0, 5.0, -40.1), 0.0, 1.2))
	for index: int in 4:
		made.append(BloodMarks.on_wall(BloodMarks.Kind.HAND, Vector3(62.2 + index * 0.55, 4.35 + 0.1 * (index % 2), -35.5), 180.0, 0.55, 10.0 - index * 9.0, index % 2 == 1))


static func _slaughterhouse(made: Array[BloodMarks.Mark]) -> void:
	# From the yard door to the way down.
	made.append_array(BloodMarks.trail([Vector3(84.5, 1.2, -87.0), Vector3(85.5, 1.2, -91.0), Vector3(88.3, 1.2, -93.6)]))
	made.append(BloodMarks.on_floor(BloodMarks.Kind.POOL, Vector3(82.0, 1.2, -92.0), 75.0, 1.7))
	made.append(BloodMarks.on_floor(BloodMarks.Kind.POOL, Vector3(86.6, 1.2, -93.4), 160.0, 1.2))
	for index: int in 3:
		made.append(BloodMarks.on_wall(BloodMarks.Kind.SPATTER, Vector3(81.0 + index * 3.4, 1.7 + index * 0.3, -92.0), 0.0, 1.2 + index * 0.25, index * 40.0))
		made.append(BloodMarks.on_wall(BloodMarks.Kind.DRIPS, Vector3(82.6 + index * 3.4, 1.8, -92.0), 0.0, 1.3))
	# Below: they held on to the walls behind their bars.
	made.append(BloodMarks.on_wall(BloodMarks.Kind.SLIDE, Vector3(92.4, -1.5, -86.2), -90.0, 1.1, 6.0))
	made.append(BloodMarks.on_wall(BloodMarks.Kind.SLIDE, Vector3(92.4, -1.4, -88.6), -90.0, 1.1, -8.0, true))
	made.append(BloodMarks.on_wall(BloodMarks.Kind.SLIDE, Vector3(79.6, -1.5, -92.6), 90.0, 1.1, 4.0))
	made.append(BloodMarks.on_wall(BloodMarks.Kind.HAND, Vector3(79.6, -1.7, -95.0), 90.0, 1.0, 20.0))
	made.append(BloodMarks.on_floor(BloodMarks.Kind.POOL, Vector3(83.9, -1.6, -90.8), 40.0, 1.5))


static func _yard(made: Array[BloodMarks.Mark]) -> void:
	# From the back of the pickup, out at the back door, over the yard to the slaughterhouse.
	made.append_array(BloodMarks.trail([Vector3(91.2, 1.2, -69.9), Vector3(89.2, 1.2, -69.7)]))
	made.append_array(BloodMarks.trail([Vector3(87.0, 1.2, -70.2), Vector3(84.6, 1.4, -76.0), Vector3(84.4, 1.4, -84.0)]))
	made.append(BloodMarks.on_wall(BloodMarks.Kind.SLIDE, Vector3(90.0, 1.5, -71.4), 90.0, 1.1, 12.0))
	# The hangar: in at the gate, as far as the pit.
	made.append_array(BloodMarks.trail([Vector3(99.5, 1.2, -14.6), Vector3(106.0, 1.2, -13.6), Vector3(112.3, 1.2, -13.0)]))
	made.append(BloodMarks.on_floor(BloodMarks.Kind.POOL, Vector3(119.5, 1.2, -19.0), 200.0, 1.6))
	made.append(BloodMarks.on_wall(BloodMarks.Kind.SPATTER, Vector3(123.0, 1.8, -28.5), 0.0, 1.8))
	# The cowshed of the heads.
	made.append(BloodMarks.on_floor(BloodMarks.Kind.POOL, Vector3(38.0, 1.2, -22.5), 10.0, 1.6))
	made.append_array(BloodMarks.trail([Vector3(38.2, 1.2, -19.0), Vector3(37.6, 1.2, -13.5)]))
