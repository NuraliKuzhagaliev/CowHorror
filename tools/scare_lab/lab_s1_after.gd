extends "res://tools/scare_lab/lab_s1.gd"
## S1, the rest of it: the man on the monitor, the counting at the till, the last lit glass.


func run() -> void:
	await set_up()
	var screen: Vector3 = scare.monitor.global_position
	lab.stand(lab.own, at(1580.4, 9.25, -100.6), screen)
	for look: int in 3:
		lab.look(lab.own, screen)
		await lab.wait(1.9)
		await lab.shot("a%d_monitor" % look)
		tube("a%d_tube" % look)
		lab.look(lab.own, at(1573.2, 10.6, -103.2))
		await lab.wait(0.5)
	await lab.shot("a3_turned_round")
	# At the till: he counts.
	scare._apply_state(CashierScare.State.STANDING, 0.0, 1, at(1578.0, 9.19, -100.3))
	scare.power.give_back()
	lab.look(lab.own, at(1582.8, 10.7, -100.0))
	scare._count_them()
	await lab.wait(0.95)
	for step: int in 3:
		await lab.shot("b%d_counts" % step)
		await lab.wait(0.62)
	await lab.wait(0.4)
	await lab.shot("b4_nobody")
	await lab.wait(1.6)
	await lab.shot("b5_does_not_add_up")
	await lab.wait(2.5)
	lab.look(lab.own, screen)
	await lab.wait(0.6)
	await lab.shot("b6_monitor_without_him")
	tube("b6_tube")
	await lab.look_from("b7_monitor_close", at(1581.8, 11.2, -100.2), screen, 40.0)
	# They ride away.
	lab.stand(lab.own, at(1563.5, 9.7, -84.0), at(1575.3, 10.6, -98.0))
	await lab.wait(0.5)
	await lab.shot("c0_lit")
	scare._apply_state(CashierScare.State.LEAVING, 0.0, 0, Vector3.ZERO)
	await lab.wait(0.7)
	await lab.shot("c1_first_row")
	await lab.wait(2.0)
	await lab.shot("c2_last_glass")
	await lab.look_from("c3_near", at(1574.0, 10.8, -94.5), at(1575.35, 10.6, -98.4), 50.0)
	await lab.look_from("c4_road", at(1560.0, 10.9, -80.0), at(1575.3, 10.6, -98.0), 30.0)
	await lab.wait(7.5)
	await lab.shot("c5_dark")


## What its camera has sent it.
func tube(called: String) -> void:
	scare.monitor._view.get_texture().get_image().save_png("%s/%s.png" % [lab.out, called])
