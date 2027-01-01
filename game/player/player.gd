class_name Player
extends CharacterBody3D
## First-person body: mouse look, walking, sprinting, jumping, climbing and stepping up low ledges.
## Numbers come from docs/MOVEMENT_CONTROLS.md sections 1-2 and 4.

## A short line for the HUD, such as why a door will not open.
signal message_requested(message_key: String)

## Layer 2 "player": what triggers, monsters and the host read to find players.
const PLAYER_LAYER: int = 1 << 1
## Layer 5 "player_bodies": a standing, living player's body, solid only to the other players (their capsules meet
## and slide off each other). Off while hidden, riding, climbing or dead, so nobody bumps into a body that is not there.
const BODY_LAYER: int = 1 << 4
## Pressing into another player this long while hemmed in at both sides (a teammate standing in a doorway) lets the
## body through it. In the open it walks round instead.
const PASS_THROUGH_AFTER: float = 0.5
## Hemmed in: something solid this close on both sides of the way it is going.
const HEMMED_IN: float = 0.3
## A body passing through another stays so this long after it is clear of every other player.
const PASS_THROUGH_TAIL: float = 0.3
## Bodies closer than this (metres between their middles) are inside each other (spawned, revived or let out of a
## hiding place on the same spot): both pass through until apart, instead of being shoved out.
const INSIDE_ANOTHER: float = 0.45
## How fast a body inside another eases itself out (m/s); each owner moves only its own body, so both drift apart.
const EASE_APART_SPEED: float = 1.0
## Radians per pixel of mouse movement at sensitivity 1.0.
const MOUSE_RADIANS_PER_PIXEL: float = 0.001
const PITCH_LIMIT: float = deg_to_rad(85.0)
## How far ahead to look for the top of a step.
const STEP_PROBE_DISTANCE: float = 0.12
const MIN_STEP_RISE: float = 0.02
const STEP_TOLERANCE: float = 0.005
## Pushing against a wall slower than this costs no stamina.
const MIN_SPRINT_SPEED: float = 0.5
## The walk of somebody who looks at their phone.
const READING_PACE: float = 0.45
## Falling further than this shakes the camera.
const HARD_LANDING_HEIGHT: float = 2.0
const LANDING_TRAUMA: float = 0.15
## The feet come down at more than this (m/s): the eyes and the hands feel it (CameraFeel.land), the hands by this share.
const LANDING_FELT: float = 1.6
const LANDING_JOLT: float = 0.006
## Letting go of a sprint faster than this the soles skid (m/s), if the way turns by more than a right angle or so.
const SKID_FROM: float = 4.6
const SKID_TURN: float = 0.25
## Out of breath at a run a knee gives: so slow for so long.
const WEAK_PACE: float = 0.55
const WEAK_SECONDS: float = 0.45
## A kerb lifts the feet at once and the eyes in this time (seconds for half of it), at most this far behind (metres).
const KERB_EASE: float = 0.075
const KERB_MOST: float = 0.4
## Below this height a body is out of the world (the lowest floor of the game is the riverbed at -6 m).
const VOID_Y: float = -50.0
const CLIMB_UP_SECONDS: float = 0.45
const CLIMB_OVER_SECONDS: float = 0.25
## A climb is heard this far (MOVEMENT_CONTROLS.md section 2).
const CLIMB_NOISE_RADIUS: float = 4.0
## Knocked by a bike (RideBump): the push slides off this slowly (m/s², far less than stopping a walk), and the view
## rolls this far while the body is down (radians).
const SHOVE_FRICTION: float = 4.5
const SHOVE_SECONDS: float = 0.8
const DOWN_ROLL: float = 0.45
## Lying on the chest one has the ground before the eyes, and one's own palms on it (radians down; less with less camera shake).
const DOWN_FACE: float = 0.44
const DOWN_FACE_RATE: Vector2 = Vector2(5.5, 2.4)
var _faced: float = 0.0
const KNOCK_TRAUMA: float = 0.55
## How fast the right stick turns the view at full tilt, in mouse pixels per second.
const GAMEPAD_LOOK_PIXELS_PER_SECOND: float = 900.0
## How far a rider can turn their head away from the direction of travel (radians).
## Over a shoulder one looks down his back, at his heels.
const CARRIED_PITCH: float = -0.42
const RIDE_LOOK_LIMIT: float = 2.4
## One model per entry of PlayerRegistry.CHARACTERS.
const BODY_MODELS: Array[PackedScene] = [
	preload("res://assets/models/characters/timur_skater/timur_skater.glb"),
	preload("res://assets/models/characters/p2/char_p2.glb"),
	preload("res://assets/models/characters/p3/char_p3.glb"),
	preload("res://assets/models/characters/p4/char_p4.glb"),
]

@export var walk_speed: float = 3.74
@export var sprint_speed: float = 5.2
@export var crouch_speed: float = 1.4
@export var jump_height: float = 0.9
@export var jump_stamina_cost: float = 10.0
@export var backward_factor: float = 0.75
@export var strafe_factor: float = 0.9
@export var ground_acceleration: float = 12.0
@export var ground_deceleration: float = 14.0
@export var air_acceleration: float = 3.0
@export var step_height: float = 0.3

var is_sprinting: bool = false
## Where in its step this body is, on every peer: turned by the ground it covers (FootstepEmitter).
var gait: GaitClock = GaitClock.new()
## Turns the view away from the body's direction, in radians, on the owner's peer only (the driver's look back is PI).
## 0 = the camera looks where the body looks.
var view_yaw_offset: float = 0.0
## Field of view in degrees that replaces the setting while above 0 (the camcorder zoom); 0 = the setting rules.
var fov_override: float = 0.0

