class_name DifficultyTable
extends RefCounted
## The numbers that depend on how many people play (docs/GDD.md section 14). There is one difficulty:
## every column gets harder as the team grows (decision 2026-12-13); solo is the gentlest.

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
## Chapter 5, P13: how long the battery must charge while both monsters hunt (GDD section 14).
var holdout_seconds: float
## Chapter 5 car chase: this many rams wreck the car (GDD section 14); each ram is 25 % of its health.
var rams_to_crash: int
## Zorka's chase speed in the combat form (m/s), index = players - 1. It is the old chase speed (`Zorka.CHASE_SPEED`)
## moved to the new body, the same for every team size, so the change kept the balance. Raise it here (and only here)
## to make the combat form faster than the cow; that is a balance decision for playtests.
const COMBAT_CHASE_SPEED: Array[float] = [4.8, 4.8, 4.8, 4.8]
var combat_chase_speed: float


## Players are 1 to 4; anything else is clamped.
static func for_players(count: int) -> DifficultyTable:
	var table: DifficultyTable = DifficultyTable.new()
	match clampi(count, 1, 4):
		1:
			table._fill(1.00, 1.4, 1.1, 45.0, 80.0, 0.6, 15.0, 1.0, 6, 0, 75.0, 4)
		2:
			table._fill(1.05, 1.3, 1.0, 40.0, 70.0, 0.7, 16.0, 1.1, 8, 1, 75.0, 4)
		3:
			table._fill(1.10, 1.2, 0.9, 35.0, 60.0, 0.8, 18.0, 1.25, 10, 2, 90.0, 4)
		4:
			table._fill(1.15, 1.1, 0.8, 30.0, 50.0, 0.9, 20.0, 1.4, 12, 2, 90.0, 4)
	table.combat_chase_speed = COMBAT_CHASE_SPEED[clampi(count, 1, 4) - 1]
	return table


func _fill(
	hearing: float, cow_sight: float, farmer_sight: float, back_min: float, back_max: float,
	check: float, search: float, scares: float, flares: int, doom: int, holdout: float, rams: int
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
	holdout_seconds = holdout
	rams_to_crash = rams
