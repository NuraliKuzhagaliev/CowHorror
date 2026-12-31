class_name DreamDirector
extends Node
## Who dreams. Every capture on the farm ends in a dream: the farmer's cages in the barn and the cells of the basement both
## call `sleep`. The host keeps the sleepers, gives each a world nobody else is in, gathers what wakes them (voices beside
## the body, shaking hands) and wakes them, or hears that they found the way out themselves or died in it; the sleeper's own
## machine makes the dream (Dream) and keeps its scales (DreamScale).
## The body stays where it lies on every machine: there is only one.
##
## Host: `sleep(peer)`, `set_wake_pressure(peer, 0..1)`, `wake(peer, how)`, `reset()`. Every peer: `is_asleep(peer)`.

signal fell_asleep(player: Player)
## `how`: "shadow", "fall" or "behind" (died in the dream: the heart pounds for a minute), "shaken", "loud", "found" (the way
## out of it), "over" (it lasted too long), "called" (the story).
signal woke(player: Player, how: StringName)

const SEND_EVERY: float = 0.2
## A packet of voice is felt this long (seconds): they come a few times a second.
const HEARD_LASTS: float = 0.4
## A friend shakes so many times until a sleeper wakes.
const SHAKES: int = 9
const TOUCH_SIZE: Vector3 = Vector3(0.9, 0.7, 2.0)

static var current: DreamDirector

## The viewer's own dream, or null.
var dream: Dream

## Every peer: peer -> sleeper.
var _sleepers: Dictionary[int, Sleeper] = {}
## Host: peer -> the world they dreamt of last.
var _last_theme: Dictionary[int, int] = {}
## The viewer has seen the rule of the marks shown (Dream.taught): their next dreams show it shorter.
var _knows_the_rule: bool = false
var _hidden_hud: Array[CanvasItem] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


class Sleeper:
	extends RefCounted
	var theme: int = 0
	var seed_value: int = 0
	var friends: Array[int] = []
	var touch: StaticBody3D
	## Host: seconds since they fell asleep.
	var asleep_for: float = 0.0
	## Host: what wakes them now.
	var pressure: float = 0.0
	var least: float = 0.0
	var voice: float = 0.0
	var heard: float = 0.0
	var loud_for: float = 0.0
	var since_lethal: float = INF
	var send_in: float = 0.0


static func create(level: Node3D) -> DreamDirector:
	var director: DreamDirector = DreamDirector.new()
	director.name = "Dreams"
	level.add_child(director)
	return director


func _enter_tree() -> void:
	current = self


func _ready() -> void:
	# What the dreams are made of is read with the level, not when the first one falls asleep: the host's game would stop.
	DreamKit.materials()
	DreamWarmUp.create(self)
	multiplayer.peer_connected.connect(_send_state)
	multiplayer.peer_disconnected.connect(_on_peer_left)


## The level goes: the sleepers are only players again.
func _exit_tree() -> void:
	_leave_dream()
	_sleepers.clear()
	# All of them: whoever was just waking up is no longer in the list.
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		(node as Player).set_asleep(false)
	if current == self:
		current = null


func is_asleep(peer: int) -> bool:
	return _sleepers.has(peer)


func sleepers() -> Array[int]:
	return _sleepers.keys()


## Which world a sleeper is in, or -1.
func theme_of(peer: int) -> int:
	return _sleepers[peer].theme if _sleepers.has(peer) else -1


## Host: how hard this sleeper is being woken, 0 to 1.
func pressure_of(peer: int) -> float:
	return _sleepers[peer].pressure if _sleepers.has(peer) else 0.0


# ---- falling asleep and waking ---------------------------------------------------------------------------

## Host: this player falls asleep where they are.
func sleep(peer: int) -> void:
	var player: Player = _player_of(peer)
	if not multiplayer.is_server() or player == null or player.is_dead or _sleepers.has(peer):
		return
	var taken: Array[int] = []
	for other: int in _sleepers:
		taken.append(_sleepers[other].theme)
	var theme: int = DreamRules.pick_theme(taken, _last_theme.get(peer, -1), _rng.randf())
	_last_theme[peer] = theme
	var others: Array[int] = []
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node != player:
			others.append((node as Player).character)
	_apply_sleep.rpc(peer, theme, _rng.randi_range(1, 1 << 24), DreamRules.friends(others))
	fell_asleep.emit(player)


@rpc("authority", "call_local", "reliable")
func _apply_sleep(peer: int, theme: int, seed_value: int, friends: Array[int]) -> void:
	var player: Player = _player_of(peer)
	if player == null or _sleepers.has(peer):
		return
	var sleeper: Sleeper = Sleeper.new()
	sleeper.theme = theme
	sleeper.seed_value = seed_value
	sleeper.friends = friends
	_sleepers[peer] = sleeper
	player.set_asleep(true)
	_build_touch(player, sleeper)
	if player.is_multiplayer_authority():
		_enter_dream(sleeper, player.character)


