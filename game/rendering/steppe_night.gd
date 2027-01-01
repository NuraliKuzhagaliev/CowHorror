class_name SteppeNight
extends RefCounted
## The night of the steppe and the farm: the same night as by the station, gone behind clouds, the moon hardly through
## them (map set v23, SkyRig).

## Where the moon stands (degrees, SkyRig.heading).
const HEADING: float = 135.0
## On the farm people search: things must be made out there, so its night is a little lighter than the road's (the owner, 2027-01-01).
const FARM_AMBIENT: float = 1.75


static func build(level: Node3D, heading: float = HEADING) -> SkyRig:
	return SkyRig.create(level, SkyRig.Kind.NIGHT_CLOUDS, heading)


static func build_farm(level: Node3D, heading: float) -> SkyRig:
	var sky: SkyRig = build(level, heading)
	sky.look.ambient_energy = FARM_AMBIENT
	sky.environment.ambient_light_energy = FARM_AMBIENT * sky.eyes
	return sky
