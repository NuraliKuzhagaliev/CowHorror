extends ScareLabPlace
## S1, the cashier, from the first compressor to his voice. Words: `friend` (it is about somebody else, one stands in the hall and looks
## on), `still` (they never turn round: the palm), `wall` (they look into the shop when the lamps go).

const TURN_AT: float = 1.15
const TURN_RATE: float = 6.5

var scare: CashierScare
var story: RiversideStory
var _friend_looks: Vector3


func at(x: float, y: float, z: float) -> Vector3:
	return RiversideKit.to_world(Vector3(x, y, z))


func set_up() -> void:
	await lab.open(RiversideStory.LEVEL_INDEX)
	story = lab.level.get(&"story") as RiversideStory
	scare = story.scare
	story.set_physics_process(false)
	story.intro.end()
	story.friend.dismount(Transform3D(Basis.IDENTITY, at(1565.5, 9.2, -97.3)))
	story.friend.place(at(1578.6, 9.2, -104.2), 0.0)
	lab.level.call(&"set_night", true)
	lab.level.call(&"cover", false, 0.0)


func run() -> void:
	await set_up()
	# A step inside the shut door, the tape in the hand of whoever goes first.
	var before: Vector3 = at(1576.75, 9.25, -99.25)
	var glass: Vector3 = at(1576.65, 10.72, -97.8)
	var whom: Player = lab.own
	if lab.has("friend"):
		whom = lab.friend(before)
		lab.stand(whom, before, glass)
		lab.stand(lab.own, at(1577.5, 9.25, -101.9), at(1576.7, 10.5, -98.8))
		whom.set_physics_process(false)
	else:
		lab.stand(whom, before, at(1577.2, 10.6, -106.0) if lab.has("wall") else glass)
	await lab.wait(2.5)
	if not lab.has("pace"):
		await lab.shot("00_before")
	lab.forget_the_frames()
	# From the lab's own player it is about a friend: their machine is played here, so the host must take the palm.
	scare.catch_them([] as Array[Player], whom)
	var hit_due: float = CashierScare.STANDS + (CashierScare.HAND + CashierScare.BY_HAND if lab.has("still") or lab.has("friend") else TURN_AT + 0.35)
	var next: int = 0
	var clock: float = 0.0
	var begun: float = lab.clock
	var face: Vector3 = Vector3.INF
	while clock < hit_due + 4.4:
		await lab.get_tree().process_frame
		clock = lab.clock - begun
		if scare.state == CashierScare.State.HIT and not is_finite(lab.hit_at):
			lab.hit_at = lab.clock
			print("LAB hit at %.2f s (%.2f after the first sound)" % [lab.clock, clock])
		if not lab.has("still") and not lab.has("friend") and scare.state == CashierScare.State.BEHIND and scare.clock > TURN_AT:
			face = face if face.is_finite() else scare._spot + Vector3.UP * 1.6
			lab.turn(whom, face, TURN_RATE, lab.get_process_delta_time())
		if next < lab.FRAMES.size() and clock >= hit_due + lab.FRAMES[next]:
			await lab.shot("%02d_%s_%s" % [next + 1, CashierScare.State.find_key(scare.state).to_lower(), ("%+.2f" % lab.FRAMES[next]).replace("+", "p").replace("-", "m")])
			next += 1
