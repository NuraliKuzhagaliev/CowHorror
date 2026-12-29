class_name StressDirector
extends Node
## Every player's stress (StressMeter), decided by the host and sent to each owner (the owner's spec of 2026-12-21).
## Hidden and still until they have seen Arman's last tape (`reveal`, called by the steppe story), on in every level after.
## What frightens, all read from outside, through groups and signals (no monster or story file calls in here):
##   a fright of the story      SteppeStory's phase turns to the scream, the tape, the cow on the road
##   a scary sound              StoryNarrator.cued (her far call, the bell, a scream, a drag)
##   being hunted, a cow near   the group "monsters" (is_hunting(), visible bodies within reach)
##   sitting in the dark        no flashlight, no lamp, no lit place near (and no sun up); by a lighter or a phone half
##                              as much, and never past DARK_CEILING
## It ebbs by itself; sweets bring it down (`relieve`). Held at the top too long the heart gives out: `heart_attack`
## and the player dies through DeathDirector. Steady fear reaches the very top only in
## the pitch dark: whoever keeps a light on can always live through the night alone. The look on screen is StressFx, on every peer for its own player.

## Host and the owner's peer: this player's heart gave out.
signal heart_attack(peer_id: int)

## Steady fear per second.
const DARK_PER_SECOND: float = 0.5
## Every fright, sudden or steady, fills the bar this much of its written strength (the owner's note of 2026-12-23: 10 %
## slower). How fast it ebbs, the bands and what a scene sets (`reveal`) are not touched by it.
const GAIN: float = 0.9
## By a weak light of one's own (PocketLight), or hidden, the dark brings the fear no higher than this; being hunted, or
## seeing one of them, no higher than that.
const DARK_CEILING: float = 60.0
const HUNT_CEILING: float = 90.0
## Story flag: the tape has been seen (saved with the checkpoints).
const FLAG_REVEALED: StringName = &"stress_on"
## In the dark with a friend's light near, the dark frightens half as much.
const COMPANY_REACH: float = 6.0
## A team of one feels every fright this much (the owner's note of 2026-12-22): nobody else brings a light or a sweet.
const ALONE_SHARE: float = 0.5
const HUNTED_NEAR: float = 4.0
const HUNTED_FAR: float = 1.5
const HUNT_REACH: float = 30.0
## A monster standing near and in view, not hunting.
const SEEN_PER_SECOND: float = 2.0
const SEEN_REACH: float = 18.0
## A light counts as lighting a player within this share of its range.
const LIGHT_SHARE: float = 0.6
const LIGHT_MIN_ENERGY: float = 0.2
const SUN_MIN_ENERGY: float = 0.3
## How often the dark and the lights are looked at, and the lamps of the level listed again (seconds).
const LOOK_EVERY: float = 0.5
const LIGHTS_EVERY: float = 15.0
## How often each owner is told their stress.
const SEND_EVERY: float = 0.1
## Frights of the steppe story, by phase entered: amount and reach (metres from the tree / the team).
const STEPPE_FRIGHTS: Dictionary[int, float] = {
	SteppeStory.Phase.SCREAM: 40.0, SteppeStory.Phase.TAPE: 25.0, SteppeStory.Phase.AFTER: 20.0,
	SteppeStory.Phase.FIELD: 10.0,
}
## Scary sounds of the narrator: a part of the source's name, and the fright at the place it plays.
const SOUND_FRIGHTS: Dictionary[String, float] = {
	"scream": 30.0, "cow_far": 8.0, "moo": 8.0, "bellow": 12.0, "cow_bell": 5.0, "breath": 10.0, "drag": 12.0,
	"roar": 15.0, "snarl": 12.0, "corn_stalker": 6.0,
}

## The levels that come after the steppe: stress is on there from the first moment.
const AFTER_THE_TREE: Array[String] = [
	"res://levels/farmstead/farmstead.tscn", "res://levels/n2_farm/n2_farm.tscn", "res://levels/n3_village/n3_village.tscn",
	"res://levels/n4_forest/n4_forest.tscn",
]

