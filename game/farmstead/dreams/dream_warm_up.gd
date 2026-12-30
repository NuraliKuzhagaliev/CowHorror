class_name DreamWarmUp
extends Node3D
## One of everything a dream is drawn with, shown to nobody while the farm is loading: the graphics card gets ready for all
## of it behind the loading picture. Without it the picture of whoever fell asleep first stood still (up to 0.7 s on a
## machine that had never seen a dream).

## The layer of the dreams is seen by no camera of the farm, and it lies where a dream would.
const PLACE: Vector3 = Vector3(0.0, -720.0, 200.0)
## Drawn this many frames, then all of it goes: what the card has learned stays with the shaders.
const FRAMES: int = 30
## One pixel in a corner, under every other layer of the screen.
const SCREEN_LAYER: int = -100

var _left: int = FRAMES


static func create(parent: Node) -> DreamWarmUp:
	var one: DreamWarmUp = DreamWarmUp.new()
	one.name = "DreamWarmUp"
	one.position = PLACE
	parent.add_child(one)
	return one


func _ready() -> void:
	_add_surfaces()
	_add_sky()
	add_child(DreamDoor.strip())
	add_child(DreamMark.flame(0, Vector3.ZERO, 0.0))
	for is_smoke: bool in [false, true]:
		add_child(DreamMark.sparks(is_smoke, Vector3.ZERO))
	for figure: DreamFigure in [DreamFigure.friend(0), DreamFigure.shadow()] as Array[DreamFigure]:
		add_child(figure)
	# Arman and each of the players: none of them is made of the same.
	for who: int in range(-1, Player.BODY_MODELS.size()):
		add_child(DreamFigure.hollow(who))
	_add_portal()
	_add_screen()


func _process(_delta: float) -> void:
	_left -= 1
	if _left <= 0:
		queue_free()


## A small square of every material: made as the pieces of the world are, or it would be another thing to the card.
func _add_surfaces() -> void:
	var build: DreamBuilder = DreamBuilder.new()
	for material: StringName in DreamKit.materials():
		build.patch(Vector3.ZERO, 0.1, 0.1, 0.0, material)
	build.commit(self, DreamKit.materials())


func _add_sky() -> void:
	var sky: MeshInstance3D = MeshInstance3D.new()
	sky.mesh = DreamKit.shell()
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = Dream.SKY_SHADER
	sky.material_override = look
	sky.layers = DreamBuilder.LAYER
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sky)


func _add_portal() -> void:
	var hole: MeshInstance3D = MeshInstance3D.new()
	hole.mesh = QuadMesh.new()
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = preload("res://game/farmstead/dreams/dream_portal.gdshader")
	hole.material_override = look
	hole.layers = DreamBuilder.LAYER
	add_child(hole)


func _add_screen() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = SCREEN_LAYER
	var dot: ColorRect = ColorRect.new()
	dot.size = Vector2.ONE
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = Dream.SCREEN_SHADER
	dot.material = look
	layer.add_child(dot)
	add_child(layer)
