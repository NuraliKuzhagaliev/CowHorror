class_name PlaceRules
extends RefCounted
## What a level says about the place a player is in. A level answers by having a method of that name:
##   has_phone_signal() -> bool   the phone finds a network here
##   is_calm() -> bool            there is time to hand things over: nobody hunts the team
##   is_big_moment() -> bool      the story is at a turn: a raised camcorder records it whatever is in the picture

## Without a word of the level, a monster on stage this close to a player means there is no peace.
const HUNT_DISTANCE: float = 60.0


## The level's answer, or `fallback` when no level above the player (nor the story of a joined one) knows the question.
static func ask(of: Node, question: StringName, fallback: bool) -> bool:
	var world: Node = of.get_parent()
	while world != null and not world.has_method(question):
		world = world.get_parent()
	if world == null:
		for story: Node in of.get_tree().get_nodes_in_group(&"stateful"):
			if story is RiversideStory and story.get_parent().has_method(question):
				world = story.get_parent()
				break
	return bool(world.call(question)) if world != null else fallback


static func is_calm(player: Player) -> bool:
	return ask(player, &"is_calm", not _is_hunted(player))


static func _is_hunted(player: Player) -> bool:
	for node: Node in player.get_tree().get_nodes_in_group(&"monsters"):
		var monster: Node3D = node as Node3D
		if monster != null and monster.is_visible_in_tree() and monster.global_position.distance_to(player.global_position) < HUNT_DISTANCE:
			return true
	return false
