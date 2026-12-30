class_name Ch1Story
extends Node
## The host's beat machine for chapter 1 (docs/chapters/ch1_mechanics.md): one phase at a time, each
## ending on a condition or a clock. Every peer builds the same world; only the host decides, and
## tells the others through the narrator and a few rpcs. `tick()` is what _physics_process calls.

signal phase_changed(new_phase: Phase)
## The chapter is over (just before ChapterDirector.complete_chapter()).
signal chapter_completed

enum Phase {
	RIDE, ARRIVE, FIREWOOD, FIRE, CALM, WATCH, WAIT_SEARCH, SEARCH, CALL, SILHOUETTE, RIDE_OUT, DONE,
}

const OBJECTIVES: Dictionary[int, String] = {
	Phase.FIREWOOD: "C1_OBJ_BRANCHES", Phase.FIRE: "C1_OBJ_FIRE", Phase.SEARCH: "C1_OBJ_FIND",
	Phase.CALL: "C1_OBJ_CALL", Phase.RIDE_OUT: "C1_OBJ_RIDE",
}
const CALL_STEPS: Array = [[0.0, &"bar"], [1.2, &"dial"], [3.4, &"failed"]]
const SILHOUETTE_STEPS: Array = [
	[3.0, &"appear"], [3.5, &"line_30"], [7.0, &"vanish"], [7.5, &"bell"], [10.5, &"line_31"],
]
const KEEP_EVERY: float = 1.0

var phase: Phase = Phase.RIDE
var phase_time: float = 0.0
## 0 not yet, 1 the call is running, 2 it has failed.
var call_state: int = 0
var narrator: StoryNarrator

var _level: Node3D
var _arman: ScriptedMover
var _arman_body: ArmanNpc
var _arman_bike: Node3D
var _parked_bike: Node3D
var _torch: SpotLight3D
var _fire: CampFire
var _props: Dictionary[StringName, StoryProp] = {}
var _tree_zone: Area3D
var _end_zone: Area3D
var _ridge_cow: Node3D
var _bikes: Array[Vehicle] = []
var _watch: StoryTimeline
var _call: StoryTimeline
var _silhouette: StoryTimeline
var _ride_line: int = 0
var _delayed: Array[Dictionary] = []
var _cow_visible: bool = false
var _hinted_higher: bool = false
var _arrive_said: bool = false
var _end_clock: float = -1.0
var _keep_clock: float = 0.0
var _wreck_clock: Dictionary[int, float] = {}
var _seen_seed: int = -1
var _blocked_message_clock: float = 0.0
## How many meteors have crossed the sky so far.
var meteors: int = 0
## True once the cowbell has followed a rider on the night ride.
var bell_chased: bool = false
var _well_said: bool = false
var _started: bool = false
var _opening_played: bool = false
## True once the scene of Arman's loss has played: it carried his last lines and the bell itself.
var _taken_scene: bool = false
var _caller: Player


## Wires the story to the nodes of the level (all built by the level script with fixed names).
func setup(level: Node3D, story_narrator: StoryNarrator) -> void:
	_level = level
	narrator = story_narrator
	_arman = level.get_node(^"Arman") as ScriptedMover
	_arman_body = _arman.get_node(^"Body") as ArmanNpc
	_arman_bike = _arman.get_node(^"BikeModel") as Node3D
	_parked_bike = level.get_node(^"ParkedBike") as Node3D
	_torch = _arman_body.get_node(^"Torch") as SpotLight3D
	_fire = level.get_node(^"Fire") as CampFire
	for prop_name: StringName in [&"PropFlashlight", &"PropCap", &"PropSneakers", &"PropWell"]:
		_props[prop_name] = level.get_node(NodePath(String(prop_name))) as StoryProp
	_tree_zone = level.get_node(^"TreeLineZone") as Area3D
	_end_zone = level.get_node(^"EndZone") as Area3D
	_ridge_cow = level.get_node(^"RidgeCow") as Node3D
	for index: int in 4:
		_bikes.append(level.get_node(NodePath("Bike%d" % index)) as Vehicle)
	_fire.branch_added.connect(_on_branch_added)
	_fire.lit.connect(_on_fire_lit)
	(_props[&"PropSneakers"]).inspected.connect(_on_sneakers)
	(_props[&"PropWell"]).inspected.connect(_on_well)
	(level.get_node(^"Phone") as PhoneService).used.connect(_on_phone)
	_arman.arrived.connect(_on_arman_arrived)
	add_to_group(&"stateful")
	ItemKeeper.remember_homes(get_tree(), level)


