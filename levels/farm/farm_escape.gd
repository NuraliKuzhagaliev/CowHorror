class_name FarmEscape
extends RefCounted
## Chapter 5 of the farm level (docs/chapters/ch5_mechanics.md). The farm shell (farm.gd) calls
## FarmEscape.attach(farm) once it has finished building. The module adds one node, "Ch5", that
## sleeps until ChapterDirector says chapter 5 (at once if the level loads into it).

const NODE_NAME: String = "Ch5"


## Adds the chapter-5 controller to the farm. Safe to call twice.
static func attach(farm: Node3D) -> void:
	if farm.has_node(NodePath(NODE_NAME)):
		return
	farm.add_child(Ch5Controller.create(farm))
