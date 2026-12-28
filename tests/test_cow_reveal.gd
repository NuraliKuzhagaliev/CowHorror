extends GutTest
## The lamp that was dead comes on, an ordinary cow walks under it, and it goes wrong (CowReveal).

const STEP: float = 0.05
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _level: Node3D
var _story: SteppeStory
var _reveal: CowReveal
var _player: Player


func before_each() -> void:
	_level = add_child_autofree(load("res://levels/steppe_road/steppe_road.tscn").instantiate())
	_story = _level.get(&"story") as SteppeStory
	_story.set_physics_process(false)
	_reveal = _story.reveal
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	add_child_autofree(_player)
	_player.global_position = SteppeKit.marker(_level.get(&"steppe") as Node3D, "marker_group_wait") + Vector3.UP * 0.3
	await wait_physics_frames(4)
	_story.events.skip(false)


## Runs the host's clock; the cow is moved by hand and the tweens of the pictures by theirs.
func _tick_to(seconds: float) -> void:
	while _reveal.is_running and _reveal.clock < seconds:
		_story.tick(STEP)
		_story.cow.advance(STEP)
		if _reveal._runs != null and _reveal._runs.is_valid():
			_reveal._runs.custom_step(STEP)


func _begin() -> void:
	_story._enter(SteppeStory.Phase.REVEAL)
	_reveal.begin()


func test_the_dead_lamp_comes_on_over_an_empty_road() -> void:
	var over: int = _story.lamps.nearest_to(SteppeKit.marker(_level.get(&"steppe") as Node3D, "marker_cow_stage4").x)
	assert_true(_story.lamps.out.has(over), "it died on the way here")
	_begin()
	assert_false(_story.lamps.out.has(over), "it burns again")
	_tick_to(1.2)
	assert_eq(_reveal.picture, CowReveal.Picture.LAMP)
	assert_almost_eq(_story.cow.global_position.x, _reveal.place_in(CowReveal.Picture.FACE).x - CowReveal.STEPS_IN, 0.3, "she is not there yet")
	assert_has(_story.narrator.heard, "C1_LAMP_BACK")
	assert_eq(_story.cow.leg_length, 0.0)
	assert_false(_player.feet_locked)
	_tick_to(CowReveal.LOOKS_AT - 0.1)
	assert_almost_eq(_story.cow.global_position.x, _reveal.place_in(CowReveal.Picture.FACE).x, 0.4, "she has walked into the light")
	assert_false(_story.cow.form.is_combat(), "an ordinary cow")


func test_three_flashes_and_dark_between_them() -> void:
	var lit: Array[CowReveal.Picture] = []
	var lit_for: float = 0.0
	var longest: float = 0.0
	_begin()
	_tick_to(CowReveal.LOOKS_AT + 0.05)
	assert_true(_player.feet_locked, "now nobody walks")
	while _reveal.is_running and _reveal.picture != CowReveal.Picture.RED:
		_tick_to(_reveal.clock + STEP)
		if _reveal.picture < CowReveal.Picture.FACE or _reveal.picture == CowReveal.Picture.RED:
			continue
		assert_eq(_story.cow.form.visible, _reveal.is_lit, "in the dark she is not there")
		lit_for = lit_for + STEP if _reveal.is_lit else 0.0
		longest = maxf(longest, lit_for)
		if _reveal.is_lit and not lit.has(_reveal.picture):
			lit.append(_reveal.picture)
			assert_almost_eq(_story.cow.form.decay_time, CowReveal.DECAY[_reveal.picture], 0.01)
			assert_almost_eq(_story.cow.global_position.x, _reveal.place_in(_reveal.picture).x, 0.5)
			assert_eq(_story.cow.leg_length, CowReveal.LEGS[_reveal.picture])
	assert_eq(lit, [CowReveal.Picture.FACE, CowReveal.Picture.CLAWS, CowReveal.Picture.OVER_THEM] as Array[CowReveal.Picture])
	assert_lt(longest, 0.31, "a flash, no more")
	assert_eq(_story.cow.leg_length, Zorka.GIANT_LEGS)


func test_it_ends_with_her_over_them_and_the_lamp_burst() -> void:
	var hud: Hud = (load("res://ui/hud/hud.tscn") as PackedScene).instantiate() as Hud
	add_child_autofree(hud)
	_begin()
	_tick_to(1.0)
	var slots: CanvasItem = hud.get_node(^"%Slots") as CanvasItem
	assert_eq(slots.visibility_layer, 0, "nothing on the screen")
	assert_eq((hud.get_node(^"%Subtitle") as CanvasItem).visibility_layer, 1, "but what they say")
	assert_true(_reveal.is_in_group(StressFx.SHARP_GROUP), "the edges do not throb red: the red is hers")
	_tick_to(CowReveal.OVER_AT + 1.0)
	assert_true(_reveal.is_done)
	assert_eq(slots.visibility_layer, 1)
	assert_false(_reveal.is_in_group(StressFx.SHARP_GROUP))
	assert_false(_player.feet_locked)
	assert_true(_story.lamps.out.has(_reveal._over_her), "it burst")
	assert_eq(_story.phase, SteppeStory.Phase.WALK)
	assert_true(_story.cow.is_in_tentacle_form())
	assert_true(_story.cow.form.visible)
	var stood: float = _story.cow.global_position.x
	for step: int in roundi(6.0 / STEP):
		_reveal.keep_her(STEP)
		_story.cow.advance(STEP)
	assert_almost_eq(_story.cow.global_position.x - stood, 6.0 * CowReveal.COMES_ON, 0.6, "she comes on slowly")
	assert_true(_story.cow.is_in_tentacle_form(), "and stays what she is")


## Somebody stands on this side of the bikes: she does not come upon them before they can get into a saddle.
func test_she_keeps_off_whoever_stands_nearest() -> void:
	_player.global_position.x = _reveal.place_in(CowReveal.Picture.FACE).x + 18.0
	_begin()
	_tick_to(CowReveal.OVER_AT + 1.0)
	assert_almost_eq(_player.global_position.x - _story.cow.global_position.x, CowReveal.KEEPS_OFF, 0.6)
	assert_gt(CowReveal.KEEPS_OFF - SteppeStory.HEAD_START * CowReveal.COMES_ON, SteppeStory.CLOSE - 0.1, "all of the head start is theirs")


func test_who_walks_off_towards_the_lamp_is_held() -> void:
	_begin()
	_tick_to(1.5)
	assert_false(_player.feet_locked)
	_player.global_position.x -= CowReveal.STRAYS + 1.5
	_tick_to(1.7)
	assert_true(_player.feet_locked)


func test_the_level_goes_in_the_middle_of_it() -> void:
	var hud: Hud = (load("res://ui/hud/hud.tscn") as PackedScene).instantiate() as Hud
	add_child_autofree(hud)
	_begin()
	_tick_to(CowReveal.LOOKS_AT + 0.3)
	_level.free()
	assert_false(_player.feet_locked)
	assert_eq((hud.get_node(^"%Slots") as CanvasItem).visibility_layer, 1)
