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

    def save(self, path):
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
