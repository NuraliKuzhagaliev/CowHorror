class_name MonsterDirector
extends Node
## The pressure manager (docs/GDD.md section 9.5). Host only. It never gives a monster exact
## positions: it ends a chase that has gone too far, lets her rest backstage, sends her to the
## zone of the player she has pressured least, and plays small scary events when it is quiet.

signal scare_event(key: String)
## An escape was counted in a zone (a chase ended by give-up, the target alive).
signal escaped(zone: String, count: int)

const PEAK_MENACE: float = 85.0
const LONG_CHASE_SECONDS: float = 40.0
const CLOSE_RANGE: float = 15.0
## Per second. A chase of about half a minute reaches the peak of 85.
const RISE_SEEN: float = 4.0
const RISE_CHASED: float = 3.0
const FALL: float = 2.0
const DISPATCH_EVERY: float = 20.0
## A hunt of a monster with a day of its own lasts at least so long, however tense its prey was before.
const SHORTEST_HUNT: float = 12.0
const QUIET_MENACE: float = 20.0
const SCARE_EVERY: float = 45.0
const IGNORED_FULL_SECONDS: float = 60.0
## Events from the chapter's list: a key each, played at most once per playthrough.
const CHASING: Array = [Zorka.State.CHASE, Zorka.State.WINDUP, Zorka.State.CHARGE, Zorka.State.RECOVER]
## The default list (every level played without a story director).
const SCARES: Array[String] = ["SCARE_BELL_FAR", "SCARE_KNOCKING", "SCARE_SHADOW"]
## docs/GDD.md 9.5: a list of events for each chapter that has the Director's cow (MA-36). Chapters 1 and 2 have none
## (their cow is scripted). The keys are translation keys in localization/strings.csv.
const SCARES_BY_CHAPTER: Dictionary[int, Array] = {
	3: ["SCARE_DOG_CHAIN", "SCARE_WINDOW_LIGHT", "SCARE_GATE_CREAK"],
	4: ["SCARE_BRANCH_SNAP", "SCARE_BELL_CIRCLE", "SCARE_WALKIE_BREATH"],
}
## The events of the retired story's chapters 4 and 5: still valid keys of an old save.
const LEGACY_SCARES: Array[String] = [
	"SCARE_FARM_HOOVES", "SCARE_FARM_CHAIN", "SCARE_FARM_HUM", "SCARE_ROAD_BELL", "SCARE_ROAD_BREATH", "SCARE_ROAD_DARK",
]

static var current: MonsterDirector

## A scripted sequence (the chapter 5 hold-out and chase) sets this: the Director then neither
## sends monsters about nor ends chases; the script decides.
var scripted: bool = false

var zorka: Zorka
## The table in force. It follows the number of players only at the next checkpoint (MA-37).
var difficulty: DifficultyTable = DifficultyTable.for_players(1)

## Escalation after escapes (docs/GDD.md 9.1 rule 5). Level hooks: `escalation.can_break_weak_barriers()`
## (chapter 3 only), `escalation.can_ram()` (chapter 2 only), `escalation.zone_resolver`.
var escalation: EscalationTracker = EscalationTracker.new()

var _menace: Dictionary[int, float] = {}
var _watched: Dictionary[int, bool] = {}
var _chapter_source: ChapterDirector
var _last_pressed: Dictionary[int, float] = {}
var _clock: float = 0.0
## Seconds each monster has been chasing, and when each started its hunt (by instance id).
var _chase_by: Dictionary[int, float] = {}
var _hunt_started: Dictionary[int, float] = {}
var _next_dispatch: float = DISPATCH_EVERY
var _next_scare: float = SCARE_EVERY
var _used_scares: Array[String] = []
## The player count `difficulty` was built for (-1 = not yet), and the count seen since.
var _applied_count: int = -1
var _pending_count: int = -1
var _checkpoints: CheckpointService
var _table: CowTable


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


## Level hook: may a weak barrier break now? False without a Director.
static func weak_barriers_breakable() -> bool:
	if current == null:
		return false
	current._sync_chapter()
	return current.escalation.can_break_weak_barriers()


