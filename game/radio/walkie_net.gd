class_name WalkieNet
extends RefCounted
## The walkie-talkie network (docs/story/NEW_MECHANICS.md M14): the rules as pure functions, and the one call chapters need,
## `broadcast`. The live state (channels, batteries, who talks) is kept by `WalkieUnit` and `WalkieHub`.

## The whole level is in range up to here; beyond `STATIC_FROM` the voice drowns in static.
const MAX_RANGE: float = 600.0
const STATIC_FROM: float = 450.0
## 100 % of the battery is this many seconds of talking; standby costs nothing.
const TRANSMIT_SECONDS: float = 2400.0
## Below this share of the battery the speech breaks up.
const LOW_BATTERY: float = 0.10
## A dock charges a standing handset this much of the battery per second while it has power.
const DOCK_CHARGE_PER_SECOND: float = 0.01
## The crackle of a handset is heard this far, once at the start and then every `CRACKLE_EVERY` seconds.
const CRACKLE_RADIUS: float = 6.0
const CRACKLE_EVERY: float = 1.0
## A handset this close to the talker is not fed his voice (it would only echo what the room already hears).
const FEEDBACK_DISTANCE: float = 8.0
## A scripted line is shown to a listener this close to the handset (or its holder).
const LINE_HEARD_DISTANCE: float = 10.0


## 0 up to `STATIC_FROM`, then linear to 1 at `MAX_RANGE` (the share of noise in the voice).
static func static_amount(distance: float) -> float:
	return clampf((distance - STATIC_FROM) / (MAX_RANGE - STATIC_FROM), 0.0, 1.0)


static func in_range(distance: float) -> bool:
	return distance <= MAX_RANGE


## Whether a handset on `rx_channel` with this battery takes a transmission on `tx_channel` from this far.
static func receives(tx_channel: int, rx_channel: int, rx_battery: float, distance: float) -> bool:
	return tx_channel == rx_channel and rx_battery > 0.0 and in_range(distance)


## `battery` after talking for `delta` seconds.
static func drained(battery: float, delta: float) -> float:
	return maxf(battery - delta / TRANSMIT_SECONDS, 0.0)


## `battery` after standing in a powered dock for `delta` seconds.
static func charged(battery: float, delta: float) -> float:
	return minf(battery + delta * DOCK_CHARGE_PER_SECOND, 1.0)


## Whether a chunk of speech goes out: a weak battery drops chunks, more the emptier it is (`roll` is 0 to 1).
static func chunk_passes(battery: float, roll: float) -> bool:
	if battery >= LOW_BATTERY:
		return true
	return roll < battery / LOW_BATTERY


## Mixes noise into speech: `amount` 0 leaves it, 1 is nearly all static. Pure given the generator.
static func with_static(frames: PackedVector2Array, amount: float, rng: RandomNumberGenerator) -> PackedVector2Array:
	var mixed: PackedVector2Array = PackedVector2Array()
	mixed.resize(frames.size())
	var noise_level: float = clampf(amount, 0.0, 1.0)
	for index: int in frames.size():
		var hiss: float = rng.randf_range(-1.0, 1.0) * 0.6
		var voice: Vector2 = frames[index] * (1.0 - 0.8 * noise_level)
		mixed[index] = voice + Vector2(hiss, hiss) * (0.05 + 0.75 * noise_level)
	return mixed


## A speech band for a small speaker: strips the lows and the highs with two one-pole filters. Keeps `state` between
## calls (a Vector2 pair of filter memories) so chunks join without clicks.
static func band_limit(frames: PackedVector2Array, memory: PackedFloat32Array) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	out.resize(frames.size())
	var low_pass: float = memory[0]
	var high_pass_in: float = memory[1]
	var high_pass_out: float = memory[2]
	for index: int in frames.size():
		var sample: float = frames[index].x
		low_pass += 0.45 * (sample - low_pass)
		high_pass_out = 0.92 * (high_pass_out + low_pass - high_pass_in)
		high_pass_in = low_pass
		out[index] = Vector2(high_pass_out, high_pass_out) * 1.6
	memory[0] = low_pass
	memory[1] = high_pass_in
	memory[2] = high_pass_out
	return out


## Every handset of the level (live or not).
static func units(tree: SceneTree) -> Array[WalkieUnit]:
	WalkieHub.adopt_walkies(tree)
	var list: Array[WalkieUnit] = []
	for node: Node in tree.get_nodes_in_group(WalkieUnit.GROUP):
		list.append(node as WalkieUnit)
	return list


## Sets the channel of a walkie item on this peer (a level does it while it builds, on every peer, so all agree).
static func tune(walkie: WorldItem, channel: int) -> void:
	var unit: WalkieUnit = WalkieUnit.of(walkie)
	if unit != null:
		unit.set_channel(channel)


## Host only: plays a scripted line (a translation key) on every handset tuned to `channel` (Stepanych, scares). Each
## live handset squelches and shows the line to whoever is near it.
static func broadcast(tree: SceneTree, channel: int, line_id: String) -> void:
	if tree == null or tree.root == null or not WalkieUnit.is_channel(channel) or line_id == "":
		return
	if not tree.get_multiplayer().is_server():
		return
	WalkieHub.ensure(tree).broadcast_line(channel, line_id)
