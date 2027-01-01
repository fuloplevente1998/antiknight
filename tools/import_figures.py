#!/usr/bin/env python3
"""Brings the modelled figures into assets/figures, for scripts/figure.gd.

    python3 -I tools/import_figures.py <assets/figures> <model.glb> [more.glb ...]

A model arrives with two pictures inside. They are taken out and saved as small
webp files beside it (<name>.webp the colour, <name>_surface.webp roughness in
green and metal in blue); what stays in the GLB is the shape, bones and clips."""
import io
import json
import os
import struct
import sys
from PIL import Image

BIG, SMALL = 1024, 512


def read(path):
    data = open(path, "rb").read()
    size = struct.unpack("<I", data[12:16])[0]
    return json.loads(data[20:20+size]), data[28+size:]


def write(path, tree, blob):
    text = json.dumps(tree, separators=(",", ":")).encode()
    text += b" "*(-len(text) % 4)
    blob += b"\0"*(-len(blob) % 4)
    with open(path, "wb") as out:
        out.write(struct.pack("<4sII", b"glTF", 2, 28+len(text)+len(blob)))
        out.write(struct.pack("<I4s", len(text), b"JSON")+text)
        out.write(struct.pack("<I4s", len(blob), b"BIN\0")+blob)


def split(path, folder):
    name = os.path.splitext(os.path.basename(path))[0]
    tree, blob = read(path)
    views = tree["bufferViews"]
    parts = [blob[v.get("byteOffset", 0):v.get("byteOffset", 0)+v["byteLength"]] for v in views]
    surface = tree["materials"][0]["pbrMetallicRoughness"]
    large = BIG if name.startswith(("captain", "foe")) and tree.get("animations") else SMALL
    pictures = set()
    for slot, ending, side in (("baseColorTexture", "", large), ("metallicRoughnessTexture", "_surface", large//2)):
        image = tree["images"][tree["textures"][surface[slot]["index"]]["source"]]
        pictures.add(image["bufferView"])
        picture = Image.open(io.BytesIO(parts[image["bufferView"]])).convert("RGB")
        if picture.width > side:
            picture = picture.resize((side, side*picture.height//picture.width), Image.LANCZOS)
        picture.save(os.path.join(folder, name+ending+".webp"), quality=86, method=6)
    # Close the holes the pictures leave.
    places, kept, packed = {}, [], b""
    for index, view in enumerate(views):
        if index in pictures:
            continue
        packed += b"\0"*(-len(packed) % 4)
        places[index] = len(kept)
        kept.append(dict(view, byteOffset=len(packed)))
        packed += parts[index]
    for accessor in tree["accessors"]:
        if "bufferView" in accessor:
            accessor["bufferView"] = places[accessor["bufferView"]]
    for mesh in tree["meshes"]:
        for part in mesh["primitives"]:
            part.pop("material", None)
    for key in ("images", "textures", "samplers", "materials"):
        tree.pop(key, None)
    tree["bufferViews"] = kept
    tree["buffers"] = [{"byteLength": len(packed)}]
    write(os.path.join(folder, name+".glb"), tree, packed)
    print(name, os.path.getsize(os.path.join(folder, name+".glb"))//1024, "KB")


if __name__ == "__main__":
    os.makedirs(sys.argv[1], exist_ok=True)
    for model in sys.argv[2:]:
        split(model, sys.argv[1])
