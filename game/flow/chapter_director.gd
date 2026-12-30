class_name ChapterDirector
extends Node
## Runs the story from chapter 1 to an ending (docs/GDD.md sections 8, 13 and 15). Host-driven:
## the host changes the state and tells every peer, so a title card or an ending shows for all.
## Levels talk to it through ChapterDirector.current: collect_evidence(), set_flag(), complete_chapter().

## The host asks Main to load this level (an index in Main.LEVELS).
signal level_requested(level_index: int)
## Host only: this level is the next one, soon: it can be read in the background already.
signal level_expected(level_index: int)
signal chapter_changed(chapter: int)
signal evidence_changed
signal flags_changed
## The ending screen was closed: back to the main menu.
signal game_finished

const CARD_SECONDS: float = 4.5


static var current: ChapterDirector

var chapter: int = 1
var evidence: Array[StringName] = []
var flags: Dictionary = {}
var deaths: int = 0
var ending: StringName = &""
## Where the player's profile (endings found) lives; tests point it somewhere else.
var profile_path: String = Profile.PATH
## The file Continue loads. A test points it at its own file; the real one is only touched on the real profile.
var save_path: String = SaveData.PATH

## Host: the level asked for last is to take the place of the old one unnoticed (SeamlessCut).
var is_seamless: bool = false

var _card: ChapterCard
var _screen: EndingScreen
## The chapter whose title card was already shown, so a reload of a checkpoint does not repeat it.
var _card_shown_for: int = 0
## The chapter that began in a seamless cut and has not had its title card yet (0: none).
var _unannounced: int = 0
var _busy_until_msec: int = 0
## complete_chapter() calls closer together than this are one call (tests set it to 0).
var cooldown_msec: int = 2500


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


# ---- host: the run ------------------------------------------------------------------------

## Host only: a new run from chapter 1, with a fresh seed.
func new_game(seed_value: int = -1) -> void:
	if not multiplayer.is_server():
		return
	_card_shown_for = 0
	is_seamless = false
	var picked: int = seed_value if seed_value >= 0 else randi() % 1000000
	_apply_state.rpc(1, [], {}, 0, picked)


## Host only: start a later chapter from the chapter list (no evidence from before, GDD 13.5).
func start_chapter(target: int, seed_value: int = -1) -> void:
	if not multiplayer.is_server():
		return
	_card_shown_for = 0
	is_seamless = false
	var picked: int = seed_value if seed_value >= 0 else randi() % 1000000
	_apply_state.rpc(clampi(target, 1, Chapters.count()), [], {}, 0, picked)
	level_requested.emit(Chapters.level_index(clampi(target, 1, Chapters.count())))


## Host only: the level of this chapter is in place. Shows the title card once and sets the
## objective. Called by Main when the level is ready.
func on_level_ready(level_index: int) -> void:
	if not multiplayer.is_server():
		return
	if level_index != Chapters.level_index(chapter):
		return
	if _card_shown_for == chapter:
		return
	_card_shown_for = chapter
	Profile.new(profile_path).record_chapter(chapter)
	_unannounced = 0
	if is_seamless:
		is_seamless = false
		_unannounced = chapter
		return
	if Notebook.current != null:
		Notebook.current.set_objective(String(Chapters.info(chapter)["objective"]))
	if not bool(Chapters.info(chapter).get("card_later", false)):
		_show_card.rpc(chapter, true)


## Host only, from a level whose picture is black for so long: the title of the chapter that runs (`card_later`).
func show_title(seconds: float) -> void:
	if multiplayer.is_server():
		_show_card.rpc(chapter, false, seconds)


## Host only, from the story of a level the team came into without noticing: now they may know that a chapter has begun.
func announce() -> void:
	if multiplayer.is_server() and _unannounced == chapter:
		_unannounced = 0
		_show_card.rpc(chapter, false)


## Host only: chapter `expected_chapter` will be over soon.
func expect_next_level(expected_chapter: int) -> void:
	if multiplayer.is_server() and expected_chapter == chapter and chapter < Chapters.last() and Chapters.needs_new_level(chapter):
		level_expected.emit(Chapters.level_index(chapter + 1))


