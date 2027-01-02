class_name DreadCard
extends RefCounted
## What HudNotice and GoalHint are made of: a plate of soot in the letters of the camcorder, and the blood that runs down over it, and
## past its lower edge, while it is there.

const RUNS: Texture2D = preload("res://assets/menu/card_runs.png")
const SEEP: Shader = preload("res://assets/shaders/seep.gdshader")
## The picture is shown twice as large; this much of it hangs under the card.
const SCALE: float = 2.0
const TITLE_SIZE: int = 16
const TEXT_SIZE: int = 24
const HINT_SIZE: int = 22


## The card wears it; what comes back runs over it (`run`).
static func dress(card: PanelContainer) -> TextureRect:
	GrimTheme.wear(card)
	# A plain child of a container would be laid out by it: the runs hang on a node that is none.
	var holder: Node2D = Node2D.new()
	holder.name = "Runs"
	card.add_child(holder)
	var runs: TextureRect = seep(RUNS, 1.0)
	runs.size = RUNS.get_size() * SCALE
	holder.add_child(runs)
	return runs


## A picture that is not there until `run` lets it come.
static func seep(picture: Texture2D, from_above: float) -> TextureRect:
	var made: TextureRect = TextureRect.new()
	made.texture = picture
	made.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	made.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SEEP
	material.set_shader_parameter(&"from_above", from_above)
	made.material = material
	run(made, 0.0)
	return made


static func run(seeping: TextureRect, share: float) -> void:
	(seeping.material as ShaderMaterial).set_shader_parameter(&"ran", clampf(share, 0.0, 1.0))


static func line(size: int, colour: Color) -> Label:
	var label: Label = Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", colour)
	label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	label.add_theme_constant_override(&"outline_size", 4)
	return label


## A lamp that is about to go: how bright the card is `age` seconds after it came.
static func light(age: float) -> float:
	if age > 0.5:
		return 1.0
	return 0.45 if int(age * 22.0) % 3 == 1 else 1.0
