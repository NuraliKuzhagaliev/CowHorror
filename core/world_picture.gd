class_name WorldPicture
extends RefCounted
## How the small picture of the world is brought to the size of the window: each of its pixels as a hard square (the PS1
## look), or drawn up smoothly by FSR 2 out of the last frames. The world itself is drawn at the same few pixels in both,
## so the graphics levels mean the same, and the smooth way is no faster.

## The coarsest picture FSR 2 is given: it is made for up to three times the size, below that thin things break up.
const SMOOTH_SHRINK_MOST: int = 3
## How soft FSR 2 leaves its picture (0 the sharpest, 2 not sharpened). The engine's own 0.2 makes the edges of the small
## hard texels tremble on lit ground.
const SOFTNESS: float = 1.0


## Whether this computer can do the smooth way: only the Forward+ renderer has it, and the graphics card must be able to
## change single pixels of a picture from many threads at once (older Macs cannot).
static func can_be_smooth() -> bool:
	var device: RenderingDevice = RenderingServer.get_rendering_device()
	return device != null and RenderingServer.get_current_rendering_method() == "forward_plus" \
			and device.has_feature(RenderingDevice.SUPPORTS_IMAGE_ATOMIC_32_BIT)


## How many pixels of the window (of a picture 1280x720) make one the world is drawn with.
static func shrink_for(level_shrink: int, smooth: bool) -> int:
	return mini(level_shrink, SMOOTH_SHRINK_MOST) if smooth else level_shrink


## Puts one of the two ways to work on the screen of the world.
static func show_on(screen: SubViewportContainer, world: SubViewport, shrink: int, smooth: bool) -> void:
	screen.stretch_shrink = 1 if smooth else shrink
	# In a window bigger than 1280x720 the finished picture is stretched once more.
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if smooth else CanvasItem.TEXTURE_FILTER_NEAREST
	var last_step: ShaderMaterial = screen.material as ShaderMaterial
	if last_step != null:
		last_step.set_shader_parameter(&"dither_by_screen", smooth)
	world.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2 if smooth else Viewport.SCALING_3D_MODE_BILINEAR
	world.scaling_3d_scale = 1.0 / shrink if smooth else 1.0
	world.fsr_sharpness = SOFTNESS
	# The engine picks the simpler forms of far things by the size of the finished picture: as few triangles as before.
	world.mesh_lod_threshold = float(shrink) if smooth else 1.0
	# Words and black sheets of the levels are laid out on the small picture: they keep their size on the big one.
	world.size_2d_override_stretch = smooth
	world.size_2d_override = Vector2i(screen.size) / shrink if smooth else Vector2i.ZERO
