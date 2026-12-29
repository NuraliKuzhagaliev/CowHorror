extends GutTest
## Low work on the knees, with the real key: wherever one stands before the truck, the eyes stay on the thing while the
## body goes down and leans in, and what is held is not lost for something else (the cab's door).

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const ITEM: PackedScene = preload("res://game/items/world_item.tscn")

var _pickup: FarmPickup
var _player: Player


func before_each() -> void:
	var ground: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(60.0, 1.0, 60.0)
	shape.shape = box
	ground.add_child(shape)
	add_child_autofree(ground)
	ground.global_position = FarmPickup.AT * Vector3(1.0, 0.0, 1.0) + Vector3.DOWN * 0.5
	var level: Node3D = add_child_autofree(Node3D.new()) as Node3D
	level.name = "LowWorkLevel"
	_pickup = FarmPickup.create(level, StandardMaterial3D.new())
	_pickup._apply_all(false, [])
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	add_child_autofree(_player)
	await wait_physics_frames(3)


func after_each() -> void:
	Input.action_release(&"interact")


func _carry(kind: String) -> void:
	var item: WorldItem = ITEM.instantiate() as WorldItem
	item.name = "Thing_%s" % kind
	item.data = N2Items.data(kind)
	add_child_autofree(item)
	_player.inventory.pick_up(item)
	await wait_seconds(0.4)


## Stands so far out from the side of the truck and so far along it, looks at the point and holds the key: how much of the
## work was done in so many seconds, and when the hand first lost it (-1: never).
func _hold(step: FarmsteadRules.Step, out: float, along: float, seconds: float) -> Vector2:
	var point: RepairPoint = _pickup._points[step]
	point.start_over()
	var car: Transform3D = _pickup.vehicle.global_transform
	var side: Vector3 = car.basis.x.normalized()
	var place: Vector3 = point.global_position + side * out + car.basis.z.normalized() * along
	_player.global_position = Vector3(place.x, 0.02, place.z)
	_player.velocity = Vector3.ZERO
	var to: Vector3 = point.global_position - (_player.global_position + Vector3.UP * Stance.STAND_EYE)
	_player.rotation.y = atan2(-to.x, -to.z)
	_player.set_pitch(atan2(to.y, Vector2(to.x, to.z).length()))
	await wait_seconds(0.25)
	var hand: Interactor = _player.get_node(^"%Interactor") as Interactor
	assert_eq(hand.focus, point.interactable(), "it is before the eyes at %.2f m" % out)
	Input.action_press(&"interact")
	var lost: float = -1.0
	var best: float = 0.0
	for tick: int in int(seconds * 60.0):
		await wait_physics_frames(1)
		best = maxf(best, point.interactable().progress)
		if tick > 6 and lost < 0.0 and hand._holding != point.interactable():
			lost = tick / 60.0
	Input.action_release(&"interact")
	await wait_seconds(0.5)
	return Vector2(best, lost)


func test_the_jack_is_not_lost_from_anywhere_before_the_wheel() -> void:
	await _carry("pickup_jack")
	for out: float in [0.8, 0.95, 1.1, 1.3]:
		for along: float in [0.0, 0.4]:
			var got: Vector2 = await _hold(FarmsteadRules.Step.JACK_UP, out, along, 1.4)
			assert_eq(got.y, -1.0, "held from %.2f m, %.1f along" % [out, along])
			assert_gt(got.x, 0.3, "and it goes on: %.2f m, %.1f along" % [out, along])


func test_the_wheel_goes_on_from_anywhere_before_the_hub() -> void:
	_pickup._apply_all(false, [FarmsteadRules.Step.JACK_UP, FarmsteadRules.Step.NUTS])
	await _carry("pickup_wheel")
	for out: float in [0.95, 1.1, 1.3]:
		for along: float in [0.0, 0.3]:
			var got: Vector2 = await _hold(FarmsteadRules.Step.WHEEL_ON, out, along, 1.2)
			assert_eq(got.y, -1.0, "held from %.2f m, %.1f along" % [out, along])


## Nobody is bound to it longer than the way down takes: then the eyes are free, and up again they are free too.
func test_the_eyes_are_free_again() -> void:
	await _carry("pickup_jack")
	await _hold(FarmsteadRules.Step.JACK_UP, 1.1, 0.0, 1.0)
	_player.set_pitch(0.3)
	await wait_seconds(0.3)
	assert_almost_eq(_player.get_pitch(), 0.3, 0.01)
