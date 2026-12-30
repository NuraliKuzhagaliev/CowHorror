class_name FaceScream
extends CanvasLayer
## What the one who is caught sees and hears while the farmer screams in their face: the picture tears, static cuts the
## sound. Only on the caught player's own screen; it ends by itself.

const SHADER: Shader = preload("res://assets/shaders/face_scream.gdshader")
const RISE: float = 0.08
const FALL: float = 0.7
const STATIC_DB: float = -9.0


static func begin(parent: Node, seconds: float) -> FaceScream:
	var scream: FaceScream = FaceScream.new()
	scream.name = "FaceScream"
	parent.add_child(scream)
	scream._run(seconds)
	return scream


func _run(seconds: float) -> void:
	var torn: ShaderMaterial = ShaderMaterial.new()
	torn.shader = SHADER
	torn.set_shader_parameter(&"pixel", 3.0 * Settings.world_grain())
	var sheet: ColorRect = ColorRect.new()
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.material = torn
	add_child(sheet)
	var noise: AudioStreamPlayer = AudioStreamPlayer.new()
	noise.stream = SynthSounds.get_sound("static")
	noise.bus = Settings.BUS_SFX
	noise.volume_db = STATIC_DB
	add_child(noise)
	noise.play()
	var tween: Tween = create_tween()
	var tear: Callable = func(power: float) -> void: torn.set_shader_parameter(&"power", power)
	tween.tween_method(tear, 0.0, 1.0, RISE)
	tween.tween_interval(seconds)
	tween.tween_method(tear, 1.0, 0.0, FALL)
	tween.parallel().tween_property(noise, ^"volume_db", -50.0, FALL)
	tween.tween_callback(queue_free)
