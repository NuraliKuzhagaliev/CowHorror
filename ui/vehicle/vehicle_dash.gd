class_name VehicleDash
extends CanvasLayer
## The driver's dashboard (docs/story/NEW_MECHANICS.md M13.2): a fuel needle 0..1 of the tank, a reserve lamp under
## 5 L, the litres as a small number, the engine state, and the ring of a seat action (crank, glovebox, search).
## Own CanvasLayer (not the HUD); shown only to the player who sits in seat 0 of a car with an ignition, and the ring to
## anyone who holds a seat action.

## In pixels of the 640 x 360 picture; it must end right of where a long subtitle does (about 70 % of the width).
const SIZE: Vector2 = Vector2(152.0, 66.0)
const MARGIN: float = 10.0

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
	add_child(_panel)
	_text = Label.new()
	_text.name = "Readout"
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.add_theme_font_size_override(&"font_size", 12)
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
	_text.position = _anchor() + Vector2(8.0, 44.0)
	_panel.queue_redraw()


## The words under the gauge: litres and the engine state.
func readout() -> String:
	var litres: float = vehicle.fuel.litres if vehicle != null and vehicle.fuel != null else 0.0
	return "%.1f %s    %s" % [litres, tr("VEH_DASH_LITRES"), tr(state_key(vehicle.engine) if vehicle != null else "VEH_DASH_OFF")]


static func state_key(state: int) -> String:
	match state:
		Vehicle.EngineState.CRANKING:
			return "VEH_DASH_CRANK"
		Vehicle.EngineState.RUNNING:
			return "VEH_DASH_RUN"
		Vehicle.EngineState.STALLED:
			return "VEH_DASH_STALL"
	return "VEH_DASH_OFF"


func _anchor() -> Vector2:
	var view: Vector2 = _panel.size
	return Vector2(view.x - SIZE.x - MARGIN, view.y - SIZE.y - MARGIN)


func _draw_panel() -> void:
	var at: Vector2 = _anchor()
	if vehicle != null and vehicle.ignition_required:
		_panel.draw_rect(Rect2(at, SIZE), Color(0.04, 0.04, 0.05, 0.75))
		_panel.draw_rect(Rect2(at, SIZE), Color(0.6, 0.6, 0.55), false, 2.0)
		var centre: Vector2 = at + Vector2(SIZE.x / 2.0, 40.0)
		_panel.draw_arc(centre, 30.0, PI, TAU, 32, Color(0.5, 0.5, 0.45), 3.0)
		var angle: float = PI + needle * PI
		_panel.draw_line(centre, centre + Vector2(cos(angle), sin(angle)) * 27.0, Color(0.95, 0.35, 0.2), 3.0)
		_panel.draw_circle(centre, 4.0, Color(0.8, 0.8, 0.75))
		var lamp: Color = Color(1.0, 0.25, 0.1) if reserve_lamp else Color(0.25, 0.1, 0.08)
		_panel.draw_circle(at + Vector2(18.0, 18.0), 5.0, lamp)
	if ring > 0.0:
		var middle: Vector2 = _panel.size / 2.0 + Vector2(0.0, 60.0)
		_panel.draw_arc(middle, 22.0, -PI / 2.0, -PI / 2.0 + TAU * ring, 40, Color(1.0, 1.0, 1.0, 0.9), 4.0)
