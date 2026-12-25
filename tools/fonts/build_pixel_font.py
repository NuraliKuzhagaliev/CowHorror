"""Builds assets/fonts/pixel/pixel.fnt + pixel.png: the 5x7 font of the phone and of the camcorder's files.

The Latin letters and the icons are the artist's (items pack v22, assets/items/ui/px_font.png + .json, given as
arguments); the Cyrillic letters are drawn here. The icons stand at U+E000 and on, in the order of the artist's list.

    python -I tools/fonts/build_pixel_font.py <px_font.png> <px_font.json> assets/fonts/pixel
"""
import json
import struct
import sys
import zlib

HEIGHT = 8
ATLAS_WIDTH = 256
ICONS_FROM = 0xE000

SAME = dict(zip("АВЕКМНОРСТХаеорсух", "ABEKMHOPCTXaeopcyx"))
UPPER = {
    "Б": "##### #.... #.... ####. #...# #...# ####.", "Г": "##### #.... #.... #.... #.... #.... #....",
    "Д": "..##. .#.#. .#.#. .#.#. .#.#. ##### #...#", "Ж": "#.#.# #.#.# .###. ..#.. .###. #.#.# #.#.#",
    "З": ".###. #...# ....# ..##. ....# #...# .###.", "И": "#...# #...# #..## #.#.# ##..# #...# #...#",
    "Й": ".###. ..... #...# #..## #.#.# ##..# #...#", "Л": "..### .#..# .#..# .#..# .#..# .#..# #...#",
    "П": "##### #...# #...# #...# #...# #...# #...#", "У": "#...# #...# #...# .#### ....# #...# .###.",
    "Ф": "..#.. .###. #.#.# #.#.# #.#.# .###. ..#..", "Ц": "#..#. #..#. #..#. #..#. #..#. #..#. ##### ....#",
    "Ч": "#...# #...# #...# .#### ....# ....# ....#", "Ш": "#.#.# #.#.# #.#.# #.#.# #.#.# #.#.# #####",
    "Щ": "#.#.# #.#.# #.#.# #.#.# #.#.# #.#.# ##### ....#", "Ъ": "##... .#... .#... .###. .#..# .#..# .###.",
    "Ы": "#...# #...# #...# ##..# #.#.# #.#.# ##..#", "Ь": "#.... #.... #.... ####. #...# #...# ####.",
    "Э": ".###. #...# ....# ..### ....# #...# .###.", "Ю": "#..#. #.#.# #.#.# ###.# #.#.# #.#.# #..#.",
    "Я": ".#### #...# #...# .#### ..#.# .#..# #...#", "Ё": ".#.#. ##### #.... ####. #.... #.... #####",
}
LOWER = {
    "б": "...## .##.. #.... ####. #...# #...# .###.", "в": "..... ..... ####. #...# ####. #...# ####.",
    "г": "..... ..... ####. #.... #.... #.... #....", "д": "..... ..... ..##. .#.#. .#.#. ##### #...#",
    "ж": "..... ..... #.#.# .###. ..#.. .###. #.#.#", "з": "..... ..... ####. ....# .###. ....# ####.",
    "и": "..... ..... #...# #..## #.#.# ##..# #...#", "й": "..#.. ..... #...# #..## #.#.# ##..# #...#",
    "к": "..... ..... #..#. #.#.. ##... #.#.. #..#.", "л": "..... ..... ..### .#..# .#..# .#..# #...#",
    "м": "..... ..... #...# ##.## #.#.# #...# #...#", "н": "..... ..... #...# #...# ##### #...# #...#",
    "п": "..... ..... ##### #...# #...# #...# #...#", "т": "..... ..... ##### ..#.. ..#.. ..#.. ..#..",
    "ф": "..... ..#.. .###. #.#.# #.#.# .###. ..#..", "ц": "..... ..... #..#. #..#. #..#. #..#. ##### ....#",
    "ч": "..... ..... #...# #...# .#### ....# ....#", "ш": "..... ..... #.#.# #.#.# #.#.# #.#.# #####",
    "щ": "..... ..... #.#.# #.#.# #.#.# #.#.# ##### ....#", "ъ": "..... ..... ##... .#... .###. .#..# .###.",
    "ы": "..... ..... #...# #...# ##..# #.#.# ##..#", "ь": "..... ..... #.... #.... ####. #...# ####.",
    "э": "..... ..... ####. ....# ..### ....# ####.", "ю": "..... ..... #..#. #.#.# ###.# #.#.# #..#.",
    "я": "..... ..... .#### #...# .#### .#..# #...#", "ё": ".#.#. ..... .###. #...# ##### #.... .###.",
}
SIGNS = {
    "\u2014": "..... ..... ..... ##### ..... ..... .....", "\u2013": "..... ..... ..... .###. ..... ..... .....",
    "\u2026": "..... ..... ..... ..... ..... ..... #.#.#", "\u00ab": "..... ..... ..#.# .#.#. #.#.. .#.#. ..#.#",
    "\u00bb": "..... ..... #.#.. .#.#. ..#.# .#.#. #.#..", "\u2116": "#..#. #..#. ##.## #.### #.### #..#. #..#.",
    "\u00b7": "... ... ... .#. ... ... ...",
}