var is_climbing: bool = false
## Something holds this body by its clothes: it goes no faster than this (m/s; INF: nothing does; FenceSnag).
var pace_cap: float = INF
## How far the eyes are still behind the feet after a kerb, at the last tick and the one before it (metres, up above 0).
var _kerb: float = 0.0
var _kerb_before: float = 0.0
var _weak_left: float = 0.0
var _ran: bool = false
## Seconds left on the ground after a knock, and of the push sliding off (owner only).
var down_left: float = 0.0
var _shove_left: float = 0.0
## Owner: so long the shock of a fall or of the locusts is still heard in what these hands do (BikeBell), in seconds.
var shaken_left: float = 0.0
const SHAKEN_AFTER_FALL: float = 20.0
var _tumble: float = 0.0
## How long the body has pressed into another player, and how long it still passes through other players.
var _blocked_for: float = 0.0
var _passing_left: float = 0.0
var _inside_query: PhysicsShapeQueryParameters3D
## Index into PlayerRegistry.CHARACTERS.
var character: int = 0
## True while a menu such as the keypad has the player's attention.
var input_locked: bool = false
## A scene holds the player where they stand: no step, no jump, nothing used, but they look round freely (BridgeIntro).
var feet_locked: bool = false
## Something small before the face has every key: words are typed on the phone (PhoneScreen), the files of the camera are
## watched together (TapeCircle). No step, nothing used, thrown or put down meanwhile. Only on the owner's peer; whoever
## set it takes it back.
var key_owner: Node
## A hand on a door that is eased open has the feet too: they go along with the handle (world, metres a second). INF: free.
var door_step: Vector3 = Vector3.INF
## Caught: a spectator now, without a body that others can see or bump into.
var is_dead: bool = false
## The vehicle this player sits in, and the seat, or null. Only the owner's peer sets them.
var vehicle: Vehicle
var seat: int = 0
## Set on every peer while the farmer has this player in his hands (game/farmstead/farm_carry.gd): the body goes where
## he takes it and the player can only look about.
var carrier: CarrySeat
## Set on every peer while this player dreams (DreamDirector): the body lies where it is and does nothing.
var is_asleep: bool = false

@onready var inventory: Inventory = %Inventory
@onready var hiding: HideController = %Hiding
@onready var spectator: Spectator = %Spectator

var _pitch: float = 0.0
var _ride_look: float = 0.0
## In a seat: the eyes are leant out of their place by so much (world space, metres), to see past something (`FarmFinale`).
var eyes_leant: Vector3 = Vector3.ZERO
var _fall_start_height: float = 0.0
## Velocity before the last move was cut short by a collision.
var _approach_velocity: Vector3 = Vector3.ZERO
var _step_debt: float = 0.0
## Set when a vehicle seat is taken: the first ride tick moves the body to the seat in one jump.
var _snap_to_seat: bool = false
## The last place this body stood on a floor: where it is put back after falling out of the world.
var _last_floor_point: Vector3 = Vector3.ZERO
var _climb: Tween
var _spectated: Player

## The beam of the flashlight they carry, and the phone they always have.
@onready var flashlight: Flashlight = %Flashlight
@onready var pocket_light: PocketLight = PocketLight.create(self, %Head as Node3D)
@onready var animator: CharacterAnimator = %Animator
## The camcorder of the team while this player carries it.
@onready var camera_strap: CameraStrap = CameraStrap.create(self)
@onready var signals: HandSignals = HandSignals.create(self)
## Looking a thing over before the eyes; only the player at this machine has it, else null.
var inspect: ItemInspect

@onready var _head: Node3D = %Head
@onready var _stamina: Stamina = %Stamina
@onready var _stance: Stance = %Stance
@onready var _camera: Camera3D = %Camera


func _enter_tree() -> void:
	# Spawned players are named after their peer id. This must happen before _ready().
	if str(name).is_valid_int():
		set_multiplayer_authority(str(name).to_int())


func _ready() -> void:
	collision_layer = PLAYER_LAYER | BODY_LAYER
	collision_mask |= BODY_LAYER | CityTraffic.CAR_LAYER
	# Slide along whatever is in the way at any angle: a teammate's round body is met almost head-on.
	wall_min_slide_angle = 0.0
	if not is_multiplayer_authority():
		_become_remote()
		return
	_last_floor_point = global_position
	_stamina.exhausted.connect(_on_out_of_breath)
	_add_model(true)
	(%Flashlight as Flashlight).spare_own_body(CharacterAnimator.OWN_BODY_LAYER)
	_camera.make_current()
	inspect = ItemInspect.create(self, _camera)
	# The head follows the body by hand so that looking around has no delay.
	_head.top_level = true
	_head.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_update_head()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	_update_head()
	if is_multiplayer_authority() and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not is_dead:
		var stick: Vector2 = Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down")
		if stick != Vector2.ZERO:
			look(stick * GAMEPAD_LOOK_PIXELS_PER_SECOND * delta)


