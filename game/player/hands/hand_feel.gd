class_name HandFeel
extends RefCounted
## What a hand does, felt in the rest of the body: in the pad, in the knees, in the breath. Only for whoever sits at this
## machine; nobody else is told and no rule asks for it.

## A lift is felt from this weight on in the pad, and this strong for each kilogram (weak motor, strong motor).
const PAD_FROM: float = 0.3
const PAD_WEAK: float = 0.10
const PAD_STRONG: float = 0.05
const PAD_MOST: float = 0.7
const PAD_SECONDS: float = 0.12
## The knees give by this much under a heavy thing (metres), and this long after it the breath is let out (seconds).
const KNEES_GIVE: float = 0.03
const BREATH_AFTER: float = 0.32
## A stick has to be pushed this far to count as a hand on the pad.
const STICK: float = 0.3

## The pad that was touched last, or -1 while the keyboard and the mouse are used.
static var pad: int = -1


## Whatever the player last touched: only a pad in the hands is shaken.
static func notice(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > STICK):
		pad = event.device
	elif event is InputEventKey or event is InputEventMouse:
		pad = -1


## The pad trembles (0 to 1 for each motor), as much as the player lets the picture shake.
static func rumble(player: Player, weak: float, strong: float, seconds: float) -> void:
	if pad < 0 or player == null or not player.is_multiplayer_authority() or Settings.camera_shake <= 0.0:
		return
	Input.start_joy_vibration(pad, clampf(weak * Settings.camera_shake, 0.0, 1.0), clampf(strong * Settings.camera_shake, 0.0, 1.0), seconds)


## The own hand has lifted something off its place.
static func lifted(thing: WorldItem, player: Player) -> void:
	if player == null or not player.is_multiplayer_authority():
		return
	var kg: float = ItemMatter.kg(thing.data)
	if kg >= PAD_FROM:
		rumble(player, minf(PAD_WEAK + kg * PAD_STRONG, PAD_MOST), minf(kg * PAD_STRONG, PAD_MOST), PAD_SECONDS)
	if kg < ItemMatter.LIFT:
		return
	player.camera().call(&"nod", KNEES_GIVE)
	player.get_tree().create_timer(BREATH_AFTER, false).timeout.connect(let_out.bind(player))


## The own hand has set something down.
static func set_down(thing: WorldItem, player: Player) -> void:
	if player == null or not player.is_multiplayer_authority():
		return
	var kg: float = ItemMatter.kg(thing.data)
	rumble(player, minf(PAD_WEAK + kg * PAD_STRONG, PAD_MOST) * 0.6, minf(kg * PAD_STRONG, PAD_MOST) * 0.6, PAD_SECONDS * 0.7)
	if kg >= ItemMatter.LIFT:
		player.camera().call(&"nod", KNEES_GIVE * 0.4)
		let_out(player)


## The breath held over something is let out. (Untyped: the player may have left meanwhile.)
static func let_out(player: Variant) -> void:
	var breathing: Node = (player as Player).get_node_or_null(^"%Breathing") if is_instance_valid(player) else null
	if breathing != null:
		breathing.call(&"let_out")
