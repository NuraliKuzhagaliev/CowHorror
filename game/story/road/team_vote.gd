class_name TeamVote
extends CanvasLayer
## "Go on?" for the whole team before a jump to the next place: whoever asks counts as yes, the others answer
## with Y or N, and everybody sees how many have agreed. A single refusal calls it off; whoever says nothing for
## ANSWER_SECONDS goes along, so a player away from the keyboard does not hold the others. The host decides.

signal passed

## After a refusal nobody is asked again for this long.
const COOLDOWN: float = 8.0
const ANSWER_SECONDS: float = 20.0

var is_open: bool = false
## Host: peers that said yes.
var agreed: Dictionary[int, bool] = {}

var _label: Label
## Who said yes, of how many.
var _votes: Array[int] = [0, 0]
var _quiet: float = 0.0
var _open_for: float = 0.0
var _answered: bool = false


func _ready() -> void:
	name = "TeamVote"
	layer = 5
	_label = Label.new()
	_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_label.offset_top = 48.0
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override(&"font_size", 28)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.add_theme_constant_override(&"outline_size", 8)
	_label.visible = false
	add_child(_label)


func _process(delta: float) -> void:
	_quiet = maxf(_quiet - delta, 0.0)
	if is_open and multiplayer.is_server():
		_open_for += delta
		# Somebody left or fell meanwhile: the rest may now be everybody.
		_check()


## Host: `peer` has reached the end. Asks everyone; with one player it passes at once.
func propose(peer: int) -> void:
	if not multiplayer.is_server() or is_open or _quiet > 0.0:
		return
	agreed = {peer: true}
	is_open = true
	_open_for = 0.0
	_show.rpc(agreed.size(), _voters().size(), peer)
	_check()


func _voters() -> Array[int]:
	var out: Array[int] = []
	for player: Player in Graybox.players(get_tree()):
		out.append(player.get_multiplayer_authority())
	return out


func _check() -> void:
	var voters: Array[int] = _voters()
	var yes: int = voters.filter(func(peer: int) -> bool: return agreed.has(peer)).size()
	if not voters.is_empty() and (yes >= voters.size() or _open_for >= ANSWER_SECONDS):
		_close.rpc()
		passed.emit()


## Host: what `peer` answered.
func answer(peer: int, yes: bool) -> void:
	if not multiplayer.is_server() or not is_open or not _voters().has(peer):
		return
	if not yes:
		_quiet = COOLDOWN
		_close.rpc()
		return
	agreed[peer] = true
	_show.rpc(agreed.size(), _voters().size(), 0)
	_check()


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if not is_open or _answered or key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_Y or key.physical_keycode == KEY_N:
		_answered = true
		_send.rpc_id(1, key.physical_keycode == KEY_Y)


@rpc("any_peer", "call_local", "reliable")
func _send(yes: bool) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	answer(sender if sender != 0 else multiplayer.get_unique_id(), yes)


@rpc("authority", "call_local", "reliable")
func _show(yes: int, total: int, asked_by: int) -> void:
	if not is_open:
		_answered = false
	is_open = true
	if asked_by == multiplayer.get_unique_id():
		_answered = true
	_votes = [yes, total]
	_write()
	_label.visible = total > 1


func _write() -> void:
	_label.text = tr("UI_VOTE_NEXT") % _votes


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_open:
		_write()


@rpc("authority", "call_local", "reliable")
func _close() -> void:
	is_open = false
	_label.visible = false