## Host only: this chapter is done. Loads the next level, or ends the first act after the last chapter
## (the ending then follows the story flags: SIGNAL when the military were convinced, else STATIC).
## `seamless`: the next level takes the place of this one unnoticed.
func complete_chapter(expected_chapter: int = 0, seamless: bool = false) -> void:
	if not multiplayer.is_server() or ending != &"":
		return
	# Two players in the exit at once, or a re-entry during the load, must not skip a chapter.
	if (expected_chapter != 0 and expected_chapter != chapter) or Time.get_ticks_msec() < _busy_until_msec:
		return
	_busy_until_msec = Time.get_ticks_msec() + cooldown_msec
	if CheckpointService.current != null:
		CheckpointService.current.last = {}
	# The finished chapter's checkpoint must not come back with Continue (the real save only, as for an ending). A change
	# under way in the field has no checkpoint of its own yet: until there is one, Continue still finds the last.
	if not seamless:
		_forget_saved_file()
	if chapter >= Chapters.last():
		finish_game(&"" if chapter >= Chapters.count() else Chapters.PAUSE)
		return
	var needs_level: bool = Chapters.needs_new_level(chapter)
	_apply_state.rpc(chapter + 1, evidence, flags, deaths, SeedService.seed_value)
	is_seamless = seamless and needs_level
	if needs_level:
		level_requested.emit(Chapters.level_index(chapter))
	else:
		on_level_ready(Chapters.level_index(chapter))


## Removes the save file, but never the player's real one from a test (a test has its own profile or save path).
func _forget_saved_file() -> void:
	if profile_path == Profile.PATH or save_path != SaveData.PATH:
		SaveData.remove(save_path)


## Host only: a piece of evidence of the retired story (E1..E7). The new story never calls it; clips are in `TapeLog`.
func collect_evidence(id: StringName) -> void:
	if not multiplayer.is_server() or not Chapters.is_known_evidence(id) or evidence.has(id):
		return
	var next: Array[StringName] = evidence.duplicate()
	next.append(id)
	_apply_state.rpc(chapter, next, flags, deaths, SeedService.seed_value)


func has_evidence(id: StringName) -> bool:
	return evidence.has(id)


## Host only: a story fact, for example "barn_burned".
func set_flag(flag_name: StringName, value: Variant = true) -> void:
	if not multiplayer.is_server():
		return
	# Compare only values of one type: GDScript raises an error for "text" == [array] (a flag may change type).
	var old: Variant = flags.get(String(flag_name))
	if typeof(old) == typeof(value) and old == value:
		return
	var next: Dictionary = flags.duplicate()
	next[String(flag_name)] = value
	_apply_state.rpc(chapter, evidence, next, deaths, SeedService.seed_value)


func flag(flag_name: StringName, default: Variant = false) -> Variant:
	return flags.get(String(flag_name), default)


## Host only: the whole team failed once.
func record_team_death() -> void:
	if multiplayer.is_server():
		_apply_state.rpc(chapter, evidence, flags, deaths + 1, SeedService.seed_value)


## Host only: the escape is over. Picks the ending by the rules and shows it to everyone.
func finish_game(forced: StringName = &"") -> void:
	if not multiplayer.is_server() or ending != &"":
		return
	var picked: StringName = forced
	if picked == &"":
		picked = Chapters.ending_for(flags)
	var seconds: int = int(CheckpointService.current.play_seconds) if CheckpointService.current != null else 0
	_apply_ending.rpc(picked, seconds)


# ---- saves --------------------------------------------------------------------------------

## What goes into a checkpoint's "flags".
func snapshot() -> Dictionary:
	var ids: Array = []
	for id: StringName in evidence:
		ids.append(String(id))
	return {"chapter": chapter, "evidence": ids, "story": flags.duplicate(), "deaths": deaths}


## Host only: puts a saved run back and tells everyone. Anything of the wrong type is ignored.
## `seed_value` is the puzzle seed of the save (MA-43): it goes out with the state, so every peer has it
## before the level that reads it in _ready is built.
func restore(saved: Dictionary, seed_value: int = SeedService.seed_value) -> void:
	if not multiplayer.is_server():
		return
	var restored: Array[StringName] = []
	var listed: Variant = saved.get("evidence", [])
	if listed is Array:
		for id: Variant in listed as Array:
			if id is String and Chapters.is_known_evidence(StringName(id)) and not restored.has(StringName(id)):
				restored.append(StringName(id))
	var story: Variant = saved.get("story", {})
	var restored_chapter: int = clampi(int(saved.get("chapter", 1)), 1, Chapters.count())
	_card_shown_for = restored_chapter
	is_seamless = false
	# A team death counts even though the checkpoint was saved before it.
	var kept_deaths: int = maxi(int(saved.get("deaths", 0)), deaths)
	_apply_state.rpc(restored_chapter, restored, story if story is Dictionary else {}, kept_deaths, seed_value)