func _ready() -> void:
	set_physics_process(multiplayer.is_server())


func _physics_process(delta: float) -> void:
	tick(delta)


func _process(_delta: float) -> void:
	if SeedService.seed_value != _seen_seed:
		_place_branches()


# ---- the host clock -----------------------------------------------------------------------

## Host: advances the story by `delta` seconds. With nobody in the world nothing moves.
func tick(delta: float) -> void:
	if not multiplayer.is_server() or Graybox.players(get_tree()).is_empty():
		return
	# The story waits while a scripted scene plays: nobody can act, nobody sees the HUD.
	if CutscenePlayer.is_any_running():
		return
	if not _started:
		if not _opening_played:
			_opening_played = true
			if CutscenePlayer.play_story_scene(_level, CutsceneLibrary.CH1_OPENING) != null:
				return
		_started = true
		_run_entry(Phase.RIDE)
	phase_time += delta
	_tick_delayed(delta)
	_tick_phase(delta)
	if phase < Phase.RIDE_OUT:
		_tick_early_zone(delta)
	if phase >= Phase.FIREWOOD and phase <= Phase.CALM:
		_tick_well_line()
	_keep_clock += delta
	if _keep_clock >= KEEP_EVERY:
		_keep_clock = 0.0
		_keep_things()
	_tick_call(delta)


func _tick_phase(delta: float) -> void:
	match phase:
		Phase.RIDE:
			_tick_ride()
		Phase.ARRIVE:
			_tick_arrive()
		Phase.FIREWOOD:
			if _fire.branches >= CampFire.NEEDED:
				_enter(Phase.FIRE)
		Phase.FIRE:
			if _fire.is_lit:
				_enter(Phase.CALM)
		Phase.CALM:
			if phase_time >= Ch1Rules.CALM_SECONDS:
				_enter(Phase.WATCH)
		Phase.WATCH:
			_tick_watch(delta)
		Phase.WAIT_SEARCH:
			if phase_time >= Ch1Rules.SEARCH_WAIT or _someone_in(_tree_zone):
				_enter(Phase.SEARCH)
		Phase.SEARCH:
			_tick_search()
		Phase.CALL:
			_tick_call_phase()
		Phase.SILHOUETTE:
			_tick_silhouette(delta)
		Phase.RIDE_OUT:
			_tick_ride_out(delta)


func _enter(next: Phase, silent: bool = false) -> void:
	phase = next
	phase_time = 0.0
	if OBJECTIVES.has(next) and Notebook.current != null:
		Notebook.current.set_objective(OBJECTIVES[next])
	_started = true
	# A restored save does not repeat a phase's opening, except that Arman must be riding.
	if not silent or next == Phase.RIDE:
		_run_entry(next)
	phase_changed.emit(next)


## What happens the moment a phase begins (skipped when a save is put back).
func _run_entry(next: Phase) -> void:
	match next:
		Phase.RIDE:
			_start_ride()
		Phase.ARRIVE:
			_start_arrive()
		Phase.WATCH:
			_watch = _timeline(Ch1Rules.WATCH_STEPS)
			meteors = 0
			_taken_scene = false
		Phase.SEARCH:
			narrator.player_line("C1_GRP_020", Ch1Rules.FIND_SPOT)
		Phase.CALL:
			if narrator.is_solo():
				_later(4.0, func() -> void: narrator.bark("C1_BARK_ALONE", Ch1Rules.CAMP))
		Phase.SILHOUETTE:
			_silhouette = _timeline(SILHOUETTE_STEPS)
		Phase.DONE:
			_finish()


