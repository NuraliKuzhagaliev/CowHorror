class_name FarmsteadStory
extends Node
## Chapter 2 on the artist's farm (docs/story/SCRIPT_2026-12-22.md, docs/chapters/ch2_farmstead.md): out of the corn, a
## look round an empty farm, the truck under the tarp in the garage, the farmer with the sack, five parts in any order
## (each one a checkpoint), everybody taken to the basement and out of it, the key back, the engine that starts at the
## third try, the gates. Every decision is the host's.
##
## The part under the ground is another node's (`has_underground`): with every part in it is told by `all_parts_in` and
## answers with `captured_all` and `out_of_basement`; the key put back into the truck opens START. Without such a node
## the story goes from the last part straight to START.

signal phase_changed(phase: Phase)
## Host: the last part is in the truck and phase CAPTURE has begun (again after a checkpoint of that moment): the
## farmer comes for everybody. Only with `has_underground`.
signal all_parts_in

enum Phase { ARRIVE, LOOK, MEETING, SEARCH, CAPTURE, BASEMENT, KEY, START, ESCAPE, DONE }

const LEVEL_INDEX: int = 14
const TRUCK_PAGE: String = "f2_truck"
const OBJECTIVES: Dictionary[Phase, String] = {
	Phase.ARRIVE: "F2_OBJ_IN", Phase.LOOK: "F2_OBJ_LOOK", Phase.MEETING: "F2_OBJ_TRUCK", Phase.SEARCH: "F2_OBJ_TRUCK",
	Phase.BASEMENT: "F2_OBJ_OUT", Phase.KEY: "F2_OBJ_KEY", Phase.START: "N2_OBJ_START", Phase.ESCAPE: "F2_OBJ_GATE",
}
## The one at the end of the field, where the track to the fence begins.
const FIRST_CHECKPOINT: String = "cp2_0"
## The key of the last checkpoint, before the drive out.
## A number, so that the point in the corn (cp2_0) never replaces it.
const CP_START: String = "cp2_6"
## He is home and the search begins: whoever the cow got outside the fence is back for it.
const CP_SEARCH: String = "cp2_10"
## The team is in when somebody is this far inside the fence (z).
const YARD_Z: float = -1.5
## With the tarp off and nobody in the cab the truck counts as seen after so long.
const LOOKED_AFTER: float = 25.0
## The man with the sack drops it all if one comes near.
const SEEN_BY_HIM: float = 6.0
const WHISTLE_LINE_AFTER: float = 9.0
## Inside the fence for so long: somebody wonders who has lit the lamps.
const YARD_TALK_AFTER: float = 6.0
## The man with the sack comes round the house, and passes nearest to the back door of the garage (metres of his way).
const HE_COMES_ROUND: float = 9.0
const HE_IS_NEAREST: float = 31.0
## The sack is heard to clink from so far.
const CLINK_WITHIN: float = 36.0
## What a red tag means is told so long after somebody woke with one.
const RED_TOLD_AFTER: float = 5.5
## Dropped, it lies this far behind him on his way.
const DROPPED_BEHIND: float = 0.8
const CRANK_PULLS: float = 60.0
const ALL_IN_EVERY: float = 12.0
## The truck this near the shut main gate: the team is told to ram it, again after so long.
const GATE_NEAR: float = 14.0
const GATE_EVERY: float = 20.0
## While the team drives off he sets out for the truck again this often (a new call makes him stop and listen first).
const COMES_EVERY: float = 5.0
## A wreck or an empty tank: so long to see it, then back to the checkpoint.
const LOST_AFTER: float = 3.0
## Inside the gate, beside the way of the truck.
const GET_UP_AT_GATE: Vector3 = Vector3(-7.0, 0.3, 2.4)
## By the back door of the garage, where the truck stands.
const SPAWN_BY_TRUCK: Vector3 = Vector3(85.6, 0.35, -69.5)
## With every part in, the way to start it is told sooner than the usual ten minutes of a step.
const CRANK_HINT_AFTER: float = 180.0

var phase: Phase = Phase.ARRIVE
var phase_time: float = 0.0
var narrator: StoryNarrator
var body_found: bool = false
## A node plays CAPTURE and BASEMENT (it sets this before the first tick, on the host).
var has_underground: bool = false
## Host: a hint for a team stuck on one step of the truck or the gate.
var hints: StepHints = StepHints.new()
## What the truck needs and somebody has lost (the level sets it).
var lost: LostThings

