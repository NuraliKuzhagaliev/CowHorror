class_name HudCurtain
extends RefCounted
## Hides the screens of group `CutscenePlayer.HUD_GROUP` while somebody wants the picture alone. Several scenes may
## want it at once (a kill scene runs into the scene of the death): each screen comes back when the last of them lets go,
## whatever the order. A screen that opens or shuts by itself says so through `put`: taken out behind the curtain, the phone
## is there when it rises, and one that was put away meanwhile is not.

class Hidden:
	var was_visible: bool = true
	var holders: Array[int] = []


static var _hidden: Dictionary[int, Hidden] = {}


static func lower(holder: Node) -> void:
	for node: Node in holder.get_tree().get_nodes_in_group(CutscenePlayer.HUD_GROUP):
		# A CanvasItem, or a whole CanvasLayer (the phone's screen).
		var item: Node = node if node is CanvasItem or node is CanvasLayer else null
		if item == null:
			continue
		var id: int = item.get_instance_id()
		if not _hidden.has(id):
			var entry: Hidden = Hidden.new()
			entry.was_visible = item.get(&"visible")
			_hidden[id] = entry
		if not _hidden[id].holders.has(holder.get_instance_id()):
			_hidden[id].holders.append(holder.get_instance_id())
		item.set(&"visible", false)


## A screen of the group opens or shuts: at once, or when the curtain rises.
static func put(item: Node, shown: bool) -> void:
	var entry: Hidden = _hidden.get(item.get_instance_id())
	if entry == null:
		item.set(&"visible", shown)
	else:
		entry.was_visible = shown


static func raise(holder: Node) -> void:
	for id: int in _hidden.keys():
		var entry: Hidden = _hidden[id]
		if not entry.holders.has(holder.get_instance_id()):
			continue
		entry.holders.erase(holder.get_instance_id())
		if not entry.holders.is_empty():
			continue
		_hidden.erase(id)
		var item: Node = instance_from_id(id) as Node
		if item != null:
			item.set(&"visible", entry.was_visible)