func _timeline(steps: Array) -> StoryTimeline:
	var made: StoryTimeline = StoryTimeline.new()
	for step: Array in steps:
		made.add(float(step[0]), step[1] as StringName)
	return made


func _later(seconds: float, action: Callable) -> void:
	_delayed.append({"left": seconds, "do": action})


func _tick_delayed(delta: float) -> void:
	var due: Array[Callable] = []
	for entry: Dictionary in _delayed:
		entry["left"] = float(entry["left"]) - delta
		if float(entry["left"]) <= 0.0:
			due.append(entry["do"] as Callable)
	_delayed = _delayed.filter(func(entry: Dictionary) -> bool: return float(entry["left"]) > 0.0)
	for action: Callable in due:
		action.call()


# ---- 1.1 the ride -------------------------------------------------------------------------

func _start_ride() -> void:
	_ride_line = 0
	_arman_body.position = Vector3(0.0, 0.1, 0.0)
	_arman.start(Ch1Rules.arman_route(), Ch1Rules.ARMAN_SPEED)
	_later(1.0, func() -> void: narrator.message("C1_HINT_RIDE_E"))
	_later(7.0, func() -> void: narrator.message("C1_HINT_RIDE_W"))


func _tick_ride() -> void:
	_arman.speed = Ch1Rules.arman_speed(_lag_of_rearmost())
	while _ride_line < Ch1Rules.RIDE_LINES.size() and _ride_line_due(Ch1Rules.RIDE_LINES[_ride_line]):
		var id: String = Ch1Rules.RIDE_LINES[_ride_line]["id"]
		_ride_line += 1
		if Ch1Rules.ride_line_applies(id, _characters()):
			narrator.say("C1_SPK_ARMAN", id)
		if id == "C1_ARM_005":
			_later(3.0, func() -> void: narrator.bark("C1_BARK_AGREE", _arman.global_position))
	if phase_time >= Ch1Rules.RIDE_LIMIT:
		# Watchdog: nobody can keep Arman from the camp for ever.
		_arman.distance = Ch1Rules.ride_1_length()


func _ride_line_due(line: Dictionary) -> bool:
	return _arman.distance >= float(line["at"]) and phase_time >= float(line.get("after", 0.0))


## How far the player furthest behind is behind Arman along the road (negative: all are ahead).
func _lag_of_rearmost() -> float:
	var lag: float = -INF
	for player: Player in Graybox.players(get_tree()):
		lag = maxf(lag, _arman.distance - PathWalker.project(Ch1Rules.arman_route(), player.global_position))
	return 0.0 if lag == -INF else lag


func _on_arman_arrived() -> void:
	if phase == Phase.RIDE:
		_enter(Phase.ARRIVE)


# ---- 1.2 camp -----------------------------------------------------------------------------

func _start_arrive() -> void:
	_apply_dismount.rpc()
	_arman.facing_override = NAN
	_arman.start(PackedVector3Array([Ch1Rules.CAMP, Ch1Rules.BLANKET]), 2.5)
	_apply_anim.rpc(&"walk")


func _tick_arrive() -> void:
	if _arman.is_moving == false:
		_apply_anim.rpc(&"idle")
	var near: bool = false
	for player: Player in Graybox.players(get_tree()):
		near = near or player.global_position.distance_to(Ch1Rules.CAMP) <= Ch1Rules.ARRIVE_LINE_DISTANCE
	if phase_time >= Ch1Rules.ARRIVE_LINE_DELAY or near:
		_say_arrival_line()
		_enter(Phase.FIREWOOD)


func _say_arrival_line() -> void:
	if not _arrive_said:
		_arrive_said = true
		narrator.say("C1_SPK_ARMAN", "C1_ARM_010")


