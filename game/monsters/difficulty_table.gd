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
## The monsters' numbers were tuned for four players; with fewer they are slower and see less far and less wide
## (owner, 2026-12-21: solo must be playable without dying again and again). Index = living players - 1. Solo runs at
## 0.75 of the speed (the farmer then hunts at 4.05 m/s, below a sprint and above a walk) and sees 0.65 as far.
## Tuned with `tools/qa/farmer_chase.tscn` and the steppe chase of the QA bot.
const MONSTER_PACE: Array[float] = [0.75, 0.84, 0.92, 1.0]
const MONSTER_SIGHT: Array[float] = [0.65, 0.76, 0.88, 1.0]
var monster_pace: float
var monster_sight: float


## How many players are alive and in the game now (the host counts the bodies in the world).
static func living_players(tree: SceneTree) -> int:
	var count: int = 0
	for node: Node in tree.get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player != null and not player.is_dead:
			count += 1
	return count


## The share of the full-team speed for this many living players (1 to 4; 0 counts as one).
static func pace_for(count: int) -> float:
	return MONSTER_PACE[clampi(count, 1, 4) - 1]


## The share of the full-team sight (range and angle) for this many living players.
static func sight_for(count: int) -> float:
	return MONSTER_SIGHT[clampi(count, 1, 4) - 1]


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
	table.monster_pace = pace_for(count)
	table.monster_sight = sight_for(count)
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