## Level hook: may the cow ram the car now?
static func rams_allowed() -> bool:
	if current == null:
		return false
	current._sync_chapter()
	return current.escalation.can_ram()


## The table for this many players. The first call builds it; later a change of the head count (somebody
## left) is only remembered, and `apply_pending_difficulty` (a checkpoint, a restore, a new chapter) puts it
## in force, so the numbers never shift under a chase (docs/GDD.md 16, TECH_ARCHITECTURE 5.8).
func difficulty_for(count: int) -> DifficultyTable:
	if _applied_count < 0:
		_applied_count = count
		difficulty = DifficultyTable.for_players(count)
	_pending_count = count
	return difficulty


## What the chapter being played changes for this team size, on top of `difficulty` (the same moments as the table:
## the head count follows only at a checkpoint).
func cow_table() -> CowTable:
	var count: int = clampi(_applied_count if _applied_count > 0 else 1, 1, 4)
	if _table == null or _table.chapter != escalation.chapter or _table.players != count:
		_table = CowTable.for_chapter(escalation.chapter, count)
	return _table


func has_pending_difficulty() -> bool:
	return _pending_count >= 0 and _pending_count != _applied_count


func apply_pending_difficulty() -> void:
	if has_pending_difficulty():
		_applied_count = _pending_count
		difficulty = DifficultyTable.for_players(_applied_count)


## 0 to 1: how long ago this player last felt the monsters (1 after a minute or never).
func ignored_of(peer_id: int) -> float:
	if not _last_pressed.has(peer_id):
		return 1.0
	return clampf((_clock - _last_pressed[peer_id]) / IGNORED_FULL_SECONDS, 0.0, 1.0)


func menace_of(peer_id: int) -> float:
	return _menace.get(peer_id, 0.0)


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	_clock += delta
	if scripted:
		return
	_sync_chapter()
	if zorka == null or not is_instance_valid(zorka):
		zorka = _find_zorka()
	if _all_monsters().is_empty():
		return
	var players: Array[Player] = _living_players()
	difficulty_for(get_tree().get_nodes_in_group(&"players").size())
	_watch_escapes()
	_update_menace(players, delta)
	_apply_peak_rule(delta)
	_apply_escalation()
	_enforce_single_hunter()
	if _clock >= _next_dispatch and _all_monsters().any(func(m: Zorka) -> bool: return m.state == Zorka.State.PATROL):
		_next_dispatch = _clock + cow_table().dispatch_every
		_dispatch(players)
	_play_scares(players)


## Listens to every monster's lost chases, and to the chapter, once each.
func _watch_escapes() -> void:
	for monster: Zorka in _all_monsters():
		var id: int = monster.get_instance_id()
		if not _watched.has(id):
			_watched[id] = true
			monster.chase_lost.connect(_on_chase_lost)
	_sync_chapter()


## Follows the story director: the chapter number and the checkpoints (once each).
func _sync_chapter() -> void:
	var story: ChapterDirector = ChapterDirector.current
	if story != null and story != _chapter_source:
		_chapter_source = story
		escalation.chapter = story.chapter
		story.chapter_changed.connect(_on_chapter_changed)
	var service: CheckpointService = CheckpointService.current
	if service != null and service != _checkpoints:
		_checkpoints = service
		service.reached.connect(_on_checkpoint)


func _on_chapter_changed(chapter: int) -> void:
	escalation.reset(chapter)
	_used_scares.clear()
	apply_pending_difficulty()


func _on_checkpoint(_id: String) -> void:
	apply_pending_difficulty()


func _on_chase_lost(_target_peer: int, at: Vector3) -> void:
	if scripted or (DeathDirector.current != null and DeathDirector.current.is_doomed):
		return
	var zone: String = escalation.zone_of(get_tree(), at)
	escaped.emit(zone, escalation.record_escape(zone))


