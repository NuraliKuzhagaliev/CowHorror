class_name FigureLight
extends RefCounted
## A weak light that shows a figure in the dark without lighting the ground round it: the light and the figure share a
## render layer of their own. The figure stays on its usual layers too, so every other light reaches it as before.

const LAYER: int = 1 << 17


## Everything drawn under `figure` is seen by the lights of `limit`.
static func mark(figure: Node) -> void:
	for node: Node in figure.find_children("*", "VisualInstance3D", true, false):
		if not node is Light3D:
			(node as VisualInstance3D).layers |= LAYER


static func limit(light: Light3D) -> void:
	light.light_cull_mask = LAYER
