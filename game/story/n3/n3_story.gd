class_name N3Story
extends Node
## The host's beat machine of chapter 3 "The Village" (SPEC 3.2): arrive, search the village, refuel, drive to the post, talk,
## show the tape, the verdict, the walk out, the attack, the run into the forest. `tick()` is what _physics_process calls;
## tests call it with big steps. Phases that are one long scene restart at their beginning after a checkpoint restore.

signal phase_changed(new_phase: int)
signal verdict_given(verdict: int)
signal chapter_completed

const TALK_STEPS: Array[Dictionary] = [
	{"t": 0.0, "id": &"bek_001"}, {"t": 6.0, "id": &"grp_010"}, {"t": 12.0, "id": &"bek_003"},
	{"t": 18.0, "id": &"sad_004"}, {"t": 24.0, "id": &"bek_005"},
]
const VERDICT_SECONDS: float = 6.0
const FUEL_ITEMS: Array[String] = ["FuelCanister", "Hose", "CanisterEmpty", "SiphonedCanister"]
const BEKOV_COLOUR: Color = Color(0.7, 0.85, 0.7)
const SADYKOV_COLOUR: Color = Color(0.7, 0.8, 0.9)
const KEEP_EVERY: float = 1.0

var phase: N3Rules.Phase = N3Rules.Phase.ARRIVE
var phase_time: float = 0.0
var elapsed: float = 0.0
var verdict: N3Rules.Verdict = N3Rules.Verdict.NONE
var was_shown: bool = false
var shown_score: int = 0
var is_finished: bool = false
var narrator: StoryNarrator
var attack: N3Attack

var _level: Node3D
var _zorka: Zorka
var _uaz: Vehicle
var _niva: Vehicle
var _bekov: N3Officer
var _sadykov: N3Officer
var _tv: TapeScreen
var _post_zone: Area3D
var _trail_zone: Area3D
var _siphon: SiphonPoint
var _talk: StoryTimeline = StoryTimeline.new()
var _idle: float = 0.0
var _rung: int = 0
var _arrival_said: bool = false
var _hint_said: bool = false
var _leave_clock: float = -1.0
var _keep_clock: float = 0.0
var _touched: bool = false


func setup(level: Node3D, story_narrator: StoryNarrator, story_attack: N3Attack) -> void:
	_level = level
	narrator = story_narrator
	attack = story_attack
	_zorka = level.get_node(^"Zorka") as Zorka
	_uaz = level.get_node(^"UAZ") as Vehicle
	_niva = level.get_node(^"Niva") as Vehicle
	_bekov = level.get_node(^"Bekov") as N3Officer
	_sadykov = level.get_node(^"Sadykov") as N3Officer
	_tv = level.get_node(^"PoliceTV") as TapeScreen
	_post_zone = level.get_node(^"PostZone") as Area3D
	_trail_zone = level.get_node(^"TrailheadZone") as Area3D
	_siphon = level.get_node(^"MoskvichFiller") as SiphonPoint
	_tv.shown.connect(_on_shown)
	_bekov.talked.connect(_on_talked)
	_sadykov.talked.connect(_on_talked)
	_siphon.siphoned.connect(_on_siphoned)
	attack.finished.connect(_on_attack_finished)
	add_to_group(&"stateful")
	ItemKeeper.remember_homes(get_tree(), level)
	_build_talk()


func _ready() -> void:
	set_physics_process(multiplayer.is_server())


func _physics_process(delta: float) -> void:
	tick(delta)


func _build_talk() -> void:
	_talk = StoryTimeline.new()
	for step: Dictionary in TALK_STEPS:
		_talk.add(float(step["t"]), step["id"] as StringName)


# ---- the host clock -----------------------------------------------------------------------------

func tick(delta: float) -> void:
	if not multiplayer.is_server() or Graybox.players(get_tree()).is_empty() or is_finished:
		return
	elapsed += delta
	phase_time += delta
	match phase:
		N3Rules.Phase.ARRIVE:
			_tick_arrive()
		N3Rules.Phase.VILLAGE, N3Rules.Phase.SEARCH:
			_tick_search(delta)
		N3Rules.Phase.REFUEL, N3Rules.Phase.DRIVE:
			_tick_drive()
		N3Rules.Phase.POST:
			_tick_post(delta)
		N3Rules.Phase.VERDICT:
			_tick_verdict()
		N3Rules.Phase.WALK_OUT:
			_tick_walk_out()
		N3Rules.Phase.ATTACK:
			attack.tick(delta)
		N3Rules.Phase.RUN:
			_tick_run(delta)
	_keep_clock += delta
	if _keep_clock >= KEEP_EVERY:
		_keep_clock = 0.0
		ItemKeeper.return_strays(get_tree(), _level)


