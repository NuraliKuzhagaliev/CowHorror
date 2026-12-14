class_name Ch5ChaseModel
extends RefCounted
## Zorka behind the car (docs/chapters/ch5_mechanics.md section 6): pure maths on the track, no
## nodes. She keeps 10-25 m behind (rubber band), closes when the car slows, lunges now and then,
## rams when she reaches the car, and falls back after a flare or a bang.

enum Phase { IDLE, WARN, LUNGE }

var s_cow: float = 0.0
var rams: int = 0
var phase: Phase = Phase.IDLE
var retreat_left: float = 0.0
var rubber: ChaseRubber = ChaseRubber.new()

var _until_lunge: float = float(Ch5Rules.CHASE["first_lunge"])
var _phase_left: float = 0.0
var _ram_cooldown: float = 0.0
var _flare_immune: float = 0.0
var _shot_immune: float = 0.0
var _startle_cooldown: float = 0.0


func _init() -> void:
	rubber.desired_gap = float(Ch5Rules.CHASE["target_gap"])
	rubber.gain = float(Ch5Rules.CHASE["gain"])
	rubber.max_boost = float(Ch5Rules.CHASE["boost"])
	rubber.max_ease = float(Ch5Rules.CHASE["ease"])
	rubber.min_speed = 0.0
	rubber.top_speed = float(Ch5Rules.CHASE["top_speed"])


## Puts her at the start gap behind the car.
func start(s_car: float) -> void:
	s_cow = s_car - float(Ch5Rules.CHASE["start_gap"])


func gap(s_car: float) -> float:
	return s_car - s_cow


## The gap she tries to keep: 17.5 m at cruising speed, closing to just inside the ram gap as the car crawls.
static func desired_gap_for(car_speed: float) -> float:
	var share: float = clampf(inverse_lerp(float(Ch5Rules.CHASE["slow_speed"]), float(Ch5Rules.CHASE["cruise_speed"]), absf(car_speed)), 0.0, 1.0)
	return lerpf(float(Ch5Rules.CHASE["ram_gap"]) - 1.0, float(Ch5Rules.CHASE["target_gap"]), share)


## Her speed along the track for this car speed and gap, without lunge or retreat.
func pursuit_speed(car_speed: float, current_gap: float) -> float:
	rubber.desired_gap = desired_gap_for(car_speed)
	var speed: float = rubber.speed_for(absf(car_speed), current_gap)
	return clampf(maxf(speed, float(Ch5Rules.CHASE["floor_speed"])), 0.0, rubber.top_speed)


## One tick. Returns the events of this tick: &"lunge_warn", &"lunge", &"ram".
func step(delta: float, s_car: float, car_speed: float) -> Array[StringName]:
	var events: Array[StringName] = []
	_ram_cooldown = maxf(_ram_cooldown - delta, 0.0)
	_flare_immune = maxf(_flare_immune - delta, 0.0)
	_shot_immune = maxf(_shot_immune - delta, 0.0)
	_startle_cooldown = maxf(_startle_cooldown - delta, 0.0)
	if retreat_left > 0.0:
		var back: float = minf(retreat_left, float(Ch5Rules.CHASE["retreat_speed"]) * delta)
		retreat_left -= back
		s_cow -= back
		return events
	_step_lunge(delta, events)
	var speed: float = pursuit_speed(car_speed, gap(s_car))
	if phase == Phase.LUNGE:
		speed = minf(speed + float(Ch5Rules.CHASE["lunge_bonus"]), rubber.top_speed)
	s_cow += speed * delta
	if gap(s_car) <= float(Ch5Rules.CHASE["ram_gap"]) and _ram_cooldown <= 0.0:
		rams += 1
		_ram_cooldown = float(Ch5Rules.CHASE["ram_cooldown"])
		s_cow = s_car - float(Ch5Rules.CHASE["ram_recoil_gap"])
		events.append(&"ram")
	return events


func _step_lunge(delta: float, events: Array[StringName]) -> void:
	match phase:
		Phase.IDLE:
			_until_lunge -= delta
			if _until_lunge <= 0.0:
				phase = Phase.WARN
				_phase_left = float(Ch5Rules.CHASE["lunge_warn"])
				events.append(&"lunge_warn")
		Phase.WARN:
			_phase_left -= delta
			if _phase_left <= 0.0:
				phase = Phase.LUNGE
				_phase_left = float(Ch5Rules.CHASE["lunge_seconds"])
				events.append(&"lunge")
		Phase.LUNGE:
			_phase_left -= delta
			if _phase_left <= 0.0:
				phase = Phase.IDLE
				_until_lunge = float(Ch5Rules.CHASE["lunge_every"])


## A flare hits her: she falls back 40 m, unless she is still shrugging off the last one.
func flare_hit() -> bool:
	if _flare_immune > 0.0:
		return false
	retreat_left = float(Ch5Rules.CHASE["flare_fall_back"])
	_flare_immune = float(Ch5Rules.CHASE["flare_immune"])
	_cancel_lunge()
	return true


## A shotgun hit (docs/story/NEW_MECHANICS.md M12): she falls back 15 m, and shrugs off the next one for 4 s.
func shot_hit() -> bool:
	if _shot_immune > 0.0:
		return false
	retreat_left += float(Ch5Rules.CHASE["shot_fall_back"])
	_shot_immune = float(Ch5Rules.CHASE["shot_immune"])
	_cancel_lunge()
	return true


## The pursuer's speed cap: lower on asphalt (M10.10), the chase's own top speed elsewhere.
func set_surface(on_road: bool, road_top_speed: float) -> void:
	rubber.top_speed = road_top_speed if on_road else float(Ch5Rules.CHASE["top_speed"])


## A bang or a smash she can hear: `radius` is the noise radius, `distance` how far from her.
func startled_by(radius: float, distance: float) -> bool:
	if _startle_cooldown > 0.0 or distance > radius:
		return false
	var back: float = 0.0
	if radius >= float(Ch5Rules.CHASE["bang_radius"]):
		back = float(Ch5Rules.CHASE["bang_fall_back"])
	elif radius >= float(Ch5Rules.CHASE["bottle_radius"]):
		back = float(Ch5Rules.CHASE["bottle_fall_back"])
	if back <= 0.0:
		return false
	retreat_left += back
	_startle_cooldown = float(Ch5Rules.CHASE["startle_cooldown"])
	_cancel_lunge()
	return true


func _cancel_lunge() -> void:
	if phase != Phase.IDLE:
		phase = Phase.IDLE
		_until_lunge = float(Ch5Rules.CHASE["lunge_every"])
