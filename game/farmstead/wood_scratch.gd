class_name WoodScratch
extends Node3D
## Words somebody cut into wood with a nail, one under the other, none of them straight: on the inner side of a wardrobe
## door, where only whoever hides in there reads them.

const FONT: Font = preload("res://assets/fonts/caveat/Caveat[wght].ttf")
const BARE_WOOD: Color = Color(0.46, 0.36, 0.25)
const LETTERS: float = 0.06
const TO_EDGE: float = 0.66
const OFF_WOOD: float = 0.004
const LEANS: Array[float] = [-4.0, 2.5, -1.5, 5.0]
const INDENTS: Array[float] = [-0.01, 0.015, -0.02, 0.005]
const FONT_SIZE: int = 64

var _key: String = ""
var _words: Array[Label3D] = []


## On the inner side of the last door of a wardrobe, near its free edge, `above` its foot in metres. Null when it has none.
static func in_wardrobe(furniture: Openables, called: String, key: String, above: float) -> WoodScratch:
	var doors: Array[Openables.Part] = furniture.parts_of(called).filter(func(part: Openables.Part) -> bool: return part.kind == &"door")
	if doors.is_empty():
		return null
	var door: MeshInstance3D = doors[-1].node
	var leaf: AABB = door.mesh.get_aabb()
	var free_edge: float = leaf.end.x if absf(leaf.end.x) > absf(leaf.position.x) else leaf.position.x
	var made: WoodScratch = WoodScratch.new()
	made.name = "Scratch"
	made._key = key
	# The front of a leaf looks along +Z; the words look back at whoever is inside.
	made.position = Vector3(free_edge * TO_EDGE, leaf.position.y + above, leaf.position.z - OFF_WOOD)
	made.rotation.y = PI
	door.add_child(made)
	return made


func _ready() -> void:
	for index: int in LEANS.size():
		var word: Label3D = Label3D.new()
		word.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		word.font = FONT
		word.font_size = FONT_SIZE
		word.pixel_size = LETTERS / FONT_SIZE
		word.outline_size = 0
		word.modulate = BARE_WOOD
		word.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		word.alpha_cut = Label3D.ALPHA_CUT_DISCARD
		word.position = Vector3(INDENTS[index], -LETTERS * 1.05 * index, 0.0)
		word.rotation_degrees.z = LEANS[index]
		add_child(word)
		_words.append(word)
	_write()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_write()


## One word a line; what is left over stands on the last one.
func _write() -> void:
	var said: PackedStringArray = tr(_key).split(" ", false, _words.size() - 1)
	for index: int in _words.size():
		_words[index].text = said[index] if index < said.size() else ""