func _unhandled_input(event: InputEvent) -> void:
	var is_captured: bool = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and is_captured:
		look(motion.screen_relative)
	# PLACEHOLDER: Esc frees the mouse until the pause menu exists.
	elif event.is_action_pressed(&"pause"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.is_pressed() and not is_captured:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_multiplayer_authority() or vehicle != null or is_dead or input_locked or feet_locked or is_pushing():
		return
	if event.is_action_pressed(BikePush.ACTION):
		var push: BikePush = BikePush.nearest_free(self)
		if push != null:
			get_viewport().set_input_as_handled()
			push.request_take.rpc_id(1)
		elif BikePush.nearest_broken(self) != null:
			show_message(Vehicle.MSG_BIKES_BROKEN)


func _physics_process(delta: float) -> void:
	# Knocked down: the time on the ground runs out whatever the body does meanwhile.
	down_left = maxf(down_left - delta, 0.0)
	shaken_left = maxf(shaken_left - delta, 0.0)
	_weak_left = maxf(_weak_left - delta, 0.0)
	_kerb_before = _kerb
	_kerb *= pow(0.5, delta / KERB_EASE)
	_shove_left = maxf(_shove_left - delta, 0.0)
	if carrier != null:
		hang()
		return
	if is_climbing:
		return
	if is_asleep:
		velocity = Vector3(0.0, velocity.y + get_gravity().y * delta, 0.0)
		move_and_slide()
		return
	if vehicle != null:
		if is_instance_valid(vehicle) and vehicle.is_inside_tree():
			_ride(delta)
			return
		# The level was swapped under a rider (a chapter ends on the bike): the seat is gone, so stand up.
		vehicle = null
		input_locked = false
	if hiding.is_in_spot() or is_dead:
		velocity = Vector3.ZERO
		is_sprinting = false
		_stamina.tick(delta, false)
		return
	_stance.stand_only = is_pushing()
	_stance.is_down = down_left > 0.0
	_stance.is_rising = down_left <= Stance.RISES_FOR
	_stance.is_crawling = gait.crawls
	_stance.update(delta)
	var input: Vector2 = Vector2.ZERO
	if not input_locked and not feet_locked and not keys_go_elsewhere() and down_left <= 0.0:
		input = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	is_sprinting = _wants_to_sprint(input)
	_stamina.tick(delta, is_sprinting)
	_apply_movement(input, delta)
	_apply_jump_and_gravity(delta)
	var was_airborne: bool = not is_on_floor()
	var stood_at: Vector3 = global_position
	_move(delta)
	_ease_kerb(global_position.y - stood_at.y, was_airborne, delta)
	_track_fall(was_airborne)
	_recover_from_the_void()


## Crouched or lower, as every peer knows it.
func is_low() -> bool:
	return _stance.is_crouched if is_multiplayer_authority() else (get_node(^"Sync") as PlayerSync).net_crouched


func _move(delta: float) -> void:
	if _step_debt > 0.0:
		_step_debt -= Vector2(velocity.x, velocity.z).length() * delta
		return
	_approach_velocity = velocity
	# A cow or the farmer is not walked into: the part of the move into one is dropped and the body slides back out
	# (BodySeparation). Only for this move: afterwards the body keeps what it wanted, slid along what it hit.
	var own: Vector3 = velocity
	velocity = BodySeparation.keep_player_off_monsters(self, velocity, delta)
	var inside: Vector3 = _update_passing(delta)
	if inside.is_finite():
		var away: Vector3 = Vector3(global_position.x - inside.x, 0.0, global_position.z - inside.z)
		# Exactly on one spot: each peer's own way out, turned by its id, so two bodies never pick the same one.
		var own_way: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, float(get_multiplayer_authority()) * 2.4)
		velocity += (away.normalized() if away.length() > 0.01 else own_way) * EASE_APART_SPEED
	var separated: bool = velocity != own
	move_and_slide()
	if separated:
		velocity = BodySeparation.after_move(self, own)
	_try_step_up()


## Another peer's body: no input, no camera, just something to see.
func _become_remote() -> void:
	set_physics_process(false)
	set_process(false)
	set_process_unhandled_input(false)
	for part: Node in [_camera, %Interactor, %Breathing]:
		part.process_mode = Node.PROCESS_MODE_DISABLED
	# It sits under the camera, and goes on by itself on every peer: the dying beam, the rattle, the dead one thrown away.
	(%Flashlight as Flashlight).process_mode = Node.PROCESS_MODE_PAUSABLE
	(%Flashlight as Flashlight).set_process_unhandled_input(false)
	(%Interactor as Interactor).enabled = false
	_add_model(false)


## The same model for everyone; its owner sees it without the head.
func _add_model(is_own: bool) -> void:
	var model: Node3D = BODY_MODELS[character].instantiate()
	if model.find_children("*", "Skeleton3D", true, false).size() > 0 and HumanRig.is_human(model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D):
		# The human rig faces +Z: it stands in a holder the animator turns and moves, half a turn inside it.
		HumanRig.prepare(model)
		model.rotation.y = HumanRig.MODEL_YAW
		var holder: Node3D = Node3D.new()
		holder.name = "Model"
		holder.add_child(model)
		%Body.add_child(holder)
		PsxMaterial.apply_to(holder)
		HeroLook.dress(holder)
		(%Animator as CharacterAnimator).setup(holder, is_own)
	else:
		%Body.add_child(model)
		PsxMaterial.apply_to(model)
		HeroLook.dress(model)
		(%Animator as CharacterAnimator).setup(model, is_own)
	(%Body as Node3D).visible = true
	var name_tag: Label3D = %NameTag
	name_tag.text = PlayerRegistry.CHARACTERS[character]
	name_tag.visible = not is_own


## The name over the head, never over one's own.
func show_name(on: bool) -> void:
	(%NameTag as Label3D).visible = on and not is_multiplayer_authority()


func _show_head_of(other: Player, is_shown: bool) -> void:
	if is_instance_valid(other):
		(other.get_node(^"%Animator") as CharacterAnimator).show_head(is_shown)


## The eyes of the player at this machine.
func camera() -> Camera3D:
	return _camera


## Dies or comes back to life; on every peer.
func set_dead(dead: bool) -> void:
	is_dead = dead
	collision_layer = 0 if dead else PLAYER_LAYER | BODY_LAYER
	apply_solid(wants_solid())
	(%Body as Node3D).visible = not dead
	if dead:
		hiding.reset()
		var light: Flashlight = %Flashlight
		light.set_on(false)
		light.locked_off = true
		velocity = Vector3.ZERO
		_stamina.forget_snacks()
	else:
		(%Flashlight as Flashlight).locked_off = false


