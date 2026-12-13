class_name ColourSocket
extends ItemSocket
## One slot of the fuse cabinet (P11). It takes only the fuse of its colour; a fuse of another
## colour is refused with a small spark, and nothing is used up.

const SPARK_RADIUS: float = 10.0

## The fuses of the other colours, to tell a wrong fuse from no fuse at all.
var wrong_kinds: Array[ItemData] = []
var colour: StringName = &""


func _on_interacted(player: Player) -> void:
	if not multiplayer.is_server() or is_complete():
		return
	if player.inventory.find_item(accepts) == null:
		for other: ItemData in wrong_kinds:
			if player.inventory.find_item(other) != null:
				player.show_message("C4_MSG_FUSE_WRONG_SLOT")
				NoiseSystem.report(global_position, SPARK_RADIUS, NoiseSystem.Kind.ITEM, player.get_multiplayer_authority())
				Sfx.play_at(self, "hit_metal", global_position, -4.0, 1.6, 20.0)
				return
	super._on_interacted(player)
