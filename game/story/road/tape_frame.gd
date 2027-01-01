class_name TapeFrame
extends RefCounted
## One frame of Arman's recordings as bytes: a small JPEG, as a camcorder of 2006 kept its films, four times as many points as a
## still of the team's tape (TapeStills) in about as many bytes. Everything that comes from the network is checked here: how
## much it is, that its header claims no larger picture than ours, that it decodes. A PNG still (TapeStills) is a frame too.

const MAX_BYTES: int = 40 * 1024
const QUALITY: float = 0.82
## The markers of a JPEG that name its size (baseline, extended, progressive), and those that carry no length.
const SIZE_MARKERS: Array[int] = [0xC0, 0xC1, 0xC2]
const START_OF_SCAN: int = 0xDA


static func encode(image: Image) -> PackedByteArray:
	if image == null or image.is_empty() or image.is_compressed():
		return PackedByteArray()
	var made: Image = image
	if made.get_format() != Image.FORMAT_RGB8:
		made = image.duplicate() as Image
		made.convert(Image.FORMAT_RGB8)
	var bytes: PackedByteArray = made.save_jpg_to_buffer(QUALITY)
	return bytes if bytes.size() <= MAX_BYTES else PackedByteArray()


## The bytes as a picture when they are an acceptable frame, else null.
static func decode(bytes: PackedByteArray) -> Image:
	if bytes.size() < 24 or bytes.size() > MAX_BYTES:
		return null
	if bytes[0] != 0xFF or bytes[1] != 0xD8:
		return TapeStills.decode(bytes)
	var claimed: Vector2i = _jpeg_size(bytes)
	if claimed.x < 1 or claimed.y < 1 or claimed.x > TapeLens.SIZE.x or claimed.y > TapeLens.SIZE.y:
		return null
	var image: Image = Image.new()
	return image if image.load_jpg_from_buffer(bytes) == OK else null


## What the header says, read from the bytes themselves: a hostile one never reaches the decoder. Zero: it says nothing.
static func _jpeg_size(bytes: PackedByteArray) -> Vector2i:
	var at: int = 2
	while at + 9 < bytes.size():
		if bytes[at] != 0xFF:
			return Vector2i.ZERO
		var marker: int = bytes[at + 1]
		if marker in SIZE_MARKERS:
			return Vector2i((bytes[at + 7] << 8) | bytes[at + 8], (bytes[at + 5] << 8) | bytes[at + 6])
		if marker == START_OF_SCAN:
			return Vector2i.ZERO
		at += 2 + maxi((bytes[at + 2] << 8) | bytes[at + 3], 2)
	return Vector2i.ZERO