func _on_branch_added(count: int) -> void:
	if not multiplayer.is_server():
		return
	if phase == Phase.ARRIVE:
		_say_arrival_line()
		_enter(Phase.FIREWOOD)
	if count == 1:
		narrator.say("C1_SPK_ARMAN", "C1_ARM_011")
	elif count >= CampFire.NEEDED:
		narrator.say("C1_SPK_ARMAN", "C1_ARM_012")


func _on_fire_lit() -> void:
	if multiplayer.is_server():
		narrator.say("C1_SPK_ARMAN", "C1_ARM_013")


func _on_well(_prop: StoryProp) -> void:
	narrator.cue(StoryNarrator.BREATH, Ch1Rules.WELL + Vector3(0.0, -6.0, 0.0), -2.0, 0.5, 40.0, 6.0)


# ---- 1.3 Arman leaves ---------------------------------------------------------------------

func _tick_watch(delta: float) -> void:
	var steps: Array[StringName] = _watch.advance(delta)
	if _watch.clock < Ch1Rules.SKIP_TARGET and _watch.clock >= Ch1Rules.SKIP_FROM and _someone_in(_tree_zone):
		steps.append_array(_watch.skip_to(Ch1Rules.SKIP_TARGET))
	for step: StringName in steps:
		_do_watch_step(step)


func _do_watch_step(step: StringName) -> void:
	match step:
		&"goodbye":
			narrator.say("C1_SPK_ARMAN", "C1_ARM_015")
			var walk: PackedVector3Array = PackedVector3Array([
				Ch1Rules.BLANKET, Vector3(-10.0, 0.0, -1466.0), Ch1Rules.FIND_SPOT,
			])
			_arman.start(walk, Ch1Rules.ARMAN_WALK_SPEED)
			_apply_anim.rpc(&"walk")
		&"meteor":
			_apply_meteor.rpc(meteors)
			if meteors == 0:
				narrator.bark("C1_BARK_METEOR", Ch1Rules.CAMP)
			meteors += 1
		&"gone":
			_arman.halt()
			_apply_gone.rpc()
		&"line_16":
			if _taken_scene:
				return
			var scene: CutscenePlayer = CutscenePlayer.play_story_scene(_level, CutsceneLibrary.CH1_ARMAN_TAKEN)
			if scene != null:
				_taken_scene = true
				scene.finished.connect(_on_taken_scene_over, CONNECT_ONE_SHOT)
			else:
				narrator.say("C1_SPK_ARMAN", "C1_ARM_016")
		&"line_17":
			if not _taken_scene:
				narrator.say("C1_SPK_ARMAN", "C1_ARM_017")
		&"bell":
			if not _taken_scene:
				narrator.cue(StoryNarrator.BELL, Ch1Rules.FIND_SPOT + Vector3(0.0, 1.0, -6.0), 0.0, 1.0, 120.0)
			_enter(Phase.WAIT_SEARCH)


## The scene had his last lines and the bell: the rest of the watch (their old times) is skipped.
func _on_taken_scene_over(_scene_id: StringName, _was_skipped: bool) -> void:
	if phase != Phase.WATCH or _watch == null:
		return
	for step: StringName in _watch.skip_to(_watch.time_of(&"bell")):
		_do_watch_step(step)


# ---- 1.4 search ---------------------------------------------------------------------------

func _tick_search() -> void:
	var done: bool = (_props[&"PropSneakers"] as StoryProp).found and (_props[&"PropFlashlight"] as StoryProp).found
	if done or phase_time >= Ch1Rules.SEARCH_LIMIT:
		_enter(Phase.CALL)


func _on_sneakers(_prop: StoryProp) -> void:
	if not multiplayer.is_server():
		return
	narrator.player_line("C1_021", Ch1Rules.FIND_SPOT, Ch1Rules.sneaker_speakers())
	if narrator.is_solo():
		_later(3.0, func() -> void: narrator.player_line("C1_SOLO_022", Ch1Rules.FIND_SPOT))


# ---- 1.5 no signal ------------------------------------------------------------------------

