class_name CamcorderTool
extends ItemTools.Handler
## The camcorder in the hands (docs/story/NEW_MECHANICS.md M2.1, M20): input glue on the owner's peer. Right button =
## viewfinder up, left button = REC (viewfinder up) or the flip-screen gallery (viewfinder down), wheel = zoom,
## N = NightShot. What counts is decided by the host (`TapeLog`).

var _gallery: TapeGallery


func tool_kind() -> int:
	return ItemData.Tool.CAMCORDER


func use_pressed(player: Player, item: WorldItem) -> void:
	var log: TapeLog = TapeLog.current
	if log == null:
		return
	if _gallery != null and is_instance_valid(_gallery) and _gallery.is_open():
		_gallery.press()
		return
	if log.view_is_up():
		var mine: bool = log.recording_peer == player.get_multiplayer_authority()
		log.ask_record(not mine, false)
	else:
		_open_gallery(player, item, log)


func use_released(_player: Player, _item: WorldItem) -> void:
	if _gallery != null and is_instance_valid(_gallery) and _gallery.is_open():
		_gallery.release()


func aim_changed(player: Player, item: WorldItem, aiming: bool) -> void:
	var log: TapeLog = TapeLog.current
	if log == null:
		return
	if aiming and _gallery != null and is_instance_valid(_gallery) and _gallery.is_open():
		_gallery.close()
	log.local_aim(player, item, aiming)


func secondary(player: Player, item: WorldItem, action: StringName) -> void:
	var log: TapeLog = TapeLog.current
	if log == null:
		return
	match action:
		ItemTools.ZOOM_IN:
			if log.view_is_up():
				log.ask_zoom(1)
		ItemTools.ZOOM_OUT:
			if log.view_is_up():
				log.ask_zoom(-1)
		ItemTools.CAMERA_MODE:
			log.ask_night()


func _open_gallery(player: Player, item: WorldItem, log: TapeLog) -> void:
	if _gallery == null or not is_instance_valid(_gallery):
		_gallery = TapeGallery.new()
		log.add_child(_gallery)
	_gallery.open(player, item, log)
