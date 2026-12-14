class_name ClipScorer
extends RefCounted
## The maths of evidence quality (docs/story/NEW_MECHANICS.md M3). Pure: numbers in, numbers out, no nodes, so every
## factor and the worked examples are unit-tested. `TapeSampler` gathers the inputs from the world.

## Horizontal field of view in degrees at 1x of the camcorder and of a phone.
const CAMCORDER_HFOV: float = 50.0
const PHONE_HFOV: float = 45.0
## The zoom steps of the viewfinder (mouse wheel).
const ZOOM_STEPS: Array[float] = [1.0, 1.5, 2.0, 3.0, 4.0, 6.0, 8.0, 10.0]
const SAMPLE_RATE: float = 5.0
## The best window of a clip: 3 s of samples.
const WINDOW_SECONDS: float = 3.0
const WINDOW_SAMPLES: int = 15
## A clip shorter than this is not kept.
const MIN_CLIP_SECONDS: float = 1.0
const MAX_DISTANCE: float = 60.0
const ACTION_BONUS: float = 1.3
const PHONE_FACTOR: float = 0.4

## Framing: full inside 30 % of the half field of view, 0.3 at the frame edge.
const FRAMING_CORE: float = 0.3
const FRAMING_EDGE: float = 0.3
## Size (fill of the frame height): 0 below 5 %, full from 25 %, a little less when it overfills (above 80 %).
const FILL_MIN: float = 0.05
const FILL_FULL: float = 0.25
const FILL_OVER: float = 0.8
const OVERFILL_FACTOR: float = 0.7
## Light factors.
const LIGHT_LIT: float = 1.0
const LIGHT_NIGHTSHOT: float = 0.8
const LIGHT_DARK: float = 0.3
const NIGHTSHOT_RANGE: float = 8.0
## Stability: degrees per second of view turn.
const STEADY_OMEGA: float = 20.0
const SHAKY_OMEGA: float = 120.0
const SHAKY_FACTOR: float = 0.3
const ZOOM_SHAKE_PER_STEP: float = 0.15
const WALK_FACTOR: float = 0.9
const VEHICLE_FACTOR: float = 0.7


## Horizontal field of view in degrees at this zoom.
static func hfov(base: float, zoom: float) -> float:
	return base / maxf(zoom, 1.0)


## Vertical field of view (4:3 frame) of a horizontal one, both in degrees.
static func vfov(hfov_deg: float) -> float:
	return rad_to_deg(2.0 * atan(0.75 * tan(deg_to_rad(hfov_deg) / 2.0)))


## The angle in degrees a subject of `height` metres spans from `distance` metres away.
static func angular_height(height: float, distance: float) -> float:
	return rad_to_deg(2.0 * atan(height / 2.0 / maxf(distance, 0.01)))


static func in_frame(angle_deg: float, hfov_deg: float) -> bool:
	return angle_deg <= hfov_deg / 2.0


static func framing(angle_deg: float, hfov_deg: float) -> float:
	var half: float = hfov_deg / 2.0
	if angle_deg > half:
		return 0.0
	var core: float = half * FRAMING_CORE
	if angle_deg <= core:
		return 1.0
	return lerpf(1.0, FRAMING_EDGE, (angle_deg - core) / (half - core))


static func size_factor(angular_height_deg: float, vfov_deg: float) -> float:
	var fill: float = angular_height_deg / vfov_deg
	if fill < FILL_MIN:
		return 0.0
	if fill < FILL_FULL:
		return (fill - FILL_MIN) / (FILL_FULL - FILL_MIN)
	if fill <= FILL_OVER:
		return 1.0
	return OVERFILL_FACTOR


## Rays that reach the subject out of 3 (top, middle, bottom).
static func visibility(clear_rays: int) -> float:
	return clampf(float(clear_rays) / 3.0, 0.0, 1.0)


## Light factor: lit by a lamp, flashlight, headlight or flare; NightShot within 8 m; else dark.
static func light(lit: bool, night_shot: bool, distance: float) -> float:
	if lit:
		return LIGHT_LIT
	if night_shot and distance <= NIGHTSHOT_RANGE:
		return LIGHT_NIGHTSHOT
	return LIGHT_DARK


## Stability from the turn speed of the view (degrees per second).
static func stability(omega_deg: float, zoom: float, walking: bool, in_vehicle: bool) -> float:
	var omega: float = omega_deg * (1.0 + ZOOM_SHAKE_PER_STEP * (zoom - 1.0))
	var value: float = SHAKY_FACTOR
	if omega <= STEADY_OMEGA:
		value = 1.0
	elif omega < SHAKY_OMEGA:
		value = lerpf(1.0, SHAKY_FACTOR, (omega - STEADY_OMEGA) / (SHAKY_OMEGA - STEADY_OMEGA))
	if walking:
		value *= WALK_FACTOR
	if in_vehicle:
		value *= VEHICLE_FACTOR
	return value


static func device_factor(is_phone: bool) -> float:
	return PHONE_FACTOR if is_phone else 1.0


## The quality of one sample of one subject, 0..1. `distance` and `angle_deg` are from the camera to the subject's
## centre; zero when the subject is out of range or out of the frame.
static func sample_quality(p: Dictionary) -> float:
	var distance: float = float(p["distance"])
	if distance > MAX_DISTANCE:
		return 0.0
	var field: float = float(p["hfov"])
	var angle: float = float(p["angle"])
	if not in_frame(angle, field):
		return 0.0
	var size: float = size_factor(angular_height(float(p["height"]), distance), vfov(field))
	return (
		framing(angle, field) * size * visibility(int(p["clear_rays"]))
		* light(bool(p["lit"]), bool(p["night"]), distance)
		* stability(float(p["omega"]), float(p["zoom"]), bool(p["walking"]), bool(p["vehicle"]))
		* device_factor(bool(p["phone"]))
	)


## Clip quality of one category (0..100) from its sample series (one value 0..1 per sample, 0 where the subject
## was not on screen) and the per-sample "something dramatic happens" flags. The best 3 s window counts; a clip
## shorter than that scales down by duration / 3 s; an overlapping action window gives x1.3, capped at 100.
static func clip_quality(series: PackedFloat32Array, action: PackedByteArray) -> int:
	var count: int = series.size()
	if count == 0:
		return 0
	var span: int = mini(count, WINDOW_SAMPLES)
	var best_sum: float = -1.0
	var best_start: int = 0
	var sum: float = 0.0
	for index: int in count:
		sum += series[index]
		if index >= span:
			sum -= series[index - span]
		if index >= span - 1 and sum > best_sum:
			best_sum = sum
			best_start = index - span + 1
	var value: float = best_sum / float(WINDOW_SAMPLES) * 100.0
	for index: int in range(best_start, best_start + span):
		if index < action.size() and action[index] != 0:
			value *= ACTION_BONUS
			break
	return clampi(roundi(value), 0, 100)
