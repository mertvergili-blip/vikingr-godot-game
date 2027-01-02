"""Writes hair and cloth masks into the vertex colours of the cast.

red: hair and beard, green: clothes below the collar, blue: dyed cloth.
Worked out once from the rest pose and the picture, so no pose disturbs them.
"""
import io, json, struct, sys
import numpy as np
from PIL import Image

FOLDER = "assets/characters/cast/"
# crown height, woman, sRGB of the cloth that takes dye
CAST = {
    "heroine": (1.72, True, (60, 77, 107)), "ragnhild": (1.68, True, (107, 28, 33)), "freydis": (1.72, True, (0, 84, 84)),
    "groa": (1.66, True, (77, 77, 107)), "audur": (1.68, True, (36, 36, 74)), "sigrid": (1.70, True, (134, 101, 48)),
    "bjorn": (1.84, False, None), "torstein": (1.74, False, None), "gunnar": (1.80, False, (78, 88, 56)),
    "steinar": (1.84, False, None), "halvard": (1.83, False, (95, 22, 24)), "hero": (1.84, False, None),
}


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def read(j, raw, i):
    a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]
    kind = {5126: "<f4", 5123: "<u2", 5121: "u1", 5125: "<u4"}[a["componentType"]]
    n = {"VEC3": 3, "VEC2": 2, "SCALAR": 1, "VEC4": 4}[a["type"]]
    size = np.dtype(kind).itemsize * n
    st = v.get("byteStride", size); o = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    out = np.stack([np.frombuffer(raw, kind, n, o + k * st) for k in range(a["count"])]).astype(float)
    return out / 65535.0 if a.get("normalized") and kind == "<u2" else out


for who in (sys.argv[1:] or CAST) if __name__ == "__main__" else ():
    top, woman, dyed = CAST[who]
    b = open(FOLDER + who + ".glb", "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + n]); raw = bytearray(b[28 + n:])
    prim = j["meshes"][0]["primitives"][0]
    at = prim["attributes"]
    p = read(j, raw, at["POSITION"]); uv = read(j, raw, at["TEXCOORD_0"])
    im = np.asarray(Image.open(FOLDER + who + ".jpg").convert("RGB").resize((1024, 1024), Image.BOX)).astype(float) / 255
    c = im[np.clip((uv[:, 1] * 1024).astype(int), 0, 1023), np.clip((uv[:, 0] * 1024).astype(int), 0, 1023)] ** 2.2
    flesh = step(0.06, 0.16, c[:, 0] - c[:, 2]) * step(0.16, 0.34, c[:, 0])
    y = p[:, 1]
    near = step(0.24, 0.17, np.hypot(p[:, 0], p[:, 2] - 0.01))
    if woman:
        front = float(p[(y < top - 0.13) & (y > top - 0.18) & (abs(p[:, 0]) < 0.02)][:, 2].max())
        q = (p - np.array([0, top - 0.150, front - 0.042])) / np.array([0.070, 0.096, 0.072])
        hair = step(0.95, 1.10, np.linalg.norm(q, axis=1)) * step(top - 0.215, top - 0.195, y) * near
        # Ears and the nape are flesh too, but sit below the hair line.
        hair *= 1 - step(top - 0.13, top - 0.15, y) * step(-0.035, -0.02, p[:, 2]) * flesh
    else:
        low_end = {"steinar": 0.31, "bjorn": 0.34}.get(who, 0.44)
        hair = step(top - low_end, top - low_end + 0.04, y) * near * (1 - flesh)
        # A beard, not the collar under it: only in front, and narrow.
        low = step(top - 0.24, top - 0.27, y)
        hair *= 1 - low * (1 - step(0.085, 0.065, abs(p[:, 0])) * step(0.05, 0.08, p[:, 2]))
    body = step(top - 0.235, top - 0.28, y) * (1 - hair)
    cloth = np.zeros(len(p))
    if dyed:
        k = (np.array(dyed) / 255) ** 2.2 + 0.0005
        d = c + 0.0005
        cos = (d @ k) / np.linalg.norm(d, axis=1) / np.linalg.norm(k)
        cloth = (cos > {"gunnar": 0.985, "halvard": 0.96, "sigrid": 0.955}.get(who, 0.93)) * body
        if who == "heroine":
            cloth = (c[:, 2] > c[:, 0] * 0.98) * (c.mean(1) > 0.015) * body
        if who == "gunnar":
            cloth *= c[:, 1] > c[:, 0] * 0.96
    masks = np.clip(np.stack([hair, body, cloth, np.ones(len(p))], 1) * 255, 0, 255).astype("u1").tobytes()
    if "COLOR_0" in at:
        v = j["bufferViews"][j["accessors"][at["COLOR_0"]]["bufferView"]]
        raw[v["byteOffset"]:v["byteOffset"] + len(masks)] = masks
    else:
        while len(raw) % 4: raw.append(0)
        j["bufferViews"].append({"buffer": 0, "byteOffset": len(raw), "byteLength": len(masks), "target": 34962})
        j["accessors"].append({"bufferView": len(j["bufferViews"]) - 1, "componentType": 5121, "normalized": True, "count": len(p), "type": "VEC4"})
        at["COLOR_0"] = len(j["accessors"]) - 1
        raw += masks
    j["buffers"][0]["byteLength"] = len(raw)
    while len(raw) % 4: raw.append(0)
    text = json.dumps(j, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    open(FOLDER + who + ".glb", "wb").write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(raw)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(raw), b"BIN\0") + bytes(raw))
    print(who, "hair", int((hair > .5).sum()), "cloth", int(cloth.sum()), "of", len(p))
