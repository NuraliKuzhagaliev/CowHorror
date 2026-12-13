class_name Chapters
extends RefCounted
## The story in order (docs/GDD.md section 8). Pure data and rules, no nodes, so it is easy to test.
## Chapters 4 and 5 share one level (the farm): chapter 5 starts with a title card, not a loading screen.

const ENDING_A: StringName = &"A"
const ENDING_B: StringName = &"B"
const ENDING_C: StringName = &"C"
const EVIDENCE: Array[StringName] = [&"E1", &"E2", &"E3", &"E4", &"E5", &"E6", &"E7"]
## Without these the story cannot go on (GDD section 15); the other five only count for ending C.
const REQUIRED_EVIDENCE: Array[StringName] = [&"E3", &"E7"]

## `level` is the index in Main.LEVELS. `kit` lists what the team starts with: [item file, count].
const TABLE: Array[Dictionary] = [
	{
		"id": 1, "level": 4, "title": "CH1_TITLE", "subtitle": "CH1_SUB", "objective": "OBJ_CH1_START",
		"checkpoint": "cp1_0", "kit": [],
	},
	{
		"id": 2, "level": 5, "title": "CH2_TITLE", "subtitle": "CH2_SUB", "objective": "OBJ_CH2_START",
		"checkpoint": "cp2_0", "kit": [],
	},
	{
		"id": 3, "level": 6, "title": "CH3_TITLE", "subtitle": "CH3_SUB", "objective": "OBJ_CH3_START",
		"checkpoint": "cp3_0", "kit": [["flare_pistol", 1], ["flare_round", 2]],
	},
	{
		"id": 4, "level": 7, "title": "CH4_TITLE", "subtitle": "CH4_SUB", "objective": "OBJ_CH4_START",
		"checkpoint": "cp4_0", "kit": [["flare_pistol", 1], ["flare_round", 1]],
	},
	{
		"id": 5, "level": 7, "title": "CH5_TITLE", "subtitle": "CH5_SUB", "objective": "OBJ_CH5_START",
		"checkpoint": "cp5_0", "kit": [["flare_pistol", 1], ["flare_round", 1]],
	},
]

## The ending texts, one card each, in order (the keys live in localization/flow.csv).
const ENDING_CARDS: Dictionary = {
	&"A": ["END_A_1", "END_A_2", "END_A_3"],
	&"B": ["END_B_1", "END_B_2", "END_B_3"],
	&"C": ["END_C_1", "END_C_2", "END_C_3"],
}


static func count() -> int:
	return TABLE.size()


static func info(chapter: int) -> Dictionary:
	return TABLE[clampi(chapter, 1, TABLE.size()) - 1]


## The index in Main.LEVELS that a chapter is played in.
static func level_index(chapter: int) -> int:
	return int(info(chapter)["level"])


## True when going from this chapter to the next needs a new level (4 to 5 does not).
static func needs_new_level(chapter: int) -> bool:
	if chapter >= TABLE.size():
		return false
	return level_index(chapter + 1) != level_index(chapter)


## The chapter whose level this is, for a save that only knows the level (the first one in it).
static func first_chapter_in(level: int) -> int:
	for entry: Dictionary in TABLE:
		if int(entry["level"]) == level:
			return int(entry["id"])
	return 1


## C beats B beats A (GDD section 15): every piece of evidence wins; otherwise a burned barn.
static func ending_for(evidence: Array, barn_burned: bool) -> StringName:
	var all_found: bool = true
	for id: StringName in EVIDENCE:
		if not evidence.has(id):
			all_found = false
	if all_found:
		return ENDING_C
	return ENDING_B if barn_burned else ENDING_A


## The required evidence a chapter must have produced before it may end: Arman's phone (E3) in
## chapter 3, Bekov's badge (E7) in chapter 4, where it lies in the cellar (GDD section 15).
const REQUIRED_BY_CHAPTER: Dictionary[int, StringName] = {3: &"E3", 4: &"E7"}


## What is still missing for this chapter to end: empty when the team may go on.
static func missing_evidence(chapter: int, collected: Array) -> Array[StringName]:
	var missing: Array[StringName] = []
	if REQUIRED_BY_CHAPTER.has(chapter) and not collected.has(REQUIRED_BY_CHAPTER[chapter]):
		missing.append(REQUIRED_BY_CHAPTER[chapter])
	return missing


static func is_known_evidence(id: StringName) -> bool:
	return EVIDENCE.has(id)