## Where this player's eyes are and look: the camera for the owner, the head for others (where it is drawn between
## physics ticks, so what is placed from it each frame keeps step with the drawn body).
func view_transform() -> Transform3D:
	if is_multiplayer_authority():
		return _camera.global_transform
	var shown: Transform3D = RigMeasure.shown(_head)
	if carrier != null:
		shown.origin = carrier.eye_place()
	return shown


## The eyes the hands are held before: for the owner as the picture is drawn, shaking or not, so that a shock shakes the
## world and not what is in the hands.
func hands_view() -> Transform3D:
	if is_multiplayer_authority() and _camera.is_inside_tree():
		return _camera.get_camera_transform()
	return view_transform()


## At the wheel (the handlebar of a bike leaves a hand free).
func is_driving() -> bool:
	return vehicle != null and is_instance_valid(vehicle) and vehicle.kind != Vehicle.Kind.BIKE and seat == 0


## A page, the backpack or the till has the keys now: nothing is taken out behind it.
func keys_are_taken() -> bool:
	return NotebookPanel.blocks_interaction() or BackpackPanel.is_open or keys_go_elsewhere() or (input_locked and vehicle == null)


func keys_go_elsewhere() -> bool:
	return is_instance_valid(key_owner)


## Turns the body (left/right) and the head (up/down) by a mouse movement in pixels.
func look(mouse_delta: Vector2) -> void:
	if is_asleep:
		return
	var scale_factor: float = Settings.mouse_sensitivity * MOUSE_RADIANS_PER_PIXEL
	if inspect != null and inspect.is_open():
		inspect.turn(mouse_delta * scale_factor)
		return
	var vertical: float = -mouse_delta.y if Settings.invert_y else mouse_delta.y
	turn_view(-mouse_delta.x * scale_factor, -vertical * scale_factor)


## Turns the body and the head by angles (radians), within what a seat, a carrier and a hiding place allow.
func turn_view(yaw: float, pitch: float, rider_limit: float = RIDE_LOOK_LIMIT) -> void:
	if vehicle != null or carrier != null:
		# Somebody who has just turned to a seat may still look further back than a seated one can.
		var limit: float = maxf(rider_limit, absf(_ride_look))
		_ride_look = clampf(_ride_look + yaw, -limit, limit)
	else:
		rotate_y(yaw)
	_pitch = clampf(_pitch + pitch, -PITCH_LIMIT, PITCH_LIMIT)
	hiding.limit_look()


## Where the eyes are headed (radians, as `rotation.y`), with all that `turn_view` has been told. A seat turns the body in its next physics tick only, so at
## many frames a second the picture is behind this: whoever turns the eyes to a point every frame measures from here, or turns the same angle twice.
func view_heading() -> float:
	var body: float = global_rotation.y
	if vehicle != null and is_instance_valid(vehicle):
		body = _seat_heading()
	elif carrier != null:
		body += _ride_look
	return body + view_yaw_offset


func _seat_heading() -> float:
	return vehicle.rotation.y + vehicle.seat_yaw(seat) + _ride_look


## Shows a HUD line to whoever plays this body.
## Alive, awake, in nobody's hands and in no hiding place: whoever is not works at nothing.
func has_free_hands() -> bool:
	return not is_dead and not is_asleep and carrier == null and not hiding.is_in_spot()


func show_message(message_key: String) -> void:
	if is_multiplayer_authority():
		message_requested.emit(message_key)
	elif multiplayer.get_peers().has(get_multiplayer_authority()):
		_receive_message.rpc_id(get_multiplayer_authority(), message_key)


@rpc("any_peer", "call_remote", "reliable")
func _receive_message(message_key: String) -> void:
	if multiplayer.get_remote_sender_id() == 1:
		message_requested.emit(message_key)


## Sits down in a vehicle: carried along by it, free to look around but not to walk.
func board(ride: Vehicle, seat_index: int) -> void:
	if ride.kind == Vehicle.Kind.BIKE and global_position.distance_to(ride.global_position) < CharacterAnimator.GO_FARTHEST:
		ease_view(CharacterAnimator.GO_SECONDS[CharacterAnimator.Place.SADDLE])
	vehicle = ride
	seat = seat_index
	# Back in a saddle is back on one's feet.
	down_left = 0.0
	_shove_left = 0.0
	_snap_to_seat = true
	_ride_look = ride.first_look(self, seat_index)
	input_locked = true
	velocity = Vector3.ZERO
	hiding.reset()


## Gets off at a point beside the vehicle.
func leave_vehicle(at: Vector3) -> void:
	var ride: Vehicle = vehicle
	vehicle = null
	input_locked = false
	if ride != null:
		rotation.y = ride.rotation.y + ride.seat_yaw(seat) + _ride_look
	global_position = FreeSpot.near(self, at, ride if is_instance_valid(ride) else null)
	velocity = Vector3.ZERO
	# A jump from the seat to the ground, not a glide through the vehicle's wall.
	reset_physics_interpolation()


func _ride(delta: float) -> void:
	_ride_look = vehicle.ease_look(self, _ride_look, delta)
	global_position = vehicle.place_of(self)
	rotation.y = _seat_heading()
	velocity = Vector3.ZERO
	is_sprinting = false
	# In the saddle one gets one's breath back as standing still, and tires one's legs standing on the pedals; both only before
	# the thorns, as the chase and the hunt in the corn are measured without.
	if vehicle.is_easy():
		_stamina.tick(delta, false)
		# Whoever is held back for the others (`Vehicle.hold_back`) gets nothing for it, and pays nothing.
		_stamina.tick_legs(delta, vehicle.is_dashing and vehicle.speed > vehicle.max_speed)
	if _snap_to_seat:
		_snap_to_seat = false
		reset_physics_interpolation()


