class_name SeedService
extends RefCounted
## One number picked by the host at New Game; every random code comes from it
## (docs/TECH_ARCHITECTURE.md section 10), so the host and the save always agree.

static var seed_value: int = 1


## A code of the given length for one puzzle: the same seed gives the same code.
static func code_for(puzzle_id: StringName, digits: int, for_seed: int = seed_value) -> String:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = for_seed * 1000003 + String(puzzle_id).hash()
	var code: String = ""
	for i: int in digits:
		code += str(random.randi_range(0, 9))
	return code
