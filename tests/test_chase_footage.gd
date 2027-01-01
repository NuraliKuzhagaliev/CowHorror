extends GutTest
## Somebody rides after him with his mug, and the camera on his rack looks back at them: that is filmed once, for the tape. Not when he
## rides after them, not when nobody is in the picture, and a scrap of it does not count.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const STEP: float = 0.1

var _footage: ArmanFootage
var _mug: MugGame
var _chase: ChaseFootage
var _player: Player


func before_each() -> void:
	ArmanReel.clear()
	_footage = ArmanFootage.create(self)
	_footage.set_process(false)
	_footage.camcorder = ArmanCamcorder.new()
	add_child(_footage.camcorder)
	_footage.camcorder.global_position = Vector3.UP * 1.1
	_mug = autofree(MugGame.new()) as MugGame
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	add_child(_player)
	_player.set_physics_process(false)
	_player.global_position = Vector3(0.0, 0.0, -6.0)
	_chase = ChaseFootage.new(_footage, _mug)


func after_each() -> void:
	_player.free()
	_footage.camcorder.free()
	_footage.free()
	ArmanReel.clear()


## The lens gives pictures by itself, as many as there is time for.
func _run(seconds: float, gives: bool = true) -> void:
	var clock: float = 0.0
	for step: int in roundi(seconds / STEP):
		clock += STEP
		if _footage.is_filming_clip():
			if gives and clock >= ArmanFootage.CLIP_EVERY:
				clock = 0.0
				_footage._clip.append(PackedByteArray([1]))
			_footage._clip_left -= STEP
			if _footage._clip_left <= 0.0:
				_footage.end_clip()
		_chase.tick(STEP, [_player] as Array[Player])


func test_whoever_chases_him_is_on_tape_once() -> void:
	_mug.stage = MugGame.Stage.TAG
	_run(1.0)
	assert_false(_footage.is_filming_clip(), "he has it himself")
	_mug.holder = 1
	_run(0.2)
	assert_true(_footage.is_filming_clip())
	_run(ChaseFootage.SECONDS + 0.5)
	assert_gte(ArmanReel.count(ArmanReel.CHASING_THE_MUG), RoadScenes.CHASE_AT_LEAST)
	_run(1.0)
	assert_false(_footage.is_filming_clip(), "once")


func test_out_of_the_picture_nobody_is_filmed_and_a_scrap_is_tried_again() -> void:
	_mug.stage = MugGame.Stage.TAG
	_mug.holder = 1
	_player.global_position = Vector3(0.0, 0.0, 6.0)
	_run(1.0)
	assert_false(_footage.is_filming_clip(), "ahead of him")
	_player.global_position = Vector3(0.0, 0.0, -6.0)
	_run(0.5)
	assert_true(_footage.is_filming_clip())
	_player.global_position = Vector3(9.0, 0.0, 6.0)
	_run(ChaseFootage.LOST_FOR + 0.3)
	assert_false(_footage.is_filming_clip())
	assert_lt(ArmanReel.count(ArmanReel.CHASING_THE_MUG), RoadScenes.CHASE_AT_LEAST)
	_player.global_position = Vector3(0.0, 0.0, -6.0)
	_run(0.3)
	assert_true(_footage.is_filming_clip(), "again")


func test_another_recording_is_never_broken_off_for_it() -> void:
	_mug.stage = MugGame.Stage.TAG
	_mug.holder = 1
	_footage.film_clip(ArmanReel.BY_THE_RIVER, 60.0)
	_run(1.0)
	assert_eq(_footage._clip_key, ArmanReel.BY_THE_RIVER)
	_footage.end_clip()
	_chase.tick(STEP, [_player] as Array[Player])
	assert_eq(_footage._clip_key, ArmanReel.CHASING_THE_MUG)
	_footage.film_clip(ArmanReel.BY_THE_RIVER, 60.0)
	_run(3.0)
	assert_eq(_footage._clip_key, ArmanReel.BY_THE_RIVER, "his last words end the chase, not the other way round")


func test_the_chase_ends_only_its_own_recording() -> void:
	_mug.stage = MugGame.Stage.TAG
	_mug.holder = 1
	_run(0.3)
	assert_eq(_footage.clip_running(), ArmanReel.CHASING_THE_MUG)
	_footage.film_clip(ArmanReel.BY_THE_RIVER, 60.0)
	_player.global_position = Vector3(9.0, 0.0, 6.0)
	_run(ChaseFootage.LOST_FOR + 1.0)
	assert_eq(_footage.clip_running(), ArmanReel.BY_THE_RIVER, "nobody chases him any more, and the river is filmed on")
