class_name ItemAura
extends RefCounted
## The faint rim that says "this can be taken" (item_glow.gdshader). Every WorldItem lying in the world has it by
## itself; a location gives it to any other prop with `attach`. Pure looks: each peer draws its own.

const GLOW: Shader = preload("res://game/items/item_glow.gdshader")
const FOCUS: StringName = &"focus"

static var _material: ShaderMaterial


static func attach(root: Node3D) -> void:
	for mesh: MeshInstance3D in _meshes(root):
		mesh.material_overlay = _shared()


static func detach(root: Node3D) -> void:
	for mesh: MeshInstance3D in _meshes(root):
		if mesh.material_overlay == _material:
			mesh.material_overlay = null


static func has(root: Node3D) -> bool:
	return _meshes(root).any(func(mesh: MeshInstance3D) -> bool: return _material != null and mesh.material_overlay == _material)


## The crosshair is on it (a little brighter), or left it.
static func set_focus(root: Node3D, on: bool) -> void:
	for mesh: MeshInstance3D in _meshes(root):
		mesh.set_instance_shader_parameter(FOCUS, 1.0 if on else 0.0)


static func _shared() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = GLOW
	return _material


static func _meshes(root: Node3D) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	if root is MeshInstance3D:
		found.append(root as MeshInstance3D)
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		found.append(node as MeshInstance3D)
	return found
