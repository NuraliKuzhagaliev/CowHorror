class_name Stance
extends Node
## Standing and crouching: capsule height, eye height and the ceiling check.

const STAND_HEIGHT: float = 1.75
## Low enough for the crawls under the farm (1.1 m high, the artist's own check used this).
const CROUCH_HEIGHT: float = 0.95
## Under a table (TableCrawl).
const TABLE_HEIGHT: float = 0.62
const STAND_EYE: float = 1.62
const CROUCH_EYE: float = 0.82
const EYE_SPEED: float = 4.0

@export var body: CharacterBody3D
@export var collision: CollisionShape3D

var is_crouched: bool = false
var eye_height: float = STAND_EYE

var _wants_crouch: bool = false
var _capsule: CapsuleShape3D


## Set while the hands are on a walked bike: it gets the body up and keeps it up.
var stand_only: bool = false
## Set while the body lies where it was knocked down (Player.knock): low, the eyes near the ground.
var is_down: bool = false
const DOWN_EYE: float = 0.45
## The last moments on the ground one pushes oneself up: so long (seconds), the eyes rising so fast (m/s).
var is_rising: bool = false
const RISES_FOR: float = 0.55
const RISE_SPEED: float = 0.4
## On hands and knees under something low (GaitClock.crawls).
var is_crawling: bool = false
const CRAWL_EYE: float = 0.62
const TABLE_EYE: float = 0.46
## In below the top of a table, or on the way there.
var is_under_table: bool = false
## Set while the hands work at something low (Interactable.kneels): the body is down, the eyes stay over the arms.
var kneels: bool = false
const KNEEL_EYE: float = 1.12
## Set by a scene while the body is down at an edge with an arm over it (BridgeHand): the eyes as on all fours.
var reaches_down: bool = false


func _ready() -> void:
	# Each player needs its own capsule, or crouching would shrink everyone.
	_capsule = collision.shape.duplicate()
	collision.shape = _capsule


## Call once per physics frame.
func update(delta: float) -> void:
	if (body as Player) != null and (body as Player).keys_go_elsewhere():
		pass # The key types a letter now.
	elif Settings.crouch_toggle:
		if Input.is_action_just_pressed(&"crouch"):
			_wants_crouch = not _wants_crouch
	else:
		_wants_crouch = Input.is_action_pressed(&"crouch")
	if stand_only:
		_wants_crouch = false
	var wants: bool = _wants_crouch or is_down or reaches_down or (kneels and not stand_only)

	if wants and not is_crouched:
		_set_crouched(true)
	elif not wants and is_crouched and _has_headroom():
		_set_crouched(false)
	_go_under_tables()
	var low_eye: float = KNEEL_EYE if kneels and not _wants_crouch else CROUCH_EYE
	if (is_crawling or reaches_down) and is_crouched:
		low_eye = CRAWL_EYE
	if is_under_table:
		low_eye = TABLE_EYE
	var eye_target: float = DOWN_EYE if is_down else (low_eye if is_crouched else STAND_EYE)
	if is_down and is_rising:
		eye_target = CRAWL_EYE
	eye_height = move_toward(eye_height, eye_target, (RISE_SPEED if is_down and is_rising else EYE_SPEED) * delta)


func _has_headroom() -> bool:
	var rise: Vector3 = Vector3.UP * (STAND_HEIGHT - _capsule.height)
	return not body.test_move(body.global_transform, rise)


func _set_crouched(crouched: bool) -> void:
	is_crouched = crouched
	is_under_table = false
	_fit(CROUCH_HEIGHT if crouched else STAND_HEIGHT)


## Whoever goes for a table crouched gets low enough for it by themselves, and up again behind it.
func _go_under_tables() -> void:
	var goes: bool = is_crouched and not is_down and not kneels and TableCrawl.goes_under(body.global_position, _wish(), is_under_table)
	if goes == is_under_table or (not goes and body.test_move(body.global_transform, Vector3.UP * (CROUCH_HEIGHT - TABLE_HEIGHT))):
		return
	is_under_table = goes
	_fit(TABLE_HEIGHT if goes else CROUCH_HEIGHT)


## Where the feet want to go (the world).
func _wish() -> Vector3:
	var input: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	return body.global_basis * Vector3(input.x, 0.0, input.y)


func _fit(height: float) -> void:
	_capsule.height = height
	collision.position.y = _capsule.height / 2.0
