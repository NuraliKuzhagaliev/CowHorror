class_name Ch5Finale
extends Node3D
## The bridge (docs/chapters/ch5_mechanics.md section 8): Zorka cuts across the field and charges
## head-on along the bridge, the car hits her, she goes into the canal, the car limps on, a short
## 3D beat, then ChapterDirector.finish_game() picks the ending. Nobody can die in it.

signal finished

const BELL_PATH: String = "res://assets/audio/sfx/cow_bell.wav"
## The car's top speed while the ending's camera work plays: it stands still.
const STOPPED_TOP_SPEED: float = 0.05

var running: bool = false
var impacted: bool = false
var elapsed: float = 0.0
var vehicle: Vehicle
var cow: Ch5ChaseCow
var beat_kind: StringName = &""

var _impact_at: float = 0.0
var _pose_clock: float = 0.0
var _cow_z: float = 0.0
var _appeared: bool = false
var _charging: bool = false
var _overlay: Control
var _truck: Node3D
var _light: Light3D
var _done: bool = false
## Seconds the end beat lasts after the impact beat: the scene's length when scenes are on.
var _end_hold: float = 0.0
var _cutscenes: CutscenePlayer


func _ready() -> void:
	_cutscenes = CutscenePlayer.ensure(self)
	_end_hold = float(Ch5Rules.FINALE["end_beat"])


## Host: the car reached the bridge trigger.
func begin(car: Vehicle) -> void:
	if not multiplayer.is_server() or running:
		return
	vehicle = car
	running = true
	elapsed = 0.0
	_start.rpc()


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server() or not running or vehicle == null:
		return
	elapsed += delta
	if not _appeared and elapsed >= float(Ch5Rules.FINALE["zorka_appears"]):
		_appeared = true
		_cow_z = float(Ch5Rules.FINALE["zorka_start_z"])
		_appear.rpc(Transform3D(Basis.looking_at(Vector3.FORWARD), Vector3(0.0, 0.0, _cow_z)))
	if _appeared and not impacted:
		_run_charge(delta)
	if impacted and not _done and elapsed >= _impact_at + float(Ch5Rules.FINALE["after_impact_beat"]) + _end_hold:
		_done = true
		_finish()


func _run_charge(delta: float) -> void:
	if elapsed >= float(Ch5Rules.FINALE["zorka_charges"]):
		_cow_z -= Zorka.CHARGE_SPEED * delta
		_pose_clock -= delta
		if _pose_clock <= 0.0:
			_pose_clock = 0.05
			_pose.rpc(Transform3D(Basis.looking_at(Vector3.FORWARD), Vector3(0.0, 0.0, _cow_z)))
	var gap: float = _cow_z - vehicle.global_position.z
	var late: bool = elapsed >= float(Ch5Rules.FINALE["snap_after"])
	if gap <= float(Ch5Rules.FINALE["impact_gap"]) or late:
		impacted = true
		_impact_at = elapsed
		_end_hold = _end_beat_seconds()
		_impact.rpc()
		_bark_after.call_deferred()


func _bark_after() -> void:
	var near: Player = null
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		near = node as Player
		break
	if near != null and DialogueDirector.current != null:
		var solo: bool = get_tree().get_nodes_in_group(&"players").size() == 1
		DialogueDirector.current.bark("CH5_SOLO_050" if solo else "CH5_GRP_050", near)


## How long the end beat runs: the ending scene's length when scenes are on, else the old fixed beat.
func _end_beat_seconds() -> float:
	var base: float = float(Ch5Rules.FINALE["end_beat"])
	if not CutscenePlayer.enabled:
		return base
	return maxf(base, CutsceneLibrary.seconds_of(CutsceneLibrary.ending_id(_picked_ending()), _scene_args()))


func _picked_ending() -> StringName:
	if ChapterDirector.current == null:
		return &"A"
	return Chapters.legacy_ending_for(ChapterDirector.current.evidence, bool(ChapterDirector.current.flag(&"barn_burned")))


