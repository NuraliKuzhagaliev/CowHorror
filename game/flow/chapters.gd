class_name Chapters
extends RefCounted
## The story in order: the four chapters of the first act (docs/story/NEW_STORY_SPEC.md section 0.1). Pure data and
## rules, no nodes, so it is easy to test. Every chapter has its own level: chapter 1 is played on the artist's riverside
## maps (Main.LEVELS 12), chapter 2 on the artist's farm (14), chapters 3-4 in Main.LEVELS 10-11 (the station level 8 and
## the old farm 9 are no longer reached from here).
## The old five-chapter story (levels 4-7) is no longer reachable from here; its files stay in the repository.

## The two endings of the first act.
const ENDING_SIGNAL: StringName = &"SIGNAL"
const ENDING_STATIC: StringName = &"STATIC"
const ENDINGS: Array[StringName] = [ENDING_SIGNAL, ENDING_STATIC]
## The released game ends after the farm for now ("To be continued", the owner's word of 2026-12-28): chapters 3 and 4 are
## drafts, reached only in developer mode. It is no ending of the story and is not counted as one.
const PAUSE: StringName = &"FARM"
const LAST_FINISHED: int = 2
## Evidence items E1-E7 belong to the retired story: the ids are only kept so that old saves and levels still load.
const LEGACY_EVIDENCE: Array[StringName] = [&"E1", &"E2", &"E3", &"E4", &"E5", &"E6", &"E7"]

## `level` is the index in Main.LEVELS. `kit` lists what the team starts with, one entry per item:
## [item file, count, condition flag (optional)]. A count is an int or "flag:<name>" (read from the story flags); a
## condition names a bool flag that must be true. See `kit_for`. `card_later`: the level itself shows the title when it is time
## for it (`ChapterDirector.show_title`), not as the chapter begins. Two flashlights where nobody passed a shop: they burn
## for minutes only (Flashlight).
const TABLE: Array[Dictionary] = [
	{
		"id": 1, "level": 12, "title": "N1_TITLE", "subtitle": "N1_SUB", "objective": "N1_OBJ_RIDE",
		"checkpoint": "cp1_0", "kit": [], "permadeath": false, "card_later": true,
	},
	{
		"id": 2, "level": 14, "title": "N2_TITLE", "subtitle": "N2_SUB", "objective": "N2_OBJ_HELP",
		"checkpoint": "cp2_0", "kit": [["camcorder", 1], ["flashlight", 2]], "permadeath": false,
	},
	{
		"id": 3, "level": 10, "title": "N3_TITLE", "subtitle": "N3_SUB", "objective": "N3_OBJ_FUEL",
		"checkpoint": "cp3_0", "permadeath": false,
		"kit": [["camcorder", 1], ["flashlight", 2]],
	},
	{
		"id": 4, "level": 11, "title": "N4_TITLE", "subtitle": "N4_SUB", "objective": "N4_OBJ_TRAIL",
		"checkpoint": "cp4_0", "permadeath": false,
		"kit": [
			["camcorder", 1], ["flashlight", 2],
			["flare_pistol", 1, "police_believed"], ["flare_round", "flag:flares", "police_believed"],
		],
	},
]

## The ending texts, one card each, in order (the keys live in localization/flow.csv).
const ENDING_CARDS: Dictionary = {
	&"FARM": ["END_TO_BE_CONTINUED"],
	&"SIGNAL": ["END_SIGNAL_1", "END_SIGNAL_2", "END_SIGNAL_3", "END_TO_BE_CONTINUED"],
	&"STATIC": ["END_STATIC_1", "END_STATIC_2", "END_STATIC_3", "END_TO_BE_CONTINUED"],
	# The retired story's endings (the old levels still end with them).
	&"A": ["END_A_1", "END_A_2", "END_A_3"],
	&"B": ["END_B_1", "END_B_2", "END_B_3"],
	&"C": ["END_C_1", "END_C_2", "END_C_3"],
}


static func count() -> int:
	return TABLE.size()


## The last chapter that is played: in the released game the last finished one.
static func last(is_dev: bool = DevMode.is_enabled()) -> int:
	return count() if is_dev else LAST_FINISHED


static func info(chapter: int) -> Dictionary:
	return TABLE[clampi(chapter, 1, TABLE.size()) - 1]


## The index in Main.LEVELS that a chapter is played in.
static func level_index(chapter: int) -> int:
	return int(info(chapter)["level"])


## True when a dead player stays dead in this chapter. None since 2026-12-22: the next checkpoint raises the dead.
static func is_permadeath(chapter: int) -> bool:
	return bool(info(chapter).get("permadeath", false))


## True when going from this chapter to the next needs a new level (every chapter has its own).
static func needs_new_level(chapter: int) -> bool:
	if chapter >= TABLE.size():
		return false
	return level_index(chapter + 1) != level_index(chapter)


## The chapter whose level this is, for a save that only knows the level (the first one in it).
## 1 when no chapter is played there (a sandbox, an old level).
static func first_chapter_in(level: int) -> int:
	for entry: Dictionary in TABLE:
		if int(entry["level"]) == level:
			return int(entry["id"])
	return 1


## SIGNAL when the military were convinced (flag `military_convinced`), else STATIC.
static func ending_for(flags: Dictionary) -> StringName:
	var convinced: Variant = flags.get("military_convinced", false)
	return ENDING_SIGNAL if convinced is bool and convinced else ENDING_STATIC


## The ending ending the run of the retired story (kept for the old levels): C beats B beats A.
static func legacy_ending_for(evidence: Array, barn_burned: bool) -> StringName:
	var all_found: bool = true
	for id: StringName in LEGACY_EVIDENCE:
		if not evidence.has(id):
			all_found = false
	if all_found:
		return &"C"
	return &"B" if barn_burned else &"A"


## The new story has no required evidence: video clips replace it. Kept for callers; always empty.
static func missing_evidence(_chapter: int, _collected: Array) -> Array[StringName]:
	return []


static func is_known_evidence(id: StringName) -> bool:
	return LEGACY_EVIDENCE.has(id)


static func is_known_ending(ending: StringName) -> bool:
	return ENDINGS.has(ending)


## What the team starts `chapter` with: [[item file, count], ...], counts resolved against the story `flags`.
## A flag nobody has set (a chapter picked from the list) counts as false or none.
static func kit_for(chapter: int, flags: Dictionary) -> Array[Array]:
	var resolved: Array[Array] = []
	for entry: Array in info(chapter)["kit"]:
		if entry.size() > 2 and not bool(flags.get(str(entry[2]), false)):
			continue
		var amount: int = 0
		if entry[1] is String:
			amount = int(flags.get(String(entry[1]).trim_prefix("flag:"), 0))
		else:
			amount = int(entry[1])
		if amount > 0:
			resolved.append([str(entry[0]), amount])
	return resolved