var _level: Node3D
var _pickup: FarmPickup
var _hunters: FarmHunters
var _cages: FarmCages
var _carry: FarmCarry
var _walk: SackWalk
var _sack: FarmSack
var _arman: ArmanRemains
var _gate: YardGate
var _garage: GarageGate
var _finale: FarmFinale
## Host: the cow behind them on the way in.
var _chase: ArrivalChase
## The end of the ride through the field before it, when the team comes riding out of the steppe.
var _field: FieldEnd
var _whistle_said: bool = false
## Host: what the team says to each other here (`FarmTalks`), and on the way in (the end of chapter 1's script).
var _talk: Conversation
## Where it is about something; INF: about the team.
var _talk_at: Vector3 = Vector3.INF
## Host: the talks of the yard and of the meeting that have been said.
var _said: Dictionary[StringName, bool] = {}
## Host: the colour of the tag each has woken to already; how often the board was read.
var _tags_seen: Dictionary[int, int] = {}
## Host: who woke with a new tag while he was before their eyes (`KeyShown`): they look at it when he is gone.
var _wonder_later: Array[Player] = []
var _board_reads: int = 0
var _look_in: float = 0.0
var _looked: float = 0.0
var _all_in: float = 0.0
var _gate_in: float = 0.0
var _comes_in: float = 0.0
var _lost_for: float = 0.0
var _is_finished: bool = false


func setup(level: Node3D, story_narrator: StoryNarrator, parts: Dictionary) -> void:
	_level = level
	narrator = story_narrator
	_pickup = parts["pickup"] as FarmPickup
	_hunters = parts["hunters"] as FarmHunters
	_cages = parts["cages"] as FarmCages
	_carry = parts["carry"] as FarmCarry
	_walk = parts["walk"] as SackWalk
	_gate = parts["gate"] as YardGate
	_garage = parts["garage_gate"] as GarageGate
	_chase = ArrivalChase.new(_hunters, level.get(&"farm") as Node3D)
	_chase.rang.connect(_on_bell_behind)
	_field = FieldEnd.new(level, _hunters, _chase)
	_field.ride.said.connect(_on_field_line)
	_finale = parts["finale"] as FarmFinale
	_finale.lost.connect(_on_lost)
	_finale.driven_off.connect(_finish)
	_finale.wants_said.connect(func(beats: Array) -> void: say(beats, _pickup.vehicle.global_position))
	_garage.broken.connect(_on_garage_open)
	_gate.broken.connect(_on_gate_open)
	add_to_group(&"stateful")
	_talk = Conversation.new(narrator)
	var fence: WalkBikeZone = level.find_child("GapWalkBikes", true, false) as WalkBikeZone
	if fence != null:
		fence.thrown_off.connect(_on_thrown_off)
	_hunters.farmer.is_out_of_play = _cages.is_spared
	_hunters.corn_warned.connect(_on_corn)
	_cages.locked_in.connect(_on_locked_in)
	_cages.woke.connect(_on_woke)
	_walk.finished.connect(_on_sack_delivered)
	_walk.laid_down.connect(func() -> void: _sack.lay(FarmSack.PLACE, FarmSack.PLACE_YAW))
	_sack = parts["sack"] as FarmSack
	_sack.read.connect(_on_sack_read)
	(parts["board"] as HerdBoard).read.connect(_on_board_read)
	(parts["dusk"] as FarmDusk).went_out.connect(_on_lamps_out)
	_arman = parts["arman"] as ArmanRemains
	_arman.seen.connect(_on_arman_seen)
	_arman.moment_given.connect(func() -> void:
		if CheckpointService.current != null:
			CheckpointService.current.keep(_level, self, "arman_had", _arman.had()))
	(parts["heads"] as CarcassHeads).mooed.connect(_on_moo)
	(parts["crows"] as FarmCrows).flew.connect(func(at: Vector3) -> void: _hunters.farmer.investigate(at * Vector3(1.0, 0.0, 1.0)))
	_pickup.uncovered.connect(_on_uncovered)
	_pickup.part_installed.connect(_on_part)
	_pickup.cranked.connect(_on_crank)
	_pickup.engine_started.connect(_on_engine)


func _ready() -> void:
	set_physics_process(multiplayer.is_server())


func _physics_process(delta: float) -> void:
	tick(delta)