static var current: StressDirector

## Host: peer id -> meter.
var meters: Dictionary[int, StressMeter] = {}
## Host: false until the tape (tests may set `forced_active`).
var active: bool = false
var forced_active: bool = false
## Every peer: its own player's stress as the host last sent it, and whether the meter shows.
var own_value: float = 0.0
var own_active: bool = false
## Every peer: whether a snack shields its own player now (the bar shows it).
var own_shielded: bool = false
## Every peer: whether its own player's heart pounds after a death in a dream.
var own_pounding: bool = false

var _dark: Dictionary[int, bool] = {}
## Host: who has only a weak light, or hides.
var _dim: Dictionary[int, bool] = {}
var _was_dead: Dictionary[int, bool] = {}
var _was_going_back: bool = false
var _lights: Array[Light3D] = []
var _suns: Array[DirectionalLight3D] = []
var _look_clock: float = 0.0
var _lights_clock: float = 0.0
var _send_clock: float = 0.0
var _level: Node
var _story_phase: int = -1
var _started_in_level: bool = false
var _fx: StressFx


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


func _ready() -> void:
	get_tree().node_added.connect(_on_node_added)
	_fx = StressFx.new()
	_fx.name = "StressFx"
	add_child(_fx)


## How much the dark frightens a player per second.
static func dark_pressure(in_dark: bool, friend_light_near: bool, own_dim_light: bool = false) -> float:
	if not in_dark:
		return 0.0
	return DARK_PER_SECOND * (0.5 if friend_light_near or own_dim_light else 1.0)


## Every peer, for its own player: what comes now must be seen, hardly any haze for `seconds`.
func clear_eyes(seconds: float) -> void:
	_fx.clear_eyes(seconds)


## Host: from here on fear is real: the bar shows, everybody jumps to `jump` at once, and it stays on in every level
## after. The steppe story calls it after the tape; calling it again does nothing.
func reveal(jump: float = 0.0) -> void:
	if not multiplayer.is_server() or is_revealed():
		return
	if ChapterDirector.current != null:
		ChapterDirector.current.set_flag(FLAG_REVEALED, true)
	_started_in_level = true
	active = true
	for player: Player in Graybox.players(get_tree()):
		var meter: StressMeter = _meter(player.get_multiplayer_authority())
		meter.add(maxf(jump - meter.value, 0.0))


func is_revealed() -> bool:
	return ChapterDirector.current != null and bool(ChapterDirector.current.flag(FLAG_REVEALED, false))


## How much a hunting monster `distance` metres away frightens per second (0 beyond HUNT_REACH).
static func hunt_pressure(distance: float) -> float:
	if distance > HUNT_REACH:
		return 0.0
	return lerpf(HUNTED_NEAR, HUNTED_FAR, clampf(distance / HUNT_REACH, 0.0, 1.0))


## The fright of a sound source, by the names in SOUND_FRIGHTS (0 when it is not scary).
static func sound_fright(source: String) -> float:
	var lower: String = source.to_lower()
	var most: float = 0.0
	for part: String in SOUND_FRIGHTS:
		if lower.contains(part):
			most = maxf(most, SOUND_FRIGHTS[part])
	return most


## A fright felt `distance` metres from where it happened, out of `reach`: all of it near, half at the edge, none past.
static func felt(amount: float, distance: float, reach: float) -> float:
	if reach <= 0.0 or distance > reach:
		return 0.0
	return amount * lerpf(1.0, 0.5, distance / reach)


## How much of every fright a team of `players` feels, the dead counted too: the last one alive has no discount.
static func team_share(players: int) -> float:
	return ALONE_SHARE if players <= 1 else 1.0


## What is left of the written strength of a fright for a team of `players`.
static func gain(players: int) -> float:
	return GAIN * team_share(players)


## Host: a fright (or relief, negative) for one player.
func add_stress(peer_id: int, amount: float) -> void:
	if not multiplayer.is_server() or not active:
		return
	_meter(peer_id).add(amount * (gain(_all_players().size()) if amount > 0.0 else 1.0))


