class_name NoiseSystem
extends Node3D
## Everything a monster could hear goes through here, on the host only
## (docs/TECH_ARCHITECTURE.md section 8, radii in docs/MOVEMENT_CONTROLS.md section 6).

signal noise_made(at: Vector3, radius: float, kind: Kind, source_peer: int)

enum Kind { FOOTSTEP, LANDING, DOOR, ITEM, VOICE, GASP, HERD, ENGINE, CLIMB, CREAK }

## F3 in debug builds shows each noise as a sphere of its radius.
const DEBUG_KEY: Key = KEY_F3
const DEBUG_SECONDS: float = 0.6
const DOOR_RADIUS: float = 6.0
const SLAM_RADIUS: float = 15.0

static var current: NoiseSystem

var show_debug: bool = false


## Safe to call anywhere: nothing happens on a client or without a system.
static func report(at: Vector3, radius: float, kind: Kind, source_peer: int = 0) -> void:
	if current != null and radius > 0.0 and current.multiplayer.is_server():
		current.emit(at, radius, kind, source_peer)


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if OS.is_debug_build() and key.pressed and not key.echo and key.keycode == DEBUG_KEY:
		show_debug = not show_debug


func emit(at: Vector3, radius: float, kind: Kind, source_peer: int = 0) -> void:
	noise_made.emit(at, radius, kind, source_peer)
	if show_debug:
		_show_sphere(at, radius)


func _show_sphere(at: Vector3, radius: float) -> void:
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 24
	mesh.rings = 12
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.albedo_color = Color(1.0, 0.6, 0.1, 0.12)
	mesh.material = paint
	var sphere: MeshInstance3D = MeshInstance3D.new()
	sphere.mesh = mesh
	sphere.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sphere)
	sphere.global_position = at
	get_tree().create_timer(DEBUG_SECONDS, false).timeout.connect(sphere.queue_free)