## What DreadDirector asks of a story.
func dread_cow_shown() -> bool:
	return _hunters.cow.visible


func dread_quiet() -> bool:
	return _field.is_on or phase == Phase.MEETING or phase == Phase.CAPTURE or phase >= Phase.ESCAPE


## What ScareDirector asks: while something is said, on the way in, while he comes home or takes them all, near Arman, and
## from the running engine on nothing of the deck disturbs.
func scares_wait() -> bool:
	return _field.is_on or phase in [Phase.ARRIVE, Phase.MEETING, Phase.CAPTURE, Phase.BASEMENT] or phase >= Phase.ESCAPE or not _talk.is_over()


func dread_corn() -> bool:
	return false


## The ride out of the steppe's field is still going on.
func is_in_the_field() -> bool:
	return _field.is_on


## Host: one step of the story. With nobody in the world nothing moves.
func tick(delta: float) -> void:
	var team: Array[Player] = Graybox.players(get_tree())
	if not multiplayer.is_server() or team.is_empty() or _is_finished:
		return
	phase_time += delta
	_talk.tick(delta, _talk_at if _talk_at.is_finite() else team[0].global_position)
	# In the field she is the ride's; besides, just after the cut another peer's player may still be where it was in the steppe.
	_hunters.tick(delta, team, func(player: Player) -> bool:
		return _field.is_on or phase >= Phase.ESCAPE or _is_taken(player.get_multiplayer_authority()))
	if _field.is_on:
		_field.tick(delta, team)
	else:
		_chase.tick(delta, team)
	_hunters.open_garage_way(_garage.is_broken)
	match phase:
		Phase.ARRIVE:
			_arrive(team)
		Phase.LOOK:
			_look_round(delta)
		Phase.MEETING:
			_meet(team)
		Phase.KEY, Phase.START:
			_keep_an_eye_on_the_truck(delta)
		Phase.ESCAPE:
			_escape(team, delta)
	_hint_if_stuck(delta)
	_wonder_now()


func _enter(next: Phase) -> void:
	PhaseLog.note("farm", str(Phase.find_key(next)), get_tree())
	phase = next
	phase_time = 0.0
	_hunters.farmer.keep_day(next == Phase.SEARCH)
	# Whoever rides in out of the steppe's field is not to notice that a chapter has begun: the first checkpoint tells.
	if next != Phase.ARRIVE or not SeamlessCut.is_crossing:
		_tell_objective()
	if next == Phase.LOOK and ChapterDirector.current != null:
		ChapterDirector.current.announce()
	phase_changed.emit(next)


func _tell_objective() -> void:
	if OBJECTIVES.has(phase) and Notebook.current != null:
		Notebook.current.set_objective(OBJECTIVES[phase])


# ---- the corn, the empty farm and the man with the sack ----------------------------------------------------------------

## Host: a talk about something at this place; `doer` is the peer whose deed it is (0: nobody's).
func say(beats: Array, at: Vector3, doer: int = 0) -> void:
	_talk_at = at
	_talk.play(beats, at, doer)


## Host: a talk that is said once a game (until a checkpoint before it).
func _say_once(called: StringName, beats: Array, at: Vector3) -> void:
	if not _said.has(called):
		_said[called] = true
		say(beats, at)


## Too fast for the fence: the first of them who gets up says where to.
func _on_thrown_off(player: Player) -> void:
	if not narrator.heard.any(func(key: String) -> bool: return key.begins_with("S11_UP")) and _talk.is_over():
		_talk.play([["*", "S11_UP", 1.2]], player.global_position, player.get_multiplayer_authority())


## What somebody says in the last of the corn.
func _on_field_line(line: FieldHunt.Line, peer: int) -> void:
	var team: Array[Player] = Graybox.players(get_tree())
	if not team.is_empty():
		_talk.play(ChapterOneTalks.FIELD[line], team[0].global_position, peer)


func _arrive(team: Array[Player]) -> void:
	_mind_the_first_checkpoint(team)
	for player: Player in team:
		if player.global_position.z < YARD_Z:
			_enter(Phase.LOOK)
			return


