extends Node3D
## The road to the lone tree and what happens there (chapter 1), in the real level, frame by frame, for looking at. Not shipped.
## godot --path . --fixed-fps 30 --resolution 960x540 res://tools/capture_road_live.tscn -- OUT_DIR case ...

const LEVEL: PackedScene = preload("res://levels/steppe_road/steppe_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _level: Node3D
var _story: SteppeStory
var _out: String
var _eye: Camera3D


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	_story = _level.get(&"story") as SteppeStory
	_story.set_physics_process(false)
	_eye = Camera3D.new()
	_eye.fov = 62.0
	add_child(_eye)
	await _wait(40)
	for called: String in args.slice(1):
		await call(StringName(called))
	get_tree().quit()


func _wait(frames: int) -> void:
	for frame: int in frames:
		await get_tree().process_frame


func _shot(called: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, called])


func _mark(called: String) -> Vector3:
	return SteppeKit.marker(_level.get(&"steppe") as Node3D, called)


func _spawn(peer: int, character: int, at: Vector3, towards: Vector3) -> Player:
	var player: Player = PLAYER.instantiate() as Player
	player.name = str(peer)
	player.character = character
	player.position = at
	add_child(player)
	_look(player, towards)
	return player


func _look(player: Player, at: Vector3) -> void:
	var to: Vector3 = at - (player.global_position + Vector3.UP * (player.get_node(^"%Stance") as Stance).eye_height)
	player.rotation.y = atan2(-to.x, -to.z)
	player.set_pitch(atan2(to.y, Vector2(to.x, to.z).length()))


func _from(at: Vector3, towards: Vector3) -> void:
	_eye.global_position = at
	_eye.look_at(towards)
	_eye.make_current()


# ---- the thorns -----------------------------------------------------------------------------------------------------

## On the knees at the wheel: the palm, a thorn in the tyre, one between the fingers, the tape, the flame, the pump.
func tyre() -> void:
	var bike: Vehicle = _story.thorns.bikes()[0]
	var at: Vector3 = _mark("marker_bike_01")
	bike.global_position = at + Vector3.UP * 0.1
	_story.friend.place(at + Vector3(4.0, 0.0, 5.0), 0.0)
	await _wait(20)
	bike.tyres.set_to(BikeTyres.State.FLAT)
	var wheel: Vector3 = bike.to_global(Vector3(0.05, 0.6, 0.6))
	var player: Player = _spawn(1, 1, bike.to_global(Vector3(0.95, 0.15, 0.62)), wheel)
	await _wait(12)
	player.flashlight.set_on(true)
	Input.action_press(&"interact")
	await _wait(40)
	await _shot("tyre_1_palm")
	Input.action_press(&"move_right")
	await _wait(14)
	await _shot("tyre_2_turning")
	Input.action_release(&"move_right")
	var feel: TyreFeel = bike.tyres.feel
	feel.angle = wrapf(feel.palm - feel.holes[0] - 0.42, -PI, PI)
	await _wait(3)
	await _shot("tyre_3_stub_beside_the_palm")
	for thorn: int in 2:
		feel.angle = wrapf(feel.palm - feel.holes[feel.nearest()], -PI, PI)
		while bike.tyres.get(&"_held_thorn") == null:
			await _wait(1)
		await _wait(16)
		await _shot("tyre_4_thorn_%d" % thorn)
		await _wait(16)
	await _wait(30)
	await _shot("tyre_5_tape")
	while bike.tyres.state == BikeTyres.State.PULLED:
		await _wait(1)
	Input.action_release(&"interact")
	await _wait(6)
	Input.action_press(&"interact")
	await _wait(16)
	await _shot("tyre_6_flame")
	_story.loss.hum._apply_breath()
	await _wait(18)
	await _shot("tyre_7_flame_leans")
	while bike.tyres.state == BikeTyres.State.TAPED:
		await _wait(1)
	for stroke: int in 3:
		Input.action_release(&"interact")
		await _wait(5)
		Input.action_press(&"interact")
		await _wait(5)
		await _shot("tyre_8_pump_%d" % stroke)
		await _wait(6)
	Input.action_release(&"interact")
	player.queue_free()
	await _wait(3)


## A friend at the wheel, seen from beside: the hand on the tyre of the other side of the net.
func tyre_friend() -> void:
	var bike: Vehicle = _story.thorns.bikes()[0]
	var at: Vector3 = _mark("marker_bike_01")
	bike.global_position = at + Vector3.UP * 0.1
	await _wait(20)
	bike.tyres.set_to(BikeTyres.State.FLAT)
	var friend: Player = _spawn(2, 3, bike.to_global(Vector3(0.95, 0.15, 0.62)), bike.to_global(Vector3(0.0, 0.5, 0.6)))
	var word: PlayerSync = friend.get_node(^"Sync") as PlayerSync
	word.net_position = friend.global_position
	word.net_yaw = friend.rotation.y
	word.net_crouched = true
	word.net_pitch = -0.6
	word.synchronized.emit()
	bike.tyres.interactable().set_holding(friend, true)
	_from(bike.to_global(Vector3(1.6, 1.3, 2.2)), bike.to_global(Vector3(0.3, 0.5, 0.4)))
	var lamp: OmniLight3D = OmniLight3D.new()
	add_child(lamp)
	lamp.global_position = bike.to_global(Vector3(1.6, 2.2, 1.6))
	for step: int in 5:
		word.gesture(&"work", bike.tyres.interactable().grip.global_position)
		friend.animator.gesture(&"work", bike.tyres.interactable().grip.global_position)
		await _wait(12)
	await _shot("tyre_friend")
	friend.queue_free()
	lamp.queue_free()
	await _wait(2)
