#!/usr/bin/env python3
"""Copies the used 3D models and textures of the downloaded CC0 packs into assets/ and sets their import options.

Usage: python tools/art/prepare_models.py --copy <folder with the unpacked packs>
       godot --headless --path . --import            (creates the .import files)
       python tools/art/prepare_models.py --imports  (sets the options below in them)
       godot --headless --path . --import            (imports again with these options)

Only the files listed here enter the game (NFR-011). Everything is copied byte for byte, except the glTF trees and
plants: their reference to a 20 MB normal map, which the game does not use, is taken out.
Standard library only. The files are data for this script; nothing in them is run.
"""
import argparse
import json
import pathlib
import re
import shutil
import sys
import zipfile

ROOT = pathlib.Path(__file__).resolve().parents[2]
MODELS = ROOT / "assets" / "models"
TEXTURES = ROOT / "assets" / "textures"

# pack folder below the source folder -> (folder below assets/models, files)
PACKS = {
    "loomad": ("loomad", ["glTF/Horse.gltf"]),
    "tegelased": ("tegelased", ["Individual Characters/glTF/Casual.gltf"]),
    "hooned": ("hooned", [f"FBX/{n}.fbx" for n in ("BigBarn", "OpenBarn", "Silo", "Windmill", "Well", "Fence")]),
    "loodus": ("loodus",
               [f"glTF/{n}.gltf" for n in ("BirchTree_1", "BirchTree_2", "BirchTree_5", "Bush", "Bush_Large",
                                          "Bush_Flowers", "Flower_1_Clump", "Flower_2_Clump", "Flower_3_Clump",
                                          "Flower_4_Clump", "Grass_Small", "Grass_Large")]
               + [f"FBX/{n}.fbx" for n in ("NormalTree_1", "NormalTree_2", "NormalTree_4", "PineTree_1", "PineTree_2",
                                          "PineTree_5", "Rock_1", "Rock_2", "Rock_3", "Rock_5")]
               + ["glTF/BirchTree_Bark.jpg", "glTF/BirchTree_Leaves.png", "glTF/NormalTree_Bark.jpg",
                  "glTF/NormalTree_Leaves.png", "glTF/PineTree_Bark.jpg", "glTF/PineTree_Leaves.png",
                  "glTF/Bush_Leaves.png", "glTF/Flowers.png", "glTF/Grass.png", "glTF/Rocks.jpg"]),
}
# zip in the source folder "tekstuurid" -> the one picture the ground shader reads
GROUND = {"Grass005_1K-JPG.zip": "Grass005_1K-JPG_Color.jpg", "Ground054_1K-JPG.zip": "Ground054_1K-JPG_Color.jpg"}

SCENE_OPTIONS = {"import_script/path": '"res://tools/import/model_import.gd"', "meshes/ensure_tangents": "false",
                 "meshes/generate_lods": "false", "meshes/create_shadow_meshes": "false", "meshes/light_baking": "0"}
TEXTURE_OPTIONS = {"compress/mode": "2", "mipmaps/generate": "true", "detect_3d/compress_to": "0"}


def without_normal_map(text: str) -> str:
    doc = json.loads(text)
    for m in doc.get("materials", []):
        m.pop("normalTexture", None)
    used = sorted({m["pbrMetallicRoughness"]["baseColorTexture"]["index"] for m in doc.get("materials", [])
                   if "baseColorTexture" in m.get("pbrMetallicRoughness", {})})
    images = [doc["images"][doc["textures"][t]["source"]] for t in used]
    textures = [dict(doc["textures"][t], source=i) for i, t in enumerate(used)]
    for m in doc.get("materials", []):
        ref = m.get("pbrMetallicRoughness", {}).get("baseColorTexture")
        if ref:
            ref["index"] = used.index(ref["index"])
    doc["images"], doc["textures"] = images, textures
    return json.dumps(doc, indent="\t") + "\n"


def copy(source: pathlib.Path) -> None:
    for pack, (folder, files) in PACKS.items():
        out = MODELS / folder
        out.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(source / pack / "License.txt", out / "License.txt")
        for f in files:
            src = source / pack / f
            dst = out / src.name
            if folder == "loodus" and src.suffix == ".gltf":
                dst.write_text(without_normal_map(src.read_text("utf-8")), "utf-8", newline="\n")
                shutil.copyfile(src.with_suffix(".bin"), dst.with_suffix(".bin"))
            else:
                shutil.copyfile(src, dst)
    TEXTURES.mkdir(parents=True, exist_ok=True)
    for archive, member in GROUND.items():
        with zipfile.ZipFile(source / "tekstuurid" / archive) as z:
            name = next(n for n in z.namelist() if n.endswith("_Color.jpg"))
            (TEXTURES / member.replace("_1K-JPG", "")).write_bytes(z.read(name))


def set_options(path: pathlib.Path, options: dict) -> None:
    text = path.read_text("utf-8")
    for key, value in options.items():
        text, n = re.subn(rf"(?m)^{re.escape(key)}=.*$", lambda _m: f"{key}={value}", text)
        if n != 1:
            sys.exit(f"{path.name}: no option {key}")
    path.write_text(text, "utf-8", newline="\n")


def imports() -> None:
    for f in sorted([*MODELS.rglob("*.import"), *TEXTURES.rglob("*.import")]):
        if f.name.endswith((".gltf.import", ".fbx.import")):
            set_options(f, SCENE_OPTIONS)
        else:
            set_options(f, dict(TEXTURE_OPTIONS, **{"process/size_limit": "1024"} if f.name.endswith(".jpg.import") else {}))
    print("import options set")


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--copy", type=pathlib.Path, metavar="FOLDER")
    p.add_argument("--imports", action="store_true")
    a = p.parse_args()
    if a.copy:
        copy(a.copy)
    if a.imports:
        imports()
    if not (a.copy or a.imports):
        p.print_help()
