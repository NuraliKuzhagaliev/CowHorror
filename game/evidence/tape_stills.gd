class_name TapeStills
extends RefCounted
## The stills of the clips (docs/story/NEW_MECHANICS.md M4.3): four small PNGs per clip, kept in memory on every peer
## and written to `user://saves/tape/<uid>_<slot>.png` by the host only. Everything that comes from the network or
## from a file is checked here: size of the data, that it decodes as a PNG, its dimensions, the path.

const SLOTS: int = SaveData.STILL_SLOTS
const MAX_BYTES: int = 24 * 1024
const MAX_WIDTH: int = 160
const MAX_HEIGHT: int = 120
const CAPTURE_SIZE: Vector2i = Vector2i(160, 120)
const PHONE_CAPTURE_SIZE: Vector2i = Vector2i(88, 72)

## The folder of the files. Tests point it elsewhere; the real one is `SaveData.STILLS_DIR`.
var root: String = SaveData.STILLS_DIR
## uid -> Array of PackedByteArray (one per slot, empty = missing).
var _png: Dictionary[String, Array] = {}
var _textures: Dictionary[String, Texture2D] = {}


## The PNG bytes as an image when they are an acceptable still, else null.
static func decode(bytes: PackedByteArray) -> Image:
	if bytes.size() < 24 or bytes.size() > MAX_BYTES or not _header_ok(bytes):
		return null
	var image: Image = Image.new()
	if image.load_png_from_buffer(bytes) != OK:
		return null
	if image.get_width() < 1 or image.get_height() < 1 or image.get_width() > MAX_WIDTH or image.get_height() > MAX_HEIGHT:
		return null
	return image


## The PNG signature, the IHDR chunk and a size within the limits, read from the bytes themselves, so that a hostile
## header never reaches the decoder (a 24 KB file can claim a gigantic picture).
static func _header_ok(bytes: PackedByteArray) -> bool:
	var magic: PackedByteArray = PackedByteArray([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])
	if bytes.slice(0, 8) != magic or bytes.slice(12, 16).get_string_from_ascii() != "IHDR":
		return false
	var width: int = (bytes[16] << 24) | (bytes[17] << 16) | (bytes[18] << 8) | bytes[19]
	var height: int = (bytes[20] << 24) | (bytes[21] << 16) | (bytes[22] << 8) | bytes[23]
	return width >= 1 and height >= 1 and width <= MAX_WIDTH and height <= MAX_HEIGHT


## An image shrunk to `size` and encoded; when the PNG is over the limit it is shrunk once more, and dropped if
## it is still too big. Empty bytes mean "no still".
static func encode(source: Image, size: Vector2i = CAPTURE_SIZE) -> PackedByteArray:
	if source == null or source.is_empty():
		return PackedByteArray()
	var image: Image = source.duplicate() as Image
	if image.is_compressed():
		return PackedByteArray()
	image.convert(Image.FORMAT_RGB8)
	image.resize(size.x, size.y, Image.INTERPOLATE_BILINEAR)
	var bytes: PackedByteArray = image.save_png_to_buffer()
	if bytes.size() > MAX_BYTES:
		image.resize(size.x * 3 / 4, size.y * 3 / 4, Image.INTERPOLATE_BILINEAR)
		bytes = image.save_png_to_buffer()
	return bytes if bytes.size() <= MAX_BYTES else PackedByteArray()


func has_clip(uid: String) -> bool:
	return _png.has(uid)


## How many slots of a clip hold a still.
func count(uid: String) -> int:
	var found: int = 0
	for bytes: PackedByteArray in _png.get(uid, []):
		if not bytes.is_empty():
			found += 1
	return found


## Keeps a still in memory (after checking it); false when it was refused.
func put(uid: String, slot: int, bytes: PackedByteArray) -> bool:
	if SaveData.still_path(uid, slot) == "" or decode(bytes) == null:
		return false
	if not _png.has(uid):
		var empty: Array = []
		for index: int in SLOTS:
			empty.append(PackedByteArray())
		_png[uid] = empty
	(_png[uid] as Array)[slot] = bytes
	_textures.erase("%s_%d" % [uid, slot])
	return true


func get_bytes(uid: String, slot: int) -> PackedByteArray:
	var slots: Array = _png.get(uid, [])
	return slots[slot] as PackedByteArray if slot >= 0 and slot < slots.size() else PackedByteArray()


## The still as a texture, or null when the slot is empty ("no signal" is drawn by the viewer).
func texture(uid: String, slot: int) -> Texture2D:
	var key: String = "%s_%d" % [uid, slot]
	if _textures.has(key):
		return _textures[key]
	var image: Image = decode(get_bytes(uid, slot))
	if image == null:
		return null
	var made: ImageTexture = ImageTexture.create_from_image(image)
	_textures[key] = made
	return made


## Every held still of a clip as (slot, bytes) pairs, for sending to a late joiner.
func slots_of(uid: String) -> Dictionary[int, PackedByteArray]:
	var found: Dictionary[int, PackedByteArray] = {}
	for slot: int in SLOTS:
		var bytes: PackedByteArray = get_bytes(uid, slot)
		if not bytes.is_empty():
			found[slot] = bytes
	return found


func uids() -> Array[String]:
	var found: Array[String] = []
	found.assign(_png.keys())
	return found


func path(uid: String, slot: int) -> String:
	var file: String = SaveData.still_path(uid, slot)
	return "" if file == "" else root + file.trim_prefix(SaveData.STILLS_DIR)


## Host: writes the files of a clip. Returns how many were written.
func write_files(uid: String) -> int:
	var written: int = 0
	if DirAccess.make_dir_recursive_absolute(root) != OK:
		return 0
	for slot: int in SLOTS:
		var bytes: PackedByteArray = get_bytes(uid, slot)
		var file: String = path(uid, slot)
		if bytes.is_empty() or file == "":
			continue
		var handle: FileAccess = FileAccess.open(file, FileAccess.WRITE)
		if handle == null:
			push_warning("TapeStills: cannot write %s" % file)
			continue
		handle.store_buffer(bytes)
		written += 1
	return written


## Host: reads the files of a clip into memory (a restored save). Files that do not pass the checks are ignored.
func read_files(uid: String) -> int:
	var found: int = 0
	for slot: int in SLOTS:
		var file: String = path(uid, slot)
		if file == "" or not FileAccess.file_exists(file):
			continue
		if put(uid, slot, FileAccess.get_file_as_bytes(file)):
			found += 1
	return found


## Forgets a clip and deletes its files.
func delete(uid: String) -> void:
	_png.erase(uid)
	for slot: int in SLOTS:
		_textures.erase("%s_%d" % [uid, slot])
		var file: String = path(uid, slot)
		if file != "" and FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)


## Deletes the files of every clip whose uid is not in `keep` (a new run, a restore); other files are left alone.
func sweep(keep: Array[String]) -> int:
	var removed: int = 0
	for uid: String in uids():
		if not keep.has(uid):
			_png.erase(uid)
	var dir: DirAccess = DirAccess.open(root)
	if dir == null:
		return 0
	for file: String in dir.get_files():
		var uid: String = file.get_slice("_", 0)
		if SaveData.still_path(uid, 0) != "" and file.ends_with(".png") and not keep.has(uid):
			dir.remove(file)
			removed += 1
	return removed
