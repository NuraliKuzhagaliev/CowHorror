class_name ZorkaCombat
extends RefCounted
## The decay of Zorka into her tentacle form and her regeneration back: one timeline in seconds, played forwards when
## she closes on her prey and backwards when nobody is near any more. The bodies are the ones the artist made
## (assets/models/zorka/ASSETS.md): S0 to S2 on the quadruped model (textures and parts), S3 on the spider model with
## its own `transform` clip. Pure data and functions, so every peer draws the same picture from the same time.
##
## Forward, from a whole cow (S0), 5.6 s; a body that starts at S1 or S2 starts later on the same timeline:
##   0.0 - 1.6  S0 -> S1  the hide tears on the left flank, she goes bloody, the first ribs show (she keeps coming)
##   1.6 - 3.4  S1 -> S2  the right flank opens, the ribs spread; at 2.6 the hide over half of her face (the model's
##                        `zorka_hide_face`) falls off as a prop and bares the artist's S2 skull; she roars
##   3.1 - 3.8  the spine breaks through on her back
##   3.8 - 5.6  S3        she stops; the body becomes the spider model and the eight flesh legs unfold out of the
##                        back pair by pair (the model's `transform` clip, played twice as fast); then she sprints
## Back (regeneration), the same in reverse at `REGEN_RATE`: the legs fold in, the spine, ribs and skull close, the
## fallen face melts on the ground while it grows back on her, the hide heals.

## She starts to decay when the one she hunts is this close (metres, flat).
const TRANSFORM_RANGE: float = 10.0
## After a kill she keeps the tentacle form and chases anybody alive within this radius.
const CHASE_RADIUS: float = 25.0
## She regenerates when she is not hunting and nobody alive has been within `REGEN_RADIUS` for `REGEN_DELAY` seconds.
const REGEN_RADIUS: float = 25.0
const REGEN_DELAY: float = 4.0
## Regeneration plays the timeline backwards this many times faster (5.6 s / 1.4 = 4.0 s from S3 to S0).
const REGEN_RATE: float = 1.4

## The timeline (seconds). Each stage's own body sits at its start time.
const STAGE_TIME: Dictionary[int, float] = {0: 0.0, 1: 1.6, 2: 3.8}
const TEAR_END: float = 1.6
const SKULL_END: float = 3.4
const HEAD_DROP_AT: float = 2.6
const SCREAM_AT: float = 2.65
## The spider takes over here: a short dither cross-fade, then its `transform` clip.
const LEGS_START: float = 3.8
## The cow's scream is cut here and she settles into her standing pose, so the swap to the spider (which starts the
## clip standing) shows no second head.
const SETTLE_AT: float = LEGS_START - 0.35
const SWAP_SECONDS: float = 0.2
const LEGS_CLIP_RATE: float = 2.0
const TOTAL: float = LEGS_START + 3.6 / LEGS_CLIP_RATE
## While the legs unfold she stands (the scream and the unfolding read better on a still body).
## Before that she keeps coming at her trot (`Zorka.TROT_SPEED`), and she sprints only once the legs are out.

## The body atlas blends between stages over these spans (from, to, from stage, to stage).
const BODY_BLENDS: Array[Array] = [[0.0, 1.6, 0, 1], [1.6, 3.2, 1, 2]]
## When each part of the quadruped comes or goes: [from, to] seconds over which it dissolves in (shown after `to`)
## or, for the hide, dissolves out (gone after `to`). A part not listed is always shown. A wound is whole under its
## hide before the hide starts to tear (the two have different UVs, so their dissolves cannot meet edge to edge, and a
## hole would show through her). The ribs fill the cavity behind a wound, so they come with it.
const PART_IN: Dictionary[String, Array] = {
	"zorka_wound_s1": [0.1, 0.25],
	"zorka_shin_s1": [0.6, 1.2],
	"zorka_ribs_s1": [0.1, 0.25],
	"zorka_flap_neck_s1": [0.9, 1.5],
	"zorka_wound_s2": [1.6, 1.75],
	"zorka_ribs_s2": [1.6, 1.75],
	"zorka_flap_side_s2": [2.2, 2.9],
	"zorka_face_rim_s2": [2.45, 2.6],
	"zorka_skull_s2": [2.45, 2.6],
	"zorka_socket_s2": [2.45, 2.6],
	"zorka_flap_face_s2": [2.5, 2.9],
	"zorka_spine_s2": [3.1, 3.7],
}
const PART_OUT: Dictionary[String, Array] = {
	"zorka_hide_left": [0.3, 1.2],
	"zorka_hide_right": [1.8, 2.6],
	# The face falls off at once (a prop takes its place); on the way back it grows in again.
	"zorka_hide_face": [HEAD_DROP_AT - 0.4, HEAD_DROP_AT],
	"zorka_hide_glint": [HEAD_DROP_AT - 0.4, HEAD_DROP_AT],
}
## Skin and wound meshes that belong to one stage only wear that stage's atlas (the other atlases have nothing there).
const NATIVE_STAGE: Dictionary[String, int] = {"zorka_hide_left": 0, "zorka_wound_s1": 1, "zorka_wound_s2": 2}
## The fallen face keeps the fur of S1.
const FACE_STAGE: int = 1
## The fallen face melts away on the ground over this span of the way back.
const HEAD_MELT: Array[float] = [HEAD_DROP_AT - 0.4, HEAD_DROP_AT]
## The eyes burn brighter as she decays (multiplier of their emission) and the body shudders (radians).
const EYE_GLOW: float = 4.0
const SHUDDER: float = 0.035


