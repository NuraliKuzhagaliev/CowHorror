class_name DreamStage
extends Node
## A dream on the screen of the game itself, without the farm round it: the small picture of the world, the way it is brought
## to the size of the window (hard pixels or smooth) and the last step of the colours. For looking at dreams. Not shipped.

const POST: Shader = preload("res://assets/shaders/psx_post.gdshader")

var dream: Dream
## Pictures of a strip taken so far.
var _strip: Array[Image] = []


## `look`: "pixels" or "smooth".
static func create(parent: Node, theme: int, seed_value: int, look: String, friends: Array[int] = [-1, 1, 2, 3]) -> DreamStage:
	Settings.picture = Settings.Picture.SMOOTH if look == "smooth" else Settings.Picture.PIXELS
	Settings.quality = Settings.Quality.MEDIUM
	var stage: DreamStage = DreamStage.new()
	parent.add_child(stage)
	var screen: SubViewportContainer = SubViewportContainer.new()
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.stretch = true
	var post: ShaderMaterial = ShaderMaterial.new()
	post.shader = POST
	screen.material = post
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = -1
	stage.add_child(layer)
	layer.add_child(screen)
	var world: SubViewport = SubViewport.new()
	world.own_world_3d = true
	world.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	screen.add_child(world)
	WorldPicture.show_on(screen, world, Settings.render_shrink(), Settings.is_smooth())
	world.positional_shadow_atlas_size = Settings.shadow_atlas()
	Settings.apply()
	stage.dream = Dream.create(theme, seed_value, friends)
	world.add_child(stage.dream)
	return stage


## The picture the player sees now, small enough for a strip of many.
func shot() -> Image:
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	return image


func save(path: String) -> void:
	(await shot()).save_png(path)


## One picture more for the strip, `width` wide.
func take(width: int = 480) -> void:
	var image: Image = await shot()
	image.resize(width, roundi(width * 9.0 / 16.0), Image.INTERPOLATE_NEAREST if not Settings.is_smooth() else Image.INTERPOLATE_BILINEAR)
	_strip.append(image)


## All pictures taken since the last strip, so many side by side.
func save_strip(path: String, across: int = 4) -> void:
	if _strip.is_empty():
		return
	var cell: Vector2i = _strip[0].get_size()
	var sheet: Image = Image.create(cell.x * across, cell.y * ceili(_strip.size() / float(across)), false, Image.FORMAT_RGB8)
	for index: int in _strip.size():
		@warning_ignore("integer_division")
		sheet.blit_rect(_strip[index], Rect2i(Vector2i.ZERO, cell), Vector2i(index % across, index / across) * cell)
	sheet.save_png(path)
	print("STRIP ", path, " ", _strip.size())
	_strip.clear()


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## The sleeper stands there and looks along `way`.
func stand(at: Vector3, way: Vector3, pitch: float = 0.0) -> void:
	dream.walker.place(at * Vector3(1.0, 0.0, 1.0) + Vector3.UP * 0.1)
	dream.walker.rotation.y = atan2(-way.x, -way.z)
	dream.walker._pitch = pitch