## Host: this sleeper wakes up.
func wake(peer: int, how: StringName = &"called") -> void:
	if not multiplayer.is_server() or not _sleepers.has(peer):
		return
	_apply_wake.rpc(peer)
	var player: Player = _player_of(peer)
	if player != null:
		if StressDirector.current != null and DreamRules.leaves_a_pounding_heart(how):
			StressDirector.current.pound(peer, DreamRules.POUNDING_STRESS, DreamRules.POUNDING_SECONDS)
		woke.emit(player, how)


@rpc("authority", "call_local", "reliable")
func _apply_wake(peer: int) -> void:
	if not _sleepers.has(peer):
		return
	_sleepers[peer].touch.queue_free()
	_sleepers.erase(peer)
	var player: Player = _player_of(peer)
	if player == null:
		return
	if not player.is_multiplayer_authority():
		player.set_asleep(false)
		return
	# The sleeper's own eyes shut in the dream and open in the cage.
	if is_instance_valid(dream):
		dream.fade_out()
	get_tree().create_timer(Dream.EYES_SHUT, false).timeout.connect(_open_eyes.bind(player))


func _open_eyes(player: Player) -> void:
	# Taken again or gone in this moment.
	if is_instance_valid(player) and not is_asleep(player.get_multiplayer_authority()):
		_leave_dream()
		player.set_asleep(false)


## Host: a checkpoint was loaded: everybody is awake, and nobody hears of it.
func reset() -> void:
	if not multiplayer.is_server():
		return
	_last_theme.clear()
	_apply_reset.rpc()


@rpc("authority", "call_local", "reliable")
func _apply_reset() -> void:
	for peer: int in _sleepers.keys():
		_sleepers[peer].touch.queue_free()
		_sleepers.erase(peer)
		var player: Player = _player_of(peer)
		if player != null:
			player.set_asleep(false)
	_leave_dream()


# ---- the sleeper's own machine ---------------------------------------------------------------------------

func _enter_dream(sleeper: Sleeper, own_character: int) -> void:
	_leave_dream()
	dream = Dream.create(sleeper.theme, sleeper.seed_value, sleeper.friends, _knows_the_rule, true)
	dream.own_character = own_character
	dream.taught.connect(func() -> void: _knows_the_rule = true)
	add_child(dream)
	dream.died.connect(func(reason: StringName) -> void: _ask_died.rpc_id(1, reason))
	dream.found.connect(func() -> void: _ask_found.rpc_id(1))
	VoiceChat.is_asleep = true
	VoiceChat.sleeping_ears = _hear
	for node: Node in get_tree().get_nodes_in_group(CutscenePlayer.HUD_GROUP):
		var item: CanvasItem = node as CanvasItem
		if item != null and item.visible:
			item.visible = false
			_hidden_hud.append(item)


func _leave_dream() -> void:
	VoiceChat.is_asleep = false
	VoiceChat.sleeping_ears = Callable()
	for item: CanvasItem in _hidden_hud:
		if is_instance_valid(item):
			item.visible = true
	_hidden_hud.clear()
	if is_instance_valid(dream):
		dream.queue_free()
	dream = null


func _hear(peer: int, frames: PackedVector2Array, at: Vector3) -> void:
	var me: Player = _player_of(multiplayer.get_unique_id())
	if me != null and is_instance_valid(dream):
		dream.ears.hear(peer, frames, at.distance_to(me.global_position))


@rpc("authority", "call_local", "unreliable_ordered")
func _apply_pressure(value: float) -> void:
	if is_instance_valid(dream) and is_finite(value):
		dream.set_pressure(value)


## A sleeper died in the dream. Believed only when it could have killed; otherwise the dream goes on.
@rpc("any_peer", "call_local", "reliable")
func _ask_died(reason: StringName) -> void:
	if not multiplayer.is_server():
		return
	var peer: int = _sender()
	if not _sleepers.has(peer):
		return
	if DreamRules.believes_death(reason, _sleepers[peer].since_lethal, _sleepers[peer].asleep_for):
		wake(peer, reason)
	elif _is_there(peer):
		_apply_go_on.rpc_id(peer)


## A sleeper found the way out of their dream. The way itself is known on their machine only, as the whole dream is;
## the host believes it from the time on in which it can have been walked.
@rpc("any_peer", "call_local", "reliable")
func _ask_found() -> void:
	if not multiplayer.is_server():
		return
	var peer: int = _sender()
	if not _sleepers.has(peer):
		return
	if DreamRules.believes_way_out(_sleepers[peer].asleep_for):
		wake(peer, &"found")
	elif _is_there(peer):
		_apply_go_on.rpc_id(peer)


@rpc("authority", "call_local", "reliable")
func _apply_go_on() -> void:
	if is_instance_valid(dream):
		dream.go_on()


# ---- what wakes them (host) --------------------------------------------------------------------------------

## Host: the story wakes this sleeper at least so hard.
func set_wake_pressure(peer: int, value: float) -> void:
	if multiplayer.is_server() and _sleepers.has(peer):
		_sleepers[peer].least = clampf(value, 0.0, 1.0)