# ---- somebody comes into the running game -------------------------------------------------

## Host: the run as it stands, for a newcomer (JoinHandshake).
func share() -> Array:
	return [chapter, evidence, flags, deaths, SeedService.seed_value]


## The newcomer: the host's run, before the level that reads it is built. Whatever has a wrong type is refused.
func take_over(story: Array) -> void:
	if story.size() == 5 and story[0] is int and story[1] is Array and story[2] is Dictionary and story[3] is int and story[4] is int:
		_apply_state(clampi(story[0], 1, Chapters.count()), story[1], story[2], story[3], story[4])


## Host: once more to somebody who is in now: it may have changed while they were loading.
func send_to(peer_id: int) -> void:
	_apply_state.rpc_id(peer_id, chapter, evidence, flags, deaths, SeedService.seed_value)


# ---- every peer ---------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_state(new_chapter: int, new_evidence: Array, new_flags: Dictionary, new_deaths: int, seed_value: int) -> void:
	var moved: bool = new_chapter != chapter
	var evidence_moved: bool = new_evidence.size() != evidence.size()
	chapter = new_chapter
	evidence.assign(new_evidence)
	flags = new_flags.duplicate()
	deaths = new_deaths
	ending = &""
	SeedService.seed_value = seed_value
	# Entering a chapter with permanent death turns the rule on for every peer, any other turns it off.
	if moved and DeathDirector.current != null:
		DeathDirector.current.permanent = Chapters.is_permadeath(chapter)
	flags_changed.emit()
	if evidence_moved:
		evidence_changed.emit()
	if moved:
		chapter_changed.emit(chapter)


@rpc("authority", "call_local", "reliable")
func _show_card(shown_chapter: int, on_black: bool, seconds: float = CARD_SECONDS) -> void:
	if _card != null and is_instance_valid(_card):
		_card.queue_free()
	var entry: Dictionary = Chapters.info(shown_chapter)
	_card = ChapterCard.show_on(_ui(), String(entry["title"]), String(entry["subtitle"]), clampf(seconds, 1.0, CARD_SECONDS))
	if not on_black:
		# The black sheet is the first thing on the card.
		(_card.get_child(0) as CanvasItem).visible = false


@rpc("authority", "call_local", "reliable")
func _apply_ending(picked: StringName, seconds: int) -> void:
	ending = picked
	# The run is over: Continue must not load the chase of chapter 5 again (the real save only).
	if multiplayer.is_server():
		_forget_saved_file()
	var profile: Profile = Profile.new(profile_path)
	if picked != Chapters.PAUSE:
		profile.record_ending(String(picked))
	if multiplayer.is_server():
		for achievement: String in Achievements.for_ending(picked):
			Achievements.unlock(Net.steam, achievement)
	_screen = EndingScreen.show_on(_ui(), picked, ending_summary(seconds, profile.endings_found()))
	_screen.closed.connect(_on_screen_closed)


## The numbers of the ending screen: time, team deaths, survivors, endings found.
func ending_summary(seconds: int, endings_found: int) -> Dictionary:
	var team: int = maxi(Net.registry.entries.size(), 1)
	return {
		"seconds": seconds, "deaths": deaths, "team": team, "is_pause": ending == Chapters.PAUSE,
		"survivors": maxi(team - EndingFlags.lost().size(), 0),
		"endings": endings_found,
		"burned": bool(flag(&"barn_burned")),
	}


func _on_screen_closed() -> void:
	ending = &""
	game_finished.emit()


## The last card of the story is up: the run is over, whatever becomes of the session.
func is_last_card_up() -> bool:
	return is_instance_valid(_screen) and not _screen.is_queued_for_deletion()


## Takes down an open ending screen or title card: the session is over (the host left).
func close_screens() -> void:
	if is_instance_valid(_screen):
		_screen.queue_free()
	if is_instance_valid(_card):
		_card.queue_free()
	_screen = null
	_card = null
	ending = &""


func _ui() -> Node:
	var ui: Node = get_parent().get_node_or_null(^"UI")
	return ui if ui != null else self
