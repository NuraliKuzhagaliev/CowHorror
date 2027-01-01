class_name MenuPlace
extends RefCounted
## Which picture stands behind the main menu: where the team stopped last time. Nobody has played, or the save cannot be
## read: the evening has not begun yet.

enum Place { SUNSET, NIGHT, TREE, FARM, LOBBY }

const FOLDER: String = "res://assets/menu/%s.png"
## The checkpoints of chapter 1 after Arman was lost behind the tree. Before them it is night by the river.
const AFTER_THE_TREE: Array[String] = ["cp1_4", "cp1_5", "cp1_6"]

const NAMES: Dictionary[Place, String] = {
	Place.SUNSET: "sunset", Place.NIGHT: "night", Place.TREE: "tree", Place.FARM: "farm", Place.LOBBY: "lobby",
}
## The camcorder lies in the light of the place.
const CAMERAS: Dictionary[Place, String] = {
	Place.SUNSET: "camera_sunset", Place.NIGHT: "camera_night", Place.TREE: "camera_tree", Place.FARM: "camera_farm", Place.LOBBY: "camera_sunset",
}
## The first row of the picture that moves (`LIVES` in tools/menu/cut_menu_pictures.py).
const LIVES_FROM: Dictionary[Place, int] = {
	Place.SUNSET: 120, Place.NIGHT: 50, Place.TREE: 12, Place.FARM: 110, Place.LOBBY: 120,
}
const SOUNDS: Dictionary[Place, String] = {
	Place.SUNSET: "amb_dusk_river", Place.NIGHT: "amb_insects_night", Place.TREE: "amb_night_field", Place.FARM: "amb_night_field", Place.LOBBY: "amb_dusk_river",
}


static func picture(place: Place) -> Texture2D:
	return load(FOLDER % NAMES[place]) as Texture2D


static func life(place: Place) -> Texture2D:
	return load(FOLDER % (NAMES[place] + "_life")) as Texture2D


static func camera(place: Place) -> Texture2D:
	return load(FOLDER % CAMERAS[place]) as Texture2D


static func is_cracked(place: Place) -> bool:
	return place in [Place.TREE, Place.FARM]


## The picture for the save in this file.
static func of_the_save(path: String = SaveData.PATH) -> Place:
	if not SaveData.exists(path) or SaveData.is_old_version(path):
		return Place.SUNSET
	var loaded: Dictionary = SaveData.load_save(path)
	return of(loaded["save"] as Dictionary) if bool(loaded["ok"]) else Place.SUNSET


static func of(save: Dictionary) -> Place:
	if CheckpointHistory.chapter_of(save) >= 2:
		return Place.FARM
	return Place.TREE if AFTER_THE_TREE.has(str(save.get("checkpoint_id", ""))) else Place.NIGHT
