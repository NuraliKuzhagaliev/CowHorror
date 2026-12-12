class_name MonsterDirector
extends Node
## The pressure manager (docs/GDD.md section 9.5). Host only. It never gives a monster exact
## positions: it ends a chase that has gone too far, lets her rest backstage, sends her to the
## zone of the player she has pressured least, and plays small scary events when it is quiet.

signal scare_event(key: String)

const PEAK_MENACE: float = 85.0
const LONG_CHASE_SECONDS: float = 40.0
const CLOSE_RANGE: float = 15.0
## Per second. A chase of about half a minute reaches the peak of 85.
const RISE_SEEN: float = 4.0
const RISE_CHASED: float = 3.0
const FALL: float = 2.0
const DISPATCH_EVERY: float = 20.0
const QUIET_MENACE: float = 20.0
const SCARE_EVERY: float = 45.0
## Events from the chapter's list: a key each, played at most once per playthrough.
const SCARES: Array[String] = ["SCARE_BELL_FAR", "SCARE_KNOCKING", "SCARE_SHADOW"]

static var current: MonsterDirector

var zorka: Zorka
var difficulty: DifficultyTable = DifficultyTable.for_players(1)

var _menace: Dictionary[int, float] = {}
var _last_pressed: Dictionary[int, float] = {}
var _clock: float = 0.0
var _chase_seconds: float = 0.0
var _next_dispatch: float = DISPATCH_EVERY
var _next_scare: float = SCARE_EVERY
var _used_scares: Array[String] = []
var _players_counted: int = -1


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


## The one-hunter rule: a monster may start hunting only when no other monster is hunting.
func may_hunt(monster: Zorka) -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"monsters"):
		var other: Zorka = node as Zorka
		if other != null and other != monster and other.is_hunting():
			return false
	return true


func menace_of(peer_id: int) -> float:
	return _menace.get(peer_id, 0.0)


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	_clock += delta
	if zorka == null or not is_instance_valid(zorka):
		zorka = _find_zorka()
		return
	var players: Array[Player] = _living_players()
	var count: int = get_tree().get_nodes_in_group(&"players").size()
	if count != _players_counted:
		_players_counted = count
		difficulty = DifficultyTable.for_players(count)
	_update_menace(players, delta)
	_apply_peak_rule(delta)
	_enforce_single_hunter()
	if zorka.state == Zorka.State.PATROL and _clock >= _next_dispatch:
		_next_dispatch = _clock + DISPATCH_EVERY
		_dispatch(players)
		_dispatch_farmers(players)
	_play_scares(players)


## Menace rises while she is near with a clear view or chasing, and falls slowly otherwise.
func _update_menace(players: Array[Player], delta: float) -> void:
	# The dead and the gone no longer count.
	for peer: int in _menace.keys():
		if not players.any(func(p: Player) -> bool: return p.get_multiplayer_authority() == peer):
			_menace.erase(peer)
	for player: Player in players:
		var peer: int = player.get_multiplayer_authority()
		var rise: float = 0.0
		if zorka.state != Zorka.State.BACKSTAGE:
			if zorka.selector.current == peer and zorka.state in [Zorka.State.CHASE, Zorka.State.WINDUP, Zorka.State.CHARGE, Zorka.State.RECOVER]:
				rise = RISE_CHASED
			elif player.global_position.distance_to(zorka.global_position) <= CLOSE_RANGE or zorka.sees(peer):
				rise = RISE_SEEN
		var now: float = _menace.get(peer, 0.0)
		_menace[peer] = clampf(now + (rise if rise > 0.0 else -FALL) * delta, 0.0, 100.0)
		if rise > 0.0:
			_last_pressed[peer] = _clock


## A chase that peaked or dragged on ends: she goes backstage for a pause.
func _apply_peak_rule(delta: float) -> void:
	var chasing: bool = zorka.state in [Zorka.State.CHASE, Zorka.State.WINDUP, Zorka.State.CHARGE, Zorka.State.RECOVER]
	_chase_seconds = _chase_seconds + delta if chasing else 0.0
	if zorka.state == Zorka.State.BACKSTAGE:
		return
	var highest: float = 0.0
	for value: float in _menace.values():
		highest = maxf(highest, value)
	if highest > PEAK_MENACE or _chase_seconds > LONG_CHASE_SECONDS:
		zorka.go_backstage(pause_seconds(_random()))
		_chase_seconds = 0.0
		for peer: int in _menace.keys():
			_menace[peer] = minf(_menace[peer], 40.0)


## How long a pause lasts for a roll from 0 to 1.
func pause_seconds(roll: float) -> float:
	return lerpf(difficulty.backstage_min, difficulty.backstage_max, clampf(roll, 0.0, 1.0))


## Sends the idle cow to the zone of the least recently pressured player: the patrol point
## nearest that player, never their exact position.
func _dispatch(players: Array[Player]) -> void:
	var target: Player = least_pressured(players)
	if target != null:
		zorka.patrol_towards(target.global_position)


## No pincer: the farmer is sent to the zone of the most pressured player only while the cow is
## idle, never towards somebody who is being hunted.
func _dispatch_farmers(players: Array[Player]) -> void:
	for node: Node in get_tree().get_nodes_in_group(&"monsters"):
		var farmer: Farmer = node as Farmer
		if farmer == null or farmer.state != Zorka.State.PATROL or zorka.is_hunting():
			continue
		var target: Player = least_pressured(players)
		if target != null:
			farmer.patrol_towards(target.global_position)


## Safety net: if two monsters ever hunt at once, the one that started later gives up.
func _enforce_single_hunter() -> void:
	var hunters: Array[Zorka] = []
	for node: Node in get_tree().get_nodes_in_group(&"monsters"):
		var monster: Zorka = node as Zorka
		if monster != null and monster.is_hunting():
			hunters.append(monster)
	for index: int in range(1, hunters.size()):
		hunters[index].yield_hunt()


func least_pressured(players: Array[Player]) -> Player:
	var best: Player
	var oldest: float = INF
	for player: Player in players:
		var when: float = _last_pressed.get(player.get_multiplayer_authority(), -1.0)
		if when < oldest:
			oldest = when
			best = player
	return best


func _play_scares(players: Array[Player]) -> void:
	if _clock < _next_scare or players.is_empty():
		return
	var highest: float = 0.0
	for value: float in _menace.values():
		highest = maxf(highest, value)
	if highest > QUIET_MENACE or zorka.state != Zorka.State.PATROL:
		return
	var key: String = next_scare()
	_next_scare = _clock + SCARE_EVERY / difficulty.scare_multiplier
	if key != "":
		_apply_scare.rpc(key)


## The next unused event, or "" when all have played.
func next_scare() -> String:
	for key: String in SCARES:
		if not _used_scares.has(key):
			_used_scares.append(key)
			return key
	return ""


@rpc("authority", "call_local", "reliable")
func _apply_scare(key: String) -> void:
	scare_event.emit(key)
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node.is_multiplayer_authority():
			(node as Player).show_message(key)


func _living_players() -> Array[Player]:
	var list: Array[Player] = []
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if not (node as Player).is_dead:
			list.append(node as Player)
	return list


func _find_zorka() -> Zorka:
	for node: Node in get_tree().get_nodes_in_group(&"monsters"):
		if node is Zorka and not node is Farmer:
			return node as Zorka
	return null


func _random() -> float:
	return randf()
