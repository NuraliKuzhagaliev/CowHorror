class_name ItemTools
extends RefCounted
## Registry of the tools of special items (camcorder, shotgun, walkie-talkie): `ItemData.Tool` -> handler.
## `Inventory` looks the held item up here and sends it the player's input (docs/story/NEW_MECHANICS.md M20):
##   left mouse button (`throw_item`)  -> use_pressed / use_released
##   right mouse button (`aim`)        -> aim_changed(true / false); while aiming, the mouse wheel is not slot
##                                         switching but `secondary(ZOOM_IN / ZOOM_OUT)`
##   `reload` (R)                      -> secondary(RELOAD)
##   `camera_mode` (N)                 -> secondary(CAMERA_MODE)
## A handler lives on the OWNER's peer only: it is input glue. What counts (a shot, a recording, a transmission)
## it asks the host for with its own RPCs. An item whose tool has no handler keeps the old behaviour.

const ZOOM_IN: StringName = &"zoom_in"
const ZOOM_OUT: StringName = &"zoom_out"
const RELOAD: StringName = &"reload"
const CAMERA_MODE: StringName = &"camera_mode"

## The scripts that register themselves in `register_defaults()`, loaded only if the file exists, so the
## packages that own them can land in any order. Each is an `ItemTools.Handler` with no constructor arguments.
const PROVIDERS: Array[String] = [
	"res://game/evidence/camcorder_tool.gd",  # lint:ignore res_path
	"res://game/evidence/phone_video_tool.gd",  # lint:ignore res_path
	"res://game/weapons/shotgun_tool.gd",
	"res://game/radio/walkie_tool.gd",  # lint:ignore res_path
	"res://game/shop/eat_tool.gd",
]

static var _handlers: Dictionary[int, Handler] = {}


## Base class of every handler. All methods do nothing; override what the tool needs.
class Handler extends RefCounted:
	## The `ItemData.Tool` this handler serves (used by `register_defaults`).
	func tool_kind() -> int:
		return ItemData.Tool.NONE

	## The use button went down with the item in the hands.
	func use_pressed(_player: Player, _item: WorldItem) -> void:
		pass

	## The use button came up.
	func use_released(_player: Player, _item: WorldItem) -> void:
		pass

	## The aim button went down or up; also called with false when the item leaves the hands while aiming.
	func aim_changed(_player: Player, _item: WorldItem, _aiming: bool) -> void:
		pass

	## ZOOM_IN / ZOOM_OUT (wheel while aiming), RELOAD, CAMERA_MODE.
	func secondary(_player: Player, _item: WorldItem, _action: StringName) -> void:
		pass


## Makes `handler` the one that serves `tool` (replaces an earlier one).
static func register(tool: int, handler: Handler) -> void:
	if tool == ItemData.Tool.NONE or handler == null:
		push_error("ItemTools.register: a tool and a handler are needed")
		return
	_handlers[tool] = handler


static func unregister(tool: int) -> void:
	_handlers.erase(tool)


## Forgets every handler (tests).
static func clear() -> void:
	_handlers.clear()


static func has_handler(tool: int) -> bool:
	return _handlers.has(tool)


## The handler of a tool, or null.
static func handler_for(tool: int) -> Handler:
	return _handlers.get(tool)


## The handler of a held item, or null (no item, or a plain one).
static func handler_of(item: WorldItem) -> Handler:
	if item == null or item.data == null:
		return null
	return _handlers.get(int(item.data.tool))


## Registers the handlers of every provider script that exists. Safe to call again.
static func register_defaults() -> void:
	for path: String in PROVIDERS:
		if not ResourceLoader.exists(path):
			continue
		var script: Script = load(path) as Script
		var handler: Handler = null
		if script != null and script.can_instantiate():
			handler = script.new() as Handler
		if handler == null:
			push_error("ItemTools: %s is not an ItemTools.Handler" % path)
			continue
		register(handler.tool_kind(), handler)
