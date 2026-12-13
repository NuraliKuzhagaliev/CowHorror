class_name RadioSet
extends StaticBody3D
## P3, the base radio (docs/GDD.md section 8 and 11): a fuse first, then a dial. On the channel of the
## duty log the live audio plays (listen only, nobody can call out); everywhere else there is static.
## The host owns the dial and the live sequence; every peer plays the static from the shared dial.

signal fused_changed(is_fused: bool)
signal heard_completed
signal sequence_step(step: StringName)

const MAX_DISTANCE: float = 3.5
const STATIC_DB: float = -14.0

@export var fuse_data: ItemData
@export var puzzle_id: StringName = &"c2_radio"
@export var hint_keys: PackedStringArray = PackedStringArray(["C2_HINT_RADIO_1", "C2_HINT_RADIO_2", "C2_HINT_RADIO_3"])

var is_fused: bool = false
var frequency: float = 146.0
## The live sequence reached its end once (the radio is "done").
var is_solved: bool = false
var has_power: bool = true

var _interactable: Interactable
var _live: StoryTimeline
var _was_tuned: bool = false
var _static: AudioStreamPlayer3D
var _ui: RadioUi
var _narrator: StoryNarrator


func _ready() -> void:
	add_to_group(&"puzzles")
	add_to_group(&"stateful")
	_interactable = get_node(^"Interactable") as Interactable
	_interactable.interacted.connect(_on_interacted)
	multiplayer.peer_connected.connect(_send_state)
	_static = AudioStreamPlayer3D.new()
	_static.stream = SynthSounds.get_sound("static")
	_static.max_distance = 18.0
	_static.unit_size = 3.0
	_static.bus = Settings.BUS_SFX
	_static.volume_db = -80.0
	add_child(_static)
	_static.play()
	_update_prompt()


func setup(story_narrator: StoryNarrator) -> void:
	_narrator = story_narrator


func is_tuned() -> bool:
	return is_fused and has_power and Ch2Rules.is_tuned(frequency, SeedService.seed_value)


## Host: the power went off or came back.
func set_power(on: bool) -> void:
	_apply_power.rpc(on)


func _process(_delta: float) -> void:
	var loud: bool = is_fused and has_power and not is_tuned()
	var closeness: float = clampf(1.0 - Ch2Rules.channel_distance(frequency) / 2.0, 0.0, 1.0)
	_static.volume_db = lerpf(STATIC_DB - 12.0, STATIC_DB, closeness) if loud else (-30.0 if is_tuned() else -80.0)
	_static.pitch_scale = lerpf(0.8, 1.2, fmod(frequency, 1.0))


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	var tuned: bool = is_tuned()
	if tuned and not _was_tuned:
		_live = StoryTimeline.new()
		for step: Array in Ch2Rules.RADIO_STEPS:
			_live.add(float(step[0]), step[1] as StringName)
	_was_tuned = tuned
	if not tuned or _live == null:
		return
	for step: StringName in _live.advance(delta):
		_do_step(step)


## Host: advances the live sequence (the physics tick calls this; tests may too).
func advance_live(delta: float) -> void:
	_physics_process(delta)


func _do_step(step: StringName) -> void:
	sequence_step.emit(step)
	if _narrator == null:
		_finish_if(step)
		return
	match step:
		&"chew":
			_narrator.cue("synth:chew", global_position, 2.0, 0.9, 25.0, 6.0)
			_narrator.say("C2_SPK_RADIO", "C2_CAP_CHEW", StoryNarrator.NARRATOR_COLOUR)
		&"bell":
			_narrator.cue(StoryNarrator.BELL, global_position, -6.0, 1.0, 25.0, 3.0)
			_narrator.say("C2_SPK_RADIO", "C2_CAP_BELL", StoryNarrator.NARRATOR_COLOUR)
		&"breath":
			_narrator.cue(StoryNarrator.BREATH, global_position, 4.0, 0.7, 25.0, 6.0)
			_narrator.say("C2_SPK_RADIO", "C2_CAP_BREATH", StoryNarrator.NARRATOR_COLOUR)
		&"voice":
			_narrator.say("C2_SPK_BEKOV", "C2_BEK_004", StoryNarrator.BEKOV_COLOUR)
		&"hum":
			_narrator.cue(StoryNarrator.HUM, global_position, 0.0, 0.8, 25.0, 8.0)
			_narrator.say("C2_SPK_RADIO", "C2_CAP_HUM", StoryNarrator.NARRATOR_COLOUR)
		&"click":
			_narrator.cue("click", global_position, 0.0, 1.0, 20.0)
	_finish_if(step)


