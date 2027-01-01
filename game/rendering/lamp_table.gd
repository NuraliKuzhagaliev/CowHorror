class_name LampTable
extends RefCounted
## Every lamp of the artist's maps and what it gives: one table, no numbers in the levels. The name of the lamp's place in
## the model says which kind it is (`light_h_12` a street lamp, `light_d_farm_cellar` a bare bulb). The lamps of the road
## make pools with real dark between them: a pool is where one is safe to stand, the dark is what has to be ridden through.

enum Form { SPOT, OMNI }
enum Kind { STREET, PARK, CANOPY, HALL, BULB, YARD, NEON, COLD_BULB, GREEN_BULB, UNDERPASS, SPILL, NIGHTLIGHT, DIM_BULB }

const SODIUM: Color = Color("d9893a")
const PARK: Color = Color("e8b070")
const FLUORESCENT: Color = Color("c8d8b0")
const TUBE: Color = Color("a6b88c")
const WINDOW: Color = Color("ffe9b8")
const BULB: Color = Color("f0c070")
const COLD: Color = Color("cfe0ff")
const GREENISH: Color = Color("c8e0b8")
## `falloff` below 1 carries the light further from the lamp; `edge` is how soft the rim of the pool is; `halo` its width in
## metres; `pool` the half width of the light on the ground that is seen from afar; `casts` whether it may throw shadows
## (LampShadows chooses).
const TABLE: Dictionary[Kind, Dictionary] = {
	Kind.STREET: {"form": Form.SPOT, "energy": 6.3, "range": 18.0, "angle": 42.0, "falloff": 0.6, "edge": 0.9, "colour": SODIUM, "halo": 3.4, "pool": 7.5, "casts": true},
	Kind.PARK: {"form": Form.OMNI, "energy": 2.2, "range": 7.5, "falloff": 0.8, "colour": PARK, "halo": 1.9, "pool": 0.0, "casts": false},
	Kind.CANOPY: {"form": Form.SPOT, "energy": 3.0, "range": 10.0, "angle": 62.0, "falloff": 0.5, "edge": 0.8, "colour": FLUORESCENT, "halo": 0.0, "pool": 0.0, "casts": true},
	# Old tubes over the shelves: between two of them it is dim, and at the back of the shop dark.
	Kind.HALL: {"form": Form.OMNI, "energy": 0.28, "range": 4.2, "falloff": 1.0, "colour": FLUORESCENT, "halo": 0.0, "pool": 0.0, "casts": false},
	Kind.BULB: {"form": Form.OMNI, "energy": 1.1, "range": 7.0, "falloff": 1.0, "colour": BULB, "halo": 0.8, "pool": 0.0, "casts": true},
	Kind.COLD_BULB: {"form": Form.OMNI, "energy": 1.1, "range": 7.0, "falloff": 1.0, "colour": COLD, "halo": 0.8, "pool": 0.0, "casts": true},
	Kind.GREEN_BULB: {"form": Form.OMNI, "energy": 1.1, "range": 7.0, "falloff": 1.0, "colour": GREENISH, "halo": 0.8, "pool": 0.0, "casts": true},
	Kind.YARD: {"form": Form.SPOT, "energy": 5.0, "range": 18.0, "angle": 48.0, "falloff": 0.6, "edge": 0.9, "colour": SODIUM, "halo": 3.4, "pool": 7.5, "casts": true},
	Kind.UNDERPASS: {"form": Form.OMNI, "energy": 1.0, "range": 9.0, "falloff": 1.0, "colour": TUBE, "halo": 0.0, "pool": 0.0, "casts": false},
	Kind.SPILL: {"form": Form.SPOT, "energy": 1.3, "range": 7.5, "angle": 45.0, "falloff": 0.6, "edge": 0.8, "colour": WINDOW, "halo": 0.0, "pool": 0.0, "casts": false},
	Kind.NIGHTLIGHT: {"form": Form.OMNI, "energy": 0.55, "range": 4.0, "falloff": 1.2, "colour": BULB, "halo": 0.35, "pool": 0.0, "casts": false},
	# It hardly reaches the corners of the room: what stands there has to be looked for.
	Kind.DIM_BULB: {"form": Form.OMNI, "energy": 0.7, "range": 5.2, "falloff": 1.1, "colour": BULB, "halo": 0.6, "pool": 0.0, "casts": true},
	Kind.NEON: {"form": Form.OMNI, "energy": 0.7, "range": 3.5, "falloff": 1.0, "colour": Color.WHITE, "halo": 0.0, "pool": 0.0, "casts": false},
}
## The colour of a sign is the third part of its light's name (`light_n_red_10`).
const NEON: Dictionary[String, Color] = {
	"white": Color("e8f0ff"), "red": Color("ff2a3a"), "blue": Color("3a6aff"), "pink": Color("ff4ab8"), "cyan": Color("3ae8ff"),
	"yellow": Color("ffe23a"), "amber": Color("ffa22a"), "green": Color("3aff6a"), "orange": Color("ff7a2a"),
}
## Parts of a name that make a lamp what it is, the first that fits (each building of the farm has a light of its own).
const NAMED: Dictionary[String, Kind] = {
	"light_s_farm": Kind.YARD, "light_u_azs_00": Kind.CANOPY, "light_u_azs_01": Kind.CANOPY, "light_u_azs_02": Kind.CANOPY,
	"light_u_azs_03": Kind.CANOPY, "light_u_azs_spill": Kind.SPILL, "light_u_azs": Kind.HALL, "light_d_garage": Kind.COLD_BULB, "light_d_slaughter": Kind.GREEN_BULB,
	"light_d_azs_wc": Kind.DIM_BULB, "light_d_house_nursery": Kind.NIGHTLIGHT, "light_d_house_kitchen": Kind.DIM_BULB,
}
## A lamp's own shade must not swallow its light: what hangs round it is drawn on this layer, which no lamp takes for its
## shadows.
const SHADE_LAYER: int = 1 << 16
## Light starts to fade this far from the eye: a stretch has about fifty lamps.
const FADE_BEGIN: float = 70.0
const FADE_LENGTH: float = 15.0
## A shadow is gone before its lamp is far enough to pop.
const SHADOW_FADE: float = 24.0
## In this group are the lamps that may throw shadows, and in the other those that come first.
const CASTS: StringName = &"casting_lamps"
const CASTS_FIRST: StringName = &"shadow_lamps"
## The steady street lamps: they hum (LampHum; the broken ones buzz by themselves).
const HUMS: StringName = &"humming_lamps"