func set_pitch(value: float) -> void:
	_pitch = value


## Carried: the eyes are drawn back to straight ahead (a share of the way).
func ease_ride_look(share: float) -> void:
	_ride_look = lerpf(_ride_look, 0.0, share)


## How far up or down the player looks, in radians.
func get_pitch() -> float:
	return _pitch


## Every peer: somebody takes this player off their feet. Whatever they were doing ends here: a climb, a hiding place, a
## seat, a page they were reading.
func be_carried(by: CarrySeat) -> void:
	if _climb != null:
		_climb.kill()
	is_climbing = false
	is_sprinting = false
	vehicle = null
	velocity = Vector3.ZERO
	hiding.reset()
	carrier = by
	_ride_look = 0.0
	collision_layer = 0
	apply_solid(false)
	var light: Flashlight = %Flashlight
	light.set_on(false)
	light.is_out = false
	light.locked_off = true
	if is_multiplayer_authority():
		input_locked = true
		if by.pose == CarrySeat.Pose.SHOULDER:
			_pitch = CARRIED_PITCH
		NotebookPanel.close_page()


## Every peer: the body where the one who carries it has it now.
func hang() -> void:
	global_transform = carrier.body_place()
	velocity = Vector3.ZERO
	_last_floor_point = global_position


## Every peer: back on their own feet at a spot, with everything a free player can do.
func put_down(at: Vector3, yaw: float) -> void:
	carrier = null
	input_locked = is_asleep and is_multiplayer_authority()
	velocity = Vector3.ZERO
	_step_debt = 0.0
	_ride_look = 0.0
	_pitch = 0.0
	global_transform = Transform3D(Basis(Vector3.UP, yaw), at)
	_last_floor_point = at
	_fall_start_height = at.y
	hiding.reset()
	(%Flashlight as Flashlight).locked_off = is_dead or is_asleep
	if not is_dead:
		collision_layer = PLAYER_LAYER | BODY_LAYER
	(%Animator as CharacterAnimator).face(yaw)
	reset_physics_interpolation()


## Every peer: falls asleep where the body is, or wakes and gets up (DreamDirector). The sleeper's own view is the dream's.
func set_asleep(asleep: bool) -> void:
	if is_asleep == asleep:
		return
	is_asleep = asleep
	velocity = Vector3.ZERO
	is_sprinting = false
	var light: Flashlight = %Flashlight
	if asleep:
		hiding.reset()
		light.set_on(false)
	light.locked_off = asleep or is_dead
	(%Animator as CharacterAnimator).asleep = asleep
	if not is_multiplayer_authority():
		return
	input_locked = asleep
	_pitch = 0.0
	if asleep:
		NotebookPanel.close_page()
	else:
		# The eyes open on the floor and get up with the body.
		down_left = maxf(down_left, CharacterAnimator.GET_UP_SECONDS)
		_tumble = 1.0
		_camera.make_current()


## The host moves a player to a spawn point, for example in a new room.
@rpc("any_peer", "call_local", "reliable")
func respawn(at: Vector3) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	if _climb != null:
		_climb.kill()
	is_climbing = false
	velocity = Vector3.ZERO
	pace_cap = INF
	pull_back(0.0)
	_kerb = 0.0
	_step_debt = 0.0
	_pitch = 0.0
	rotation = Vector3.ZERO
	hiding.reset()
	_stamina.forget_snacks()
	set_asleep(false)
	input_locked = false
	# A scene that held everybody lets go of the living only.
	feet_locked = false
	fov_override = 0.0
	if carrier != null:
		put_down(at, 0.0)
	vehicle = null
	# Never into a wall, wherever the caller sends them.
	at = FreeSpot.near(self, at)
	(%Animator as CharacterAnimator).face(0.0)
	global_position = at
	_last_floor_point = at
	_fall_start_height = at.y
	reset_physics_interpolation()


## True if a standing body has room with its feet at this point.
func fits_at(feet: Vector3) -> bool:
	var shape: CapsuleShape3D = CapsuleShape3D.new()
	shape.radius = 0.3
	shape.height = Stance.STAND_HEIGHT
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	query.transform = Transform3D(Basis(), feet + Vector3.UP * (Stance.STAND_HEIGHT / 2.0 + 0.05))
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## Moves up and over a ledge. The caller has checked that the target is free.
func climb_to(target: Vector3) -> void:
	# Scrambling over a ledge makes a small noise at the start (MOVEMENT_CONTROLS.md section 2).
	_report_climb()
	(get_node(^"Sync") as PlayerSync).gesture(&"climb", target)
	is_climbing = true
	is_sprinting = false
	velocity = Vector3.ZERO
	_climb = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	var above: Vector3 = Vector3(global_position.x, target.y + 0.05, global_position.z)
	_climb.tween_property(self, "global_position", above, CLIMB_UP_SECONDS)
	_climb.tween_property(self, "global_position", target + Vector3.UP * 0.05, CLIMB_OVER_SECONDS)
	_climb.tween_callback(func() -> void: is_climbing = false)


func _report_climb() -> void:
	if multiplayer.is_server():
		NoiseSystem.report(global_position, CLIMB_NOISE_RADIUS, NoiseSystem.Kind.CLIMB, get_multiplayer_authority())
	elif is_multiplayer_authority():
		_climb_noise.rpc_id(1, global_position)


