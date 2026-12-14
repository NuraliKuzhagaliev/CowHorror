extends GutTest
## ItemTools: handlers per tool and the Inventory dispatch of the left button, aim, wheel and R / N.

const ITEM: PackedScene = preload("res://game/items/world_item.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")


class Spy:
	extends ItemTools.Handler
	var log: Array[String] = []

	func tool_kind() -> int:
		return ItemData.Tool.CAMCORDER

	func use_pressed(_player: Player, _item: WorldItem) -> void:
		log.append("down")

	func use_released(_player: Player, _item: WorldItem) -> void:
		log.append("up")

	func aim_changed(_player: Player, _item: WorldItem, aiming: bool) -> void:
		log.append("aim:%s" % aiming)

	func secondary(_player: Player, _item: WorldItem, action: StringName) -> void:
		log.append(String(action))


var _player: Player
var _spy: Spy


func before_each() -> void:
	var ground: StaticBody3D = add_child_autofree(StaticBody3D.new())
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(60.0, 1.0, 60.0)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	_player = PLAYER.instantiate()
	_player.name = "1"
	add_child_autofree(_player)
	_spy = Spy.new()
	ItemTools.clear()


func after_each() -> void:
	ItemTools.clear()
	ItemTools.register_defaults()


func _carry(tool: int) -> WorldItem:
	var item: WorldItem = ITEM.instantiate()
	var data: ItemData = (load("res://game/items/data/walkie_talkie.tres") as ItemData).duplicate() as ItemData
	data.tool = tool as ItemData.Tool
	item.data = data
	item.position = Vector3(0.0, 0.2, -1.0)
	add_child_autofree(item)
	_player.inventory.pick_up(item)
	await wait_physics_frames(2)
	return item


func test_registry_replaces_clears_and_refuses_nonsense() -> void:
	ItemTools.register(ItemData.Tool.CAMCORDER, _spy)
	assert_true(ItemTools.has_handler(ItemData.Tool.CAMCORDER))
	assert_same(ItemTools.handler_for(ItemData.Tool.CAMCORDER), _spy)
	ItemTools.unregister(ItemData.Tool.CAMCORDER)
	assert_null(ItemTools.handler_for(ItemData.Tool.CAMCORDER))
	ItemTools.register(ItemData.Tool.NONE, _spy)
	ItemTools.register(ItemData.Tool.CAMCORDER, null)
	assert_push_error_count(2)
	assert_false(ItemTools.has_handler(ItemData.Tool.NONE))


func test_without_a_handler_the_item_keeps_the_old_behaviour() -> void:
	await _carry(ItemData.Tool.CAMCORDER)
	var inventory: Inventory = _player.inventory
	assert_false(inventory.tool_use(true))
	assert_false(inventory.tool_aim(true))
	assert_false(inventory.tool_secondary(ItemTools.RELOAD))
	assert_false(inventory.is_aiming())


func test_the_held_items_handler_gets_use_aim_and_secondary() -> void:
	ItemTools.register(ItemData.Tool.CAMCORDER, _spy)
	await _carry(ItemData.Tool.CAMCORDER)
	var inventory: Inventory = _player.inventory
	assert_true(inventory.tool_use(true))
	assert_true(inventory.tool_use(false))
	assert_true(inventory.tool_aim(true))
	assert_true(inventory.is_aiming())
	assert_true(inventory.tool_secondary(ItemTools.ZOOM_IN))
	assert_true(inventory.tool_secondary(ItemTools.CAMERA_MODE))
	assert_true(inventory.tool_aim(false))
	assert_false(inventory.is_aiming())
	assert_eq(_spy.log, ["down", "up", "aim:true", "zoom_in", "camera_mode", "aim:false"] as Array[String])


func test_aiming_twice_calls_the_handler_once_and_a_release_without_aim_is_ignored() -> void:
	ItemTools.register(ItemData.Tool.CAMCORDER, _spy)
	await _carry(ItemData.Tool.CAMCORDER)
	assert_false(_player.inventory.tool_aim(false))
	_player.inventory.tool_aim(true)
	_player.inventory.tool_aim(true)
	assert_eq(_spy.log, ["aim:true"] as Array[String])


func test_an_item_of_another_tool_is_not_served_by_the_handler() -> void:
	ItemTools.register(ItemData.Tool.CAMCORDER, _spy)
	await _carry(ItemData.Tool.WALKIE)
	assert_false(_player.inventory.tool_use(true))
	assert_eq(_spy.log.size(), 0)


func test_register_defaults_loads_the_providers_that_exist() -> void:
	ItemTools.register_defaults()
	assert_true(ItemTools.handler_for(ItemData.Tool.SHOTGUN) is ShotgunTool)
	assert_true(ItemTools.handler_for(ItemData.Tool.CAMCORDER) is CamcorderTool)