## Whoever comes riding out of the steppe's field does not stand on the first checkpoint: it counts as soon as one is level
## with it, wherever on the track.
func _mind_the_first_checkpoint(team: Array[Player]) -> void:
	var service: CheckpointService = CheckpointService.current
	if service == null or _field.is_on or not service.last.is_empty() and service.last.get("checkpoint_id", "") != FieldEnd.CHECKPOINT:
		return
	var spawn: Vector3 = _level.get(&"spawn_point")
	if team.any(func(player: Player) -> bool: return not player.is_dead and player.global_position.z <= spawn.z):
		service.reach(_level, FIRST_CHECKPOINT, spawn, LEVEL_INDEX)
		_tell_objective()


## She is gone into the corn, and her bell says that there is no way back.
func _on_bell_behind(at: Vector3) -> void:
	narrator.cue("ai:cow_bell", at, 3.0, 0.9, 70.0)
	var team: Array[Player] = Graybox.players(get_tree())
	if not team.is_empty():
		narrator.player_line("F2_GRP_BACK", team[0].global_position)


## Nobody is at home: no light, no whistle. The farmer comes out only when the team has seen his truck: the tarp off
## and somebody in the cab (or a while later, or with the first part in it).
func _look_round(delta: float) -> void:
	if phase_time >= YARD_TALK_AFTER and _talk.is_over():
		_say_once(&"yard", FarmTalks.YARD, _hunters.farmer.global_position)
	if _pickup.is_covered:
		return
	_looked += delta
	if _looked >= LOOKED_AFTER or _pickup.parts() > 0 or _pickup.vehicle.occupants.any(func(peer: int) -> bool: return peer != 0):
		narrator.player_line("F2_GRP_TRUCK", _pickup.vehicle.global_position)
		_write_checklist()
		_enter(Phase.MEETING)
		_play_walk.rpc()


@rpc("authority", "call_local", "reliable")
func _play_walk() -> void:
	_walk.play()


@rpc("authority", "call_local", "reliable")
func _stop_walk() -> void:
	_walk.stop()


func _meet(team: Array[Player]) -> void:
	if not _whistle_said and phase_time >= WHISTLE_LINE_AFTER:
		_whistle_said = true
		narrator.player_line("F2_GRP_WHISTLE", _walk.global_position)
	if not _walk.is_playing:
		return
	if _walk.walked() >= HE_COMES_ROUND:
		_say_once(&"down", FarmTalks.DOWN, _pickup.vehicle.global_position)
	if _walk.walked() >= HE_IS_NEAREST and team.any(func(one: Player) -> bool: return one.global_position.distance_to(_walk.global_position) < CLINK_WITHIN):
		_say_once(&"clink", FarmTalks.CLINK, _walk.global_position)
	for player: Player in team:
		if player.global_position.distance_to(_walk.global_position) <= SEEN_BY_HIM and not player.hiding.is_hidden():
			_drop_the_sack()
			_save(CP_SEARCH)
			return


## Host: the walk is cut short and he hunts from where he is. What he carried falls where he stood.
func _drop_the_sack() -> void:
	var at: Vector3 = _walk.global_position if _walk.is_playing else FarmHunters.REST_AT
	if _walk.is_playing:
		var behind: Vector3 = at + _walk.global_basis.z * DROPPED_BEHIND
		_sack.lay(FarmSack.on_the_ground(_walk, behind), _walk.rotation.y + PI / 2.0)
		narrator.cue("res://assets/audio/sfx/world/body_thud_1.wav", behind, 2.0, 0.7, 40.0)
		narrator.cue("res://assets/audio/sfx/world/enamel_clink_2.wav", behind, 4.0, 0.95, 45.0)
	else:
		_sack.lay(FarmSack.PLACE, FarmSack.PLACE_YAW)
	_stop_walk.rpc()
	_begin_search(at)


## Host: the way out is open: the dead need not wait for the next chapter.
func _on_gate_open() -> void:
	if multiplayer.is_server() and DeathDirector.current != null and DeathDirector.current.dead_count() > 0:
		DeathDirector.current.on_checkpoint(_gate.global_position * Vector3(1.0, 0.0, 1.0) + GET_UP_AT_GATE)


## On every peer (each walks him itself); the host goes on with the story.
func _on_sack_delivered() -> void:
	if multiplayer.is_server() and phase == Phase.MEETING:
		_sack.lay(FarmSack.PLACE, FarmSack.PLACE_YAW)
		_begin_search(FarmHunters.REST_AT)
		_save(CP_SEARCH)


