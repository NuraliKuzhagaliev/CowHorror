class_name HouseDress
extends RefCounted
## What the farmer's house needs beyond the other materials of the map: the old photographs of him, his wife and the child,
## and cobwebs whose threads do not vanish two metres away.
## A photograph is a file of its own, `assets/farm/photos/photo_01.png` to `photo_12.png` (4:3, 192x144 is enough): put
## another picture in its place and it changes wherever it hangs, stands or lies. What each shows: docs/ASSETS_farm.md.

const PHOTO: String = "mat_farm_photo_"
const PICTURE: String = "res://assets/farm/photos/photo_%s.png"
const COBWEB: String = "cobweb"

## The number of a photograph -> its material: many frames show the same picture.
static var _photos: Dictionary[String, StandardMaterial3D] = {}


## Before `PsxMaterial.apply_to`. Returns how many surfaces were changed.
static func materials(model: Node3D) -> int:
	var changed: int = 0
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh.mesh == null:
			continue
		for surface: int in mesh.mesh.get_surface_count():
			var source: StandardMaterial3D = mesh.get_active_material(surface) as StandardMaterial3D
			var dressed: StandardMaterial3D = _dress(source) if source != null else null
			if dressed != null:
				mesh.set_surface_override_material(surface, dressed)
				changed += 1
	return changed


static func _dress(source: StandardMaterial3D) -> StandardMaterial3D:
	if source.resource_name.begins_with(PHOTO):
		return _photo(source, source.resource_name.trim_prefix(PHOTO))
	if source.resource_name.contains(COBWEB):
		var web: StandardMaterial3D = source.duplicate() as StandardMaterial3D
		web.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		return web
	return null


static func _photo(source: StandardMaterial3D, number: String) -> StandardMaterial3D:
	if not _photos.has(number):
		var picture: Texture2D = load(PICTURE % number) as Texture2D if ResourceLoader.exists(PICTURE % number) else null
		if picture == null:
			push_error("HouseDress: no photograph '%s'" % number)
			return null
		var photo: StandardMaterial3D = source.duplicate() as StandardMaterial3D
		photo.albedo_texture = picture
		_photos[number] = photo
	return _photos[number]