## Host: a fright at a place, felt by every living player within `reach`.
func frighten(at: Vector3, amount: float, reach: float) -> void:
	if not multiplayer.is_server() or not active:
		return
	for player: Player in Graybox.players(get_tree()):
		var share: float = felt(amount, player.global_position.distance_to(at), reach)
		if share > 0.0 and not player.is_asleep:
			add_stress(player.get_multiplayer_authority(), share)


## Host: something sweet brings it down (works before the stress starts too: it just does nothing then).
func relieve(peer_id: int, amount: float) -> void:
	if multiplayer.is_server() and meters.has(peer_id):
		meters[peer_id].add(-absf(amount))


## Host: for `seconds`, every fright of one player adds `share` less (a snack; StressMeter.shield).
func shield(peer_id: int, share: float, seconds: float) -> void:
	if multiplayer.is_server():
		_meter(peer_id).shield(share, seconds)


## Host: this player's heart pounds for `seconds`: the stress does not fall below `floor_at` meanwhile (a death in a dream).
func pound(peer_id: int, floor_at: float, seconds: float) -> void:
	if multiplayer.is_server() and active:
		_meter(peer_id).pound(floor_at, seconds)


## Host: the stress of a peer (0 when it has none).
func value_of(peer_id: int) -> float:
	return meters[peer_id].value if meters.has(peer_id) else 0.0


## A peer asks for a fright of its own (StressFx.add_stress; a debug key, a local scare). Only positive, only small, and
## only in a debug build (as DeathDirector.request_kill): a release build never lets a client set its own stress.
@rpc("any_peer", "call_local", "reliable")
func request_stress(amount: float) -> void:
	if not OS.is_debug_build() or not multiplayer.is_server() or not is_finite(amount):
		return
	var from: int = multiplayer.get_remote_sender_id()
	add_stress(from if from != 0 else multiplayer.get_unique_id(), clampf(amount, 0.0, 20.0))


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	_follow_level()
	active = forced_active or _started_in_level
	var team: Array[Player] = Graybox.players(get_tree())
	var everybody: Array[Player] = _all_players()
	var share: float = gain(everybody.size())
	_look_clock -= delta
	if _look_clock <= 0.0:
		_look_clock = LOOK_EVERY
		_look_at_the_dark(team)
	_forget_the_gone()
	if _is_team_going_back():
		_was_going_back = true
		return
	if _was_going_back:
		_was_going_back = false
		calm_everybody()
	for player: Player in everybody:
		var peer: int = player.get_multiplayer_authority()
		var meter: StressMeter = _meter(peer)
		if player.is_dead:
			_was_dead[peer] = true
			continue
		if _was_dead.get(peer, false):
			_was_dead[peer] = false
			meter.reset()
		if not active:
			meter.reset()
			continue
		if player.is_asleep:
			# A dream frightens in its own way: the meter stands still and is not shown.
			meter.at_top = 0.0
			continue
		if TapeLog.current != null and TapeLog.current.is_watching(peer):
			# Nobody dies of fear over the files of the camera; it goes on growing all the same.
			meter.at_top = 0.0
		if _is_tape_on() or CutscenePlayer.is_any_running():
			# Nobody can move or light a torch while a scene or Arman's tape plays: the dark waits and no heart gives out.
			meter.at_top = 0.0
			meter.tick(delta, 0.0)
			continue
		var fear: Vector2 = _pressure(player, team)
		if meter.tick(delta, fear.x * share, fear.y):
			_heart_gives_out(peer)
			if _is_team_going_back():
				# That was the last one alive: nothing counts any more until the checkpoint.
				break
	_send_clock -= delta
	if _send_clock <= 0.0:
		_send_clock = SEND_EVERY
		for peer: int in meters:
			_apply_value.rpc_id(peer, meters[peer].value, active and not _sleeps(peer), meters[peer].is_shielded(), meters[peer].is_pounding())


