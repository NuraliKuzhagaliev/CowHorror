class_name Diary
extends RefCounted
## The farmer's diary as the team knows it: whether the book was found and which torn-off lower halves of its fourteen
## pages. It is a page of the notebook (`Notebook.set_page`), so the host keeps it, checkpoints save it and whoever joins
## later has it. The words are translation keys; on the pictures they stay as the farmer wrote them.

const SHEETS: int = 14
## From this page on he is out of his mind; these halves lie under the ground.
const FIRST_BELOW: int = 8
const PAGE_ID: String = "diary"


static func _codes() -> Dictionary:
	return Notebook.current.page(PAGE_ID).get("codes", {}) if Notebook.current != null else {}


static func has_book() -> bool:
	return str(_codes().get("book", "")) == "1"


## The numbers of the halves that were found, 1 to SHEETS, in order.
static func found() -> Array[int]:
	var numbers: Array[int] = []
	for word: String in str(_codes().get("sheets", "")).split(" ", false):
		var number: int = word.to_int()
		if number >= 1 and number <= SHEETS and not numbers.has(number):
			numbers.append(number)
	numbers.sort()
	return numbers


static func is_empty() -> bool:
	return not has_book() and found().is_empty()


## Host only. False when the team has it already.
static func find_book() -> bool:
	if Notebook.current == null or has_book():
		return false
	_write(true, found())
	return true


## Host only. False when the team has it already.
static func find_sheet(number: int) -> bool:
	var numbers: Array[int] = found()
	if Notebook.current == null or number < 1 or number > SHEETS or numbers.has(number):
		return false
	numbers.append(number)
	numbers.sort()
	_write(has_book(), numbers)
	return true


static func _write(book: bool, numbers: Array[int]) -> void:
	Notebook.current.set_page(PAGE_ID, "PAPER_DIARY" if book else "PAPER_SHEETS", "PAPER_DIARY_COUNT" if book else "PAPER_SHEETS_COUNT", {
		"book": "1" if book else "", "sheets": " ".join(numbers.map(func(number: int) -> String: return str(number))),
		"found": str(numbers.size()), "total": str(SHEETS),
	})


static func top_key(number: int) -> String:
	return "PAPER_DIARY_%02d_TOP" % number


static func bottom_key(number: int) -> String:
	return "PAPER_DIARY_%02d_BOTTOM" % number
