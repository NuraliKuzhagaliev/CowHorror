"""Reads and patches the artist's farm model (glTF binary) without an exporter: nothing but the numbers that are asked for changes."""
import json
import struct

import numpy as np

KIND = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
WIDE = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


class Glb:
    def __init__(self, path):
        raw = open(path, "rb").read()
        size = struct.unpack("<I", raw[12:16])[0]
        self.json = json.loads(raw[20:20 + size])
        at = 20 + size
        self.data = bytearray(raw[at + 8:at + 8 + struct.unpack("<I", raw[at:at + 4])[0]])

    def pack(self):
        """Leaves out the numbers that nothing uses any more: every change of a primitive's size leaves its old ones behind."""
        primitives = [p for mesh in self.json["meshes"] for p in mesh["primitives"]]
        uses = [(p["attributes"], key) for p in primitives for key in p["attributes"]] + [(p, "indices") for p in primitives if "indices" in p]
        uses += [(target, key) for p in primitives for target in p.get("targets", []) for key in target]
        uses += [(skin, "inverseBindMatrices") for skin in self.json.get("skins", []) if "inverseBindMatrices" in skin]
        uses += [(sampler, key) for a in self.json.get("animations", []) for sampler in a["samplers"] for key in ("input", "output")]
        self.json["accessors"] = self._keep(self.json["accessors"], uses)
        uses = [(a, "bufferView") for a in self.json["accessors"] if "bufferView" in a]
        uses += [(image, "bufferView") for image in self.json.get("images", []) if "bufferView" in image]
        self.json["bufferViews"] = self._keep(self.json["bufferViews"], uses)
        data = bytearray()
        for view in self.json["bufferViews"]:
            start = view.get("byteOffset", 0)
            data += b"\0" * (-len(data) % 4)
            view["byteOffset"] = len(data)
            data += self.data[start:start + view["byteLength"]]
        self.data = data

    @staticmethod
    def _keep(things, uses):
        """The things that are used, and every use told the new number."""
        kept = sorted({holder[key] for holder, key in uses})
        number = {old: new for new, old in enumerate(kept)}
        for holder, key in uses:
            holder[key] = number[holder[key]]
        return [things[old] for old in kept]

    def save(self, path):
        self.pack()
        text = json.dumps(self.json, separators=(",", ":"), ensure_ascii=False).encode("utf8")
        text += b" " * (-len(text) % 4)
        self.data += b"\0" * (-len(self.data) % 4)
        self.json["buffers"][0]["byteLength"] = len(self.data)
        text = json.dumps(self.json, separators=(",", ":"), ensure_ascii=False).encode("utf8")
        text += b" " * (-len(text) % 4)
        whole = 12 + 8 + len(text) + 8 + len(self.data)
        with open(path, "wb") as out:
            out.write(struct.pack("<III", 0x46546C67, 2, whole))
            out.write(struct.pack("<II", len(text), 0x4E4F534A) + text)
            out.write(struct.pack("<II", len(self.data), 0x004E4942) + self.data)

    def node(self, name):
        found = [n for n in self.json["nodes"] if n.get("name") == name]
        if len(found) != 1:
            raise KeyError(f"{len(found)} nodes called {name}")
        return found[0]

    def read(self, accessor):
        """A copy of the numbers of an accessor."""
        a = self.json["accessors"][accessor]
        v = self.json["bufferViews"][a["bufferView"]]
        kind, wide = np.dtype(KIND[a["componentType"]]), WIDE[a["type"]]
        start = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        stride = v.get("byteStride", kind.itemsize * wide)
        if stride == kind.itemsize * wide:
            return np.frombuffer(self.data, kind, a["count"] * wide, start).reshape(a["count"], wide).copy()
        return np.stack([np.frombuffer(self.data, kind, wide, start + i * stride) for i in range(a["count"])])

    def write(self, accessor, numbers):
        """The same count of numbers back where they were."""
        a = self.json["accessors"][accessor]
        v = self.json["bufferViews"][a["bufferView"]]
        kind, wide = np.dtype(KIND[a["componentType"]]), WIDE[a["type"]]
        if numbers.shape != (a["count"], wide) or v.get("byteStride", kind.itemsize * wide) != kind.itemsize * wide:
            raise ValueError("another shape")
        start = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        raw = numbers.astype(kind).tobytes()
        self.data[start:start + len(raw)] = raw
        if "min" in a:
            a["min"], a["max"] = numbers.min(0).tolist(), numbers.max(0).tolist()

    def append(self, like, numbers):
        """A new accessor of the same kind as `like`; returns its number."""
        a = self.json["accessors"][like]
        kind = np.dtype(KIND[a["componentType"]])
        self.data += b"\0" * (-len(self.data) % 4)
        raw = numbers.astype(kind).tobytes()
        view = {"buffer": 0, "byteOffset": len(self.data), "byteLength": len(raw)}
        old = self.json["bufferViews"][a["bufferView"]]
        if "target" in old:
            view["target"] = old["target"]
        self.data += raw
        self.json["bufferViews"].append(view)
        made = {k: v for k, v in a.items() if k not in ("bufferView", "byteOffset", "count", "min", "max")}
        made.update(bufferView=len(self.json["bufferViews"]) - 1, count=len(numbers))
        if "min" in a:
            made["min"], made["max"] = numbers.min(0).tolist(), numbers.max(0).tolist()
        self.json["accessors"].append(made)
        return len(self.json["accessors"]) - 1

    def store(self, numbers, wide, kind, target, bounds=False):
        """A new accessor of any kind ("VEC3", 5126, 34962); returns its number. Shares from 0 to 1 may be kept as bytes (5121)."""
        numbers = np.asarray(numbers)
        shares = kind == 5121
        if shares:
            numbers = np.round(numbers * 255)
        self.data += b"\0" * (-len(self.data) % 4)
        raw = numbers.astype(KIND[kind]).tobytes()
        self.json["bufferViews"].append({"buffer": 0, "byteOffset": len(self.data), "byteLength": len(raw), "target": target})
        self.data += raw
        made = {"bufferView": len(self.json["bufferViews"]) - 1, "componentType": kind, "count": len(numbers), "type": wide}
        if shares:
            made["normalized"] = True
        if bounds:
            made["min"], made["max"] = numbers.astype(np.float32).min(0).tolist(), numbers.astype(np.float32).max(0).tolist()
        self.json["accessors"].append(made)
        return len(self.json["accessors"]) - 1
