class_name DeathDirector
extends Node
## Who is dead, when the team is doomed, and what happens next (docs/GDD.md section 13).
## Host only decides; every peer shows the same fade and messages.

signal doom_changed(is_doomed: bool)
signal fade_changed(to_black: bool, seconds: float)
## Host only: the team failed; main reloads the last checkpoint.
signal restart_requested
## Host only, permanent death only: every player is dead. The chapter plays its ending (STATIC) and finishes the game.
signal team_wiped

## The doom sequence is short and readable: 20 s at most. Placeholder until the monsters exist.
const DOOM_SECONDS: float = 6.0
const FADE_SECONDS: float = 0.8
const SPAWN_SPACING: float = 1.0

static var current: DeathDirector

var is_doomed: bool = false
## Permanent death (the forest, docs/story/NEW_MECHANICS.md M16.2): no doom, a checkpoint revives nobody, the dead stay
## dead (and are written to the save as `dead_chars`). `ChapterDirector` sets it from `Chapters.is_permadeath`.
var permanent: bool = false
## Counts the sessions, so that nothing of an old one reaches a new one.
var _session: int = 0

var _wiped: bool = false

var _doom_timer: SceneTreeTimer


## The team is doomed when dead players are at least half of it: 2 players -> 1, 3 -> 2, 4 -> 2.
static func doom_threshold(team_size: int) -> int:
	return maxi(ceili(team_size / 2.0), 1)


func _enter_tree() -> void:
	current = self
	multiplayer.peer_disconnected.connect(_on_peer_left)


func _exit_tree() -> void:
	if current == self:
		current = null


## Host only: this player is caught.
func kill(peer_id: int) -> void:
	if not multiplayer.is_server():
		return
	var player: Player = _player_of(peer_id)
	if player == null or player.is_dead:
		return
	player.inventory.drop_all()
	# A dead driver must not keep steering, and the seat is free for the living.
	var ride: Vehicle = Vehicle.of_peer(peer_id, get_tree())
	if ride != null:
		ride.release_rider(peer_id)
	_apply_dead.rpc(peer_id, true)
	if permanent:
		_record_dead(player)
		_check_wipe()
	else:
		_check_doom()


## Host only: this player goes down without counting towards doom or a restart: a story that puts the team back
## itself (it raises them again with `revive_all`).
func fall(peer_id: int) -> void:
	if multiplayer.is_server() and _player_of(peer_id) != null:
		_apply_dead.rpc(peer_id, true)


@rpc("any_peer", "call_local", "reliable")
func request_kill(peer_id: int) -> void:
	# Only for trying things out.
	# A client may only ask about itself, and only in a debug build.
	if OS.is_debug_build() and multiplayer.is_server() and multiplayer.get_remote_sender_id() == peer_id:
		kill(peer_id)


## Host only: a reload of the world: nobody is dead and no doom is running.
func reset() -> void:
	if not multiplayer.is_server():
		return
	_wiped = false
	if is_doomed:
		_cancel_doom()
	for player: Player in _players():
		if player.is_dead:
			_apply_dead.rpc(player.get_multiplayer_authority(), false)


## The session is over (back to the menu, a new game): a doom or a restart still on its way no longer counts.
func abandon() -> void:
	_session += 1
	_doom_timer = null
	_wiped = false
	_apply_doom(false)
	_apply_fade(false)


## A smaller team may no longer be doomed.
func _on_peer_left(_peer_id: int) -> void:
	if not multiplayer.is_server():
		return
	await get_tree().create_timer(0.5).timeout
	var team: int = _players().size()
	if permanent:
		_check_wipe()
	elif is_doomed and dead_count() < doom_threshold(team):
		_cancel_doom()
	elif team > 0 and not is_doomed:
		# A smaller team has a lower doom bar: three with one dead is fine, two with one dead is not.
		if dead_count() >= team:
			_fail_team()
		elif team > 1:
			# Not for a single living player: `_check_doom` takes a team of one for a death.
			_check_doom()


## Host only: a checkpoint was reached. The dead come back there, and a doom in progress is off.
func on_checkpoint(spawn: Vector3) -> void:
	if not multiplayer.is_server() or permanent:
		return
	if is_doomed:
		_cancel_doom()
	revive_all(spawn)


