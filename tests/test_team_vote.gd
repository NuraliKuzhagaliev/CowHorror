extends GutTest
## The team is asked before the jump: one player goes at once, two must both agree, one refusal calls it off.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _vote: TeamVote


func before_each() -> void:
	_vote = add_child_autofree(TeamVote.new()) as TeamVote
	watch_signals(_vote)


func _player(peer: int) -> void:
	var made: Player = PLAYER.instantiate() as Player
	made.name = str(peer)
	made.set_multiplayer_authority(peer)
	add_child_autofree(made)


func test_alone_it_passes_at_once() -> void:
	_player(1)
	_vote.propose(1)
	assert_signal_emitted(_vote, "passed")


func test_both_must_agree() -> void:
	_player(1)
	_player(2)
	_vote.propose(1)
	assert_signal_not_emitted(_vote, "passed")
	_vote.answer(2, true)
	assert_signal_emitted(_vote, "passed")


func test_one_refusal_calls_it_off_for_a_while() -> void:
	_player(1)
	_player(2)
	_vote.propose(1)
	_vote.answer(2, false)
	assert_false(_vote.is_open)
	_vote.propose(1)
	assert_false(_vote.is_open, "not asked again at once")
	assert_signal_not_emitted(_vote, "passed")


## Somebody away from the keyboard does not hold the others for ever.
func test_silence_goes_along_after_a_while() -> void:
	_player(1)
	_player(2)
	_vote.propose(1)
	_vote._process(TeamVote.ANSWER_SECONDS - 1.0)
	assert_signal_not_emitted(_vote, "passed")
	_vote._process(1.5)
	assert_signal_emitted(_vote, "passed")