func _tick_call_phase() -> void:
	if phase_time >= Ch1Rules.HIGHER_GROUND_HINT and not _hinted_higher and call_state == 0:
		_hinted_higher = true
		narrator.message("C1_HINT_HIGHER")
	if phase_time >= Ch1Rules.CALL_FALLBACK and call_state == 0:
		narrator.message("C1_HINT_HIGHER")
		call_state = 2
		_enter(Phase.RIDE_OUT)


## Host: a player raised the phone.
func _on_phone(player: Player) -> void:
	var on_top: bool = Ch1Rules.kurgan_top_has(player.global_position)
	if not on_top or phase < Phase.CALL or phase >= Phase.SILHOUETTE:
		player.show_message("C1_MSG_NO_NETWORK")
		if phase == Phase.CALL and not _hinted_higher:
			_hinted_higher = true
			narrator.message("C1_HINT_HIGHER")
		return
	if call_state != 0:
		return
	call_state = 1
	_call = _timeline(CALL_STEPS)
	_caller = player


func _tick_call(delta: float) -> void:
	if call_state != 1:
		return
	for step: StringName in _call.advance(delta):
		match step:
			&"bar":
				_show(_caller, "C1_MSG_ONE_BAR")
			&"dial":
				_show(_caller, "C1_MSG_DIALLING")
				narrator.cue("synth:static", _caller.global_position, -10.0, 1.0, 20.0, 2.0)
			&"failed":
				_show(_caller, "C1_MSG_CALL_FAILED")
				narrator.bark("C1_BARK_NO_SIGNAL", _caller.global_position)
				call_state = 2
				_enter(Phase.SILHOUETTE)


func _show(player: Player, key: String) -> void:
	if is_instance_valid(player):
		player.show_message(key)


func _tick_silhouette(delta: float) -> void:
	for step: StringName in _silhouette.advance(delta):
		match step:
			&"appear":
				_set_cow(true)
			&"line_30":
				narrator.player_line("C1_GRP_030", Ch1Rules.KURGAN + Vector3(0.0, Ch1Rules.KURGAN_HEIGHT, 0.0))
			&"vanish":
				_set_cow(false)
			&"bell":
				narrator.cue(StoryNarrator.BELL, Ch1Rules.RIDGE_COW + Vector3(0.0, 0.0, -80.0), 3.0, 0.8, 400.0)
			&"line_31":
				narrator.player_line("C1_SOLO_031" if narrator.is_solo() else "C1_GRP_031", Ch1Rules.CAMP)
				_enter(Phase.RIDE_OUT)
	if _cow_visible and _aimed_at_cow():
		_set_cow(false)


func _set_cow(on: bool) -> void:
	if on != _cow_visible:
		_cow_visible = on
		_apply_cow.rpc(on)


## True if a switched-on flashlight points at the silhouette.
func _aimed_at_cow() -> bool:
	for player: Player in Graybox.players(get_tree()):
		var torch: Flashlight = player.get_node(^"%Flashlight") as Flashlight
		if not torch.is_on:
			continue
		var view: Transform3D = player.view_transform()
		var to_cow: Vector3 = Ch1Rules.RIDGE_COW - view.origin
		if to_cow.length() < 400.0 and rad_to_deg((-view.basis.z).angle_to(to_cow)) <= Ch1Rules.TORCH_AIM_DEGREES:
			return true
	return false


# ---- 1.6 night ride -----------------------------------------------------------------------

func _tick_ride_out(delta: float) -> void:
	var inside: int = 0
	var living: Array[Player] = Graybox.players(get_tree())
	for player: Player in living:
		if Graybox.inside(_end_zone, player.global_position):
			inside += 1
		if not bell_chased and player.global_position.x >= Ch1Rules.HALFWAY_X and Vehicle.of_peer(player.get_multiplayer_authority(), get_tree()) != null:
			bell_chased = true
			_apply_bell_follow.rpc(player.get_multiplayer_authority())
	if inside == 0:
		_end_clock = -1.0
		return
	_end_clock = 0.0 if _end_clock < 0.0 else _end_clock + delta
	if inside >= living.size() or _end_clock >= Ch1Rules.END_COUNTDOWN:
		_enter(Phase.DONE)


