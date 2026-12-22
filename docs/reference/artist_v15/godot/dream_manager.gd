extends Node
## CowHorror v13: раздаёт сны пойманным игрокам. Узел DreamManager создаёт cowhorror_setup.gd, если в сцене есть кубы
## снов (env_farm_dreams.glb). Каждому оглушённому — свой куб, сны никогда не пересекаются.
##
## Правила (сценарий фермы):
##   • Пока есть свободные игроки, сон только пугает. Убить может, лишь когда спасатель у клетки будит спящего
##     (set_wake_pressure от громкости его голоса): чем громче, тем злее сон, на ~0.5 — уже смертельно.
##   • Свободных нет (соло или все в клетках) — каждый сон сам нарастает (escalate_sec) и в конце убивает. Смерть
##     во сне = пробуждение в клетке; дальше игрок сам расшатывает клетку (механика игры) и освобождает остальных.
##     Никаких общих триггеров и общего рестарта из-за снов нет.
##   • alone_timeout_sec (0 = выкл.): если свободные есть, но к спящему никто не идёт столько секунд, его сон тоже
##     начинает нарастать — чтобы не сидеть во сне вечно. По умолчанию выключено.
##
## Игра (хост) вызывает:
##   capture(player)                 — фермер оглушил игрока: возвращает куб, переносит игрока в сон;
##   set_wake_pressure(player, 0..1) — громкость/тряска спасателя у его клетки (0, если никто не будит);
##   wake(player)                    — вернуть игрока в тело (после dream_death или когда спасатель открыл клетку);
##   set_alive(n)                    — сколько игроков живы (умершие — наблюдатели); по умолчанию 4.
## Сигналы:
##   dream_started(player, cube)     — спрятать его голос для остальных, включить ему dream_screen и камеру сна;
##   dream_death(player, reason)     — умер во сне → вызовите wake(player): он просыпается в клетке;
##   escalating(player)              — его сон пошёл по нарастающей (соло / никого свободного / alone_timeout).

signal dream_started(player: Node3D, cube: Node3D)
signal dream_death(player: Node3D, reason: String)
signal escalating(player: Node3D)

@export var alive := 4
@export var escalate_sec := 150.0         # за сколько секунд сон без спасателя дорастает до смертельного финала
@export var alone_timeout_sec := 0.0

var cubes: Array[Node3D] = []
var assign := {}                          # player → cube
var _esc := {}                            # player → секунды эскалации
var _quiet := {}                          # player → сколько никто не будит
var _wake_p := {}                         # player → давление от спасателя
var _last_cube := -1


func register_cube(c: Node3D) -> void:
	cubes.append(c)
	c.connect("dream_died", _on_died)


func set_alive(n: int) -> void:
	alive = maxi(n, 0)


func free_players() -> int:
	return maxi(alive - assign.size(), 0)


func capture(player: Node3D) -> Node3D:
	if assign.has(player):
		return assign[player]
	var free := cubes.filter(func(c): return c.call("is_free"))
	if free.is_empty():
		push_warning("DreamManager: свободных снов нет")
		return null
	free.sort_custom(func(a, b): return int(a.get("index")) < int(b.get("index")))
	var pick: Node3D = free[0]
	for c in free:                                # не давать подряд один и тот же сон
		if int(c.get("index")) != _last_cube:
			pick = c
			break
	_last_cube = int(pick.get("index"))
	assign[player] = pick
	_quiet[player] = 0.0
	_wake_p[player] = 0.0
	pick.call("begin", player)
	dream_started.emit(player, pick)
	return pick


func set_wake_pressure(player: Node3D, v: float) -> void:
	if assign.has(player):
		_wake_p[player] = clampf(v, 0.0, 1.0)


func wake(player: Node3D) -> void:
	if not assign.has(player):
		return
	var c: Node3D = assign[player]
	assign.erase(player)
	_esc.erase(player)
	_quiet.erase(player)
	_wake_p.erase(player)
	c.call("wake")


func _process(dt: float) -> void:
	var nobody_free := free_players() == 0
	for p in assign.keys():
		var wp: float = _wake_p.get(p, 0.0)
		_quiet[p] = (_quiet.get(p, 0.0) + dt) if wp < 0.05 else 0.0
		var esc_now: bool = nobody_free or (alone_timeout_sec > 0.0 and _quiet[p] > alone_timeout_sec)
		if esc_now and not _esc.has(p):
			_esc[p] = 0.0
			escalating.emit(p)
		elif not esc_now and _esc.has(p) and wp > 0.05:
			_esc.erase(p)                         # пришёл спасатель — дальше решает его голос
		var ep := 0.0
		if _esc.has(p):
			_esc[p] += dt
			ep = clampf(_esc[p] / escalate_sec, 0.0, 1.0)
		(assign[p] as Node3D).call("set_pressure", maxf(wp, ep))
		if _esc.has(p) and _esc[p] > escalate_sec + 25.0:      # финал: сон добивает наверняка
			_esc[p] = -1e9
			(assign[p] as Node3D).call("kill", "dream_end", true)


func _on_died(_cube: Node3D, player: Node3D, _elapsed: int, reason: String) -> void:
	dream_death.emit(player, reason)