## Host: a client scrambled over a ledge (the noise is made where the host sees the body, never where the client says).
@rpc("any_peer", "call_remote", "reliable")
func _climb_noise(_at: Vector3) -> void:
	if multiplayer.is_server() and multiplayer.get_remote_sender_id() == get_multiplayer_authority():
		NoiseSystem.report(global_position, CLIMB_NOISE_RADIUS, NoiseSystem.Kind.CLIMB, get_multiplayer_authority())


func _apply_jump_and_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
		return
	var can_jump: bool = not _stance.is_crouched and not _stamina.is_exhausted and not is_pushing() and not pocket_light.is_reading and down_left <= 0.0
	if can_jump and not input_locked and not feet_locked and not keys_go_elsewhere() and Input.is_action_just_pressed(&"jump"):
		velocity.y = sqrt(2.0 * get_gravity().length() * jump_height)
		_stamina.spend(jump_stamina_cost)


## A body that left the map (a gap in the level, the edge of the steppe) is put back where it last stood.
func _recover_from_the_void() -> void:
	if is_on_floor():
		_last_floor_point = global_position
	elif global_position.y < VOID_Y:
		global_position = _last_floor_point + Vector3.UP * 0.3
		velocity = Vector3.ZERO
		_fall_start_height = global_position.y
		reset_physics_interpolation()


func _track_fall(was_airborne: bool) -> void:
	if not is_on_floor():
		_fall_start_height = maxf(_fall_start_height, global_position.y)
		return
	if was_airborne:
		var speed: float = -_approach_velocity.y
		if speed > LANDING_FELT:
			_camera.land(speed)
			animator.shock(speed * LANDING_JOLT)
		if _fall_start_height - global_position.y > HARD_LANDING_HEIGHT:
			_camera.add_trauma(LANDING_TRAUMA)
	_fall_start_height = global_position.y


## A step up or down on the ground (a kerb, a stair) moves the feet in one tick; the eyes roll over it.
func _ease_kerb(up: float, was_airborne: bool, delta: float) -> void:
	if was_airborne or not is_on_floor():
		return
	# What a slope gives by itself is no kerb.
	var slope: float = Vector2(_approach_velocity.x, _approach_velocity.z).length() * delta * tan(floor_max_angle)
	var hop: float = signf(up) * maxf(absf(up) - slope, 0.0)
	if absf(hop) > MIN_STEP_RISE and absf(hop) < KERB_MOST:
		_kerb = clampf(_kerb + up, -KERB_MOST, KERB_MOST)


## The legs have nothing left: one knee gives, a heavy step, and on.
func _on_out_of_breath() -> void:
	if vehicle != null or carrier != null or is_dead or hiding.is_in_spot() or not is_on_floor() or not gait.is_going:
		return
	_weak_left = WEAK_SECONDS
	var side: int = RigMeasure.LEFT if gait.phase < 0.5 else RigMeasure.RIGHT
	_camera.buckle(side)
	animator.shock(0.02)
	%Breathing.call(&"let_out")


var _push_eye: float = 0.0
## On the knees at some low work the body leans in to it by so much (metres), so fast (metres a second).
const LEAN_IN: float = 0.28
const LEAN_SPEED: float = 1.4
## How far ahead on the knees now: the Interactor brings the eyes nearer to work that is out of an arm's reach.
var lean_ahead: float = LEAN_IN
var _lean_in: float = 0.0
## The view turns to where a seat or a hiding place faces, it is not cut there: from this heading, for so long, beginning
## after a share of the time.
var _turn_from: float = 0.0
var _turn_left: float = 0.0
var _turn_total: float = 1.0
var _turn_after: float = 0.0


## The owner's body is about to be turned by something else than their hand.
func ease_view(seconds: float, after: float = 0.0) -> void:
	_turn_from = _head.global_rotation.y
	_turn_left = seconds
	_turn_total = seconds
	_turn_after = after


## The heading of the eyes on its way from the old one to `wanted`.
func _eased_heading(wanted: float) -> float:
	if _turn_left <= 0.0:
		return wanted
	_turn_left -= get_process_delta_time()
	return lerp_angle(_turn_from, wanted, smoothstep(_turn_after, 1.0, 1.0 - maxf(_turn_left, 0.0) / _turn_total))


## A jolt of this player's own camera (something heavy hits or breaks near them).
func shake(amount: float) -> void:
	_camera.add_trauma(amount)


## The same for as long as it goes on: every frame anew.
func tremble(level: float) -> void:
	_camera.hold_trauma(level)


func _update_head() -> void:
	var feet: Vector3 = get_global_transform_interpolated().origin
	var eyes: Vector3 = feet + Vector3.UP * _stance.eye_height
	var riding: float = animator.eye_weight()
	eyes += animator.ride_slide()
	eyes.y -= lerpf(_kerb_before, _kerb, Engine.get_physics_interpolation_fraction())
	if riding > 0.0:
		# On a bike or in a seat the eyes are the rider's real head, not a standing person's.
		eyes = eyes.lerp(animator.ride_eye(), riding) + eyes_leant * riding
	if hiding.blend > 0.0 and hiding.spot != null:
		eyes = eyes.lerp(hiding.spot.view_position(hiding.slot), hiding.blend)
	# Walking a bike the eyes come forward over the handlebar, so they are not inside the own chest. Still well
	# within the body's capsule, so no wall is nearer to them than before.
	_push_eye = move_toward(_push_eye, BikePush.EYE_FORWARD if is_pushing() else 0.0, get_process_delta_time())
	_lean_in = move_toward(_lean_in, lean_ahead if _stance.kneels else 0.0, get_process_delta_time() * LEAN_SPEED)
	animator.own_ahead = _lean_in
	eyes -= global_basis.z * (_push_eye + _lean_in)
	_head.global_position = eyes
	if carrier != null:
		_head.global_position = carrier.eye_place()
	var watched: Player = spectator.target() if is_dead else null
	if watched != null:
		_head.global_transform = watched.view_transform()
	if watched != _spectated:
		_show_head_of(_spectated, true)
		_show_head_of(watched, false)
		_spectated = watched
	_tumble = move_toward(_tumble, 1.0 if down_left > 0.0 else 0.0, get_process_delta_time() * 2.5)
	if watched == null:
		var roll: float = DOWN_ROLL * smoothstep(0.0, 1.0, _tumble)
		_faced = move_toward(_faced, 1.0 if gait.lies else 0.0, get_process_delta_time() * (DOWN_FACE_RATE.x if gait.lies else DOWN_FACE_RATE.y))
		var face_down: float = DOWN_FACE * clampf(Settings.camera_shake, 0.0, 1.0) * smoothstep(0.0, 1.0, _faced)
		_head.global_rotation = Vector3(maxf(_pitch - face_down, -PI * 0.49), _eased_heading(global_rotation.y) + view_yaw_offset + (_ride_look if carrier != null else 0.0), roll)