## What the ending scenes need from this peer's world: where the car stands and who speaks.
func _scene_args() -> Dictionary:
	var args: Dictionary = {"car": Vector3.ZERO, "solo": get_tree().get_nodes_in_group(&"players").size() <= 1}
	var ride: Vehicle = _find_vehicle()
	if ride != null:
		args["car"] = ride.global_position
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player != null and not player.is_dead:
			args["speaker"] = PlayerRegistry.CHARACTERS[player.character]
			args["colour"] = DialogueDirector.COLOURS[player.character]
			break
	return args


func _finish() -> void:
	running = false
	# The cards take over; a scene still running (the host's clock ran out first) ends on every peer.
	_end_scene.rpc()
	finished.emit()
	if ChapterDirector.current != null:
		ChapterDirector.current.finish_game()


## Every peer drops the ending scene it is still playing (each runs it on its own clock, so it may lag).
@rpc("authority", "call_local", "reliable")
func _end_scene() -> void:
	if _cutscenes != null:
		_cutscenes.cancel()


@rpc("authority", "call_local", "reliable")
func _start() -> void:
	running = true
	var ride: Vehicle = _find_vehicle()
	if ride != null:
		vehicle = ride
		ride.max_speed = minf(ride.max_speed, float(Ch5Rules.FINALE["cap_speed"]))
		Sfx.play_at(self, "slam_wood", ride.global_position + Vector3(-8.0, 1.0, 0.0), -10.0, 0.4, 60.0)


func _find_vehicle() -> Vehicle:
	for node: Node in get_tree().get_nodes_in_group(&"vehicles"):
		return node as Vehicle
	return vehicle


@rpc("authority", "call_local", "reliable")
func _appear(where: Transform3D) -> void:
	cow = Ch5ChaseCow.new()
	cow.name = "FinaleCow"
	add_child(cow)
	cow.global_transform = where
	cow.set_target(where, true)
	cow.running = false
	cow.bellow()


@rpc("authority", "call_local", "unreliable_ordered")
func _pose(where: Transform3D) -> void:
	if cow != null and not impacted:
		cow.running = true
		cow.set_target(where)


## Every peer: the hit, the crack, Zorka over the bonnet and into the canal.
@rpc("authority", "call_local", "reliable")
func _impact() -> void:
	impacted = true
	var ride: Vehicle = _find_vehicle()
	if ride != null:
		vehicle = ride
		if ride.is_multiplayer_authority():
			ride.speed = 0.0
		ride.max_speed = float(Ch5Rules.FINALE["limp_speed"])
		Sfx.play_at(self, "slam_metal", ride.global_position, 6.0, 0.6, 80.0)
		Vfx.burst(self, ride.global_position + Vector3.UP, Color(1.0, 0.6, 0.3), 40, 7.0, 0.1)
	_show_crack()
	if cow != null:
		_throw_cow_into_canal()
	get_tree().create_timer(float(Ch5Rules.FINALE["after_impact_beat"]), false).timeout.connect(_play_end_beat)


func _throw_cow_into_canal() -> void:
	cow.running = false
	var from: Vector3 = cow.global_position
	var splash: Vector3 = Vector3(Ch5World.BRIDGE_WIDTH / 2.0 + 3.0, Ch5World.WATER_Y, from.z + 2.0)
	var tween: Tween = cow.create_tween()
	tween.tween_property(cow, "global_position", from + Vector3(0.0, 3.5, 3.0), 0.5)
	tween.tween_property(cow, "global_position", splash, 0.6)
	tween.tween_callback(func() -> void:
		Vfx.burst(self, splash + Vector3.UP * 0.3, Color(0.6, 0.75, 0.85), 40, 6.0, 0.12)
		Sfx.play_at(self, "glass_break", splash, -4.0, 0.4, 60.0)
		cow.ring_once(0.55))
	tween.tween_interval(1.5)
	tween.tween_callback(cow.queue_free)