func _sleeps(peer: int) -> bool:
	return _all_players().any(func(player: Player) -> bool: return player.is_asleep and player.get_multiplayer_authority() == peer)


## Host: a new start at a checkpoint: nobody brings old fear along, not even those who did not die.
func calm_everybody() -> void:
	if not multiplayer.is_server():
		return
	for peer: int in meters:
		meters[peer].reset()
	_was_dead.clear()


func _is_team_going_back() -> bool:
	return DeathDirector.current != null and DeathDirector.current.is_going_back()


func _is_tape_on() -> bool:
	# Or every eye is held on the cow under her lamp.
	return _story_phase in [int(SteppeStory.Phase.TAPE), int(SteppeStory.Phase.REVEAL)]


## The steady fear per second (x) and how high it can bring a player (y).
func _pressure(player: Player, team: Array[Player]) -> Vector2:
	var peer: int = player.get_multiplayer_authority()
	var total: float = 0.0
	var ceiling: float = 0.0
	if _dark.get(peer, false):
		var dim: bool = _dim.get(peer, false)
		total += dark_pressure(true, _friend_light_near(player, team), dim)
		ceiling = DARK_CEILING if dim else StressMeter.MAXIMUM
	for node: Node in get_tree().get_nodes_in_group(&"monsters"):
		var monster: Node3D = node as Node3D
		if monster == null or not monster.is_visible_in_tree():
			continue
		var distance: float = monster.global_position.distance_to(player.global_position)
		var hunting: bool = monster.has_method(&"is_hunting") and bool(monster.call(&"is_hunting"))
		if hunting and distance <= HUNT_REACH:
			total += hunt_pressure(distance)
			ceiling = maxf(ceiling, HUNT_CEILING)
		elif distance <= SEEN_REACH and _faces(player, monster.global_position):
			total += SEEN_PER_SECOND
			ceiling = maxf(ceiling, HUNT_CEILING)
	return Vector2(total, ceiling)


## Every so often: who of the team sits in the dark.
func _look_at_the_dark(team: Array[Player]) -> void:
	_lights_clock -= LOOK_EVERY
	if _lights_clock <= 0.0:
		_lights_clock = LIGHTS_EVERY
		_list_lights()
	var sun_up: bool = _sun_is_up()
	for player: Player in team:
		var peer: int = player.get_multiplayer_authority()
		_dark[peer] = not sun_up and not _is_lit(player)
		# Hidden, or in the farmer's hands, nobody can light anything.
		_dim[peer] = player.pocket_light.is_shining() or player.hiding.is_in_spot() or player.carrier != null


func _is_lit(player: Player) -> bool:
	if player.vehicle != null:
		return true
	var torch: Flashlight = player.get_node_or_null(^"%Flashlight") as Flashlight
	if torch != null and torch.is_on:
		return true
	var chest: Vector3 = player.global_position + Vector3.UP
	if LitArea.any_contains(get_tree(), chest):
		return true
	for light: Light3D in _lights:
		if is_instance_valid(light) and light.is_visible_in_tree() and light.light_energy >= LIGHT_MIN_ENERGY:
			if light.global_position.distance_to(chest) <= _range_of(light) * LIGHT_SHARE:
				return true
	return false


func _friend_light_near(player: Player, team: Array[Player]) -> bool:
	for other: Player in team:
		if other == player or other.global_position.distance_to(player.global_position) > COMPANY_REACH:
			continue
		var torch: Flashlight = other.get_node_or_null(^"%Flashlight") as Flashlight
		if (torch != null and torch.is_on) or other.pocket_light.is_shining():
			return true
	return false


static func _range_of(light: Light3D) -> float:
	if light is OmniLight3D:
		return (light as OmniLight3D).omni_range
	if light is SpotLight3D:
		return (light as SpotLight3D).spot_range * 0.5
	return 0.0


func _list_lights() -> void:
	_lights.clear()
	_suns.clear()
	if _level == null or not is_instance_valid(_level):
		return
	for node: Node in _level.find_children("*", "Light3D", true, false):
		if node is OmniLight3D or node is SpotLight3D:
			_lights.append(node as Light3D)
		elif node is DirectionalLight3D:
			_suns.append(node as DirectionalLight3D)