## Arman warns whoever walks up to the well, once (SCRIPT 1.2).
func _tick_well_line() -> void:
	if _well_said:
		return
	for player: Player in Graybox.players(get_tree()):
		if player.global_position.distance_to(Ch1Rules.WELL) <= 6.0:
			_well_said = true
			narrator.say("C1_SPK_ARMAN", "C1_ARM_014")
			return


## Before the ride-out the end zone only says "not yet".
func _tick_early_zone(delta: float) -> void:
	_blocked_message_clock = maxf(_blocked_message_clock - delta, 0.0)
	if _blocked_message_clock <= 0.0 and _someone_in(_end_zone):
		_blocked_message_clock = 8.0
		narrator.message("C1_MSG_NOT_YET")


func _finish() -> void:
	chapter_completed.emit()
	# Arriving at the police post: a fade to black, then the next chapter (SCRIPT 1.6).
	var origin: Vector3 = Ch1Rules.CAMP
	for player: Player in Graybox.players(get_tree()):
		origin = player.global_position
	var scene: CutscenePlayer = CutscenePlayer.play_story_scene(_level, CutsceneLibrary.CH1_TO_CH2, {"origin": origin})
	if scene == null:
		_complete_chapter()
		return
	scene.finished.connect(func(_id: StringName, _skipped: bool) -> void: _complete_chapter(), CONNECT_ONE_SHOT)


func _complete_chapter() -> void:
	if ChapterDirector.current != null:
		ChapterDirector.current.complete_chapter(1)


# ---- keeping things playable --------------------------------------------------------------

## Items that fell out of the world go home; a wrecked bike is repaired after a few seconds.
func _keep_things() -> void:
	ItemKeeper.return_strays(get_tree(), _level)
	for index: int in _bikes.size():
		var bike: Vehicle = _bikes[index]
		if not bike.is_wrecked:
			_wreck_clock.erase(index)
			continue
		_wreck_clock[index] = float(_wreck_clock.get(index, 0.0)) + KEEP_EVERY
		if float(_wreck_clock[index]) >= Ch1Rules.BIKE_REPAIR_SECONDS:
			_wreck_clock.erase(index)
			_apply_repair.rpc(index)


func _characters() -> Array[int]:
	var found: Array[int] = []
	for player: Player in Graybox.players(get_tree()):
		found.append(player.character)
	return found


func _someone_in(zone: Area3D) -> bool:
	for player: Player in Graybox.players(get_tree()):
		if Graybox.inside(zone, player.global_position):
			return true
	return false


## The 3 branches lie on the seed's spots (all peers do the same; nobody has touched them yet).
func _place_branches() -> void:
	_seen_seed = SeedService.seed_value
	var spots: Array[int] = Ch1Rules.branch_spots(_seen_seed)
	for index: int in spots.size():
		var branch: WorldItem = _level.get_node_or_null(NodePath("Branch%d" % index)) as WorldItem
		if branch == null or branch.state != WorldItem.State.IN_WORLD:
			continue
		var home: Vector3 = branch.get_meta(ItemKeeper.HOME_META, branch.global_position) as Vector3
		# Only a branch nobody has moved follows the seed.
		if branch.global_position.distance_to(home) < 0.5:
			branch.global_position = Ch1Rules.BRANCH_SPOTS[spots[index]]
			branch.set_meta(ItemKeeper.HOME_META, branch.global_position)


# ---- save ---------------------------------------------------------------------------------

func get_state() -> Dictionary:
	return {"phase": int(phase), "call": call_state, "arrive_said": _arrive_said}


