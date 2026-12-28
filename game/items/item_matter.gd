class_name ItemMatter
extends RefCounted
## What a thing weighs in the hand (kilograms). Only felt, never a rule: what slows its carrier down is ItemData.is_heavy.

## From here on it is a lift: it goes through the whole body, and nobody turns it before the eyes like a coin.
const LIFT: float = 4.0
## By item kind (ItemGrip.kind_of).
const KG: Dictionary[StringName, float] = {
	&"matches": 0.02, &"earring": 0.02, &"student_card": 0.02, &"note": 0.02, &"chocolate": 0.1, &"kurt": 0.15, &"seeds": 0.12,
	&"car_keys": 0.12, &"pickup_keys": 0.15, &"desk_key": 0.04, &"shed_key": 0.05, &"whistle": 0.03, &"lighter": 0.05,
	&"phone": 0.1, &"arman_phone": 0.1, &"spark_plug": 0.06, &"rotor": 0.05, &"battery": 0.2, &"tape": 0.25,
	&"flashlight": 0.3, &"flashlight_yellow": 0.3, &"flashlight_army": 0.38, &"walkie_talkie": 0.3, &"wire_cutters": 0.4,
	&"soda": 0.36, &"energy_drink": 0.5, &"water": 0.55, &"bottle": 0.5, &"dog_food": 0.45, &"camcorder": 0.55, &"alarm_clock": 0.35,
	&"pickup_belt": 0.6, &"fan_belt": 0.6, &"bike_pump": 0.45, &"petrol_can_small": 0.5, &"wrench": 0.9, &"lug_wrench": 1.6,
	&"stone": 1.8, &"canister_empty": 2.2, &"jack": 4.0, &"pickup_jack": 4.2, &"pickup_fuel": 11.0, &"canister": 18.0, &"ladder": 14.0,
	&"car_battery": 16.0, &"pickup_battery": 16.0, &"pickup_wheel": 19.0, &"uaz_wheel": 22.0,
}
## Anything else: its box, as heavy as loose wood.
const DENSITY: float = 700.0
const LEAST: float = 0.05
const MOST: float = 3.0


static func kg(data: ItemData) -> float:
	if data == null:
		return 0.0
	return KG.get(ItemGrip.kind_of(data), clampf(data.size.x * data.size.y * data.size.z * DENSITY, LEAST, MOST))


static func is_a_lift(data: ItemData) -> bool:
	return kg(data) >= LIFT