func _finish_if(step: StringName) -> void:
	if step == &"click" and not is_solved:
		_apply_solved.rpc()
		heard_completed.emit()


# ---- using it -----------------------------------------------------------------------------

func _on_interacted(player: Player) -> void:
	if not multiplayer.is_server():
		return
	if not is_fused:
		var spare: WorldItem = player.inventory.find_item(fuse_data)
		if spare == null:
			player.show_message("C2_MSG_RADIO_DEAD")
			return
		spare._apply_consumed.rpc()
		_apply_fused.rpc()
		return
	if not has_power:
		player.show_message("C2_MSG_NO_POWER")
		return
	if player.is_multiplayer_authority():
		_open_ui(player)
	else:
		_open_for.rpc_id(player.get_multiplayer_authority())


@rpc("authority", "call_remote", "reliable")
func _open_for() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node.is_multiplayer_authority():
			_open_ui(node as Player)


func _open_ui(player: Player) -> void:
	if _ui != null:
		return
	_ui = RadioUi.new()
	_ui.setup(self, player)
	get_tree().root.add_child(_ui)
	_ui.tree_exited.connect(func() -> void: _ui = null)


func has_ui_open() -> bool:
	return _ui != null


## Asks the host to put the dial here (the UI calls this).
func request_frequency(value: float) -> void:
	_set_frequency.rpc_id(1, value)


@rpc("any_peer", "call_local", "reliable")
func _set_frequency(value: float) -> void:
	if not multiplayer.is_server() or not is_finite(value) or not is_fused or not has_power:
		return
	var sender: int = multiplayer.get_remote_sender_id()
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player.get_multiplayer_authority() == sender and player.global_position.distance_to(global_position) <= MAX_DISTANCE:
			_apply_frequency.rpc(Ch2Rules.snap_frequency(value))
			return


@rpc("authority", "call_local", "reliable")
func _apply_frequency(value: float) -> void:
	frequency = value
	if multiplayer.is_server():
		_was_tuned = false


@rpc("authority", "call_local", "reliable")
func _apply_fused() -> void:
	is_fused = true
	_update_prompt()
	Sfx.play_at(self, "switch", global_position, 0.0, 1.0, 15.0)
	fused_changed.emit(true)


@rpc("authority", "call_local", "reliable")
func _apply_solved() -> void:
	is_solved = true


@rpc("authority", "call_local", "reliable")
func _apply_power(on: bool) -> void:
	has_power = on
	if multiplayer.is_server():
		_was_tuned = false
		_live = null


func get_state() -> Dictionary:
	return {"fused": is_fused, "frequency": frequency, "done": is_solved}


func set_state(state: Dictionary) -> void:
	_apply_restored.rpc(str(state.get("fused", false)) == "true", float(state.get("frequency", 146.0)) if state.get("frequency") is float or state.get("frequency") is int else 146.0, str(state.get("done", false)) == "true")


@rpc("authority", "call_local", "reliable")
func _apply_restored(fused: bool, value: float, done: bool) -> void:
	is_fused = fused
	frequency = Ch2Rules.snap_frequency(value)
	is_solved = done
	has_power = true
	_live = null
	_was_tuned = false
	_update_prompt()


func _send_state(peer_id: int) -> void:
	if multiplayer.is_server():
		_apply_restored.rpc_id(peer_id, is_fused, frequency, is_solved)


func _update_prompt() -> void:
	if _interactable != null:
		_interactable.prompt_key = "C2_PROMPT_TUNE" if is_fused else "C2_PROMPT_FIX_RADIO"
