class_name GraphicsLevels
extends RefCounted
## The four graphics levels, all in one table: what each of them draws. Settings answers the questions of the game from it.
##
## Two things are the same on every level, and must stay so. Nobody sees more in the dark than the others: the fog of the
## maps, the light of the sky, the lamps, the corn. And what one has to see to play is drawn for everybody: the farmer's
## lantern and the bulb of the room one is in with their shadows, dust that falls where he steps, distant lights.

enum Level { VERY_LOW, LOW, MEDIUM, HIGH }

## The words of the menu, in the order of the levels.
const NAMES: Array[String] = ["SET_QUALITY_VERY_LOW", "SET_QUALITY_LOW", "SET_QUALITY_MEDIUM", "SET_QUALITY_HIGH"]

const SHRINK: StringName = &"shrink"
const FRIENDS_SHADOWS: StringName = &"friends_shadows"
const LAMP_SHADOWS: StringName = &"lamp_shadows"
const STREET_SHADOWS: StringName = &"street_shadows"
const SHADOW_ATLAS: StringName = &"shadow_atlas"
const SUN_ATLAS: StringName = &"sun_atlas"
const MIST: StringName = &"mist"
const SPECKS: StringName = &"specks"
const DETAIL: StringName = &"detail"

const TABLE: Array[Dictionary] = [
	{
		# How many screen pixels (of a picture 1280x720) make one of the world.
		SHRINK: 3,
		# The torches of friends throw shadows (one's own always does: it needs them for the picture of its lens).
		FRIENDS_SHADOWS: false,
		# How many lamps throw shadows at once, those of the story first; and whether a street lamp may be one of them.
		LAMP_SHADOWS: 1, STREET_SHADOWS: false,
		# The sides of the pictures that all shadows of lamps, and those of the sun or moon, are drawn into.
		SHADOW_ATLAS: 1024, SUN_ATLAS: 1024,
		# The fog of the old chapters (the maps of the artist have theirs on every level).
		MIST: false,
		# Specks of dust in the light. Dust that falls from a ceiling is not among them.
		SPECKS: 40,
		# How far fences, bushes and other small things of the town are drawn (metres).
		DETAIL: 90.0,
	},
	{
		SHRINK: 3, FRIENDS_SHADOWS: false, LAMP_SHADOWS: 1, STREET_SHADOWS: false, SHADOW_ATLAS: 1024, SUN_ATLAS: 2048,
		MIST: false, SPECKS: 90, DETAIL: 160.0,
	},
	{
		SHRINK: 2, FRIENDS_SHADOWS: true, LAMP_SHADOWS: 1, STREET_SHADOWS: true, SHADOW_ATLAS: 2048, SUN_ATLAS: 4096,
		MIST: true, SPECKS: 220, DETAIL: 300.0,
	},
	{
		SHRINK: 2, FRIENDS_SHADOWS: true, LAMP_SHADOWS: 3, STREET_SHADOWS: true, SHADOW_ATLAS: 4096, SUN_ATLAS: 4096,
		MIST: true, SPECKS: 220, DETAIL: 0.0,
	},
]


static func value(level: int, what: StringName) -> Variant:
	return TABLE[clampi(level, 0, TABLE.size() - 1)][what]


## The level for a computer nobody has chosen one for: a graphics card of its own gets Medium, one that is part of the
## processor the lowest. An unknown one is left in the middle: the player can go down, and sees how it looks.
static func for_card(kind: RenderingDevice.DeviceType) -> Level:
	match kind:
		RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU, RenderingDevice.DEVICE_TYPE_CPU:
			return Level.VERY_LOW
	return Level.MEDIUM
