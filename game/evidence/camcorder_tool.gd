class_name CamcorderTool
extends ItemTools.Handler
## The camcorder in the hands (docs/story/NEW_MECHANICS.md M2.1, M20; `CameraStrap` takes it up and down): input glue on
## the owner's peer. Left button = the files on the flip screen (Arman's photos and recordings, `CameraMenu`, and from its
## last row the team's own tape, `TapeGallery`), right button = out of the files, else the next zoom step (the wheel does
## both ways), N = NightShot. It records by itself. What counts is decided by the host (`TapeLog`).

var _gallery: TapeGallery
var _menu: CameraMenu


func tool_kind() -> int:
	return ItemData.Tool.CAMCORDER


func use_pressed(player: Player, item: WorldItem) -> void:
	var log: TapeLog = TapeLog.current
	if log == null:
		return
	if _menu_is_open():
		_menu.press()
	elif _gallery_is_open():
		_gallery.press()
	else:
		_open_menu(player, item, log)


func use_released(_player: Player, _item: WorldItem) -> void:
	if _menu_is_open():
		_menu.release()
	elif _gallery_is_open():
		_gallery.release()


func aim_changed(_player: Player, _item: WorldItem, aiming: bool) -> void:
	if not aiming:
		return
	if _menu_is_open():
		_menu.back()
	elif _gallery_is_open():
		_gallery.close()
	elif TapeLog.current != null and TapeLog.current.view_is_up():
		_next_zoom(TapeLog.current)


func secondary(_player: Player, _item: WorldItem, action: StringName) -> void:
	var log: TapeLog = TapeLog.current
	if log == null or not log.view_is_up():
		return
	match action:
		ItemTools.ZOOM_IN:
			log.ask_zoom(1)
		ItemTools.ZOOM_OUT:
			log.ask_zoom(-1)
		ItemTools.CAMERA_MODE:
			log.ask_night()


## One step nearer; from the last one back to the widest.
func _next_zoom(log: TapeLog) -> void:
	if log.camera.zoom_index < ClipScorer.ZOOM_STEPS.size() - 1:
		log.ask_zoom(1)
		return
	for step: int in ClipScorer.ZOOM_STEPS.size() - 1:
		log.ask_zoom(-1)


## The files or the tape are on the flip screen (CameraStrap waits with the picture).
func is_browsing() -> bool:
	return _menu_is_open() or _gallery_is_open()


## The camera leaves the hands: whatever is open on it goes.
func shut() -> void:
	if _menu_is_open():
		_menu.close()
	if _gallery_is_open():
		_gallery.close()


func _menu_is_open() -> bool:
	return is_instance_valid(_menu) and _menu.is_open()


func _gallery_is_open() -> bool:
	return is_instance_valid(_gallery) and _gallery.is_open()


func _open_menu(player: Player, item: WorldItem, log: TapeLog) -> void:
	if not is_instance_valid(_menu):
		_menu = CameraMenu.new()
		log.add_child(_menu)
	for connection: Dictionary in _menu.tape_wanted.get_connections():
		_menu.tape_wanted.disconnect(connection["callable"] as Callable)
	_menu.tape_wanted.connect(_open_gallery.bind(player, item, log))
	_menu.open(player, item, log)


func _open_gallery(player: Player, item: WorldItem, log: TapeLog) -> void:
	if _gallery == null or not is_instance_valid(_gallery):
		_gallery = TapeGallery.new()
		log.add_child(_gallery)
	_gallery.open(player, item, log)