func _show_crack() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 90
	_overlay = Crack.new()
	layer.add_child(_overlay)
	add_child(layer)
	var tween: Tween = _overlay.create_tween()
	tween.tween_interval(2.5)
	tween.tween_property(_overlay, "modulate:a", 0.0, 1.5)
	tween.tween_callback(layer.queue_free)


## The 3D end beat before the cards: A dawn and a cattle truck, B the fire glow behind, C nothing.
func _play_end_beat() -> void:
	var picked: StringName = &"A"
	if ChapterDirector.current != null:
		picked = Chapters.legacy_ending_for(ChapterDirector.current.evidence, bool(ChapterDirector.current.flag(&"barn_burned")))
	beat_kind = picked
	match picked:
		&"A":
			_beat_dawn()
		&"B":
			_beat_glow()
	if CutscenePlayer.enabled:
		_stop_the_car()
		if multiplayer.is_server():
			_cutscenes.play(CutsceneLibrary.ending_id(picked), _scene_args())


## The car stands still for the camera work (the scene's shots are fixed around it).
func _stop_the_car() -> void:
	var ride: Vehicle = _find_vehicle()
	if ride != null:
		# Not exactly 0: the steering rate divides by the top speed.
		ride.max_speed = STOPPED_TOP_SPEED
		ride.reverse_speed = 0.0


func _beat_dawn() -> void:
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.8, 0.55)
	sun.light_energy = 0.0
	sun.rotation_degrees = Vector3(-12.0, 160.0, 0.0)
	add_child(sun)
	_light = sun
	create_tween().tween_property(sun, "light_energy", 1.4, 4.0)
	var ride: Vehicle = _find_vehicle()
	if ride == null:
		return
	_truck = _make_truck()
	add_child(_truck)
	var stop: Vector3 = ride.global_position + Vector3(4.0, 0.0, 14.0)
	_truck.global_position = stop + Vector3(0.0, 0.0, 120.0)
	_truck.rotation.y = 0.0
	var tween: Tween = _truck.create_tween()
	tween.tween_property(_truck, "global_position", stop, float(Ch5Rules.FINALE["end_beat"]) - 0.5).set_ease(Tween.EASE_OUT)


func _beat_glow() -> void:
	var glow: OmniLight3D = OmniLight3D.new()
	glow.light_color = Color(1.0, 0.4, 0.12)
	glow.light_energy = 0.0
	glow.omni_range = 500.0
	add_child(glow)
	glow.global_position = Vector3(0.0, 40.0, 40.0)
	_light = glow
	create_tween().tween_property(glow, "light_energy", 6.0, 3.0)


func _make_truck() -> Node3D:
	var truck: Node3D = Node3D.new()
	truck.name = "CattleTruck"
	Ch5World.box(truck, Vector3(2.4, 2.2, 2.4), Vector3(0.0, 1.5, -3.6), Color(0.6, 0.15, 0.1), false)
	Ch5World.box(truck, Vector3(2.5, 2.6, 6.5), Vector3(0.0, 1.7, 1.2), Color(0.55, 0.5, 0.4), false)
	for slat: int in 4:
		Ch5World.box(truck, Vector3(2.6, 0.12, 6.6), Vector3(0.0, 1.0 + slat * 0.5, 1.2), Color(0.25, 0.2, 0.15), false)
	return truck


class Crack:
	extends Control
	## Red cracks spreading over the windscreen.

	func _ready() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var centre: Vector2 = size * Vector2(0.5, 0.45)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.6, 0.0, 0.0, 0.28))
		for index: int in 14:
			var angle: float = TAU * float(index) / 14.0 + 0.2
			var tip: Vector2 = centre
			for piece: int in 4:
				var next: Vector2 = tip + Vector2.from_angle(angle + sin(float(index * 7 + piece)) * 0.35) * size.y * 0.16
				draw_line(tip, next, Color(1.0, 0.2, 0.15, 0.9), 3.0 - float(piece) * 0.6)
				tip = next
