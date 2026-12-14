class_name N2Bot
extends RefCounted
## The route of chapter 2 for the story bot: where a player stands for each task, in order. Pure data, used by
## tests and by the (shared) story bot at merge.

## [label, world position] in the order a team plays the chapter.
static func route() -> Array[Dictionary]:
	var shed: Vector3 = N2Rules.CAR_AT
	return [
		{"label": "arrive", "at": N2Rules.SPAWN},
		{"label": "fence_gap", "at": Vector3(39.0, 0.5, -70.0)},
		{"label": "wheel", "at": N2Rules.WHEEL_SPOTS[0]},
		{"label": "lug_wrench", "at": Vector3(-30.0, 0.5, -10.0)},
		{"label": "jack", "at": FarmLayout.POLICE_CAR + Vector3(-2.4, 0.9, 0.0)},
		{"label": "battery", "at": FarmLayout.MACHINERY_SHED + Vector3(-1.9, 1.5, -3.4)},
		{"label": "rotor", "at": Vector3(36.0, 0.5, -48.0)},
		{"label": "petrol", "at": N2Rules.PETROL_SPOTS[0]},
		{"label": "car", "at": shed},
		{"label": "gate", "at": N2Rules.GATE_AT},
		{"label": "road", "at": Vector3(N2Rules.ROAD_CHECKPOINT_X, 0.5, N2Rules.ROAD_Z)},
		{"label": "sign", "at": N2Rules.SIGN_AT},
	]