func _sun_is_up() -> bool:
	for sun: DirectionalLight3D in _suns:
		if not is_instance_valid(sun):
			continue
		# A sun far below the horizon may still be on for the moonlight: only one shining down counts.
		if sun.is_visible_in_tree() and sun.light_energy >= SUN_MIN_ENERGY and (-sun.global_basis.z).y < -0.2:
			return true
	return false


func _faces(player: Player, point: Vector3) -> bool:
	var view: Transform3D = player.view_transform()
	var to: Vector3 = point - view.origin
	return to.length() > 0.01 and (-view.basis.z).dot(to.normalized()) > 0.5


## The level that is shown now, and whether fear is on in it.
func _follow_level() -> void:
	var level: Node = _find_level()
	if level != _level:
		_level = level
		_story_phase = -1
		_started_in_level = false
		_lights_clock = 0.0
	if _level == null:
		return
	var story: Node = _level.get_node_or_null(^"Story")
	if story is RiversideStory:
		_started_in_level = false
	elif story is SteppeStory:
		_watch_steppe(story as SteppeStory)
	else:
		# The levels after the steppe (the farm and on) frighten from the start; the menu's room, the sandboxes and the
		# retired chapters never.
		_started_in_level = AFTER_THE_TREE.has(_level.scene_file_path)


func _watch_steppe(story: SteppeStory) -> void:
	var phase: int = int(story.phase)
	if phase == _story_phase:
		return
	var before: int = _story_phase
	_story_phase = phase
	_started_in_level = is_revealed() or story.tape_seen
	if before < 0:
		# A level just built (or a save loaded) mid-story: no fright for a moment already past.
		return
	if STEPPE_FRIGHTS.has(phase):
		for player: Player in Graybox.players(get_tree()):
			_meter(player.get_multiplayer_authority()).add(STEPPE_FRIGHTS[phase] * gain(_all_players().size()))


func _find_level() -> Node:
	var main: Node = get_parent()
	return main.get_node_or_null(^"Screen/SubViewport/Level") if main != null else null


func _on_node_added(node: Node) -> void:
	var narrator: StoryNarrator = node as StoryNarrator
	if narrator != null and not narrator.cued.is_connected(_on_cued):
		narrator.cued.connect(_on_cued)


## Host: a story sound plays; a scary one frightens those who hear it.
func _on_cued(source: String, at: Vector3, reach: float) -> void:
	var amount: float = sound_fright(source)
	if amount > 0.0:
		frighten(at, amount, reach)


func _heart_gives_out(peer: int) -> void:
	heart_attack.emit(peer)
	_apply_heart_attack.rpc_id(peer)
	if DeathDirector.current != null:
		DeathDirector.current.kill(peer)


func _meter(peer: int) -> StressMeter:
	if not meters.has(peer):
		meters[peer] = StressMeter.new()
	return meters[peer]


func _all_players() -> Array[Player]:
	var found: Array[Player] = []
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node is Player:
			found.append(node as Player)
	return found


## Meters of peers who left go with them.
func _forget_the_gone() -> void:
	var here: Array[int] = []
	for player: Player in _all_players():
		here.append(player.get_multiplayer_authority())
	for peer: int in meters.keys():
		if not here.has(peer):
			meters.erase(peer)
			_dark.erase(peer)
			_dim.erase(peer)
			_was_dead.erase(peer)


@rpc("authority", "call_local", "unreliable_ordered")
func _apply_value(value: float, is_on: bool, shielded: bool, pounding: bool) -> void:
	own_value = clampf(value, 0.0, StressMeter.MAXIMUM)
	own_active = is_on
	own_shielded = shielded
	own_pounding = pounding


@rpc("authority", "call_local", "reliable")
func _apply_heart_attack() -> void:
	if multiplayer.get_unique_id() != 1:
		heart_attack.emit(multiplayer.get_unique_id())
	_fx.on_heart_attack()