## Sprinting works forward and diagonally, and only while the body really moves.
func _wants_to_sprint(input: Vector2) -> bool:
	if not Input.is_action_pressed(&"sprint") or input.y >= 0.0:
		return false
	# Nobody runs with a heavy thing in both hands, nor with the eyes on the phone.
	if _stamina.is_exhausted or _stance.is_crouched or is_pushing() or pocket_light.is_reading or inventory.model.heavy != "":
		return false
	var real: Vector3 = get_real_velocity()
	return Vector2(real.x, real.z).length() > MIN_SPRINT_SPEED


func _target_velocity(input: Vector2) -> Vector3:
	if door_step.is_finite():
		return door_step
	if is_sprinting:
		var direction: Vector3 = Vector3(input.x, 0.0, input.y).normalized()
		return global_basis * direction * sprint_speed * inventory.speed_factor() * _stamina.haste_factor()
	var forward_factor: float = backward_factor if input.y > 0.0 else 1.0
	var local: Vector3 = Vector3(input.x * strafe_factor, 0.0, input.y * forward_factor)
	var speed: float = crouch_speed if _stance.is_crouched else walk_speed
	if is_pushing():
		speed *= BikePush.PACE
	elif pocket_light.is_reading:
		speed *= READING_PACE
	if _weak_left > 0.0:
		speed *= WEAK_PACE
	return global_basis * local * speed * inventory.speed_factor() * _stamina.haste_factor()


## Where the player at this machine wants to go now (world, flat, up to 1).
func wished_way() -> Vector3:
	if input_locked or feet_locked or keys_go_elsewhere() or down_left > 0.0:
		return Vector3.ZERO
	var input: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	return global_basis * Vector3(input.x, 0.0, input.y)


## The clothes are caught: the view is held back by a share of what it can be (0: free).
func pull_back(share: float) -> void:
	_camera.tug = share


## Suddenly free, the weight falls forward.
func lurch() -> void:
	_camera.skid()
	animator.shock(0.02)


func _apply_movement(input: Vector2, delta: float) -> void:
	var target: Vector3 = _target_velocity(input).limit_length(pace_cap)
	_feel_the_stop(target)

	var rate: float = air_acceleration
	if is_on_floor():
		rate = ground_deceleration if input.is_zero_approx() else ground_acceleration
	if _shove_left > 0.0:
		# Pushed off one's feet: the push slides off, the legs cannot stop it at once.
		rate = SHOVE_FRICTION
	var flat: Vector3 = Vector3(velocity.x, 0.0, velocity.z).move_toward(target, rate * delta)
	velocity.x = flat.x
	velocity.z = flat.z


## A sprint is let go of, or turned round, at full speed: the soles skid. How fast the body really stops stays as it is.
func _feel_the_stop(target: Vector3) -> void:
	var flat: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	if is_sprinting:
		_ran = true
	elif _ran:
		if not is_on_floor() or flat.length() < SKID_FROM or target.dot(flat) > SKID_TURN * flat.length_squared():
			_ran = flat.length() >= SKID_FROM
			return
		_ran = false
		_camera.skid()
		animator.shock(0.012)
		(%Footsteps as FootstepEmitter).skid()


## The host: something hit this body (a bike, RideBump). It is pushed by `push` (m/s) and, for `down` seconds, lies
## where it lands, the view low and rolled. Sent to the owner, who moves the body; everyone else sees it crouch low.
@rpc("any_peer", "call_local", "reliable")
func knock(push: Vector3, down: float) -> void:
	if multiplayer.get_remote_sender_id() != 1 or not push.is_finite() or not is_finite(down) or is_dead:
		return
	push = push.limit_length(RideBump.MAX_CHANGE)
	down = clampf(down, 0.0, RideBump.DOWN_MAX)
	if vehicle != null or carrier != null or hiding.is_in_spot():
		return
	velocity.x = push.x
	velocity.z = push.z
	velocity.y = maxf(velocity.y, push.y)
	_shove_left = SHOVE_SECONDS
	down_left = maxf(down_left, down)
	if down > 0.0:
		shaken_left = maxf(shaken_left, SHAKEN_AFTER_FALL)
	is_sprinting = false
	if is_multiplayer_authority():
		_camera.add_trauma(KNOCK_TRAUMA if down > 0.0 else KNOCK_TRAUMA * 0.4)


## True while this player walks a bike by the handlebar.
func is_pushing() -> bool:
	return is_inside_tree() and BikePush.of_peer(get_multiplayer_authority(), get_tree()) != null


