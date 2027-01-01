class_name MugSign
extends Control
## The words to Arman's mug (MugGame): over the small mug in the lower left corner (MugBadge) who has it while it is played for,
## and, over the prompts, the key that hangs it on somebody the moment there is somebody in reach (or that it is
## too soon to hang it back). The HUD drives it.

const MINE: String = "MUG_SIGN_MINE"
const THEIRS: String = "MUG_SIGN_THEIRS"
const SOFT: String = "MUG_SIGN_SOFT"
const LOUD: String = "MUG_SIGN_LOUD"
const HANG: String = "MUG_SIGN_HANG"
const WAIT: String = "MUG_SIGN_WAIT"
const ACCENT: Color = Color(0.96, 0.78, 0.42)
const CALM: Color = Color(0.9, 0.89, 0.85)
const WARNING: Color = Color(0.96, 0.5, 0.4)

var who: Label
var press: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	who = _line(Rect2(0.045, 0.745, 0.3, 0.05), 22)
	who.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	press = _line(Rect2(0.0, 0.55, 1.0, 0.06), 28)
	press.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	press.add_theme_color_override(&"font_color", ACCENT)
	visible = false


## A line of it in this part of the screen.
func _line(part: Rect2, size_of_it: int) -> Label:
	var label: Label = Label.new()
	label.anchor_left = part.position.x
	label.anchor_top = part.position.y
	label.anchor_right = part.end.x
	label.anchor_bottom = part.end.y
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override(&"font_size", size_of_it)
	label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	label.add_theme_constant_override(&"outline_size", 5)
	add_child(label)
	return label


## Each frame: `game` null without one, `player` null while nothing of it is to be read.
func show_for(game: MugGame, player: Player) -> void:
	visible = game != null and player != null and game.stage in [MugGame.Stage.TAG, MugGame.Stage.LISTENING]
	if not visible:
		return
	var is_mine: bool = game.holder == player.get_multiplayer_authority()
	var whom: int = game.offers() if is_mine else MugGame.NOBODY
	press.visible = whom != MugGame.NOBODY
	if press.visible and game.is_too_soon(whom):
		press.modulate = Color(1.0, 1.0, 1.0, 0.6)
		_write(press, tr(WAIT))
	elif press.visible:
		press.modulate = Color.WHITE
		_write(press, tr(HANG).format({"key": MugGame.key_name(Inventory.THROW_ACTION), "who": tr(game.name_key(whom))}))
	if not is_mine:
		who.modulate = CALM
		_write(who, tr(THEIRS).format({"who": tr(game.name_key(game.holder))}))
		return
	if game.stage == MugGame.Stage.TAG:
		who.modulate = ACCENT
		_write(who, tr(MINE))
		return
	var is_loud: bool = game.clinks()
	who.modulate = WARNING if is_loud else ACCENT
	_write(who, tr(LOUD if is_loud else SOFT).format({"key": MugGame.key_name(&"crouch")}))


static func _write(label: Label, words: String) -> void:
	if label.text != words:
		label.text = words