func _begin_search(farmer_at: Vector3) -> void:
	_hunters.wake_farmer(farmer_at)
	_hunters.tune(_pickup.parts())
	_look_in = FarmsteadRules.by_parts(FarmsteadRules.LOOK_EVERY, _pickup.parts())
	_enter(Phase.SEARCH)


# ---- the truck -------------------------------------------------------------------------------------------

func _on_uncovered() -> void:
	if multiplayer.is_server():
		_looked = 0.0


func _write_checklist() -> void:
	if Notebook.current != null:
		Notebook.current.set_page(TRUCK_PAGE, "F2_NOTE_TITLE", "F2_NOTE_TEXT", _pickup.checklist(), _lost_lines())


func _lost_lines() -> Array[Dictionary]:
	return lost.lines() if lost != null else ([] as Array[Dictionary])


## Host: under the list of the parts stands where the lost ones lie, as soon as that changes.
func tell_of_the_lost() -> void:
	if Notebook.current == null or Notebook.current.page(TRUCK_PAGE).is_empty():
		return
	if Notebook.current.page(TRUCK_PAGE).get("lines", []) != _lost_lines():
		_write_checklist()


## The ways of the farmer: whoever walks gets to them too.
func nav_map() -> RID:
	return _hunters.farmer_map


## The farmer comes to look at the truck, the more often the more is in it. While they search it is one of the jobs of his
## day (`FarmerDay`).
func _keep_an_eye_on_the_truck(delta: float) -> void:
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = FarmsteadRules.by_parts(FarmsteadRules.LOOK_EVERY, _pickup.parts())
		_hunters.farmer.patrol_towards(_pickup.vehicle.global_position)


func _on_part(part: StringName) -> void:
	if not multiplayer.is_server():
		return
	var parts: int = _pickup.parts()
	narrator.player_line("F2_GRP_IN_%s" % String(part).to_upper(), _pickup.vehicle.global_position)
	_hunters.tune(parts)
	_write_checklist()
	# Somebody may reach the lock from the pit before anybody is seen out in the open.
	out_of_basement()
	if phase == Phase.KEY:
		# The key is back in the lock.
		_begin_start()
		return
	if parts == FarmsteadRules.PARTS.size() and phase < Phase.CAPTURE:
		if phase < Phase.SEARCH:
			# Everything was fetched before the tarp came off: he is still on his way with the sack.
			_drop_the_sack()
		if not has_underground:
			_begin_start()
			return
		_enter(Phase.CAPTURE)
	_save("cp2_%d" % parts)
	if phase == Phase.CAPTURE:
		all_parts_in.emit()


func _begin_start() -> void:
	_enter(Phase.START)
	_save(CP_START)


func _save(id: String) -> void:
	if CheckpointService.current != null:
		CheckpointService.current.reach(_level, id, SPAWN_BY_TRUCK, LEVEL_INDEX)


# ---- the part under the ground (played by another node) -----------------------------------------------------

## Host: everybody lies in the cages of the basement.
func captured_all() -> void:
	if multiplayer.is_server() and phase == Phase.CAPTURE:
		_pickup.take_key_out()
		_enter(Phase.BASEMENT)
		_write_checklist()


## Host: the first of them is out in the open again. The farmer has the key on his belt.
func out_of_basement() -> void:
	if multiplayer.is_server() and phase == Phase.BASEMENT:
		_enter(Phase.KEY)


## Every try of the starter is heard all over the farm.
func _on_crank() -> void:
	if multiplayer.is_server() and phase < Phase.ESCAPE:
		NoiseSystem.report(_pickup.vehicle.global_position, CRANK_PULLS, NoiseSystem.Kind.ENGINE)
		_hunters.farmer.investigate(_pickup.vehicle.global_position)


func _on_engine() -> void:
	if multiplayer.is_server() and phase < Phase.ESCAPE:
		narrator.player_line("F2_GRP_RUNS", _pickup.vehicle.global_position)
		_enter(Phase.ESCAPE)
		narrator.message("F2_MSG_LIGHTS")


func _on_garage_open() -> void:
	if multiplayer.is_server():
		narrator.player_line("F2_GRP_GARAGE_OPEN", _pickup.vehicle.global_position)


