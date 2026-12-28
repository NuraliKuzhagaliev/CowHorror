extends Node3D
## A baked clip of one of the human models, frame by frame from the side and the front, beside a post one metre high.
## Not shipped. godot --path . --resolution 768x432 res://tools/capture_clips.tscn -- OUT_PREFIX clip [clip ...]

const MODEL: String = "res://assets/models/characters/p2/char_p2.glb"
const CELL: Vector2i = Vector2i(256, 216)
const FRAMES: int = 8


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var sky: WorldEnvironment = WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color(0.3, 0.35, 0.42)
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color(0.8, 0.8, 0.82)
	add_child(sky)
	Graybox.visual(self, Vector3(6.0, 0.05, 6.0), Vector3(0.0, -0.025, 0.0), Color(0.35, 0.32, 0.25))
	Graybox.visual(self, Vector3(0.05, 1.0, 0.05), Vector3(0.0, 0.5, 0.0), Color(0.8, 0.2, 0.2))
	var model: Node3D = (load(MODEL) as PackedScene).instantiate() as Node3D
	add_child(model)
	HumanRig.prepare(model)
	var player: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var camera: Camera3D = Camera3D.new()
	camera.fov = 42.0
	add_child(camera)
	for clip: String in args.slice(1):
		if not player.has_animation(clip):
			print("NO CLIP ", clip, " ", player.get_animation_list())
			continue
		var length: float = player.get_animation(clip).length
		var strip: Image = Image.create_empty(CELL.x * FRAMES, CELL.y * 2, false, Image.FORMAT_RGB8)
		for frame: int in FRAMES:
			player.play(clip)
			player.seek(length * frame / (FRAMES - 1.0), true)
			player.pause()
			for view: int in 2:
				camera.position = Vector3(3.4, 1.2, 0.0) if view == 0 else Vector3(0.0, 1.2, 3.4)
				camera.look_at(Vector3(0.0, 0.85, 0.0))
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				var shot: Image = get_viewport().get_texture().get_image()
				shot.convert(Image.FORMAT_RGB8)
				var wide: int = shot.get_height() * CELL.x / CELL.y
				shot = shot.get_region(Rect2i((shot.get_width() - wide) / 2, 0, wide, shot.get_height()))
				shot.resize(CELL.x, CELL.y, Image.INTERPOLATE_BILINEAR)
				strip.blit_rect(shot, Rect2i(Vector2i.ZERO, CELL), Vector2i(frame, view) * CELL)
		strip.save_jpg(args[0] + clip + ".jpg", 0.85)
		print("FILM ", clip, " ", length)
	get_tree().quit()
