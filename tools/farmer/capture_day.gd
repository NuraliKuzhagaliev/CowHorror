extends Node3D
## The farmer at each job of his day, from some metres away; six frames of one blow. Not shipped.
## godot --path . --fixed-fps 60 --resolution 960x540 res://tools/farmer/capture_day.tscn -- OUT_PREFIX [lit=1]

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const CELL: Vector2i = Vector2i(480, 270)
const SINGLE: float = 55.0
## Name, job, parts in, camera, what it looks at, the seconds of his work at which it is taken, field of view.
const SHOTS: Array[Array] = [
	["blow", FarmerDay.Job.CHOP, 0, Vector3(80.4, 1.7, -57.6), Vector3(79.9, 1.5, -63.2), [5.6, 6.3, 6.75, 6.88, 6.96, 7.1], SINGLE],
	["chop", FarmerDay.Job.CHOP, 0, Vector3(86.0, 1.6, -59.0), Vector3(79.8, 1.4, -63.2), [6.75, 7.02], SINGLE],
	["bed", FarmerDay.Job.BED, 0, Vector3(65.6, 5.0, -41.9), Vector3(63.3, 4.4, -43.9), [4.0, 12.0], 65.0],
	["tally", FarmerDay.Job.TALLY, 0, Vector3(14.6, 1.7, -67.0), Vector3(11.7, 1.7, -63.9), [3.0, 8.4], 65.0],
	["pen", FarmerDay.Job.PEN, 0, Vector3(40.0, 1.7, -9.6), Vector3(36.4, 1.2, -6.4), [1.6, 4.0], 65.0],
	["truck", FarmerDay.Job.TRUCK, 0, Vector3(97.6, 1.6, -67.0), Vector3(91.8, 1.5, -68.6), [3.1, 5.2], 60.0],
	["dark", FarmerDay.Job.TRUCK, 3, Vector3(97.6, 1.6, -67.0), Vector3(91.8, 1.5, -68.6), [0.3, 4.0], 60.0],
	["pour", FarmerDay.Job.PEN, 0, Vector3(34.2, 1.5, -9.4), Vector3(36.6, 1.4, -6.6), [3.2], 70.0],
	["winded", FarmerDay.Job.WINDED, 0, Vector3(57.0, 1.6, -66.0), Vector3(60.0, 1.2, -70.0), [1.5, 2.5], SINGLE],
]

var _shots: Array[Image] = []


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	add_child(NoiseSystem.new())
	var level: Node3D = LEVEL.instantiate() as Node3D
	add_child(level)
	(level.get(&"story") as Node).set_physics_process(false)
	var cam: Camera3D = Camera3D.new()
	add_child(cam)
	if args.has("lit=1"):
		var lamp: OmniLight3D = OmniLight3D.new()
		lamp.omni_range = 18.0
		lamp.light_energy = 2.0
		cam.add_child(lamp)
	cam.make_current()
	await _wait(20)
	var farmer: FarmsteadFarmer = (level.get(&"hunters") as FarmHunters).farmer
	for shot: Array in SHOTS:
		if args.size() > 1 and args[1].begins_with("only=") and not args[1].contains(shot[0] as String):
			continue
		var job: FarmerDay.Job = shot[1] as FarmerDay.Job
		cam.global_position = shot[3]
		cam.look_at(shot[4] as Vector3)
		cam.fov = shot[6]
		farmer.day.parts = shot[2]
		farmer.day.is_on = true
		farmer.activate(FarmerDay.PLACES.get(job, Vector3(60.0, 0.1, -70.0)))
		farmer.day.job = job
		farmer.day._seconds = FarmerDay.seconds_of(job, shot[2] as int)
		if FarmerDay.FACES.has(job):
			var to: Vector3 = FarmerDay.FACES[job] - farmer.global_position
			farmer.rotation.y = atan2(-to.x, -to.z)
		else:
			farmer.rotation.y = -2.2
		for at: float in shot[5]:
			while farmer.work.job != job or farmer.work.clock < at:
				cam.make_current()
				await get_tree().physics_frame
			await RenderingServer.frame_post_draw
			var image: Image = get_viewport().get_texture().get_image()
			image.convert(Image.FORMAT_RGB8)
			image.save_jpg("%s_%s_%.2f.jpg" % [args[0], shot[0], at], 0.92)
			image.resize(CELL.x, CELL.y, Image.INTERPOLATE_BILINEAR)
			_shots.append(image)
			print("%s %.2f at %.2v hand %.2v clear %.2f stoop %.2f heard %s" % [shot[0], at, farmer.global_position, farmer.to_global(farmer.rig().hand(0)), farmer._clear, farmer.rig().stoop(), farmer.throat.heard.slice(-3)])
	var rows: int = ceili(_shots.size() / 4.0)
	var sheet: Image = Image.create_empty(CELL.x * 4, CELL.y * rows, false, Image.FORMAT_RGB8)
	for index: int in _shots.size():
		@warning_ignore("integer_division")
		sheet.blit_rect(_shots[index], Rect2i(Vector2i.ZERO, CELL), Vector2i(index % 4, index / 4) * CELL)
	sheet.save_jpg("%s_sheet.jpg" % args[0], 0.9)
	get_tree().quit()


func _wait(ticks: int) -> void:
	for i: int in ticks:
		await get_tree().physics_frame
