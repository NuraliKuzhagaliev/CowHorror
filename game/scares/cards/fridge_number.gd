class_name FridgeNumber
extends ScareCard
## An oddity of the shop: one door of the lit fridges is misted over from the inside, and with a finger somebody has written
## a number there: one more than there are of them, Arman counted. Nobody sees it come; it stays there. Later the cashier
## counts them and gets the same.

const ID: String = "fridge_number"
## Between these two the row of doors stands (model coordinates): a look from the first towards the second meets the glass.
const FROM: Vector3 = Vector3(1576.2, 10.55, -103.4)
const TO: Vector3 = Vector3(1575.9, 10.55, -108.0)
const SIZE: Vector2 = Vector2(0.74, 1.3)
const OFF_THE_GLASS: float = 0.012
## Nobody may be nearer than this when it comes (metres).
const FAR: float = 5.0
const PIXELS: Vector2i = Vector2i(56, 98)
const MIST: Color = Color(0.74, 0.82, 0.86, 0.97)
## Where the finger went one sees into the dark of the fridge.
const WET: Color = Color(0.03, 0.05, 0.06, 0.92)
## Where the figure begins on the pane, and a step of its field (pixels).
const START: Vector2 = Vector2(12.0, 22.0)
const GROWN: float = 8.0
const NODE_NAME: String = "FridgeNumber"
## The strokes of the figures on a field of 4 by 6, as a finger draws them; the shaky hand comes from the paint.
const STROKES: Dictionary[int, Array] = {
	2: [Vector2(0.2, 1.2), Vector2(1.6, 0.0), Vector2(3.5, 0.9), Vector2(3.2, 2.6), Vector2(0.1, 5.8), Vector2(4.0, 5.6)],
	3: [Vector2(0.2, 0.4), Vector2(3.4, 0.2), Vector2(1.5, 2.6), Vector2(3.6, 3.7), Vector2(2.6, 5.7), Vector2(0.1, 5.4)],
	4: [Vector2(1.6, 0.0), Vector2(0.1, 3.6), Vector2(4.0, 3.4), Vector2(3.0, 1.8), Vector2(2.8, 6.0)],
	5: [Vector2(3.7, 0.1), Vector2(0.6, 0.3), Vector2(0.4, 2.6), Vector2(3.3, 2.7), Vector2(3.4, 5.0), Vector2(0.2, 5.8)],
	6: [Vector2(3.2, 0.0), Vector2(0.8, 2.4), Vector2(0.4, 5.0), Vector2(2.4, 5.9), Vector2(3.7, 4.4), Vector2(2.2, 3.1), Vector2(0.6, 3.9)],
}


func _init() -> void:
	id = ID
	kind = ScareRhythm.Kind.ODD
	delay = Vector2(0.0, 3.0)
	longest = 1.0


func is_ready(run: ScareRun) -> bool:
	var story: RiversideStory = run.level.get(&"story") as RiversideStory
	if story == null or story.phase not in [RiversideStory.Phase.FAR_RIDE, RiversideStory.Phase.SHOPPING]:
		return false
	var at: Vector3 = RiversideKit.to_world(FROM)
	return run.team().all(func(player: Player) -> bool: return player.global_position.distance_to(at) > FAR) \
		and not is_in_view(run.team().filter(func(player: Player) -> bool: return player.global_position.distance_to(at) < 25.0), RiversideKit.to_world(TO))


## The glass the look meets. The number goes with it (in the length of its Z), so that it is the same for whoever comes later.
func pick_place(run: ScareRun) -> Transform3D:
	var from: Vector3 = RiversideKit.to_world(FROM)
	var to: Vector3 = RiversideKit.to_world(TO)
	var out: Vector3 = (from - to).normalized()
	var at: Vector3 = to
	var hit: Dictionary = run.level.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
	if not hit.is_empty():
		at = hit["position"]
		out = hit["normal"]
	return Transform3D(Basis.looking_at(-out, Vector3.UP), at + out * OFF_THE_GLASS).scaled_local(Vector3(1.0, 1.0, number_for(run.team().size())))


## One for each of them, one for Arman, and one more.
static func number_for(players: int) -> int:
	return clampi(players, 1, 4) + 2


func begin(run: ScareRun) -> void:
	_paint(run)


func leaves_something() -> bool:
	return true


func settle(run: ScareRun) -> void:
	_paint(run)


func _paint(run: ScareRun) -> void:
	if run.level.has_node(NODE_NAME) or not run.place.is_finite():
		return
	var glass: MeshInstance3D = MeshInstance3D.new()
	glass.name = NODE_NAME
	var quad: QuadMesh = QuadMesh.new()
	quad.size = SIZE
	var look: StandardMaterial3D = StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	look.albedo_color = Color(0.62, 0.68, 0.7)
	look.albedo_texture = ImageTexture.create_from_image(misted(clampi(roundi(run.place.basis.z.length()), 2, 6)))
	quad.material = look
	glass.mesh = quad
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	run.level.add_child(glass)
	glass.global_transform = run.place.orthonormalized()
	_hang_on_the_door(run, glass)


## The doors open: the mist goes with the one it is on. (The level keeps the name, so that there is never a second.)
func _hang_on_the_door(run: ScareRun, glass: MeshInstance3D) -> void:
	var into: Vector3 = -glass.global_basis.z.normalized()
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(glass.global_position - into * 0.3, glass.global_position + into * 0.3)
	ray.hit_from_inside = true
	var hit: Dictionary = run.level.get_world_3d().direct_space_state.intersect_ray(ray)
	var door: Node3D = hit.get("collider") as Node3D
	if door == null:
		return
	var follows: RemoteTransform3D = RemoteTransform3D.new()
	follows.name = "Mist"
	door.add_child(follows)
	follows.global_transform = glass.global_transform
	follows.remote_path = follows.get_path_to(glass)


## The misted pane: thick at the bottom, thin at the edges, wiped where the finger went, and from there the water runs down.
static func misted(number: int) -> Image:
	var image: Image = Image.create_empty(PIXELS.x, PIXELS.y, false, Image.FORMAT_RGBA8)
	var chance: RandomNumberGenerator = RandomNumberGenerator.new()
	chance.seed = 406 + number
	for x: int in PIXELS.x:
		for y: int in PIXELS.y:
			var edge: float = minf(minf(x, PIXELS.x - 1 - x) / 7.0, minf(y, PIXELS.y - 1 - y) / 9.0)
			image.set_pixel(x, y, Color(MIST, MIST.a * clampf(edge, 0.0, 1.0) * chance.randf_range(0.82, 1.0)))
	var points: Array = STROKES[number]
	for index: int in points.size() - 1:
		var from: Vector2 = points[index]
		var to: Vector2 = points[index + 1]
		for step: int in 41:
			var at: Vector2 = START + from.lerp(to, step / 40.0) * GROWN
			_wipe(image, at + Vector2(sin(at.y * 0.4), cos(at.x * 0.5)) * 0.7, 2.7)
	for drop: int in 5:
		var start: Vector2 = START + (points[chance.randi() % points.size()] as Vector2) * GROWN
		for fall: int in chance.randi_range(8, 30):
			_wipe(image, start + Vector2(0.0, fall), 0.8)
	return image


static func _wipe(image: Image, at: Vector2, radius: float) -> void:
	for x: int in range(int(at.x - radius), int(at.x + radius) + 2):
		for y: int in range(int(at.y - radius), int(at.y + radius) + 2):
			if Vector2(x, y).distance_to(at) <= radius and Rect2i(Vector2i.ZERO, image.get_size()).has_point(Vector2i(x, y)):
				image.set_pixel(x, y, WET)
