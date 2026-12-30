class_name VehicleDash
extends CanvasLayer
## The driver's dashboard (docs/story/NEW_MECHANICS.md M13.2): a fuel needle 0..1 of the tank, a reserve lamp under
## 5 L, the litres as a small number, the engine state, and the ring of a seat action (crank, glovebox, search).
## Own CanvasLayer (not the HUD); shown only to the player who sits in seat 0 of a car with an ignition, and the ring to
## anyone who holds a seat action.

## Where it is, as shares of the picture (which has fewer pixels at the low quality): right of the subtitles, which end at
## 0.8, and under the messages, which end at 0.78 (`hud.tscn`).
const PLACE: Rect2 = Rect2(0.815, 0.795, 0.17, 0.18)
## The arc, the letters and the lines of text, as shares of the picture's height.
const RADIUS: float = 0.062
const LETTERS: float = 0.036

var vehicle: Vehicle

var _panel: Control
var _text: Label
## What the gauge shows right now (read by tests): needle 0..1, lamp, litres text.
var needle: float = 0.0
var reserve_lamp: bool = false
var ring: float = 0.0


func _ready() -> void:
	layer = 20
	_panel = Control.new()
	_panel.name = "Panel"
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.draw.connect(_draw_panel)
	# A scene that wants the picture alone takes the gauge away too; the layer itself answers to the driver only.
	_panel.add_to_group(CutscenePlayer.HUD_GROUP)
	add_child(_panel)
	_text = Label.new()
	_text.name = "Readout"
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.add_theme_constant_override(&"line_spacing", -3)
	_panel.add_child(_text)
	visible = false


func _process(_delta: float) -> void:
	if vehicle == null or not is_instance_valid(vehicle):
		visible = false
		return
	var rider: Player = vehicle._local_rider()
	var driving: bool = rider != null and vehicle.seat_of(rider.get_multiplayer_authority()) == 0 and vehicle.ignition_required and vehicle.fuel != null
	ring = vehicle.seat_hold_progress if rider != null else 0.0
	visible = driving or ring > 0.0
	if not visible:
		return
	if vehicle.fuel != null:
		needle = vehicle.fuel.fraction()
		reserve_lamp = vehicle.fuel.litres < VehicleRules.RESERVE_LITRES
	_text.text = readout()
	var box: Rect2 = box_in(_panel.size)
	_text.add_theme_font_size_override(&"font_size", maxi(roundi(_panel.size.y * LETTERS), 8))
	_text.size = Vector2(box.size.x, 0.0)
	_text.position = Vector2(box.position.x, box.end.y - _text.get_combined_minimum_size().y)
	_panel.queue_redraw()


## The words under the gauge: litres, and the engine state under them.
func readout() -> String:
	var litres: float = vehicle.fuel.litres if vehicle != null and vehicle.fuel != null else 0.0
	return "%.1f %s\n%s" % [litres, tr("VEH_DASH_LITRES"), tr(state_key(vehicle.engine) if vehicle != null else "VEH_DASH_OFF")]


static func state_key(state: int) -> String:
	match state:
		Vehicle.EngineState.CRANKING:
			return "VEH_DASH_CRANK"
		Vehicle.EngineState.RUNNING:
			return "VEH_DASH_RUN"
		Vehicle.EngineState.STALLED:
			return "VEH_DASH_STALL"
	return "VEH_DASH_OFF"


static func box_in(view: Vector2) -> Rect2:
	return Rect2((PLACE.position * view).round(), (PLACE.size * view).round())


func _draw_panel() -> void:
	var box: Rect2 = box_in(_panel.size)
	var radius: float = _panel.size.y * RADIUS
	if vehicle != null and vehicle.ignition_required:
		_panel.draw_rect(box, Color(0.04, 0.04, 0.05, 0.75))
		_panel.draw_rect(box, Color(0.6, 0.6, 0.55), false, 1.0)
		var centre: Vector2 = box.position + Vector2(box.size.x / 2.0, radius * 1.3)
		_panel.draw_arc(centre, radius, PI, TAU, 32, Color(0.5, 0.5, 0.45), 2.0)
		var angle: float = PI + needle * PI
		_panel.draw_line(centre, centre + Vector2(cos(angle), sin(angle)) * radius * 0.9, Color(0.95, 0.35, 0.2), 2.0)
		_panel.draw_circle(centre, 2.0, Color(0.8, 0.8, 0.75))
		var lamp: Color = Color(1.0, 0.25, 0.1) if reserve_lamp else Color(0.25, 0.1, 0.08)
		_panel.draw_circle(box.position + Vector2.ONE * radius * 0.5, radius * 0.2, lamp)
	if ring > 0.0:
		var middle: Vector2 = _panel.size / 2.0 + Vector2(0.0, 60.0)
		_panel.draw_arc(middle, 22.0, -PI / 2.0, -PI / 2.0 + TAU * ring, 40, Color(1.0, 1.0, 1.0, 0.9), 4.0)