func _enter(next: N3Rules.Phase) -> void:
	phase = next
	phase_time = 0.0
	phase_changed.emit(next)
	match next:
		N3Rules.Phase.ARRIVE:
			_set_objective("N3_OBJ_FUEL")
		N3Rules.Phase.VILLAGE:
			narrator.cue(StoryNarrator.BELL, N3Rules.BELL_FROM + Vector3.UP, 0.0, 1.0, 160.0)
			narrator.player_line("N3_GRP_002", _uaz.global_position)
		N3Rules.Phase.REFUEL:
			_set_objective("N3_OBJ_POST")
			narrator.bark("N3_BARK_FUEL_OK", _uaz.global_position)
			_checkpoint("cp3_1", _uaz.global_position - _uaz.global_basis.x * 3.0 + Vector3.UP * 0.5)
		N3Rules.Phase.DRIVE:
			NoiseSystem.report(_uaz.global_position, Vehicle.CAR_ENGINE_RADIUS, NoiseSystem.Kind.ENGINE)
		N3Rules.Phase.POST:
			_hold_cow()
			_set_objective("N3_OBJ_SHOW")
			_build_talk()
			_hint_said = false
			_checkpoint("cp3_2", N3Post.at(0.0, 2.0, 0.5))
		N3Rules.Phase.VERDICT:
			_give_verdict()
		N3Rules.Phase.WALK_OUT:
			_hold_cow()
			_set_objective("N3_OBJ_FOLLOW")
			narrator.say(_bekov.speaker_key, "N3_BEK_030", BEKOV_COLOUR)
			_start_walk()
			_checkpoint("cp3_3", N3Post.at(0.0, 2.0, 0.5))
		N3Rules.Phase.ATTACK:
			_set_objective("N3_OBJ_RUN")
			_place_officers_at_niva()
			attack.begin()
		N3Rules.Phase.RUN:
			_leave_clock = -1.0


# ---- ARRIVE, VILLAGE, SEARCH, REFUEL, DRIVE ------------------------------------------------------

func _tick_arrive() -> void:
	if not _arrival_said:
		_arrival_said = true
		_set_objective("N3_OBJ_FUEL")
		_zorka.go_backstage(N3Rules.ARRIVE_SECONDS)
		narrator.player_line("N3_GRP_001", _uaz.global_position)
	if _fuel_ok():
		_enter(N3Rules.Phase.REFUEL)
	elif phase_time >= N3Rules.ARRIVE_SECONDS:
		_enter(N3Rules.Phase.VILLAGE)


func _tick_search(delta: float) -> void:
	if _fuel_ok():
		_enter(N3Rules.Phase.REFUEL)
		return
	if phase == N3Rules.Phase.VILLAGE and _fuel_touched():
		_enter(N3Rules.Phase.SEARCH)
	_idle += delta
	var rung: int = N3Rules.hint_rung(_idle)
	while _rung < rung:
		_rung += 1
		_give_hint(_rung)


func _tick_drive() -> void:
	if phase == N3Rules.Phase.REFUEL and _uaz.driver() != 0:
		_enter(N3Rules.Phase.DRIVE)
	for player: Player in Graybox.players(get_tree()):
		if Graybox.inside(_post_zone, player.global_position):
			_enter(N3Rules.Phase.POST)
			return


func _fuel_ok() -> bool:
	return _uaz.fuel != null and N3Rules.fuel_ready(_uaz.fuel.litres)


func _fuel_touched() -> bool:
	for item_name: String in FUEL_ITEMS:
		var item: WorldItem = _level.get_node_or_null(NodePath(item_name)) as WorldItem
		if item != null and not item.dormant and item.state != WorldItem.State.IN_WORLD:
			return true
	return false


## The hint ladder of the search (180 / 360 / 600 s without progress): a spoken line, a notebook page, a creaking door.
func _give_hint(rung: int) -> void:
	match rung:
		1:
			if DialogueDirector.current != null:
				DialogueDirector.current.say("N3_HINT_FUEL_1")
		2:
			if Notebook.current != null:
				Notebook.current.add_hint("NOTE_HINT_TITLE", "N3_HINT_FUEL_2")
				narrator.message("MSG_HINT_NEW")
		3:
			var shed: Vector3 = N3Rules.CANISTER_SHEDS[N3Rules.canister_shed(SeedService.seed_value)]
			narrator.cue("door_creak_open", shed + Vector3(-signf(shed.x) * 3.0, 1.0, 0.0), 2.0, 1.0, 90.0)


func _on_siphoned(_player: Player) -> void:
	_idle = 0.0


# ---- POST, SHOW, VERDICT ------------------------------------------------------------------------

