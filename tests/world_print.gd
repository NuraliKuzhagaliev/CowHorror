extends RefCounted
## A print of everything in a part of the game at one moment, to see what has changed between two of them. Used by the tests
## of the pause and by tools/qa/pause_bot.gd.

## What a drawn picture alone changes, whether anything moves or not: which frame it is.
const NOT_OF_THE_GAME: Array[String] = ["_frames", "_last_frame", "_drawn_frame", "_seen_frame"]


## Everything that is a number, a place, a word or a list of them in the scripts under `root`, where everything stands,
## and where every sound is.
static func of(root: Node) -> Dictionary[String, Variant]:
	var found: Dictionary[String, Variant] = {}
	var nodes: Array[Node] = [root]
	nodes.append_array(root.find_children("*", "", true, false))
	for node: Node in nodes:
		var path: String = str(root.get_path_to(node))
		if node is Node3D:
			found[path + " stands"] = (node as Node3D).transform
		if node is AudioStreamPlayer3D and (node as AudioStreamPlayer3D).playing:
			found[path + " sounds"] = snappedf((node as AudioStreamPlayer3D).get_playback_position(), 0.03)
		if node is AnimationPlayer and (node as AnimationPlayer).is_playing():
			found[path + " plays"] = (node as AnimationPlayer).current_animation_position
		if node.get_script() != null:
			_add_numbers(found, path, node)
	return found


static func _add_numbers(found: Dictionary[String, Variant], path: String, holder: Object) -> void:
	for property: Dictionary in holder.get_property_list():
		var name_: String = property["name"]
		if not (int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE) or NOT_OF_THE_GAME.has(name_):
			continue
		var value: Variant = holder.get(name_)
		if typeof(value) == TYPE_OBJECT:
			var thing: Object = value as Object
			if thing is RefCounted and not thing is Resource and thing.get_script() != null and path.count(">") < 2:
				_add_numbers(found, "%s>%s" % [path, name_], thing)
		elif typeof(value) < TYPE_RID or typeof(value) >= TYPE_PACKED_BYTE_ARRAY or typeof(value) == TYPE_ARRAY:
			found["%s:%s" % [path, name_]] = str(value)


static func differences(before: Dictionary[String, Variant], after: Dictionary[String, Variant]) -> Array[String]:
	var out: Array[String] = []
	for key: String in before:
		if not after.has(key):
			out.append("%s is gone" % key)
		elif before[key] != after[key]:
			out.append("%s: %s -> %s" % [key, str(before[key]).left(70), str(after[key]).left(70)])
	for key: String in after:
		if not before.has(key):
			out.append("%s is new" % key)
	return out
