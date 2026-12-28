extends ItemTools.Handler
## Food and drink (ItemData.Tool.EAT): the left button eats or drinks what is in the hands: the hand goes to the mouth
## (Inventory.eat_held), and with the last bite the owner's peer asks; the host (ShopService.request_eat) checks it, uses the item up, takes stress off and gives stamina back.


func tool_kind() -> int:
	return ItemData.Tool.EAT


func use_pressed(player: Player, _item: WorldItem) -> void:
	player.inventory.eat_held()