func _physics_process(delta: float) -> void:
	_follow_bodies()
	if not multiplayer.is_server() or _sleepers.is_empty():
		return
	_listen()
	for peer: int in _sleepers.keys():
		var player: Player = _player_of(peer)
		if player == null or player.is_dead or player.carrier != null:
			wake(peer)
			continue
		_tick(peer, _sleepers[peer], delta)


func _tick(peer: int, sleeper: Sleeper, delta: float) -> void:
	sleeper.asleep_for += delta
	sleeper.voice = DreamRules.follow_voice(sleeper.voice, sleeper.heard, delta)
	sleeper.heard = move_toward(sleeper.heard, 0.0, delta / HEARD_LASTS)
	var shaken: float = _touch_of(sleeper).progress
	sleeper.pressure = DreamRules.pressure(sleeper.least, sleeper.voice, shaken)
	sleeper.since_lethal = 0.0 if DreamRules.is_lethal(sleeper.pressure) else sleeper.since_lethal + delta
	sleeper.loud_for = sleeper.loud_for + delta if sleeper.voice >= DreamRules.LOUD_FROM else 0.0
	if DreamRules.must_end(sleeper.asleep_for, sleeper.loud_for):
		wake(peer, &"over" if sleeper.loud_for < DreamRules.LOUD_SECONDS else &"loud")
		return
	sleeper.send_in -= delta
	if sleeper.send_in <= 0.0:
		sleeper.send_in = SEND_EVERY
		if _is_there(peer):
			_apply_pressure.rpc_id(peer, sleeper.pressure)


## Every peer: what one takes hold of lies where the body lies (the story may move a sleeper).
func _follow_bodies() -> void:
	for peer: int in _sleepers:
		var player: Player = _player_of(peer)
		if player != null:
			_sleepers[peer].touch.position = player.global_position + Vector3.UP * TOUCH_SIZE.y / 2.0


## Whether a message can reach this peer (they may be leaving just now).
func _is_there(peer: int) -> bool:
	return peer == multiplayer.get_unique_id() or multiplayer.get_peers().has(peer)


## The voices of everybody who is awake are followed (players come and go).
func _listen() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var voice: VoiceChat = node.get_node_or_null(^"%Voice") as VoiceChat
		if voice != null and not voice.spoke.is_connected(_on_spoke):
			voice.spoke.connect(_on_spoke.bind(node as Player))


func _on_spoke(level: float, speaker: Player) -> void:
	if speaker.is_dead or speaker.is_asleep:
		return
	for peer: int in _sleepers:
		var player: Player = _player_of(peer)
		if player != null:
			var felt: float = DreamRules.voice_pressure(level, speaker.global_position.distance_to(player.global_position))
			_sleepers[peer].heard = maxf(_sleepers[peer].heard, felt)


## The lying body can be taken hold of.
func _build_touch(player: Player, sleeper: Sleeper) -> void:
	var peer: int = player.get_multiplayer_authority()
	var touch: StaticBody3D = StaticBody3D.new()
	touch.name = "Touch%d_%d" % [peer, sleeper.seed_value]
	touch.collision_layer = VehicleParts.LAYER
	touch.collision_mask = 0
	touch.transform = Transform3D(Basis(Vector3.UP, player.rotation.y), player.global_position + Vector3.UP * TOUCH_SIZE.y / 2.0)
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = TOUCH_SIZE
	shape.shape = box
	touch.add_child(shape)
	var hold: Interactable = Graybox.add_interactable(touch, "F2_PROMPT_SHAKE")
	hold.kind = Interactable.Kind.HOLD
	hold.hold_seconds = DreamRules.SHAKE_SECONDS
	hold.kneels = true
	hold.interacted.connect(func(_by: Player) -> void: wake(peer, &"shaken"))
	JobMotion.add_to(hold, func(share: float) -> void: player.animator.rock(share > 0.0), JobMotion.rhythm("body_cloth", SHAKES, 0.04, 0.92, -4.0))
	add_child(touch)
	sleeper.touch = touch


static func _touch_of(sleeper: Sleeper) -> Interactable:
	return sleeper.touch.get_node(^"Interactable") as Interactable


# ---- who comes and goes --------------------------------------------------------------------------------------

func _on_peer_left(peer: int) -> void:
	if _sleepers.has(peer):
		_sleepers[peer].touch.queue_free()
		_sleepers.erase(peer)
	_last_theme.erase(peer)


## A late joiner sees who sleeps.
func _send_state(to: int) -> void:
	if multiplayer.is_server():
		for peer: int in _sleepers:
			_apply_sleep.rpc_id(to, peer, _sleepers[peer].theme, _sleepers[peer].seed_value, _sleepers[peer].friends)


func _sender() -> int:
	var sender: int = multiplayer.get_remote_sender_id()
	return sender if sender != 0 else multiplayer.get_unique_id()


func _player_of(peer: int) -> Player:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node.get_multiplayer_authority() == peer:
			return node as Player
	return null
