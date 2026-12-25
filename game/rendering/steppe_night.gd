class_name SteppeNight
extends RefCounted
## The night of the steppe and the farm: the same night as by the station, gone behind clouds, the moon hardly through
## them (map set v23, SkyRig).

## Where the moon stands (degrees, SkyRig.heading).
const HEADING: float = 135.0


static func build(level: Node3D, heading: float = HEADING) -> SkyRig:
	return SkyRig.create(level, SkyRig.Kind.NIGHT_CLOUDS, heading)