static func kind_of(item_name: String) -> Kind:
	for part: String in NAMED:
		if item_name.begins_with(part):
			return NAMED[part]
	if item_name.begins_with("light_n_"):
		return Kind.NEON
	if item_name.begins_with("light_d_"):
		return Kind.BULB
	if item_name.begins_with("light_p_"):
		return Kind.PARK
	return Kind.UNDERPASS if item_name.begins_with("light_u_") else Kind.STREET


## The light of a lamp of this name, not in the tree yet.
static func make(item_name: String) -> Light3D:
	var kind: Kind = kind_of(item_name)
	var numbers: Dictionary = TABLE[kind]
	var light: Light3D
	if numbers["form"] == Form.SPOT:
		var spot: SpotLight3D = SpotLight3D.new()
		spot.spot_range = numbers["range"]
		spot.spot_angle = numbers["angle"]
		spot.spot_attenuation = numbers["falloff"]
		spot.spot_angle_attenuation = numbers["edge"]
		spot.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		light = spot
	else:
		var omni: OmniLight3D = OmniLight3D.new()
		omni.omni_range = numbers["range"]
		omni.omni_attenuation = numbers["falloff"]
		light = omni
	light.name = "Light"
	light.light_energy = numbers["energy"]
	light.light_color = NEON.get(item_name.get_slice("_", 2), NEON["white"]) if kind == Kind.NEON else numbers["colour"]
	light.distance_fade_enabled = true
	light.distance_fade_begin = FADE_BEGIN
	light.distance_fade_length = FADE_LENGTH
	light.distance_fade_shadow = SHADOW_FADE
	if numbers["casts"]:
		light.add_to_group(CASTS)
	if kind in [Kind.STREET, Kind.YARD] and not item_name.ends_with("_flicker"):
		light.add_to_group(HUMS)
	return light


## The halo of a lamp (metres across), 0 for none.
static func halo_of(item_name: String) -> float:
	return TABLE[kind_of(item_name)]["halo"]


## How wide its light lies on the ground as it is seen from afar (metres to each side), 0 for none.
static func pool_of(item_name: String) -> float:
	return TABLE[kind_of(item_name)]["pool"]


## How bright the ground is right under a lamp or beside it, as the renderer reckons it (times the ground's own colour).
static func light_on_the_ground(kind: Kind, height: float, aside: float) -> float:
	var numbers: Dictionary = TABLE[kind]
	var way: float = Vector2(height, aside).length()
	var reach: float = way / float(numbers["range"])
	var fall: float = pow(maxf(1.0 - pow(reach, 4.0), 0.0), 2.0) * pow(maxf(way, 0.0001), -float(numbers["falloff"]))
	var rim: float = 1.0
	if numbers["form"] == Form.SPOT:
		var limit: float = cos(deg_to_rad(float(numbers["angle"])))
		var share: float = maxf(0.0001, (1.0 - height / way) / (1.0 - limit))
		rim = maxf(1.0 - pow(share, float(numbers["edge"])), 0.0)
	return float(numbers["energy"]) * fall * rim * (height / way)