## After two escapes in a zone the cow that is looking around goes for a spot she saw somebody enter.
func _apply_escalation() -> void:
	for monster: Zorka in _all_monsters():
		if monster.is_farmer() or monster.state not in [Zorka.State.SEARCH, Zorka.State.INVESTIGATE]:
			continue
		var spot: HideSpot = monster.seen_spot_with_occupant()
		if spot == null or not escalation.can_headbutt(escalation.zone_of(get_tree(), spot.global_position)):
			continue
		if monster.force_check(spot):
			escalation.commit_headbutt()


## Menace rises while a monster is near with a clear view or chasing, and falls slowly otherwise.
## It counts every monster, the farmer as well as the cow.
func _update_menace(players: Array[Player], delta: float) -> void:
	# The dead and the gone no longer count.
	for peer: int in _menace.keys():
		if not players.any(func(p: Player) -> bool: return p.get_multiplayer_authority() == peer):
			_menace.erase(peer)
	var monsters: Array[Zorka] = _all_monsters()
	for player: Player in players:
		var peer: int = player.get_multiplayer_authority()
		var rise: float = 0.0
		for monster: Zorka in monsters:
			rise = maxf(rise, _rise_from(monster, player, peer))
		var now: float = _menace.get(peer, 0.0)
		_menace[peer] = clampf(now + (rise if rise > 0.0 else -FALL) * delta, 0.0, 100.0)
		if rise > 0.0:
			_last_pressed[peer] = _clock


func _rise_from(monster: Zorka, player: Player, peer: int) -> float:
	if monster.state == Zorka.State.BACKSTAGE or not monster.is_inside_tree():
		return 0.0
	if monster.selector.current == peer and monster.state in CHASING:
		return RISE_CHASED
	# Who has a day of their own is near somebody all the time: only their eyes press, not a wall they work behind.
	var is_near: bool = not monster.keeps_own_day() and player.global_position.distance_to(monster.global_position) <= CLOSE_RANGE
	return RISE_SEEN if is_near or monster.sees(peer) else 0.0


## A chase that peaked or dragged on ends: the monster that hunts goes backstage for a pause.
func _apply_peak_rule(delta: float) -> void:
	if DeathDirector.current != null and DeathDirector.current.is_doomed:
		return
	var highest: float = 0.0
	for value: float in _menace.values():
		highest = maxf(highest, value)
	for monster: Zorka in _all_monsters():
		var id: int = monster.get_instance_id()
		var chasing: bool = monster.state in CHASING
		_chase_by[id] = _chase_by.get(id, 0.0) + delta if chasing else 0.0
		if monster.state == Zorka.State.BACKSTAGE or not monster.is_hunting():
			continue
		if _is_peak(monster, highest) or _chase_by[id] > LONG_CHASE_SECONDS:
			monster.go_backstage(pause_seconds(_random()))
			_chase_by[id] = 0.0
			for peer: int in _menace.keys():
				_menace[peer] = minf(_menace[peer], 40.0)


## Whether it is enough for now. Who has a day of their own hunts for a while first, and only the one they are after counts:
## a friend who was looked at before saves nobody.
func _is_peak(monster: Zorka, highest: float) -> bool:
	if not monster.keeps_own_day():
		return highest > PEAK_MENACE
	return _menace.get(monster.selector.current, 0.0) > PEAK_MENACE and _chase_by[monster.get_instance_id()] >= SHORTEST_HUNT


## How long a pause lasts for a roll from 0 to 1.
func pause_seconds(roll: float) -> float:
	return lerpf(difficulty.backstage_min, difficulty.backstage_max, clampf(roll, 0.0, 1.0)) * cow_table().pause_scale


## Sends every idle monster to the zone of the least recently pressured player: the patrol point
## nearest that player, never their exact position. A second monster is held back while another
## one is hunting, so nobody is caught between two of them (no pincers).
func _dispatch(players: Array[Player]) -> void:
	var target: Player = least_pressured(players)
	if target == null:
		return
	for monster: Zorka in _all_monsters():
		if monster.state != Zorka.State.PATROL or monster.keeps_own_day():
			continue
		if monster is Farmer and not may_hunt(monster):
			continue
		monster.patrol_towards(target.global_position)


