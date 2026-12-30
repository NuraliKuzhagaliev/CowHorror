class_name DeathDirector
extends Node
## Who is dead and what happens next. One rule for the whole game (the owner, 2026-12-22): whoever dies watches a living
## friend (Spectator) and gets up at the next checkpoint. Only when nobody is left alive does the team go back to the
## last checkpoint, after a short scene of the last death (DeathScene); a lone player goes back at once.
## A location calls `kill(peer)` when somebody dies, `start_again()` when the story cannot go on though nobody died, and
## leaves the rest to this node. Host only decides; every peer shows the same scene and fade.

signal doom_changed(is_doomed: bool)
signal fade_changed(to_black: bool, seconds: float)
## Host only: the team failed; main reloads the last checkpoint.
signal restart_requested
## Host only, permanent death only: every player is dead. The chapter plays its ending (STATIC) and finishes the game.
signal team_wiped
## Every peer: this one is dead and somebody else lives on.
signal friend_died(character: int)

## From a death to the start of the reload: the scene is black by then.
const SCENE_SECONDS: float = DeathScene.SHOT_SECONDS + DeathScene.BLACK_SECONDS
const FADE_SECONDS: float = 0.8
## A reload that never reports back does not leave the team in the dark for ever.
const RESTORE_LOOK: float = 0.1
const RESTORE_LIMIT: float = 30.0
const SPAWN_SPACING: float = 1.0

static var current: DeathDirector

## Nobody is left alive and the team is on its way back: the scene runs, further deaths and checkpoints do not count.
var is_doomed: bool = false
## Permanent death (no chapter uses it since 2026-12-22; it was the forest, docs/story/NEW_MECHANICS.md
## M16.2): no doom, a checkpoint revives nobody, the dead stay dead (and are written to the save as `dead_chars`). `ChapterDirector` sets it from `Chapters.is_permadeath`.
var permanent: bool = false
## Counts the sessions, so that nothing of an old one reaches a new one.
var _session: int = 0

var _wiped: bool = false
## Host: the fade and the reload are under way.
var _failing: bool = false
## Host: `restart_requested` went out for this way back.
var _is_restarting: bool = false
## Host: a save is being entered; the way back ends when `restored` is called.
var _is_restoring: bool = false
## Host: peer -> the flashlight they had when they died. It comes back with them: nobody gets up in the dark.
var _torches: Dictionary[int, WorldItem] = {}


## How many deaths send a team of this size back: all of them.
static func doom_threshold(team_size: int) -> int:
	return maxi(team_size, 1)


func _enter_tree() -> void:
	current = self
	DeathScene.register()
	multiplayer.peer_disconnected.connect(_on_peer_left)


func _exit_tree() -> void:
	if current == self:
		current = null


## Host only: this player is dead. The one way to die in the game.
func kill(peer_id: int) -> void:
	if not multiplayer.is_server():
		return
	var player: Player = _player_of(peer_id)
	if player == null or player.is_dead or is_doomed or _failing:
		return
	if DevMode.no_death:
		_save_from_death(player)
		return
	_remember_torch(player)
	player.inventory.drop_all(true)
	# A dead driver must not keep steering, and the seat is free for the living.
	var ride: Vehicle = Vehicle.of_peer(peer_id, get_tree())
	if ride != null:
		ride.release_rider(peer_id)
	_apply_dead.rpc(peer_id, true)
	if permanent:
		_record_dead(player)
		_check_wipe()
	elif _is_nobody_left():
		_lose_the_team(player)
	else:
		player.show_message("MSG_DEAD_WAITS")
		_tell_of_death.rpc(player.character)


## Developer mode: nobody dies. Whoever would have is put where they last stood safely, or it would go on for ever.
func _save_from_death(player: Player) -> void:
	player.show_message("DEV_SAVED")
	# A kill scene may have left the body lying: raising it again puts its look right.
	_apply_dead.rpc(player.get_multiplayer_authority(), false)
	if StressDirector.current != null:
		StressDirector.current.relieve(player.get_multiplayer_authority(), 100.0)
	var bounds: MapBounds = MapBounds.of(player)
	if bounds != null:
		bounds.bring_to_safety(player)


## Host: somebody came into the running game. They look on, as the dead do, until the next checkpoint.
func look_on(peer_id: int) -> void:
	if not multiplayer.is_server() or _player_of(peer_id) == null:
		return
	_apply_dead.rpc(peer_id, true)
	_player_of(peer_id).show_message("MSG_JOINED_WAITS")


## Host: who is dead, to somebody who has just come in.
func send_to(peer_id: int) -> void:
	for player: Player in _players():
		if player.is_dead:
			_apply_dead.rpc_id(peer_id, player.get_multiplayer_authority(), true)


