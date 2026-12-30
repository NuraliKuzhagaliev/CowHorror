class_name OwnPaint
extends RefCounted
## A material that only one node wears, given so that it can be taken away in peace. A mesh node lets go of its materials
## before the renderer lets go of the mesh: when it is the last to hold one, and the model itself lives on in the memory,
## the renderer asks for a material that is gone (four errors for each surface when a level is unloaded). What is written
## on the node lives to the very end of it.


static func give(mesh: MeshInstance3D, surface: int, material: Material) -> void:
	mesh.set_surface_override_material(surface, material)
	mesh.set_meta(StringName("own_paint_%d" % surface), material)
