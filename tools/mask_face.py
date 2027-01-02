"""Tells the shader where on the face every point of the cast lies.

TEXCOORD_1: place on the face seen from the front, 30 cm across, middle at 0.5. Alpha of the vertex colour: how far it follows the
jaw. The eyes and mouths themselves are listed in Cast.FACE.
"""
import json, struct, sys
import numpy as np
from mask_cast import FOLDER, read, step

# how far below the crown the middle of the face is; the mouth, seen from there
FACES = {
    "hero": (.165, -.0314), "heroine": (.17, -.014), "halvard": (.165, -.0205), "bjorn": (.18, -.042), "steinar": (.165, -.033),
    "torstein": (.165, -.0414), "gunnar": (.175, -.0336), "audur": (.155, -.0412), "freydis": (.17, -.0428), "ragnhild": (.155, -.0356),
    "groa": (.165, -.0389), "sigrid": (.16, -.0412),
}

for who in sys.argv[1:] or FACES:
    low, lips = FACES[who]
    b = open(FOLDER + who + ".glb", "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + n]); raw = bytearray(b[28 + n:])
    at = j["meshes"][0]["primitives"][0]["attributes"]
    p = read(j, raw, at["POSITION"])
    x, y, z = p[:, 0], p[:, 1] - (p[:, 1].max() - low), p[:, 2]
    face = (abs(x) < .12) & (abs(y) < .145) & (z > -.01)
    # Behind the ears: sent up out of the picture, so no seam crosses an eye.
    spot = np.stack([.5 + x / .3, np.where(z > -.01, .5 + y / .3, 1)], 1)
    spot = np.clip(spot * 65535, 0, 65535).astype("<u2").tobytes()
    jaw = step(lips - .006, lips - .020, y) * step(lips - .125, lips - .075, y) * step(-.01, .04, z) * step(.085, .055, abs(x))
    v = j["bufferViews"][j["accessors"][at["COLOR_0"]]["bufferView"]]
    o = v["byteOffset"]
    raw[o + 3:o + 4 * len(p):4] = (jaw * 255).astype("u1").tobytes()
    if "TEXCOORD_1" in at:
        v = j["bufferViews"][j["accessors"][at["TEXCOORD_1"]]["bufferView"]]
        raw[v["byteOffset"]:v["byteOffset"] + len(spot)] = spot
    else:
        while len(raw) % 4: raw.append(0)
        j["bufferViews"].append({"buffer": 0, "byteOffset": len(raw), "byteLength": len(spot), "target": 34962})
        j["accessors"].append({"bufferView": len(j["bufferViews"]) - 1, "componentType": 5123, "normalized": True, "count": len(p), "type": "VEC2"})
        at["TEXCOORD_1"] = len(j["accessors"]) - 1
        raw += spot
    j["buffers"][0]["byteLength"] = len(raw)
    while len(raw) % 4: raw.append(0)
    text = json.dumps(j, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    open(FOLDER + who + ".glb", "wb").write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(raw)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(raw), b"BIN\0") + bytes(raw))
    print(who, "face", int(face.sum()), "jaw", int((jaw > .5).sum()), "of", len(p))
