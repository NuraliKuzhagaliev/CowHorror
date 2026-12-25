extends Node3D
## The farm at night with the bare eye and through the camcorder's NightShot, from the same places. Not shipped.
## godot --path . --resolution 960x540 res://tools/maps/night_eye_view.tscn -- OUT_PREFIX

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
## Name -> where the player stands and what they look at.
const PLACES: Dictionary[String, Array] = {
	"gap": [Vector3(78.0, 1.7, 92.0), Vector3(78.0, 1.7, 60.0)],
	"yard": [Vector3(60.0, 0.6, -25.0), Vector3(75.0, 2.0, -45.0)],
	"cowshed": [Vector3(40.0, 0.6, -20.0), Vector3(30.0, 1.5, -32.0)],
}

var _prefix: String
var _player: Player


func _ready() -> void:
	_prefix = OS.get_cmdline_user_args()[0]
	add_child(ChapterDirector.new())
	add_child(TapeLog.new())
	ItemTools.register_defaults()
	add_child(LEVEL.instantiate())
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.position = PLACES["gap"][0]
	add_child(_player)
	await _wait(1.0)
	var camera: WorldItem = preload("res://game/items/world_item.tscn").instantiate() as WorldItem
	camera.data = ItemCatalog.data(ItemCatalog.CAMERA)
	add_child(camera)
	_player.inventory.pick_up(camera)
	for place: String in PLACES:
		_player.global_position = PLACES[place][0]
		var to: Vector3 = PLACES[place][1] - (_player.global_position + Vector3.UP * 1.6)
		_player.rotation.y = atan2(-to.x, -to.z)
		_player.set(&"_pitch", 0.0)
		_player.look(Vector2.ZERO)
		await _wait(0.8)
		await _save(place + "_0_eye")
		_player.camera_strap.raise()
		await _wait(1.8)
		await _save(place + "_1_day")
		TapeLog.current.ask_night()
		await _wait(0.9)
		await _save(place + "_2_night")
		_player.camera_strap.lower()
		await _wait(1.2)
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _save(shot: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s_%s.jpg" % [_prefix, shot], 0.9)
