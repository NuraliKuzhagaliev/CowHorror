class_name ResourcePlanner
extends RefCounted
## How many spare batteries, firecrackers, hand flares, bottles, shells and pistol flares the four chapters put out
## for each team size (docs/story/NEW_MECHANICS.md M18.5). These are the FOUND items; the start kit
## (Chapters.TABLE "kit") lies on top of them. Chapter levels read their counts from here.

const CHAPTERS: int = 4
## Spare batteries and firecrackers per player, by chapter (index = chapter - 1).
const BATTERIES_PER_PLAYER: Array[int] = [1, 1, 1, 1]
const FIRECRACKERS_PER_PLAYER: Array[int] = [0, 1, 1, 1]
## Hand flares (thrown, GDD 12) and bottles: the same for any team size.
const HAND_FLARES: Array[int] = [1, 1, 1, 2]
const BOTTLES: Array[int] = [4, 6, 8, 2]
## Shotgun shells found: 6 in chapter 2 (2 loaded + 4 in the glovebox), 2 in the village shop in chapter 3.
const SHELLS: Array[int] = [0, 6, 2, 0]
## What believing police add in chapter 3: the flare pistol's 2 flares and 4 shells (M5.4).
const POLICE_FLARES: int = 2
const POLICE_SHELLS: int = 4


static func team(players: int) -> int:
	return clampi(players, 1, 4)


## Flare-pistol flares found: only chapter 4 has them (the signal-pistol locker: 2 / 3 / 4 / 5 for 1-4 players).
static func flares(chapter: int, players: int) -> int:
	return team(players) + 1 if chapter == 4 else 0


static func batteries(chapter: int, players: int) -> int:
	return _of(BATTERIES_PER_PLAYER, chapter) * team(players)


static func firecrackers(chapter: int, players: int) -> int:
	return _of(FIRECRACKERS_PER_PLAYER, chapter) * team(players)


static func hand_flares(chapter: int) -> int:
	return _of(HAND_FLARES, chapter)


static func bottles(chapter: int) -> int:
	return _of(BOTTLES, chapter)


## Shells lying around in a chapter; `police_believed` adds the police's gift in chapter 3.
static func shells(chapter: int, police_believed: bool = false) -> int:
	return _of(SHELLS, chapter) + (POLICE_SHELLS if chapter == 3 and police_believed else 0)


## The pistol flares a believing police give in chapter 3 (0 elsewhere).
static func reward_flares(chapter: int) -> int:
	return POLICE_FLARES if chapter == 3 else 0


## Everything one chapter places for a team.
static func found(chapter: int, players: int) -> Dictionary:
	return {
		"flares": flares(chapter, players),
		"batteries": batteries(chapter, players),
		"firecrackers": firecrackers(chapter, players),
		"hand_flares": hand_flares(chapter),
		"bottles": bottles(chapter),
		"shells": shells(chapter),
	}


## Pistol flares found over the whole story: 2 / 3 / 4 / 5 for 1 / 2 / 3 / 4 players.
static func total_flares(players: int) -> int:
	var total: int = 0
	for chapter: int in range(1, CHAPTERS + 1):
		total += flares(chapter, players)
	return total


static func total_batteries(players: int) -> int:
	var total: int = 0
	for chapter: int in range(1, CHAPTERS + 1):
		total += batteries(chapter, players)
	return total


static func total_firecrackers(players: int) -> int:
	var total: int = 0
	for chapter: int in range(1, CHAPTERS + 1):
		total += firecrackers(chapter, players)
	return total


## Flares in the fixed part of the start kit of a chapter (flag-driven counts are not included).
static func kit_flares(chapter: int) -> int:
	for entry: Dictionary in Chapters.TABLE:
		if int(entry["id"]) == chapter:
			for item: Array in entry["kit"]:
				if item[0] == "flare_round" and item[1] is int:
					return int(item[1])
	return 0


static func _of(table: Array[int], chapter: int) -> int:
	return table[chapter - 1] if chapter >= 1 and chapter <= table.size() else 0