## Host: on the same step of the truck (or before the gate) for too long, the team is told what to do next. A thing that
## does not lie any more where the hint would send them is told of as it is.
func _hint_if_stuck(delta: float) -> void:
	var key: String = stuck_hint()
	var step: String = "" if key == "" else "%s:%d" % [key, _pickup.done.size()]
	if hints.advance(delta, step, CRANK_HINT_AFTER if key == "F2_HINT_CRANK" else StepHints.WAIT) and Notebook.current != null:
		var where: Dictionary = _astray_for_the_hint()
		if where.is_empty():
			Notebook.current.give_hint(key)
		else:
			Notebook.current.give_hint(where["text"] as String, where["codes"] as Dictionary)


## The line about the first of the things the hint of now is about that has been carried off, {} when none has.
func _astray_for_the_hint() -> Dictionary:
	if lost == null:
		return {}
	var things: Array[String] = FarmsteadRules.hinted_things(_pickup.done, lost.carried_parts()) if phase != Phase.KEY else ([LostThings.KEYS] as Array[String])
	for called: String in things:
		var line: Dictionary = lost.line_for(called)
		if not line.is_empty():
			return line
	return {}


## The hint for where the team is now, "" when there is nothing to hint at.
func stuck_hint() -> String:
	match phase:
		Phase.LOOK, Phase.SEARCH, Phase.START:
			return _pickup.stuck_hint(lost.carried_parts() if lost != null else ([] as Array[StringName]))
		Phase.BASEMENT:
			return "F2_HINT_VENT"
		Phase.KEY:
			return "F2_HINT_KEY_BACK" if lost == null or not lost.is_carried(LostThings.KEYS) else ""
		Phase.ESCAPE:
			if not _garage.is_broken:
				return "F2_HINT_GATE" if _pickup.vehicle.engine == Vehicle.EngineState.RUNNING else ""
			return "" if _gate.is_broken else "F2_HINT_MAIN_GATE"
	return ""


# ---- what is found, who is caught ------------------------------------------------------------------------

## Host: the first of them who woke has Arman before their eyes, opposite the cages. Now they know whom he carried past them.
func _on_arman_seen(player: Player) -> void:
	# It waits by itself until the night goes on after the moment he is seen in.
	MusicDirector.tell(&"basement")
	# The words about the key come to their end first.
	say(FarmTalks.ARMAN_SEEN if _talk.is_over() else [["*", "FST_ARMAN_SEE", 1.6]] + FarmTalks.ARMAN_SEEN.slice(1), player.global_position,
		player.get_multiplayer_authority())
	if _sack.is_laid:
		_talk.add(FarmTalks.ARMAN_CARRIED)


## Host: somebody went up to Arman and looked at him (the level's interactable).
func find_body(at: Vector3) -> void:
	if not multiplayer.is_server() or body_found:
		return
	body_found = true
	narrator.player_line("F2_GRP_FRIEND", at)


## Host: the empty cloth and the names. Who has not seen Arman takes the wet mug for hope; who has knows whose blood it is.
func _on_sack_read(player: Player) -> void:
	say(FarmTalks.SACK + (FarmTalks.SACK_LATE if body_found or _arman.was_seen else FarmTalks.SACK_HOPE), _sack.global_position,
		player.get_multiplayer_authority())


## In a cage or on the farmer's shoulder: nobody else's prey.
func _is_taken(peer: int) -> bool:
	return _cages.is_held(peer) or _carry.holds(peer)


func _on_locked_in(player: Player) -> void:
	if phase == Phase.CAPTURE:
		# He is coming for the others too: nothing to tell them.
		return
	for friend: Player in Graybox.players(get_tree()):
		if friend != player and not _is_taken(friend.get_multiplayer_authority()):
			friend.show_message("FST_MSG_FRIEND_BELOW" if _cages.has_below(player.get_multiplayer_authority()) else "F2_MSG_FRIEND_CAGED")


func _on_woke(player: Player) -> void:
	player.show_message("F2_MSG_CAGE_WAIT" if _cages.is_anybody_free() else "F2_MSG_CAGE")
	_wonder_at_the_tag(player)


## Host: whoever wakes with a tag they have not seen yet looks at it (`EarTag` lifts their wrist) and says so.
func _wonder_at_the_tag(player: Player) -> void:
	var peer: int = player.get_multiplayer_authority()
	var colour: EarTag.Colour = _cages.tag_of(peer)
	if colour <= int(_tags_seen.get(peer, 0)):
		return
	if _cages.is_he_seen_first():
		if not _wonder_later.has(player):
			_wonder_later.append(player)
		return
	_tags_seen[peer] = colour
	if _talk.is_over():
		say(FarmTalks.TAG_RED if colour == EarTag.Colour.RED else FarmTalks.TAG_FIRST, player.global_position, peer)
	if colour == EarTag.Colour.RED:
		get_tree().create_timer(RED_TOLD_AFTER, false).timeout.connect(func() -> void:
			if is_instance_valid(player) and _cages.tag_of(peer) == EarTag.Colour.RED:
				player.show_message("FST_MSG_TAG_RED"))