func _tick_post(delta: float) -> void:
	for id: StringName in _talk.advance(delta):
		_play_talk(id)
	if not _hint_said and not was_shown and phase_time >= N3Rules.NO_SHOW_HINT:
		_hint_said = true
		narrator.say(_bekov.speaker_key, "N3_BEK_006", BEKOV_COLOUR)
	if not was_shown and phase_time >= N3Rules.NO_SHOW_VERDICT:
		_enter(N3Rules.Phase.VERDICT)


func _play_talk(id: StringName) -> void:
	match id:
		&"bek_001":
			narrator.say(_bekov.speaker_key, "N3_BEK_001", BEKOV_COLOUR)
		&"grp_010":
			narrator.player_line("N3_GRP_010", _bekov.global_position)
		&"bek_003":
			narrator.say(_bekov.speaker_key, "N3_BEK_003", BEKOV_COLOUR)
		&"sad_004":
			narrator.say(_sadykov.speaker_key, "N3_SAD_004", SADYKOV_COLOUR)
		&"bek_005":
			narrator.say(_bekov.speaker_key, "N3_BEK_005", BEKOV_COLOUR)


func _on_talked(officer: N3Officer, _by: Player) -> void:
	if phase == N3Rules.Phase.POST and not was_shown:
		narrator.say(officer.speaker_key, "N3_BEK_007" if officer == _bekov else "N3_SAD_007", BEKOV_COLOUR if officer == _bekov else SADYKOV_COLOUR)


## The TV played the clips (TapeScreen, work package B): the team's score of what was shown decides the verdict.
func _on_shown(uids: Array[String]) -> void:
	if not multiplayer.is_server() or phase != N3Rules.Phase.POST or was_shown:
		return
	was_shown = true
	shown_score = TapeLog.current.score(uids) if TapeLog.current != null else 0
	_enter(N3Rules.Phase.VERDICT)


func _give_verdict() -> void:
	verdict = N3Rules.verdict_for(shown_score, was_shown)
	var believed: bool = verdict == N3Rules.Verdict.BELIEVE
	if ChapterDirector.current != null:
		ChapterDirector.current.set_flag(&"police_believed", believed)
		ChapterDirector.current.set_flag(&"flares", ResourcePlanner.reward_flares(N3Rules.CHAPTER) if believed else 0)
	if believed:
		narrator.say(_bekov.speaker_key, "N3_BEK_010", BEKOV_COLOUR)
		_apply_rewards.rpc()
	else:
		narrator.say(_bekov.speaker_key, "N3_BEK_020", BEKOV_COLOUR)
	verdict_given.emit(verdict)


@rpc("authority", "call_local", "reliable")
func _apply_rewards() -> void:
	for item_name: StringName in N3Post.REWARD_NAMES:
		var item: WorldItem = _level.get_node_or_null(NodePath(String(item_name))) as WorldItem
		if item != null:
			item.set_dormant(false)
	Sfx.play_at(_level, "door_unlock", N3Post.at(-9.3, 5.0, 1.0), 2.0, 1.0, 40.0)


func _tick_verdict() -> void:
	if phase_time >= VERDICT_SECONDS:
		_enter(N3Rules.Phase.WALK_OUT)


# ---- WALK_OUT, ATTACK, RUN, DONE ------------------------------------------------------------------

## The officers leave the desk for the Niva at 1.4 m/s.
func _start_walk() -> void:
	_bekov.start(_walk_path(Vector2(-3.6, 2.2), Vector2(-6.0, 19.0)), N3Rules.WALK_OUT_SPEED)
	_sadykov.start(_walk_path(Vector2(-6.5, 4.4), Vector2(-7.4, 20.2)), N3Rules.WALK_OUT_SPEED)


func _walk_path(from: Vector2, to: Vector2) -> PackedVector3Array:
	var path: PackedVector3Array = PackedVector3Array()
	for local: Vector2 in [from, Vector2(-4.6, from.y), Vector2(-4.6, 5.5), Vector2(-4.5, 7.5), Vector2(-5.0, 11.0), to]:
		path.append(N3Post.at(local.x, local.y))
	return path


func _tick_walk_out() -> void:
	var living: Array[Vector3] = []
	for player: Player in Graybox.players(get_tree()):
		living.append(player.global_position)
	if N3Rules.attack_due(living, _niva.global_position, phase_time):
		_enter(N3Rules.Phase.ATTACK)


## Wherever the officers got to, they stand by the Niva when she charges.
func _place_officers_at_niva() -> void:
	var niva: Vector3 = _niva.global_position
	_bekov.place(niva + Vector3(2.4, 0.0, 1.2), PI)
	_sadykov.place(niva + Vector3(2.8, 0.0, -0.8), PI)


