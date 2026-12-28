class_name PhoneMemory
extends RefCounted
## What the phone of this machine's hero remembers from one level to the next: messages, calls, the best snake, how it is
## set. A new game (or another hero) starts with the phone as `PhoneBook` has it. Nothing of it goes into a save.

const LONGEST_LIST: int = 20
const TONES: int = 3
const WALLPAPERS: int = 4
## The wallpaper of each hero at the beginning.
const PAPERS: Array[int] = [2, 0, 3, 1]
## Five past eight in the evening.
const EVENING: float = 1205.0

static var _current: PhoneMemory

var character: int = 0
var inbox: Array[PhoneMessage] = []
var sent: Array[PhoneMessage] = []
## The calls made, newest first: number, time and how many seconds were talked.
var calls: Array[PhoneMessage] = []
var snake_best: int = 0
## They were told which keys drive it.
var is_explained: bool = false
## They were told that there is no network here (the bars on the screen say it from then on).
var knows_no_signal: bool = false
var key_tones: bool = true
var tone: int = 0
var wallpaper: int = 0
## The time of day in minutes; it goes on.
var minutes: float = EVENING
var stopwatch: float = 0.0
var stopwatch_runs: bool = false


static func of(who: int) -> PhoneMemory:
	if _current == null or _current.character != who:
		_current = PhoneMemory.new()
		_current.character = who
		_current.inbox = PhoneBook.inbox_of(who)
		_current.snake_best = PhoneBook.SNAKE_BEST[who] if who >= 0 and who < PhoneBook.SNAKE_BEST.size() else 0
		_current.wallpaper = PAPERS[who] if who >= 0 and who < WALLPAPERS else 0
	return _current


static func clear() -> void:
	_current = null


func unread() -> int:
	return inbox.filter(func(message: PhoneMessage) -> bool: return not message.is_read).size()


static func remember(list: Array[PhoneMessage], message: PhoneMessage) -> void:
	list.push_front(message)
	if list.size() > LONGEST_LIST:
		list.pop_back()
