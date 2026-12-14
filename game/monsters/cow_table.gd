class_name CowTable
extends RefCounted
## What the hunter does in each chapter of the new story, for each team size (docs/chapters/monsters_radio_mechanics.md).
## There are no difficulty levels: every number is the same for everybody of a team size and rises, never falls, with the
## number of players (docs/GDD.md 14). `DifficultyTable` holds the team-size numbers of the senses (hearing, sight,
## pauses); this table adds what the chapter changes on top of them, for the chapters where a monster hunts on its own
## brain (the farmer of chapter 2, the cow of chapters 3 and 4). The cow of chapters 1 and 2 is moved by a script and
## has no row. A chapter number without a row (a test level, the arena) gives the neutral table: nothing changes.

## Seconds between the Director's dispatches, index = players - 1 (`MonsterDirector.DISPATCH_EVERY` is the neutral 20).
const DISPATCH: Dictionary[int, Array] = {
	2: [20.0, 18.0, 16.0, 14.0],
	3: [20.0, 18.0, 16.0, 14.0],
	4: [18.0, 16.0, 14.0, 12.0],
}
## Share of her walking, trotting and chase speed.
const PACE: Dictionary[int, Array] = {
	2: [1.0, 1.0, 1.0, 1.0],
	3: [1.0, 1.0, 1.03, 1.05],
	4: [1.0, 1.02, 1.05, 1.08],
}
## Share of the distance she hears a noise from (on top of `DifficultyTable.hearing_multiplier`).
const HEARING: Dictionary[int, Array] = {
	2: [1.0, 1.0, 1.0, 1.0],
	3: [1.0, 1.0, 1.03, 1.06],
	4: [1.0, 1.03, 1.06, 1.10],
}
## Share of the rest she takes backstage after a peak (smaller = she comes back sooner).
const PAUSE: Dictionary[int, Array] = {
	2: [1.0, 1.0, 1.0, 1.0],
	3: [1.0, 0.95, 0.90, 0.85],
	4: [0.90, 0.85, 0.80, 0.75],
}

var chapter: int = 0
var players: int = 1
var dispatch_every: float = 20.0
var pace_scale: float = 1.0
var hearing_scale: float = 1.0
var pause_scale: float = 1.0


## The table of a chapter for a team size (1 to 4; anything else is clamped).
static func for_chapter(chapter_number: int, player_count: int) -> CowTable:
	var table: CowTable = CowTable.new()
	table.chapter = chapter_number
	table.players = clampi(player_count, 1, 4)
	if not DISPATCH.has(chapter_number):
		return table
	var index: int = table.players - 1
	table.dispatch_every = float((DISPATCH[chapter_number] as Array)[index])
	table.pace_scale = float((PACE[chapter_number] as Array)[index])
	table.hearing_scale = float((HEARING[chapter_number] as Array)[index])
	table.pause_scale = float((PAUSE[chapter_number] as Array)[index])
	return table