## A restored save: phases that are one long scene (WATCH, SILHOUETTE) restart at their beginning.
func set_state(state: Dictionary) -> void:
	var saved: int = int(state.get("phase", 0)) if state.get("phase") is int or state.get("phase") is float else 0
	saved = clampi(saved, 0, int(Phase.DONE))
	if saved == int(Phase.WATCH) or saved == int(Phase.WAIT_SEARCH):
		saved = int(Phase.CALM)
	if saved == int(Phase.SILHOUETTE):
		saved = int(Phase.CALL)
	call_state = 0 if saved <= int(Phase.CALL) else 2
	_arrive_said = str(state.get("arrive_said", false)) == "true"
	_delayed.clear()
	meteors = 0
	bell_chased = false
	_cow_visible = false
	_end_clock = -1.0
	_apply_cow.rpc(false)
	_restore_scene(saved)
	if multiplayer.is_server():
		_enter(saved as Phase, true)


func _restore_scene(saved: int) -> void:
	if saved < int(Phase.ARRIVE):
		_apply_undismount.rpc()
		return
	_apply_dismount.rpc()
	_arman.place(Ch1Rules.BLANKET, 0.0)
	_apply_anim.rpc(&"idle")
	_apply_torch_prop.rpc(saved >= int(Phase.SEARCH))
	_apply_arman_visible.rpc(saved < int(Phase.SEARCH))


# ---- every peer ---------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_dismount() -> void:
	_arman_bike.visible = false
	_parked_bike.visible = true
	_arman_body.position = Vector3.ZERO


@rpc("authority", "call_local", "reliable")
func _apply_undismount() -> void:
	_arman_bike.visible = true
	_parked_bike.visible = false
	_arman_body.position = Vector3(0.0, 0.1, 0.0)
	_arman_body.visible = true
	_apply_torch_prop(false)


@rpc("authority", "call_local", "reliable")
func _apply_anim(animation: StringName) -> void:
	_arman_body.play(animation)


@rpc("authority", "call_local", "reliable")
func _apply_arman_visible(on: bool) -> void:
	_arman_body.visible = on
	_torch.visible = on


@rpc("authority", "call_local", "reliable")
func _apply_gone() -> void:
	_arman_body.visible = false
	_torch.visible = false
	_apply_torch_prop(true)


## The flashlight that Arman left on in the grass.
@rpc("authority", "call_local", "reliable")
func _apply_torch_prop(on: bool) -> void:
	var light: SpotLight3D = _level.get_node(^"PropFlashlight/Light") as SpotLight3D
	light.visible = on


@rpc("authority", "call_local", "reliable")
func _apply_cow(on: bool) -> void:
	_ridge_cow.visible = on


@rpc("authority", "call_local", "reliable")
func _apply_repair(index: int) -> void:
	var bike: Vehicle = _bikes[index]
	bike.is_wrecked = false
	bike.health = bike.max_health
	bike.speed = 0.0


@rpc("authority", "call_local", "reliable")
func _apply_meteor(index: int) -> void:
	var angle: float = index * 0.9
	var from: Vector3 = Ch1Rules.CAMP + Vector3(cos(angle) * 160.0, 170.0 + index * 9.0, -150.0 + sin(angle) * 70.0)
	var to: Vector3 = from + Vector3(-170.0 * signf(cos(angle) + 0.01), -70.0, 20.0)
	var streak: MeshInstance3D = Graybox.visual(_level, Vector3(0.6, 0.6, 24.0), from, Color(1.0, 0.95, 0.8), true)
	streak.look_at_from_position(from, to)
	var tween: Tween = streak.create_tween()
	tween.tween_property(streak, "global_position", to, 0.9)
	tween.tween_callback(streak.queue_free)


## A cowbell that keeps pace with a rider, to the left, for 6 seconds.
@rpc("authority", "call_local", "reliable")
func _apply_bell_follow(peer_id: int) -> void:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node.get_multiplayer_authority() != peer_id:
			continue
		var bell: AudioStreamPlayer3D = narrator.make_speaker(StoryNarrator.BELL, 2.0, 1.0, 60.0)
		if bell == null:
			return
		node.add_child(bell)
		bell.position = Vector3(-10.0, 1.2, 0.0)
		bell.play()
		get_tree().create_timer(6.0, false).timeout.connect(bell.queue_free)