## Only the cow bodies (S0 to S2) decay: the spider and the biped are already monsters.
static func allowed_for_stage(stage: int) -> bool:
	return ZorkaClips.kind_of(stage) == ZorkaClips.Kind.QUADRUPED


## Where on the timeline a stage's own body is.
static func start_of(stage: int) -> float:
	return float(STAGE_TIME.get(clampi(stage, 0, 2), 0.0))


## Host rule: start (or turn back to) the decay now?
static func should_transform(hunting: bool, prey_gap: float) -> bool:
	return hunting and prey_gap <= TRANSFORM_RANGE


## Host rule: after a kill, keep the form and hunt somebody this close?
static func should_keep_hunting(nearest_gap: float) -> bool:
	return nearest_gap <= CHASE_RADIUS


## Host rule: has everybody been away long enough to regenerate?
static func should_regenerate(hunting: bool, alone_for: float) -> bool:
	return not hunting and alone_for >= REGEN_DELAY


## The quadruped stage whose clips and look lead at time `t` (S3 from the legs on).
static func display_stage(t: float) -> int:
	if t >= LEGS_START:
		return ZorkaClips.Stage.S3
	if t >= SKULL_END:
		return ZorkaClips.Stage.S2
	if t >= TEAR_END:
		return ZorkaClips.Stage.S1
	return ZorkaClips.Stage.S0


## The body atlas pair and how far the second has spread at `t`: [from stage, to stage, 0..1].
static func body_blend(t: float) -> Array:
	for span: Array in BODY_BLENDS:
		if t <= float(span[1]):
			return [int(span[2]), int(span[3]), clampf(inverse_lerp(float(span[0]), float(span[1]), t), 0.0, 1.0)]
	var last: Array = BODY_BLENDS[BODY_BLENDS.size() - 1]
	return [int(last[2]), int(last[3]), 1.0]


## How much of a quadruped part shows at `t` (1 = whole, 0 = gone).
static func part_reveal(mesh_name: String, t: float) -> float:
	if PART_IN.has(mesh_name):
		var span: Array = PART_IN[mesh_name]
		return clampf(inverse_lerp(float(span[0]), float(span[1]), t), 0.0, 1.0)
	if PART_OUT.has(mesh_name):
		var span_out: Array = PART_OUT[mesh_name]
		return 1.0 - clampf(inverse_lerp(float(span_out[0]), float(span_out[1]), t), 0.0, 1.0)
	return 1.0


## The face on her head while she goes forwards: whole until it falls, then gone (the prop has it).
static func face_reveal_forward(t: float) -> float:
	return 1.0 if t < HEAD_DROP_AT else 0.0


## The fallen face on the ground on the way back: whole until the melt, gone at its start.
static func head_melt(t: float) -> float:
	return clampf(inverse_lerp(HEAD_MELT[0], HEAD_MELT[1], t), 0.0, 1.0)


## How much of the quadruped (1) and of the spider (1) shows at `t`: a dither swap at `LEGS_START`.
static func quadruped_reveal(t: float) -> float:
	return 1.0 - clampf(inverse_lerp(LEGS_START, LEGS_START + SWAP_SECONDS, t), 0.0, 1.0)


static func spider_reveal(t: float) -> float:
	return clampf(inverse_lerp(LEGS_START - SWAP_SECONDS * 0.5, LEGS_START + SWAP_SECONDS * 0.5, t), 0.0, 1.0)


## Seconds into the spider's own `transform` clip at `t`.
static func legs_clip_time(t: float) -> float:
	return clampf((t - LEGS_START) * LEGS_CLIP_RATE, 0.0, 3.6)


## While the legs unfold (either way) she stands still.
static func is_still(t: float) -> bool:
	return t > LEGS_START - 0.05 and t < TOTAL


static func eye_glow(t: float) -> float:
	return 1.0 + (EYE_GLOW - 1.0) * clampf(t / SKULL_END, 0.0, 1.0)


## A shiver while the flesh tears: none at rest and none in the full spider.
static func shudder(t: float, clock: float) -> Vector3:
	var strength: float = SHUDDER * clampf(t / 0.4, 0.0, 1.0) * (1.0 - clampf(inverse_lerp(LEGS_START - 0.4, LEGS_START, t), 0.0, 1.0))
	return Vector3(sin(clock * 53.0), sin(clock * 41.0 + 1.3), sin(clock * 67.0 + 2.1)) * strength
