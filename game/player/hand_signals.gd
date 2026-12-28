class_name HandSignals
extends Node
## A wave of the hand (its own key): the free hand goes up beside the head and swings, everybody sees it, and whoever films
## has it on the tape. On foot only: in a saddle and at a wheel the hands are needed. The owner waves, every peer shows it;
## the host's stories ask `is_waving`.

const NODE_NAME: String = "HandSignals"
const ACTION: StringName = &"wave"
const GESTURE: StringName = &"wave"
## So long the hand is up (seconds); not again before AGAIN.
const SECONDS: float = PosePlanner.WAVE_SECONDS
const AGAIN: float = 0.9

var player: Player

var _since: float = INF


static func create(of_player: Player) -> HandSignals:
	var made: HandSignals = HandSignals.new()
	# Named before it is added: it has RPCs.
	made.name = NODE_NAME
	made.player = of_player
	made.set_multiplayer_authority(of_player.get_multiplayer_authority())
	of_player.add_child(made)
	return made


func _process(delta: float) -> void:
	_since += delta


func _unhandled_input(event: InputEvent) -> void:
	if is_multiplayer_authority() and event.is_action_pressed(ACTION) and not event.is_echo() and wave():
		get_viewport().set_input_as_handled()


## Owner: the hand goes up. False when there is no hand for it now.
func wave() -> bool:
	if not may_wave() or _since < AGAIN:
		return false
	_apply_wave.rpc()
	return true


func may_wave() -> bool:
	return player.has_free_hands() and not is_instance_valid(player.vehicle) and not player.keys_are_taken() and not player.is_climbing


## Every peer: the hand is up now.
func is_waving() -> bool:
	return _since < SECONDS


@rpc("authority", "call_local", "reliable")
func _apply_wave() -> void:
	if _since < AGAIN * 0.5:
		return
	_since = 0.0
	player.animator.gesture(GESTURE)
	WorldSfx.play_at(self, "body_cloth", player.global_position + Vector3.UP * 1.5, -9.0, 1.3, 14.0)
