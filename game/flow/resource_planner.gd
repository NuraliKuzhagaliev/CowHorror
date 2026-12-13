class_name ResourcePlanner
extends RefCounted
## How many flares, spare batteries and firecrackers the levels put out for each chapter and team
## size (docs/GDD.md section 10.1). These are the FOUND items; the start kit (Chapters.TABLE "kit":
## the pistol and its flares) lies on top of them. The levels read their counts from here, and
## tests/test_resource_planner.gd checks that what a level really places matches.

const CHAPTERS: int = 5
## Found flares: chapter 2 has 3 with the pistol; chapter 3 has players - 1; chapter 4 has one per
## player; chapter 5 has the 2 of the box in the car trunk, always.
const FLARES_FIXED: Dictionary[int, int] = {1: 0, 2: 3, 5: 2}
## Spare batteries and firecrackers per player, by chapter (index = chapter - 1).
const BATTERIES_PER_PLAYER: Array[int] = [0, 1, 1, 2, 1]
const FIRECRACKERS_PER_PLAYER: Array[int] = [0, 0, 1, 2, 1]


static func team(players: int) -> int:
	return clampi(players, 1, 4)


static func flares(chapter: int, players: int) -> int:
	var n: int = team(players)
	match chapter:
		3:
			return n - 1
		4:
			return n
	return int(FLARES_FIXED.get(chapter, 0))


static func batteries(chapter: int, players: int) -> int:
	return _per_player(BATTERIES_PER_PLAYER, chapter) * team(players)


static func firecrackers(chapter: int, players: int) -> int:
	return _per_player(FIRECRACKERS_PER_PLAYER, chapter) * team(players)


## {"flares", "batteries", "firecrackers"} placed by one chapter.
static func found(chapter: int, players: int) -> Dictionary:
	return {
		"flares": flares(chapter, players),
		"batteries": batteries(chapter, players),
		"firecrackers": firecrackers(chapter, players),
	}


## Found flares over the whole game: 6 / 8 / 10 / 12 for 1 / 2 / 3 / 4 players.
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


## Flares in the start kit of a chapter (on top of the found ones).
static func kit_flares(chapter: int) -> int:
	for entry: Dictionary in Chapters.TABLE:
		if int(entry["id"]) == chapter:
			for item: Array in entry["kit"]:
				if item[0] == "flare_round":
					return int(item[1])
	return 0


static func _per_player(table: Array[int], chapter: int) -> int:
	return table[chapter - 1] if chapter >= 1 and chapter <= table.size() else 0
