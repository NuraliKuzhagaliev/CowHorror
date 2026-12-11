class_name DifficultyTable
extends RefCounted
## The numbers that depend on how many people play (docs/GDD.md section 14).

var hearing_multiplier: float
var cow_sight_seconds: float
var farmer_sight_seconds: float
var backstage_min: float
var backstage_max: float
var hide_check_chance: float
var search_seconds: float
var scare_multiplier: float
var flares_in_game: int
var doom_deaths: int


## Players are 1 to 4; anything else is clamped.
static func for_players(count: int) -> DifficultyTable:
	var table: DifficultyTable = DifficultyTable.new()
	match clampi(count, 1, 4):
		1:
			table._fill(1.05, 1.3, 1.0, 40.0, 75.0, 0.7, 15.0, 1.5, 6, 0)
		2:
			table._fill(1.05, 1.3, 1.0, 40.0, 75.0, 0.7, 15.0, 1.0, 8, 1)
		3:
			table._fill(1.10, 1.2, 0.9, 35.0, 60.0, 0.8, 18.0, 1.0, 10, 2)
		4:
			table._fill(1.15, 1.1, 0.8, 30.0, 50.0, 0.9, 20.0, 0.8, 12, 2)
	return table


func _fill(
	hearing: float, cow_sight: float, farmer_sight: float, back_min: float, back_max: float,
	check: float, search: float, scares: float, flares: int, doom: int
) -> void:
	hearing_multiplier = hearing
	cow_sight_seconds = cow_sight
	farmer_sight_seconds = farmer_sight
	backstage_min = back_min
	backstage_max = back_max
	hide_check_chance = check
	search_seconds = search
	scare_multiplier = scares
	flares_in_game = flares
	doom_deaths = doom
