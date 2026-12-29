extends GutTest
## Nothing on the screen lies over something else that is there at the same time, and nothing is said that says nothing.

const HUD: PackedScene = preload("res://ui/hud/hud.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const SCREENS: Array[Vector2] = [Vector2(426.0, 240.0), Vector2(640.0, 360.0), Vector2(640.0, 480.0), Vector2(860.0, 360.0)]


func _hud() -> Hud:
	return add_child_autofree(HUD.instantiate()) as Hud


func test_the_gauge_of_the_truck_is_beside_the_words() -> void:
	var hud: Hud = _hud()
	var words: Control = hud.get_node(^"%Subtitle") as Control
	var message: Control = hud.get_node(^"%Message") as Control
	for view: Vector2 in SCREENS:
		var box: Rect2 = VehicleDash.box_in(view)
		assert_gt(box.position.x, words.anchor_right * view.x, "right of the subtitles at %s" % view)
		assert_gt(box.position.y, message.anchor_bottom * view.y, "under the messages at %s" % view)
		assert_true(Rect2(Vector2.ZERO, view).encloses(box))


## Alone there is nobody to look on with.
func test_the_dead_watch_somebody_or_read_nothing() -> void:
	var hud: Hud = _hud()
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	add_child_autofree(player)
	hud.bind(player)
	player.is_dead = true
	await wait_process_frames(2)
	assert_eq((hud.get_node(^"%Prompt") as Label).text, "")
	var other: Player = PLAYER.instantiate() as Player
	other.name = "2"
	other.character = 1
	add_child_autofree(other)
	await wait_process_frames(2)
	assert_string_contains((hud.get_node(^"%Prompt") as Label).text, tr(PlayerRegistry.CHARACTERS[1]))
	hud.unbind()