## Host only: this player goes down and nothing else happens, even if it was the last one: for a story that puts the
## team back itself (it raises them again with `revive_all`).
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
	_torches.clear()
	if is_going_back() and not _is_restarting:
		# Somebody reloads by hand while the scene still runs: its own restart must not come on top.
		_session += 1
		_failing = false
		_apply_fade.rpc(false)
	if is_doomed:
		_apply_doom.rpc(false)
	for player: Player in _players():
		if player.is_dead:
			_apply_dead.rpc(player.get_multiplayer_authority(), false)


## Host only: a save is being entered: the team is on its way until `restored`, however long the level loads.
func restoring() -> void:
	_is_restoring = multiplayer.is_server()


## Host only: the saved world is in place (or could not be entered).
func restored() -> void:
	_is_restoring = false


## The session is over (back to the menu, a new game): a doom or a restart still on its way no longer counts.
func abandon() -> void:
	_session += 1
	_wiped = false
	_failing = false
	_is_restarting = false
	_is_restoring = false
	DevMode.no_death = false
	_apply_doom(false)
	_apply_fade(false)


## The last living player may have left: whoever stays behind is dead. A team on its way back stays on it.
func _on_peer_left(_peer_id: int) -> void:
	if not multiplayer.is_server():
		return
	var session: int = _session
	await get_tree().create_timer(0.5, false).timeout
	if permanent:
		_check_wipe()
	elif session == _session and not is_going_back() and _is_nobody_left():
		_lose_the_team(_players()[0])


func _is_nobody_left() -> bool:
	var team: int = _players().size()
	return team > 0 and dead_count() >= doom_threshold(team)


## Host only: a checkpoint was reached: the dead get up there. On the way back nothing is reached any more.
func on_checkpoint(spawn: Vector3) -> void:
	if multiplayer.is_server() and not permanent and not is_doomed and not _failing:
		revive_all(spawn)


## The team is on its way back to the last checkpoint: nothing that happens now is kept.
func is_going_back() -> bool:
	return is_doomed or _failing


## Host only: every dead player gets up at the spawn point.
func revive_all(spawn: Vector3) -> void:
	var players: Array[Player] = _players()
	for slot: int in players.size():
		var player: Player = players[slot]
		if player.is_dead:
			_apply_dead.rpc(player.get_multiplayer_authority(), false)
			Arrivals.send(player, spawn + Vector3.RIGHT * SPAWN_SPACING * slot)
			_give_torch_back(player)
	_torches.clear()


func _remember_torch(player: Player) -> void:
	var torch: WorldItem = player.inventory.best_torch()
	if torch != null:
		_torches[player.get_multiplayer_authority()] = torch


## Not when a friend has taken it meanwhile.
func _give_torch_back(player: Player) -> void:
	var torch: WorldItem = _torches.get(player.get_multiplayer_authority()) as WorldItem
	if is_instance_valid(torch) and torch.state == WorldItem.State.IN_WORLD:
		player.inventory.pick_up(torch)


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
			player.inventory.drop_all(true)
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


## Host only: a team sees how its last one died, then everybody goes back. A lone player goes back at once.
func _lose_the_team(victim: Player) -> void:
	_apply_doom.rpc(true)
	if _players().size() > 1:
		var session: int = _session
		DeathScene.play(victim)
		await get_tree().create_timer(SCENE_SECONDS, false).timeout
		# The host went back to the menu, or loaded a save, meanwhile.
		if session != _session or not is_doomed:
			return
	_fail_team()


## Host only: the story cannot go on (the only truck is a wreck): back to the checkpoint, though nobody died.
func start_again() -> void:
	if multiplayer.is_server() and not is_going_back():
		_fail_team()


func _fail_team() -> void:
	var session: int = _session
	_failing = true
	_apply_fade.rpc(true)
	await get_tree().create_timer(FADE_SECONDS, false).timeout
	if session != _session:
		return
	_is_restarting = true
	restart_requested.emit()
	await get_tree().create_timer(FADE_SECONDS * 2.0, false).timeout
	var waited: float = 0.0
	while _is_restoring and session == _session and waited < RESTORE_LIMIT:
		await get_tree().create_timer(RESTORE_LOOK, false).timeout
		waited += RESTORE_LOOK
	if session == _session:
		_failing = false
		_is_restarting = false
		_is_restoring = false
		_apply_doom.rpc(false)
		_apply_fade.rpc(false)


@rpc("authority", "call_local", "reliable")
func _tell_of_death(character: int) -> void:
	friend_died.emit(character)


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