## Host: he is gone and they have said what they had to say: now their wrists.
func _wonder_now() -> void:
	if _wonder_later.is_empty() or _cages.is_he_seen_first() or not _talk.is_over():
		return
	var waiting: Array[Player] = _wonder_later.duplicate()
	_wonder_later.clear()
	for player: Player in waiting:
		if is_instance_valid(player) and not player.is_dead:
			_wonder_at_the_tag(player)


## Host: the first lanterns, and the lamp of the yard: somebody says what they see.
func _on_lamps_out(step: int) -> void:
	if multiplayer.is_server() and FarmTalks.LAMPS.has(step) and phase < Phase.CAPTURE and _talk.is_over():
		say(FarmTalks.LAMPS[step], _pickup.vehicle.global_position)


## Host: whoever reads it says what it is; somebody with a tag on their own wrist finds their nail empty.
func _on_board_read(player: Player) -> void:
	_board_reads += 1
	var beats: Array = FarmTalks.BOARD if _board_reads == 1 else FarmTalks.BOARD_AGAIN
	if _board_reads > 2:
		beats = FarmTalks.BOARD_TAGGED if _cages.tag_of(player.get_multiplayer_authority()) != EarTag.Colour.NONE else FarmTalks.BOARD_AGAIN
	if _talk.is_over() or _board_reads == 1:
		say(beats, player.global_position, player.get_multiplayer_authority())


func _on_moo(at: Vector3) -> void:
	narrator.cue("ai:cow_far", at + Vector3.UP, 4.0, 0.8, 70.0)
	_hunters.farmer.investigate(at)


func _on_corn(player: Player) -> void:
	player.show_message("F2_MSG_CORN")
	narrator.cue("ai:cow_bell", player.global_position + Vector3(6.0, 1.0, 6.0), 2.0, 0.8, 40.0)


# ---- the way out -----------------------------------------------------------------------------------------

func _escape(team: Array[Player], delta: float) -> void:
	var truck: Vehicle = _pickup.vehicle
	_comes_in -= delta
	if _comes_in <= 0.0 and not _finale.is_on() and not _hunters.farmer.is_at_the_last():
		_comes_in = COMES_EVERY
		_hunters.farmer.investigate(truck.global_position)
	if _finale.stage < FarmFinale.Stage.STALL and _is_lost(truck, delta):
		return
	# By the seats, which the host keeps: `Player.vehicle` is only set on the machine of that player.
	var aboard: int = team.filter(func(player: Player) -> bool: return truck.occupants.has(player.get_multiplayer_authority())).size()
	if _finale.stage < FarmFinale.Stage.STALL:
		_see_them_off(aboard == team.size())
	_finale.tick(delta, aboard == team.size())
	_gate_in -= delta
	if not _gate.is_broken and _gate_in <= 0.0 and truck.global_position.distance_to(_gate.global_position) < GATE_NEAR:
		_gate_in = GATE_EVERY
		narrator.message("F2_HINT_MAIN_GATE")
	if aboard < team.size() and truck.global_position.x > _gate.global_position.x:
		_all_in -= delta
		if _all_in <= 0.0:
			_all_in = ALL_IN_EVERY
			narrator.message("N2_MSG_ALL_IN")


## She has got them all: from the checkpoint before the drive.
func _on_lost() -> void:
	if DeathDirector.current != null:
		DeathDirector.current.start_again()


## Without the truck there is no way out: the team starts again from the last part.
func _is_lost(truck: Vehicle, delta: float) -> bool:
	if not truck.is_wrecked and truck.fuel.litres > 0.0:
		return false
	if _lost_for == 0.0:
		narrator.message("F2_MSG_TRUCK_LOST")
	var before: float = _lost_for
	_lost_for += delta
	if before < LOST_AFTER and _lost_for >= LOST_AFTER and DeathDirector.current != null:
		DeathDirector.current.start_again()
	return true


