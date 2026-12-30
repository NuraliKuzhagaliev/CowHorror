class_name TeamPhoto
extends RefCounted
## The group picture under the bridge on Arman's camera (IMG_0028): the artist's picture of their bikes, and beside them those
## who are really there tonight, in their own clothes. Once, after his last recording, somebody tall and without a face stands behind
## their backs in it (docs/SCARES.md S6).

const BASE: String = "res://assets/items/photos/IMG_0028_p%d.png"
const PEOPLE: Array[Texture2D] = [
	preload("res://assets/items/photos/people/person_0.png"), preload("res://assets/items/photos/people/person_1.png"),
	preload("res://assets/items/photos/people/person_2.png"), preload("res://assets/items/photos/people/person_3.png"),
	preload("res://assets/items/photos/people/person_4.png"), preload("res://assets/items/photos/people/person_5.png"),
]
const ARMAN: int = 4
const ONE_MORE: int = 5
const MOST: int = 4
## Where their feet are in the picture (pixels), Arman first; whoever is farther back comes first into the picture.
const PLACES: Array[Vector2i] = [Vector2i(204, 184), Vector2i(236, 188), Vector2i(268, 185), Vector2i(222, 176), Vector2i(253, 176)]
## And his: farther back, between two of them, over their heads.
const BEHIND: Array[Vector2i] = [Vector2i(220, 160), Vector2i(252, 160)]
const SHADOW: Color = Color(0.03, 0.01, 0.015, 0.55)

static var _made: Dictionary[String, Texture2D] = {}


## The picture for these heroes (their numbers, Player.character).
static func picture(heroes: Array[int], has_one_more: bool) -> Texture2D:
	var who: Array[int] = heroes.slice(0, MOST)
	var key: String = "%s/%s" % [who, has_one_more]
	if not _made.has(key):
		_made[key] = ImageTexture.create_from_image(_paint(who, has_one_more))
	return _made[key]


static func _paint(heroes: Array[int], has_one_more: bool) -> Image:
	var image: Image = (load(BASE % clampi(heroes.size(), 1, MOST)) as Texture2D).get_image()
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	if has_one_more:
		_put(image, ONE_MORE, BEHIND[0 if heroes.size() <= 1 else 1])
	var people: Array[int] = [ARMAN]
	people.append_array(heroes.map(func(hero: int) -> int: return clampi(hero, 0, MOST - 1)))
	var order: Array = range(people.size())
	order.sort_custom(func(a: int, b: int) -> bool: return PLACES[a].y < PLACES[b].y)
	for index: int in order:
		_put(image, people[index], PLACES[index])
	return image


static func _put(image: Image, person: int, feet: Vector2i) -> void:
	var cut: Image = PEOPLE[person].get_image()
	if cut.is_compressed():
		cut.decompress()
	cut.convert(Image.FORMAT_RGBA8)
	for x: int in range(-13, 14):
		for y: int in range(-2, 3):
			var at: Vector2i = feet + Vector2i(x, y)
			if Vector2(x / 13.0, y / 2.5).length() < 1.0 and Rect2i(Vector2i.ZERO, image.get_size()).has_point(at):
				image.set_pixelv(at, image.get_pixelv(at).lerp(Color(SHADOW, 1.0), SHADOW.a))
	image.blend_rect(cut, Rect2i(Vector2i.ZERO, cut.get_size()), feet - Vector2i(cut.get_width() / 2, cut.get_height()))
