class_name UnderMap
extends CanvasLayer
## Who falls under the map only seemed to (after the artist's `under_map.gd`): noise eats the picture, the red moon looks
## through it, a heart beats, the eyes open twice, and one stands where one stood. Only on the machine of the player who
## fell; `MapBounds` brings the body back meanwhile.

const NODE_NAME: String = "UnderMap"
const SHADER: Shader = preload("res://assets/shaders/hallucination.gdshader")
const MOON: String = "res://assets/sky/textures/sky_5_dream_red_moon.png"
const SHAKE: float = 0.35
const SOUND: String = "under_map"
## The noise is there at once: behind it the body is put back.
const GHOST_IN: float = 0.1
const NOISE_HOLDS: float = 0.5
const SHUT_FOR: float = 0.75
## The first look round: how far the lids open, and how much noise is left.
const PEEP: float = 0.62
const PEEP_NOISE: float = 0.42
## The nightmare's sky stays for this long over the map, then falls back (seconds).
const SKY_HOLDS: float = 1.5
const SKY_BACK: float = 3.4

var _picture: ShaderMaterial


## Shows it to the player of this machine; a second fall while it runs begins it anew.
static func play(level: Node, player: Player) -> UnderMap:
	var before: Node = level.get_node_or_null(NODE_NAME)
	if before != null:
		level.remove_child(before)
		before.queue_free()
	var seen: UnderMap = UnderMap.new()
	seen.name = NODE_NAME
	level.add_child(seen)
	player.shake(SHAKE)
	AiSfx.play_at(player, SOUND, player.global_position, 2.0, 60.0)
	return seen


func _ready() -> void:
	layer = 1
	_picture = ShaderMaterial.new()
	_picture.shader = SHADER
	_picture.set_shader_parameter(&"sky_tex", load(MOON))
	# The level is drawn at half the size of the screen.
	_picture.set_shader_parameter(&"pixel", 2.0 * Settings.world_grain())
	var whole: ColorRect = ColorRect.new()
	whole.set_anchors_preset(Control.PRESET_FULL_RECT)
	whole.mouse_filter = Control.MOUSE_FILTER_IGNORE
	whole.material = _picture
	add_child(whole)
	for part: StringName in [&"cover", &"swim"]:
		_picture.set_shader_parameter(part, 1.0)
	for part: StringName in [&"ghost", &"lids"]:
		_picture.set_shader_parameter(part, 0.0)
	_run()


func share(part: StringName) -> float:
	return _picture.get_shader_parameter(part)


func _run() -> void:
	var steps: Tween = create_tween()
	_to(steps, &"ghost", 1.0, GHOST_IN)
	steps.tween_interval(NOISE_HOLDS)
	_to(steps, &"ghost", 0.0, 0.05)
	steps.parallel().tween_callback(_picture.set_shader_parameter.bind(&"lids", 1.0))
	steps.tween_interval(SHUT_FOR)
	steps.tween_callback(_show_sky)
	_to(steps, &"cover", PEEP_NOISE, 0.05)
	_to(steps, &"lids", PEEP, 0.22)
	_to(steps, &"lids", 1.0, 0.12)
	steps.tween_interval(0.12)
	_to(steps, &"lids", 0.0, 0.55)
	_to(steps.parallel(), &"cover", 0.0, 1.8)
	_to(steps.parallel(), &"swim", 0.0, 3.2)
	steps.tween_callback(queue_free)


func _to(steps: Tween, part: StringName, amount: float, seconds: float) -> void:
	steps.tween_property(_picture, NodePath("shader_parameter/%s" % part), amount, seconds)


func _show_sky() -> void:
	var sky: SkyRig = SkyRig.of(self)
	if sky != null:
		sky.vision(SkyRig.Kind.RED_MOON, SKY_HOLDS, SKY_BACK)
