class_name ChaseFootage
extends RefCounted
## Four seconds of their own chase (docs/CHAPTER1_ALIVE.md, section 11): somebody has his mug and rides after him to hang it on him
## again, and the camcorder on his rack looks back at them. It is on the tape right before his last recording (RoadScenes). The host
## films it, once; when nobody ever chased him, or never in the picture, there is none, and the tape begins as it always did.

## Seconds of it: a little more than is shown.
const SECONDS: float = 5.2
## Only while they are this near to the lens (metres), and in the picture.
const NEAR: float = 13.0
## Whoever leaves the picture for so long is not being filmed any more.
const LOST_FOR: float = 0.8

var _footage: ArmanFootage
var _mug: MugGame
var _is_filming: bool = false
var _out_for: float = 0.0
var _is_done: bool = false


func _init(footage: ArmanFootage, mug: MugGame) -> void:
	_footage = footage
	_mug = mug


## Host: while they play by the river.
func tick(delta: float, team: Array[Player]) -> void:
	if _is_done:
		return
	var is_chased: bool = _mug.stage == MugGame.Stage.TAG and _sees(_chaser(team))
	if not _is_filming:
		if is_chased and not _footage.is_filming_clip():
			_is_filming = true
			_out_for = 0.0
			_footage.film_clip(ArmanReel.CHASING_THE_MUG, SECONDS)
		return
	_out_for = 0.0 if is_chased else _out_for + delta
	# Another recording may have taken its place (his last words by the river): that one is not ours to end.
	var is_ours: bool = _footage.clip_running() == ArmanReel.CHASING_THE_MUG
	if is_ours and _out_for < LOST_FOR:
		return
	_is_filming = false
	if is_ours:
		_footage.end_clip()
	# Too short to be shown: the next time, then.
	_is_done = ArmanReel.count(ArmanReel.CHASING_THE_MUG) >= RoadScenes.CHASE_AT_LEAST


func _chaser(team: Array[Player]) -> Player:
	for player: Player in team:
		if player.get_multiplayer_authority() == _mug.holder:
			return player
	return null


func _sees(player: Player) -> bool:
	if player == null or _footage.camcorder == null:
		return false
	var lens: Transform3D = _footage.camcorder.lens()
	return lens.origin.distance_to(player.global_position) <= NEAR and ArmanFootage.count_in_frame(lens, [player] as Array[Player]) == 1
