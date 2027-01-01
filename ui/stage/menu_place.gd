class_name MenuPlace
extends RefCounted
## Which picture stands behind the main menu: where the team stopped last time. Nobody has played, or the save cannot be
## read: a wet road at the edge of the corn, and what is left of somebody who came by here. It is night in every one of them.

enum Place { ROAD, NIGHT, TREE, FARM, LOBBY }

const FOLDER: String = "res://assets/menu/%s.png"
## The checkpoints of chapter 1 after Arman was lost behind the tree. Before them it is night by the river.
const AFTER_THE_TREE: Array[String] = ["cp1_4", "cp1_5", "cp1_6"]

const NAMES: Dictionary[Place, String] = {
	Place.ROAD: "road", Place.NIGHT: "night", Place.TREE: "tree", Place.FARM: "farm", Place.LOBBY: "lobby",
}
## The camcorder lies in the light of the place.
const CAMERAS: Dictionary[Place, String] = {
	Place.ROAD: "camera_road", Place.NIGHT: "camera_night", Place.TREE: "camera_tree", Place.FARM: "camera_farm", Place.LOBBY: "camera_lobby",
}
## The first row of the picture that moves (`LIVES` in tools/menu/cut_menu_pictures.py).
const LIVES_FROM: Dictionary[Place, int] = {
	Place.ROAD: 40, Place.NIGHT: 50, Place.TREE: 0, Place.FARM: 0, Place.LOBBY: 120,
}
const SOUNDS: Dictionary[Place, String] = {
	Place.ROAD: "amb_night_field", Place.NIGHT: "amb_insects_night", Place.TREE: "amb_night_field", Place.FARM: "amb_night_field", Place.LOBBY: "amb_insects_night",
}


static func picture(place: Place) -> Texture2D:
	return load(FOLDER % NAMES[place]) as Texture2D


static func life(place: Place) -> Texture2D:
	return load(FOLDER % (NAMES[place] + "_life")) as Texture2D


static func camera(place: Place) -> Texture2D:
	return load(FOLDER % CAMERAS[place]) as Texture2D


## The same with its light gone out.
static func dark(place: Place) -> Texture2D:
	return load(FOLDER % (NAMES[place] + "_dark")) as Texture2D


## Whoever stands there, `LIFE_WIDTH` wide and as high as the picture, clear but for them.
static func figure(place: Place, is_near: bool) -> Texture2D:
	return load(FOLDER % (NAMES[place] + ("_near" if is_near else "_far"))) as Texture2D


## The blood that lies on the glass of the camcorder, under the words.
static func glass(place: Place) -> Texture2D:
	return load(FOLDER % ("glass_lobby" if place == Place.LOBBY else "glass")) as Texture2D


## Where friends meet his camera is still whole.
static func is_cracked(place: Place) -> bool:
	return place != Place.LOBBY


## The picture for the save in this file.
static func of_the_save(path: String = SaveData.PATH) -> Place:
	if not SaveData.exists(path) or SaveData.is_old_version(path):
		return Place.ROAD
	var loaded: Dictionary = SaveData.load_save(path)
	return of(loaded["save"] as Dictionary) if bool(loaded["ok"]) else Place.ROAD


static func of(save: Dictionary) -> Place:
	if CheckpointHistory.chapter_of(save) >= 2:
		return Place.FARM
	return Place.TREE if AFTER_THE_TREE.has(str(save.get("checkpoint_id", ""))) else Place.NIGHT