## Everybody is in the truck and it is out of the gate (sooner he would be there before them): he runs after them and is in it when they look back. Somebody who gets
## out again is hunted as before.
func _see_them_off(all_aboard: bool) -> void:
	var farmer: FarmsteadFarmer = _hunters.farmer
	if all_aboard and _pickup.vehicle.global_position.x > _gate.global_position.x:
		if not farmer.is_at_the_last():
			farmer.run_and_stand(_in_the_gate(), _pickup.vehicle)
	elif farmer.is_at_the_last():
		farmer.hunt_again()


func _in_the_gate() -> Vector3:
	return _gate.global_position * Vector3(1.0, 0.0, 1.0)


func _finish() -> void:
	_is_finished = true
	var director: ChapterDirector = ChapterDirector.current
	if director != null:
		director.set_flag(&"car_health", _pickup.vehicle.health)
	_enter(Phase.DONE)
	# Black, with the engine and the rain still in the ears.
	var scene: CutscenePlayer = CutscenePlayer.play_story_scene(_level, FarmsteadScenes.TO_VILLAGE, {"origin": _pickup.vehicle.global_position})
	if scene != null:
		_go_dark.rpc()
		scene.finished.connect(_complete.unbind(2), CONNECT_ONE_SHOT)
	else:
		_complete()


## Every peer: over the black the engine and the rain go, and what is left is the light and the tune. Nothing of the screen
## (hand, fear, the gauge of the truck) stays over it until the last card; the level takes it with it when it goes.
@rpc("authority", "call_local", "reliable")
func _go_dark() -> void:
	HudCurtain.lower(self)
	DarkLantern.begin(_level, CutsceneOverlay.LAYER_ABOVE_HUD + 1)
	create_tween().tween_property(_finale.storm, ^"hush_db", -60.0, DarkLantern.QUIET_FROM)
	if multiplayer.is_server():
		get_tree().create_timer(DarkLantern.QUIET_FROM, false).timeout.connect(func() -> void:
			_pickup.vehicle.set_engine(Vehicle.EngineState.OFF))


func _exit_tree() -> void:
	HudCurtain.raise(self)


func _complete() -> void:
	if ChapterDirector.current != null:
		_complete_deferred.call_deferred()


func _complete_deferred() -> void:
	ChapterDirector.current.complete_chapter(FarmsteadRules.CHAPTER)


# ---- checkpoints -----------------------------------------------------------------------------------------

func get_state() -> Dictionary:
	return {"phase": int(phase), "body_found": body_found, "arman_seen": _arman.was_seen, "arman_had": _arman.had(), "in_the_field": _field.is_on, "tagged": _cages.tagged()}


## Host (a checkpoint reload). The meeting is played once; after it he walks his round, far from where they get up.
func set_state(state: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	var saved: Variant = state.get("phase", 0)
	var back_to: int = clampi(int(saved), 0, Phase.START) if saved is int or saved is float else 0
	# Nobody has seen him before the basement: in saves of before 2026-12-29 he lay in the cowshed.
	var knows: bool = back_to >= Phase.BASEMENT
	body_found = knows and str(state.get("body_found", false)) == "true"
	_arman.restore(body_found or knows and str(state.get("arman_seen", false)) == "true", state.get("arman_had"))
	_talk.stop()
	_talk_at = Vector3.INF
	HudCurtain.raise(self)
	_said.clear()
	_wonder_later.clear()
	for peer: int in _tags_seen:
		_tags_seen[peer] = EarTag.Colour.YELLOW
	hints.reset()
	_is_finished = false
	_finale.reset()
	_lost_for = 0.0
	_comes_in = 0.0
	_all_in = 0.0
	_gate_in = 0.0
	_looked = 0.0
	_whistle_said = back_to > Phase.MEETING
	_field.stop()
	_chase.restart(back_to > Phase.MEETING)
	_stop_walk.rpc()
	_carry.drop()
	_cages.reset()
	_cages.tag_again(state.get("tagged"))
	_hunters.reset()
	if back_to <= Phase.MEETING:
		_hunters.rest_farmer()
		_enter(Phase.ARRIVE)
		if back_to == Phase.ARRIVE and state.get("in_the_field", false) is bool and state.get("in_the_field", false):
			_field.begin_again()
		return
	_begin_search(FarmHunters.REST_AT)
	if back_to > Phase.SEARCH:
		_enter(back_to as Phase)
	if back_to == Phase.CAPTURE:
		all_parts_in.emit()
