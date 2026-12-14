class_name WalkieTool
extends ItemTools.Handler
## The walkie-talkie in the hands (docs/story/NEW_MECHANICS.md M14, M20): the left button switches the channel. Talking is
## the `walkie_talkie` key (B), read by `VoiceChat`, and works with the handset in any slot. Registered by
## `ItemTools.register_defaults()`; it only forwards the intent, the host decides.


func tool_kind() -> int:
	return ItemData.Tool.WALKIE


func use_pressed(player: Player, item: WorldItem) -> void:
	if player == null or item == null or player.is_dead or not player.is_multiplayer_authority():
		return
	WalkieHub.ensure(player.get_tree()).ask_channel(item)