## Host only: every dead player gets up at the spawn point.
func revive_all(spawn: Vector3) -> void:
	var players: Array[Player] = _players()
	for slot: int in players.size():
		var player: Player = players[slot]
		if player.is_dead:
			_apply_dead.rpc(player.get_multiplayer_authority(), false)
			player.respawn.rpc_id(player.get_multiplayer_authority(), spawn + Vector3.RIGHT * SPAWN_SPACING * slot)


func dead_count() -> int:
	var count: int = 0
	for player: Player in _players():
		if player.is_dead:
			count += 1
	return count


## Host only: puts the dead of a saved run back to death (a restore in a chapter with permanent death).
func apply_saved_dead() -> void:
	if not multiplayer.is_server() or ChapterDirector.current == null:
		return
	var dead: Variant = ChapterDirector.current.flag(&"dead_chars", [])
	if not dead is Array:
		return
	for player: Player in _players():
		if not player.is_dead and (dead as Array).has(PlayerRegistry.CHARACTERS[player.character]):
			player.inventory.drop_all()
			_apply_dead.rpc(player.get_multiplayer_authority(), true)
	if permanent:
		_check_wipe()


## Adds the character to the story flag `dead_chars` and to the save file at once, so quitting does not undo it.
func _record_dead(player: Player) -> void:
	var director: ChapterDirector = ChapterDirector.current
	if director == null:
		return
	var key: String = PlayerRegistry.CHARACTERS[player.character]
	var dead: Array = []
	var stored: Variant = director.flag(&"dead_chars", [])
	if stored is Array:
		dead = (stored as Array).duplicate()
	if dead.has(key):
		return
	dead.append(key)
	director.set_flag(&"dead_chars", dead)
	if CheckpointService.current != null:
		CheckpointService.current.record_dead_chars(dead)


## Host only: nobody is left alive (a smaller team counts too): the wipe is announced once.
func _check_wipe() -> void:
	var team: int = _players().size()
	if team > 0 and not _wiped and dead_count() >= team:
		_wiped = true
		team_wiped.emit()


func _check_doom() -> void:
	var team: int = _players().size()
	if team == 1:
		_fail_team()
	elif dead_count() >= doom_threshold(team) and not is_doomed:
		_start_doom()


func _start_doom() -> void:
	_apply_doom.rpc(true)
	_doom_timer = get_tree().create_timer(DOOM_SECONDS)
	_doom_timer.timeout.connect(_finish_doom.bind(_doom_timer))


func _cancel_doom() -> void:
	_doom_timer = null
	_apply_doom.rpc(false)


## The survivors are caught too, and the team starts again.
func _finish_doom(timer: SceneTreeTimer) -> void:
	if timer != _doom_timer or not is_doomed:
		return
	_doom_timer = null
	for player: Player in _players():
		if not player.is_dead:
			_apply_dead.rpc(player.get_multiplayer_authority(), true)
	_apply_doom.rpc(false)
	_fail_team()


## Host only: the story cannot go on (the only truck is a wreck): back to the checkpoint, though nobody died.
func start_again() -> void:
	if multiplayer.is_server():
		_fail_team()


func _fail_team() -> void:
	var session: int = _session
	_apply_fade.rpc(true)
	await get_tree().create_timer(FADE_SECONDS).timeout
	if session != _session:
		return
	restart_requested.emit()
	await get_tree().create_timer(FADE_SECONDS * 2.0).timeout
	if session == _session:
		_apply_fade.rpc(false)


@rpc("authority", "call_local", "reliable")
func _apply_dead(peer_id: int, dead: bool) -> void:
	var player: Player = _player_of(peer_id)
	if player != null:
		# Whose neck the farmer has broken makes no sound any more.
		if dead and not player.is_dead and not (player.carrier != null and player.carrier.pose == CarrySeat.Pose.HELD_UP):
			Sfx.play_at(player, "hurt", player.global_position + Vector3.UP, 4.0, 1.0, 30.0)
		player.set_dead(dead)


@rpc("authority", "call_local", "reliable")
func _apply_doom(on: bool) -> void:
	is_doomed = on
	doom_changed.emit(on)


@rpc("authority", "call_local", "reliable")
func _apply_fade(to_black: bool) -> void:
	fade_changed.emit(to_black, FADE_SECONDS)


func _players() -> Array[Player]:
	var players: Array[Player] = []
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		players.append(node as Player)
	players.sort_custom(func(a: Player, b: Player) -> bool: return a.get_multiplayer_authority() < b.get_multiplayer_authority())
	return players


func _player_of(peer_id: int) -> Player:
	for player: Player in _players():
		if player.get_multiplayer_authority() == peer_id:
			return player
	return null
