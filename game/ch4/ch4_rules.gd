class_name Ch4Rules
extends RefCounted
## Pure rules of chapter 4 (docs/chapters/ch4_mechanics.md): everything that comes from the seed,
## the resource counts, the pacing tables and the key-item graph. No nodes, so it is easy to test.

const FUSE_COLOURS: Array[StringName] = [&"red", &"blue", &"yellow"]
## Photo dates and circled August days the seed picks from (four each).
const PHOTO_DATES: Array[String] = ["14.06", "23.09", "08.05", "30.10"]
const CALENDAR_DAYS: Array[int] = [7, 16, 21, 28]
const CALENDAR_MONTH: String = "08"
const RULE_RIBBON: StringName = &"ribbon"
const RULE_FIRST_ATE: StringName = &"first_ate"
const CANISTER_SPOTS: Array[Vector3] = [Vector3(-42.0, 0.3, -33.0), Vector3(-50.0, 0.3, -26.0)]
const CANISTER_PUZZLE: StringName = &"farm_canister"
const SECONDS_BEFORE_ZORKA_ENTERS_BARN: float = 180.0

## Zones a monster may patrol (markers carry the zone as metadata).
const ZORKA_ZONES_EARLY: Array[StringName] = [&"yard"]
const ZORKA_ZONES_NORMAL: Array[StringName] = [&"yard", &"barn", &"sheds"]
const ZORKA_ZONES_AWAKE: Array[StringName] = [&"yard", &"barn", &"sheds", &"gate"]
const FARMER_ZONES_HOUSE: Array[StringName] = [&"house", &"cellar"]
const FARMER_ZONES_CELLAR: Array[StringName] = [&"cellar"]
const FARMER_ZONES_AWAKE: Array[StringName] = [&"house", &"cellar", &"yard", &"barn", &"sheds", &"gate"]

## The key-item graph of the chapter: step -> steps that must be done first (docs section 3).
const GRAPH: Dictionary[StringName, Array] = {
	&"board": [], &"ladder": [], &"crate": [], &"wrench": [], &"canister": [], &"spark_plug": [],
	&"p7": [&"board"], &"fuse_a": [&"p7"],
	&"loft": [&"ladder"], &"fuse_b": [&"loft"],
	&"window": [&"crate"], &"house_notes": [&"window"], &"p9": [&"house_notes"],
	&"fuse_c": [&"p9"], &"shed_key": [&"p9"], &"gen_shed": [&"shed_key"],
	&"generator": [&"gen_shed", &"canister", &"spark_plug", &"wrench"],
	&"fuse_box": [&"fuse_a", &"fuse_b", &"fuse_c", &"generator"],
	&"power": [&"fuse_box"], &"hoist": [&"power"], &"car_keys": [&"hoist"], &"badge": [&"hoist"],
	&"chapter_done": [&"car_keys", &"badge"],
}


## Three different cows, picked by the seed, whose ear tags make the milk-tank code, in order.
static func chosen_cows(seed_value: int) -> Array[int]:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = seed_value * 7919 + "farm_cows".hash()
	var pool: Array[int] = [0, 1, 2, 3, 4, 5]
	var picked: Array[int] = []
	for i: int in 3:
		picked.append(pool.pop_at(random.randi_range(0, pool.size() - 1)))
	return picked


## The ear tag of each of the six tagged cows; the chosen ones carry the code's digits in order.
static func ear_tags(seed_value: int) -> Array[int]:
	var code: String = SeedService.code_for(&"farm_tank", 3, seed_value)
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = seed_value * 104729 + "farm_tags".hash()
	var tags: Array[int] = []
	for i: int in 6:
		tags.append(random.randi_range(0, 9))
	var chosen: Array[int] = chosen_cows(seed_value)
	for i: int in 3:
		tags[chosen[i]] = int(code[i])
	return tags


## Which of the three hayloft spots holds Fuse B.
static func fuse_b_spot(seed_value: int, spot_count: int) -> int:
	return int(SeedService.code_for(&"farm_fuse_b", 1, seed_value)) % spot_count


## Which of the two machinery-shed spots holds the fuel canister.
static func canister_spot(seed_value: int) -> int:
	return int(SeedService.code_for(CANISTER_PUZZLE, 1, seed_value)) % CANISTER_SPOTS.size()


## The three fuse colours in the order their labels sit on the cabinet (a permutation by the seed).
static func label_order(seed_value: int) -> Array[StringName]:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = seed_value * 31337 + "farm_labels".hash()
	var pool: Array[StringName] = FUSE_COLOURS.duplicate()
	var order: Array[StringName] = []
	while not pool.is_empty():
		order.append(pool.pop_at(random.randi_range(0, pool.size() - 1)))
	return order


## The date puzzle of the desk: the photo date, the circled August day and which of them counts.
static func date_setup(seed_value: int) -> Dictionary:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = seed_value * 65537 + "farm_dates".hash()
	var photo: String = PHOTO_DATES[random.randi_range(0, PHOTO_DATES.size() - 1)]
	var day: int = CALENDAR_DAYS[random.randi_range(0, CALENDAR_DAYS.size() - 1)]
	var rule: StringName = RULE_RIBBON if random.randi_range(0, 1) == 0 else RULE_FIRST_ATE
	var calendar: String = "%02d.%s" % [day, CALENDAR_MONTH]
	return {"photo": photo, "calendar": calendar, "rule": rule, "real": photo if rule == RULE_RIBBON else calendar}


## The four digits to type (DDMM) for this seed.
static func date_code(seed_value: int) -> String:
	return String(date_setup(seed_value)["real"]).replace(".", "")


## How many found flares, batteries and firecrackers lie in the chapter for this team size.
static func resources(players: int) -> Dictionary:
	return ResourcePlanner.found(4, players)


## The zones Zorka may patrol: only the yard at first, then the barn, then everything when the farm wakes up.
static func zorka_zones(elapsed: float, power_on: bool) -> Array[StringName]:
	if power_on:
		return ZORKA_ZONES_AWAKE
	return ZORKA_ZONES_EARLY if elapsed < SECONDS_BEFORE_ZORKA_ENTERS_BARN else ZORKA_ZONES_NORMAL


## The zones the farmer may patrol: none before the reveal (he is not in the world), then his house,
## everything after the power is on; the cellar only while somebody is down there.
static func farmer_zones(revealed: bool, power_on: bool, player_in_cellar: bool) -> Array[StringName]:
	if not revealed:
		return []
	if power_on:
		return FARMER_ZONES_CELLAR if player_in_cellar else FARMER_ZONES_AWAKE
	return FARMER_ZONES_HOUSE


## Steps that can be done, given the steps already done (for the softlock proof).
static func available(done: Array[StringName]) -> Array[StringName]:
	var ready: Array[StringName] = []
	for step: StringName in GRAPH:
		if done.has(step):
			continue
		var needs: Array = GRAPH[step]
		if needs.all(func(need: StringName) -> bool: return done.has(need)):
			ready.append(step)
	return ready


## True when every step can be reached from nothing by repeatedly doing available steps.
static func graph_is_completable() -> bool:
	var done: Array[StringName] = []
	while true:
		var ready: Array[StringName] = available(done)
		if ready.is_empty():
			break
		done.append_array(ready)
	return done.size() == GRAPH.size()
