class_name RiderSheets
extends Resource
## Where each picture of the four friends lies in their sheet (assets/menu/rider_<n>.png) and in the lobby's picture: first
## rolling up, then one standing, then waving. Written by tools/menu/cut_menu_pictures.py.

const PATH: String = "res://assets/menu/riders.tres"
const SHEET: String = "res://assets/menu/rider_%d.png"

@export var rolls: Array[int] = []
@export var regions_0: Array[Rect2i] = []
@export var regions_1: Array[Rect2i] = []
@export var regions_2: Array[Rect2i] = []
@export var regions_3: Array[Rect2i] = []
@export var places_0: Array[Vector2i] = []
@export var places_1: Array[Vector2i] = []
@export var places_2: Array[Vector2i] = []
@export var places_3: Array[Vector2i] = []


func regions(hero: int) -> Array[Rect2i]:
	return [regions_0, regions_1, regions_2, regions_3][hero]


func places(hero: int) -> Array[Vector2i]:
	return [places_0, places_1, places_2, places_3][hero]


func waves(hero: int) -> int:
	return regions(hero).size() - rolls[hero] - 1


## The middle of the upper edge of a friend who stands there, in the picture.
func head(hero: int) -> Vector2:
	var standing: int = rolls[hero]
	return Vector2(places(hero)[standing]) + Vector2(regions(hero)[standing].size.x * 0.5, 0.0)
