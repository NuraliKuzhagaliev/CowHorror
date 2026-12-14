class_name PhoneVideoTool
extends ItemTools.Handler
## A phone in the hands films a weak video (docs/story/NEW_MECHANICS.md M2.6): right button raises the screen, left
## button records up to 15 s, 4 clips per phone, quality x 0.4, no zoom, no NightShot. The host decides (`TapeLog`).
## Served tool: `TapeLog.PHONE_TOOL` until the shared `ItemData.Tool` enum has a PHONE value.


func tool_kind() -> int:
	return TapeLog.PHONE_TOOL


func use_pressed(player: Player, _item: WorldItem) -> void:
	var log: TapeLog = TapeLog.current
	if log == null or not log.view_is_up():
		return
	var mine: bool = log.is_phone_recording(player.get_multiplayer_authority())
	log.ask_record(not mine, true)


func aim_changed(player: Player, item: WorldItem, aiming: bool) -> void:
	if TapeLog.current != null:
		TapeLog.current.local_aim(player, item, aiming)
