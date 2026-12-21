extends ItemTools.Handler
## Food and drink (ItemData.Tool.EAT): the left button eats or drinks what is in the hands. The owner's peer only asks;
## the host (ShopService.request_eat) checks it, uses the item up, takes stress off and gives stamina back.


func tool_kind() -> int:
	return ItemData.Tool.EAT


func use_pressed(_player: Player, item: WorldItem) -> void:
	if ShopService.current != null and item != null:
		ShopService.current.request_eat.rpc_id(1, item.get_path())