func _on_attack_finished() -> void:
	if phase == N3Rules.Phase.ATTACK:
		_enter(N3Rules.Phase.RUN)


func _tick_run(delta: float) -> void:
	var living: Array[Player] = Graybox.players(get_tree())
	var inside: int = 0
	for player: Player in living:
		if Graybox.inside(_trail_zone, player.global_position):
			inside += 1
	if inside == 0:
		_leave_clock = -1.0
		return
	_leave_clock = 0.0 if _leave_clock < 0.0 else _leave_clock + delta
	if inside >= living.size() or _leave_clock >= N3Rules.END_COUNTDOWN:
		_finish()


func _finish() -> void:
	if is_finished:
		return
	is_finished = true
	_write_flags()
	chapter_completed.emit()
	var origin: Vector3 = _trail_zone.global_position
	var scene: CutscenePlayer = CutscenePlayer.play_story_scene(_level, N3Rules.SCENE_TO_N4, {"origin": origin})
	if scene == null:
		_complete_chapter()
		return
	scene.finished.connect(func(_id: StringName, _skipped: bool) -> void: _complete_chapter(), CONNECT_ONE_SHOT)


## What the next chapter's start kit reads (WP0): the shotgun and the shells the team has, the flares of the police.
func _write_flags() -> void:
	var director: ChapterDirector = ChapterDirector.current
	if director == null:
		return
	var shells: int = 0
	var shotgun: bool = bool(director.flag(&"has_shotgun", true))
	for node: Node in get_tree().get_nodes_in_group(WorldItem.GROUP):
		var item: WorldItem = node as WorldItem
		if not _level.is_ancestor_of(item) or item.dormant or item.state == WorldItem.State.CONSUMED:
			continue
		if item.data.tool == ItemData.Tool.SHELLS:
			shells += 1
		elif item.data.tool == ItemData.Tool.SHOTGUN:
			shotgun = true
	director.set_flag(&"has_shotgun", shotgun)
	director.set_flag(&"shells", N3Rules.shells_after(shells))
	director.set_flag(&"police_believed", verdict == N3Rules.Verdict.BELIEVE)


func _complete_chapter() -> void:
	if ChapterDirector.current != null:
		ChapterDirector.current.complete_chapter(N3Rules.CHAPTER)


# ---- helpers ----------------------------------------------------------------------------------

## She is sent out of sight and held there until the attack (SPEC POST).
func _hold_cow() -> void:
	if MonsterDirector.current != null:
		MonsterDirector.current.scripted = true
	_zorka.go_backstage(3600.0)


func _set_objective(key: String) -> void:
	if multiplayer.is_server() and Notebook.current != null:
		Notebook.current.set_objective(key)


func _checkpoint(id: String, spawn: Vector3) -> void:
	if CheckpointService.current != null:
		CheckpointService.current.reach(_level, id, spawn, Chapters.level_index(N3Rules.CHAPTER))


# ---- save -------------------------------------------------------------------------------------

func get_state() -> Dictionary:
	return {
		"phase": int(phase), "verdict": int(verdict), "shown": was_shown, "score": shown_score, "elapsed": elapsed,
	}


## A restored checkpoint: the long scenes start again at their beginning; the verdict is never repeated.
func set_state(state: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	var saved: int = int(state.get("phase", 0)) if state.get("phase") is int or state.get("phase") is float else 0
	verdict = clampi(int(state.get("verdict", 0)), 0, N3Rules.Verdict.size() - 1) as N3Rules.Verdict
	was_shown = str(state.get("shown", false)) == "true"
	shown_score = int(state.get("score", 0))
	elapsed = float(state.get("elapsed", 0.0))
	is_finished = false
	_idle = 0.0
	_rung = 0
	_leave_clock = -1.0
	var restored: N3Rules.Phase = restored_phase(saved)
	# A restart at the first checkpoint sends her away again for the first 45 s.
	_arrival_said = restored != N3Rules.Phase.ARRIVE
	if verdict == N3Rules.Verdict.BELIEVE:
		_apply_rewards.rpc()
	_enter(restored)


## Which phase a save puts the story in: the walk-out and everything after it replay the walk-out, the talk and the
## verdict replay the talk (nobody has shown anything yet, or the verdict stands), the rest come back as they were.
static func restored_phase(saved: int) -> N3Rules.Phase:
	if saved >= int(N3Rules.Phase.WALK_OUT):
		return N3Rules.Phase.WALK_OUT
	if saved >= int(N3Rules.Phase.SHOW):
		return N3Rules.Phase.POST
	return clampi(saved, 0, N3Rules.Phase.size() - 1) as N3Rules.Phase
