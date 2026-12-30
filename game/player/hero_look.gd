class_name HeroLook
extends RefCounted
## What the four heroes wear: clean clothes on the evening they set out (the menu, chapter 1), dirty ones after the night in
## the corn (chapter 2 and all that follows). Which set it is follows from the level in place, so every peer knows it by
## itself, however it came there. Only the pictures change (tools/heroes/make_hero_looks.py paints them), never the model.

const HOME: String = "res://assets/models/characters/"
## The levels where they are still clean (folders of res://levels/): the empty stage behind the menu and chapter 1.
const CLEAN_LEVELS: Array[String] = ["sandbox", "riverside_road", "steppe_road", "n1_station"]
## Clean -> dirty, for every picture on a hero. One of the two is that of the model itself.
const PICTURES: Dictionary[String, String] = {
	"timur_skater/tex_timur_clean_front.png": "timur_skater/timur_skater_Character.png",
	"timur_skater/tex_timur_clean_back.png": "timur_skater/timur_skater_Back.png",
	"timur_skater/timur_skater_tex_hand.png": "timur_skater/tex_timur_hand_dirty.png",
	"p2/tex_p2_clean.png": "p2/char_p2_tex_p2_body.png", "p2/char_p2_tex_hand.png": "p2/tex_p2_hand_dirty.png",
	"p3/tex_p3_clean.png": "p3/char_p3_tex_p3_body.png", "p3/char_p3_tex_hand.png": "p3/tex_p3_hand_dirty.png",
	"p4/char_p4_tex_p4_body.png": "p4/tex_p4_dirty.png", "p4/char_p4_tex_hand.png": "p4/tex_p4_hand_dirty.png",
}

static var is_dirty: bool = false
## Path of a picture -> [clean, dirty], both read once and kept: the change of clothes never waits for the disk.
static var _pairs: Dictionary[String, Array] = {}


static func is_dirty_in(level_path: String) -> bool:
	return not CLEAN_LEVELS.has(level_path.get_base_dir().get_file())


## Every peer, before a level is put in place: whoever is there already changes, whoever is made from now on comes so.
static func enter(level_path: String, tree: SceneTree) -> void:
	is_dirty = is_dirty_in(level_path)
	for player: Node in tree.get_nodes_in_group(&"players"):
		dress(player.get_node(^"%Body"))


## Puts the set of this level on a hero's model that has its PS1 materials. What is no hero's picture stays as it is.
static func dress(model: Node) -> void:
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		for surface: int in mesh.mesh.get_surface_count() if mesh.mesh != null else 0:
			var material: ShaderMaterial = mesh.get_active_material(surface) as ShaderMaterial
			var worn: Texture2D = material.get_shader_parameter(&"albedo_tex") as Texture2D if material != null else null
			var pair: Array = _pair_of(worn)
			if not pair.is_empty() and worn != pair[int(is_dirty)]:
				material.set_shader_parameter(&"albedo_tex", pair[int(is_dirty)])


static func _pair_of(picture: Texture2D) -> Array:
	if _pairs.is_empty():
		for clean: String in PICTURES:
			var pair: Array[Texture2D] = [load(HOME + clean) as Texture2D, load(HOME + PICTURES[clean]) as Texture2D]
			for one: Texture2D in pair:
				_pairs[one.resource_path] = pair
	return _pairs.get(picture.resource_path, []) if picture != null else []