## Safety net: if two monsters ever hunt at once, the one that started later gives up.
func _enforce_single_hunter() -> void:
	var hunters: Array[Zorka] = []
	for monster: Zorka in _all_monsters():
		var id: int = monster.get_instance_id()
		if monster.is_hunting():
			if not _hunt_started.has(id):
				_hunt_started[id] = _clock
			hunters.append(monster)
		else:
			_hunt_started.erase(id)
	# In the doom sequence both monsters hunt at once on purpose.
	if hunters.size() < 2 or (DeathDirector.current != null and DeathDirector.current.is_doomed):
		return
	hunters.sort_custom(func(a: Zorka, b: Zorka) -> bool: return _hunt_started[a.get_instance_id()] < _hunt_started[b.get_instance_id()])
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
	if highest > QUIET_MENACE or _all_monsters().any(func(m: Zorka) -> bool: return m.is_hunting()):
		return
	var key: String = next_scare()
	_next_scare = _clock + SCARE_EVERY / difficulty.scare_multiplier
	if key != "":
		_apply_scare.rpc(key)


## The events of the chapter being played: the story director's chapter, or the default list without one.
func scares_for_now() -> Array[String]:
	var chapter: int = ChapterDirector.current.chapter if ChapterDirector.current != null else 0
	return scares_of_chapter(chapter)


static func scares_of_chapter(chapter: int) -> Array[String]:
	var list: Array[String] = []
	if SCARES_BY_CHAPTER.has(chapter):
		list.assign(SCARES_BY_CHAPTER[chapter])
	elif chapter <= 0:
		list.assign(SCARES)
	return list


## True when the key is an event of some chapter.
static func is_scare_key(key: String) -> bool:
	if SCARES.has(key) or LEGACY_SCARES.has(key):
		return true
	for chapter: int in SCARES_BY_CHAPTER:
		if (SCARES_BY_CHAPTER[chapter] as Array).has(key):
			return true
	return false


## The next unused event of this chapter's list, or "" when all have played.
func next_scare() -> String:
	for key: String in scares_for_now():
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


## What a checkpoint stores of the Director: the scares that played and when the next may.
func get_state() -> Dictionary:
	return {"used_scares": _used_scares.duplicate(), "next_scare_in": maxf(_next_scare - _clock, 0.0)}


## Host only: puts it back. Menace, chase clocks and escalation start again (a reload is calm).
func set_state(saved: Dictionary) -> void:
	_used_scares.clear()
	var used: Variant = saved.get("used_scares", [])
	if used is Array:
		for key: Variant in used as Array:
			if key is String and is_scare_key(key) and not _used_scares.has(key):
				_used_scares.append(key)
	var wait: Variant = saved.get("next_scare_in", SCARE_EVERY)
	_next_scare = _clock + (clampf(float(wait), 0.0, SCARE_EVERY * 2.0) if wait is float or wait is int else SCARE_EVERY)
	_menace.clear()
	_last_pressed.clear()
	_chase_by.clear()
	_hunt_started.clear()
	_next_dispatch = _clock + DISPATCH_EVERY
	escalation.reset(escalation.chapter)
	apply_pending_difficulty()


func _living_players() -> Array[Player]:
	var list: Array[Player] = []
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if not (node as Player).is_dead:
			list.append(node as Player)
	return list


## Every monster of the level, plus the tracked cow even when she is not in the group (tests).
func _all_monsters() -> Array[Zorka]:
	var list: Array[Zorka] = []
	for node: Node in get_tree().get_nodes_in_group(&"monsters"):
		if node is Zorka and (node as Zorka).is_inside_tree():
			list.append(node as Zorka)
	if zorka != null and is_instance_valid(zorka) and not list.has(zorka):
		list.append(zorka)
	return list


func _find_zorka() -> Zorka:
	for node: Node in get_tree().get_nodes_in_group(&"monsters"):
		if node is Zorka and not node is Farmer:
			return node as Zorka
	return null


func _random() -> float:
	return randf()