## The host puts this player on their feet at a spot (getting off a bike to walk it).
@rpc("any_peer", "call_local", "reliable")
func stand_at(at: Vector3) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	global_position = FreeSpot.near(self, at)
	velocity = Vector3.ZERO
	reset_physics_interpolation()


## Lifts the body onto a ledge no higher than step_height. Returns true if it stepped.
## It looks at what the last move bumped into, so angled approaches and side walls work.
func _try_step_up() -> bool:
	var wish: Vector3 = Vector3(_approach_velocity.x, 0.0, _approach_velocity.z)
	if not is_on_floor() or velocity.y > 0.0 or wish.is_zero_approx():
		return false
	for i: int in get_slide_collision_count():
		var collision: KinematicCollision3D = get_slide_collision(i)
		for j: int in collision.get_collision_count():
			var normal: Vector3 = collision.get_normal(j)
			# Floors and walkable slopes are already handled by move_and_slide().
			if normal.angle_to(Vector3.UP) <= floor_max_angle:
				continue
			var into: Vector3 = -Vector3(normal.x, 0.0, normal.z).normalized()
			if into.dot(wish) > 0.0 and _step_onto(into):
				return true
	return false


func _step_onto(direction: Vector3) -> bool:
	var lift: Vector3 = Vector3.UP * step_height
	var probe: Vector3 = direction * STEP_PROBE_DISTANCE
	var raised: Transform3D = global_transform.translated(lift)
	if test_move(global_transform, lift) or test_move(raised, probe):
		return false
	var above: Transform3D = raised.translated(probe)
	var landing: KinematicCollision3D = KinematicCollision3D.new()
	if not test_move(above, -lift, landing):
		return false
	if landing.get_normal().angle_to(Vector3.UP) > floor_max_angle:
		return false
	var rise: float = landing.get_position().y - global_position.y
	if rise < MIN_STEP_RISE or rise > step_height + STEP_TOLERANCE:
		return false
	global_position = above.origin + landing.get_travel()
	apply_floor_snap()
	# The step moved further than one tick of walking: wait out the difference.
	velocity = Vector3(_approach_velocity.x, 0.0, _approach_velocity.z)
	var tick_distance: float = velocity.length() / Engine.physics_ticks_per_second
	_step_debt = maxf(STEP_PROBE_DISTANCE - tick_distance, 0.0)
	return true


## True in a vehicle seat; works for remote players too (their seat is found from the vehicles).
func is_riding() -> bool:
	return ride() != null


## What this player sits in, or null, whoever asks: `vehicle` is known only to its owner.
func ride() -> Vehicle:
	return vehicle if is_instance_valid(vehicle) else Vehicle.of_peer(get_multiplayer_authority(), get_tree())


## The owner's word on whether this body is solid to the other players now (see BODY_LAYER); PlayerSync sends it, so
## every peer agrees (climbing and the last moment in a hiding place are only known to the owner).
func wants_solid() -> bool:
	return not is_dead and not is_asleep and carrier == null and not is_climbing and not hiding.is_in_spot() and not is_riding() and _passing_left <= 0.0 \
			and not key_owner is TapeCircle


## On every peer, each tick: the body is solid to the other players as its owner says (never while dead).
func apply_solid(solid: bool) -> void:
	var on: bool = solid and collision_layer != 0
	if get_collision_layer_value(5) != on:
		set_collision_layer_value(5, on)


## Owner, before each move: lets the body through other players while it is inside one or has pressed into one (on
## the last moves) for a while, and solid again once it is clear.
func _update_passing(delta: float) -> Vector3:
	var pressing: bool = false
	for i: int in get_slide_collision_count():
		var hit: KinematicCollision3D = get_slide_collision(i)
		# Still trying to go into the other one (the slide leaves little speed, so any push in counts).
		pressing = pressing or (hit.get_collider() is Player and _approach_velocity.dot(-hit.get_normal()) > 0.05)
	pressing = pressing and _is_hemmed_in()
	_blocked_for = _blocked_for + delta if pressing else maxf(_blocked_for - delta * 0.5, 0.0)
	var inside: Vector3 = _inside_another_player()
	if _blocked_for >= PASS_THROUGH_AFTER or inside.is_finite():
		_passing_left = PASS_THROUGH_TAIL
	elif _passing_left > 0.0:
		_passing_left -= delta
	if get_collision_mask_value(5) != (_passing_left <= 0.0):
		set_collision_mask_value(5, _passing_left <= 0.0)
	return inside


## Whether the body has no room to step aside: something solid within HEMMED_IN on both sides of its way.
func _is_hemmed_in() -> bool:
	var way: Vector3 = Vector3(_approach_velocity.x, 0.0, _approach_velocity.z)
	if way.length() < 0.01:
		return false
	var side: Vector3 = way.normalized().cross(Vector3.UP) * HEMMED_IN
	return test_move(global_transform, side) and test_move(global_transform, -side)


## Where the middle of another player this body is inside of stands, or INF.
func _inside_another_player() -> Vector3:
	if _inside_query == null:
		var probe: SphereShape3D = SphereShape3D.new()
		probe.radius = INSIDE_ANOTHER - 0.3
		_inside_query = PhysicsShapeQueryParameters3D.new()
		_inside_query.shape = probe
		_inside_query.collision_mask = BODY_LAYER
	_inside_query.exclude = [get_rid()]
	# A ball at chest height: it touches another capsule (radius 0.3) only when the middles are this close.
	_inside_query.transform = Transform3D(Basis(), global_position + Vector3.UP * 1.0)
	var hits: Array[Dictionary] = get_world_3d().direct_space_state.intersect_shape(_inside_query, 1)
	return (hits[0]["collider"] as Node3D).global_position if not hits.is_empty() else Vector3.INF