def read_png(path):
    data = open(path, "rb").read()
    at, packed = 8, b""
    while at < len(data):
        size = struct.unpack(">I", data[at:at + 4])[0]
        kind, body = data[at + 4:at + 8], data[at + 8:at + 8 + size]
        at += size + 12
        if kind == b"IHDR":
            width, height, depth, colour = struct.unpack(">IIBB", body[:10])
            assert (depth, colour) == (8, 6), "an RGBA png is expected"
        elif kind == b"IDAT":
            packed += body
    raw, stride, before, rows = zlib.decompress(packed), width * 4, bytearray(width * 4), []
    for y in range(height):
        kind, row = raw[y * (stride + 1)], bytearray(raw[y * (stride + 1) + 1:(y + 1) * (stride + 1)])
        for x in range(stride):
            left, up, corner = row[x - 4] if x > 3 else 0, before[x], before[x - 4] if x > 3 else 0
            guess = left + up - corner
            nearest = min((abs(guess - left), 0, left), (abs(guess - up), 1, up), (abs(guess - corner), 2, corner))[2]
            row[x] = (row[x] + (0, left, up, (left + up) // 2, nearest)[kind]) & 255
        rows.append(row)
        before = row
    return rows


def write_png(path, rows):
    def chunk(kind, body):
        return struct.pack(">I", len(body)) + kind + body + struct.pack(">I", zlib.crc32(kind + body))
    raw = b"".join(b"\0" + b"".join(b"\xff\xff\xff" + bytes([255 if dot else 0]) for dot in row) for row in rows)
    head = struct.pack(">IIBBBBB", len(rows[0]), len(rows), 8, 6, 0, 0, 0)
    open(path, "wb").write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", head) + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


def artist_glyphs(png, listing):
    pixels, table = read_png(png), json.load(open(listing, encoding="utf8"))
    table = table.get("glyphs", table)
    glyphs, icons = {}, []
    for name, place in table.items():
        if not isinstance(place, list):
            continue
        x, y, width = (int(value) for value in place[:3])
        art = [[y + r < len(pixels) and pixels[y + r][(x + c) * 4 + 3] > 100 for c in range(width)] for r in range(HEIGHT)]
        if len(name) == 1:
            glyphs[ord(name)] = art
        else:
            glyphs[ICONS_FROM + len(icons)] = art
            icons.append(name)
    return glyphs, icons


def drawn(text):
    rows = [[dot == "#" for dot in row] for row in text.split()]
    return rows + [[False] * len(rows[0])] * (HEIGHT - len(rows))


def main(png, listing, folder):
    glyphs, icons = artist_glyphs(png, listing)
    for letter, text in {**UPPER, **LOWER, **SIGNS}.items():
        glyphs[ord(letter)] = drawn(text)
    for letter, same in SAME.items():
        glyphs[ord(letter)] = glyphs[ord(same)]
    glyphs.setdefault(0xA0, glyphs[32])
    rows, lines, x, y = [[False] * ATLAS_WIDTH for _ in range(HEIGHT + 1)], [], 0, 0
    for code in sorted(glyphs):
        art = glyphs[code]
        width = len(art[0])
        if x + width + 1 > ATLAS_WIDTH:
            x, y = 0, y + HEIGHT + 1
            rows += [[False] * ATLAS_WIDTH for _ in range(HEIGHT + 1)]
        for r in range(HEIGHT):
            rows[y + r][x:x + width] = art[r]
        lines.append(f"char id={code} x={x} y={y} width={width} height={HEIGHT} xoffset=0 yoffset=0 xadvance={width + 1} page=0 chnl=15")
        x += width + 1
    write_png(f"{folder}/pixel.png", rows)
    head = [
        "info face=\"Pixel 2006\" size=8 bold=0 italic=0 charset=\"\" unicode=1 stretchH=100 smooth=0 aa=0 padding=0,0,0,0 spacing=1,1",
        f"common lineHeight=9 base=7 scaleW={ATLAS_WIDTH} scaleH={len(rows)} pages=1 packed=0",
        "page id=0 file=\"pixel.png\"", f"chars count={len(lines)}",
    ]
    open(f"{folder}/pixel.fnt", "w", encoding="utf8", newline="\n").write("\n".join(head + lines) + "\n")
    print("icons:", ", ".join(f"{name} {ICONS_FROM + index:X}" for index, name in enumerate(icons)))


if __name__ == "__main__":
    main(*sys.argv[1:4])
