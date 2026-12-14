class_name WalkieHud
extends CanvasLayer
## The small radio display in the top right corner while the local player carries a walkie-talkie: the channel, the
## battery and a lamp that says TX (talking) or RX (a voice is coming in). Own layer, not part of `Hud`; hidden in
## cutscenes with the rest of the interface.

const FONT: FontFile = preload("res://assets/fonts/pt_sans/PT_Sans-Web-Regular.ttf")
const BATTERY_WIDTH: float = 74.0
const LOW_COLOUR: Color = Color(0.95, 0.35, 0.25)
const OK_COLOUR: Color = Color(0.55, 0.9, 0.55)
const TX_COLOUR: Color = Color(0.95, 0.3, 0.25)
const RX_COLOUR: Color = Color(0.4, 0.8, 1.0)
const IDLE_COLOUR: Color = Color(0.35, 0.37, 0.4)

var _panel: PanelContainer
var _channel: Label
var _lamp: Label
var _fill: ColorRect
var _unit: WalkieUnit


func _enter_tree() -> void:
	add_to_group(CutscenePlayer.HUD_GROUP)


func _ready() -> void:
	layer = 6
	_build()
	_panel.visible = false


## The unit shown now (null when the player carries none).
func shown_unit() -> WalkieUnit:
	return _unit


func _process(_delta: float) -> void:
	_unit = _find_unit()
	_panel.visible = _unit != null
	if _unit == null:
		return
	_channel.text = tr("RADIO_HUD_CHANNEL") % _unit.channel
	var talking: bool = _unit.transmitter != 0
	var receiving: bool = _unit.is_receiving()
	_lamp.text = tr("RADIO_HUD_TX") if talking else (tr("RADIO_HUD_RX") if receiving else tr("RADIO_HUD_IDLE"))
	_lamp.add_theme_color_override(&"font_color", TX_COLOUR if talking else (RX_COLOUR if receiving else IDLE_COLOUR))
	_fill.size.x = BATTERY_WIDTH * clampf(_unit.battery, 0.0, 1.0)
	_fill.color = LOW_COLOUR if _unit.battery < WalkieNet.LOW_BATTERY else OK_COLOUR


func _find_unit() -> WalkieUnit:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if not node.is_multiplayer_authority():
			continue
		var peer: int = node.get_multiplayer_authority()
		var live: WalkieUnit = WalkieHub.handset_of(get_tree(), peer)
		if live != null:
			return live
		for unit: WalkieUnit in WalkieNet.units(get_tree()):
			if unit.holder_peer() == peer:
				return unit
	return null


func _build() -> void:
	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_panel.offset_left = -214.0
	_panel.offset_right = -16.0
	_panel.offset_top = 14.0
	_panel.offset_bottom = 58.0
	var theme: Theme = Theme.new()
	theme.default_font = FONT
	theme.default_font_size = 22
	_panel.theme = theme
	add_child(_panel)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	_panel.add_child(row)
	_channel = Label.new()
	_channel.name = "Channel"
	row.add_child(_channel)
	var battery: Control = Control.new()
	battery.name = "Battery"
	battery.custom_minimum_size = Vector2(BATTERY_WIDTH, 18.0)
	var frame: ColorRect = ColorRect.new()
	frame.name = "Frame"
	frame.color = Color(0.0, 0.0, 0.0, 0.55)
	frame.size = Vector2(BATTERY_WIDTH, 18.0)
	battery.add_child(frame)
	_fill = ColorRect.new()
	_fill.name = "Fill"
	_fill.size = Vector2(BATTERY_WIDTH, 18.0)
	battery.add_child(_fill)
	row.add_child(battery)
	_lamp = Label.new()
	_lamp.name = "Lamp"
	_lamp.custom_minimum_size = Vector2(36.0, 0.0)
	row.add_child(_lamp)
