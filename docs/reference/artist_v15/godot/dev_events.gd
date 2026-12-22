extends Node
## CowHorror v15: просмотр сюжетных событий карты для dev_flycam.gd (клавиша V — следующее событие). В игру не идёт.
var _i := 0
var _ride: Node = null
var _cow: Node3D


func _f(nm: String) -> Node3D:
	return get_tree().current_scene.find_child(nm, true, false) as Node3D


func _n(nm: String) -> Node:
	return get_tree().current_scene.find_child(nm, true, false)


func _view(fly: Node, a: Vector3, b: Vector3) -> void:
	var cam := fly.get("cam") as Camera3D
	cam.global_position = a
	cam.look_at(b, Vector3.UP)
	fly.set("yaw", cam.global_rotation.y)
	fly.set("pitch", cam.global_rotation.x)


## вернёт название события
func next(fly: Node) -> String:
	var ev: Array = []
	var bc := _n("BridgeCollapse")
	if bc:
		var cs := _n("CashierScare"); var sd := _n("ShopDoor")
		var tip := _f("marker_bridge_tip").global_position; var far := _f("trigger_bridge_settle").global_position
		var lv := _f("trigger_azs_leave").global_position; var bl := _f("marker_azs_cashier_block").global_position
		ev = [["Cashier: runs out of the toilet", func(): _view(fly, lv + Vector3.UP * 1.6, bl + Vector3.UP * 1.4); cs.call("start")],
			["Cashier: goes to the counter", func(): cs.call("finish_talk"); _view(fly, lv + Vector3.UP * 1.6, _f("marker_azs_cashier").global_position + Vector3.UP * 1.3)],
			["Shop: door is free, dog fed", func(): cs.call("release"); _view(fly, _f("marker_dog_feed").global_position + Vector3(0, 1.6, 1.5), _f("prop_dog_bowl").global_position); _f("event_dog_bowl_food").visible = true],
			["Bridge: creaks and drops", func(): bc.set("auto", false); _view(fly, far + Vector3.UP * 2.2 + (far - tip).normalized() * 4.0, tip); bc.call("warn"); await get_tree().create_timer(1.5).timeout; bc.call("collapse")],
			["Bridge: settles, no way back", func(): bc.call("settle")]]
	var st := _n("SteppeDirector")
	if st:
		var bk := _f("marker_bikes_parked").global_position; var th := _f("trigger_thorns").global_position; var ax := (bk - th).normalized()
		ev = [["Fog is thick, thorns ahead", func(): _view(fly, th - ax * 12.0 + Vector3.UP * 1.6, th + ax * 4.0)],
			["Thorns: flat tyres", func(): _view(fly, bk - ax * 7.0 + Vector3.UP * 1.6, bk); st.call("puncture_all")],
			["Arman is dragged into the field", func(): _view(fly, _f("marker_field_edge_shout").global_position + Vector3(-4, 1.7, 0), _f("path_arman_drag_02").global_position + Vector3.UP); st.call("take_arman", _dummy(Vector3(0.5, 1.75, 0.35), _f("marker_arman_film").global_position))],
			["Arman's camera", func(): _view(fly, _f("event_tree_camera").global_position + Vector3(-0.7, 0.9, 0.5), _f("event_tree_camera").global_position)],
			["Cow behind us, then the chase (box = your cow)", func(): _view(fly, bk + ax * 3.0 + Vector3.UP * 1.7, _f("marker_cow_lock_look").global_position); _cow = _dummy(Vector3(1.4, 3.6, 2.6), Vector3.ZERO); st.call("start_cow", _cow); await st.chase_started; _ride = st]]
	var fe := _n("FarmExit")
	if fe:
		var gate := _f("marker_farmer_caught"); var stall := _f("marker_exit_stall").global_position
		var look := func(): _view(fly, stall + Vector3(0, 2.4, 0), gate.global_position + Vector3.UP * 1.2)
		ev = [["Storm begins", func(): look.call(); fe.set("auto", false); fe.call("begin")],
			["Lightning", func(): _n("Storm").call("flash", 1.0)],
			["Pickup stalls, farmer is caught, stage 5", func(): look.call(); fe.call("stall")],
			["Spare flashlight appears", func(): var n: Node3D = _n("FlashlightSpares").call("first"); _view(fly, n.global_position + Vector3(0.5, 0.5, 0.9), n.global_position)]]
	if ev.is_empty():
		return "no story events on this map"
	var e: Array = ev[_i % ev.size()]
	_i += 1
	(e[1] as Callable).call()
	return "%d/%d  %s" % [(_i - 1) % ev.size() + 1, ev.size(), e[0]]


func _dummy(size: Vector3, at: Vector3) -> Node3D:
	var n := Node3D.new()
	var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = size; m.mesh = b; m.position.y = size.y / 2.0
	var sm := StandardMaterial3D.new(); sm.albedo_color = Color(0.25, 0.05, 0.05); b.material = sm
	n.add_child(m)
	get_tree().current_scene.add_child(n)
	n.global_position = at
	return n


func _physics_process(dt: float) -> void:
	if _ride and is_instance_valid(_ride):
		var cam := get_viewport().get_camera_3d()
		if int(_ride.get("state")) != 4:
			_ride = null
			return
		var s: float = _ride.call("_project", cam.global_position)
		var q: Vector3 = _ride.call("_at", s + 7.0 * dt)
		cam.global_position = q + Vector3.UP * 1.7
