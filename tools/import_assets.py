#!/usr/bin/env python3
"""Copia os assets Kenney (CC0) usados pelo jogo para assets/ e gera assets/catalog.json.

Uso: python3 tools/import_assets.py <pasta do espelho kenney.nl> <pasta com Fredoka.ttf>
"""
import json, shutil, sys
from pathlib import Path
from PIL import Image
import numpy as np

SRC = Path(sys.argv[1])
FONT_SRC = Path(sys.argv[2])
DST = Path(__file__).resolve().parent.parent / "assets"

CITY = {"side": 66, "road_x": 73, "road_y": 81, "cross": 89, "walk_x": 64, "walk_y": 56,
        "park": 61, "fountain": 43, "asphalt": 80, "water": 1, "wall_a": 7, "wall_b": 8, "lot": 112}
LAND = {"grass": 67, "grass2": 75, "dirt": 83, "road_x": 74, "road_y": 82, "cross": 89}
BASES = [1, 2, 3, 9, 10, 14, 17, 21, 22, 25, 26, 29, 30, 33, 34, 36, 37, 46, 92, 99, 106, 107,
         113, 114, 115, 117, 122, 123, 124, 125]
SPECIAL_BASES = {"delegacia": 40, "bar": 18, "supermercado": 100, "farmacia": 20, "loja_celular": 109,
                 "banco": 92, "banco_central": 122, "joalheria": 12, "posto": 4, "casa": 21,
                 "presidio": 85, "porto": 93, "estadio": 26}
FLOORS = [0, 7, 8, 15, 16, 23, 24, 31, 32, 38, 39, 43, 44, 45, 47, 48, 49, 50, 51, 52, 53, 54, 55, 56]
ROOFS = [62, 65, 66, 69, 70, 74, 75]
DIRS = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
CIVIL = ["sedan", "taxi", "suv", "van", "hatchbackSports", "truck", "ambulance"]
CAR_SCALE = 0.36
ICONS = ["gear", "home", "trophy", "multiplayer", "star", "musicOn", "musicOff", "audioOn", "audioOff",
         "warning", "exclamation", "menuGrid", "target", "medal1", "medal2", "wrench", "locked",
         "checkmark", "cross", "information", "plus", "minus", "arrowLeft", "arrowRight", "leaderboardsSimple"]
SOUNDS = {
    "click": "kenney_uiaudio/Audio/click1.ogg",
    "tap": "kenney_interfacesounds/Audio/select_002.ogg",
    "open": "kenney_interfacesounds/Audio/maximize_006.ogg",
    "close": "kenney_interfacesounds/Audio/minimize_006.ogg",
    "error": "kenney_interfacesounds/Audio/error_004.ogg",
    "coins": "kenney_rpgaudio/Audio/handleCoins.ogg",
    "coins2": "kenney_rpgaudio/Audio/handleCoins2.ogg",
    "punch1": "kenney_impactsounds/Audio/impactPunch_heavy_000.ogg",
    "punch2": "kenney_impactsounds/Audio/impactPunch_medium_001.ogg",
    "punch3": "kenney_impactsounds/Audio/impactPunch_heavy_003.ogg",
    "door": "kenney_rpgaudio/Audio/doorClose_2.ogg",
    "success": "kenney_musicjingles/Audio/Hit jingles/jingles_HIT00.ogg",
    "failure": "kenney_musicjingles/Audio/Hit jingles/jingles_HIT05.ogg",
    "level_up": "kenney_musicjingles/Audio/8-Bit jingles/jingles_NES09.ogg",
    "unlock": "kenney_musicjingles/Audio/8-Bit jingles/jingles_NES03.ogg",
}


def anchor_ground(img: Path) -> int:
    a = np.array(Image.open(img).convert("RGBA"))[:, :, 3] > 0
    ys, xs = np.nonzero(a)
    return int(ys[xs == xs.min()].min())


def copy(src: Path, dst: Path):
    dst.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(src, dst)


def main():
    if DST.exists():
        for sub in ["tiles", "buildings", "vehicles", "props", "icons", "fonts", "sfx"]:
            shutil.rmtree(DST / sub, ignore_errors=True)
    cat = {"ground": {}, "bases": [], "special_bases": {}, "floors": [], "roofs": [],
           "police": {}, "civil": {}, "props": {}}
    for key, n in CITY.items():
        src = SRC / f"isometriccity/PNG/cityTiles_{n:03d}.png"
        rel = f"tiles/city/{key}.png"
        copy(src, DST / rel)
        cat["ground"]["city_" + key] = {"path": rel, "anchor_y": anchor_ground(src)}
    for key, n in LAND.items():
        src = SRC / f"isometriclandscape/PNG/landscapeTiles_{n:03d}.png"
        rel = f"tiles/land/{key}.png"
        copy(src, DST / rel)
        cat["ground"]["land_" + key] = {"path": rel, "anchor_y": anchor_ground(src)}
    def bpath(n):
        return SRC / f"isometric-buildings/PNG/buildingTiles_{n:03d}.png"
    for n in sorted(set(BASES) | set(SPECIAL_BASES.values())):
        copy(bpath(n), DST / f"buildings/b{n:03d}.png")
    cat["bases"] = [f"buildings/b{n:03d}.png" for n in BASES]
    cat["special_bases"] = {k: f"buildings/b{n:03d}.png" for k, n in SPECIAL_BASES.items()}
    for n in FLOORS:
        copy(bpath(n), DST / f"buildings/f{n:03d}.png")
    cat["floors"] = [f"buildings/f{n:03d}.png" for n in FLOORS]
    for n in ROOFS:
        copy(bpath(n), DST / f"buildings/r{n:03d}.png")
    cat["roofs"] = [f"buildings/r{n:03d}.png" for n in ROOFS]
    def car(model, d, rel):
        im = Image.open(SRC / f"carkit_v1.4/Isometric/{model}_{d}.png").convert("RGBA")
        im = im.crop(im.getbbox())
        im = im.resize((max(1, int(im.width * CAR_SCALE)), max(1, int(im.height * CAR_SCALE))), Image.LANCZOS)
        (DST / "vehicles").mkdir(parents=True, exist_ok=True)
        im.save(DST / rel)
    for d in DIRS:
        car("police", d, f"vehicles/police_{d}.png")
        cat["police"][d] = f"vehicles/police_{d}.png"
    for c in CIVIL:
        cat["civil"][c] = {}
        for d in DIRS:
            rel = f"vehicles/{c}_{d}.png"
            car(c, d, rel)
            cat["civil"][c][d] = rel
    # Detalhes vêm de uma folha de sprites.
    import xml.etree.ElementTree as ET
    sheet = Image.open(SRC / "isometriccity/Spritesheet/cityDetails_sheet.png").convert("RGBA")
    names = {"cityDetails_010.png": "tree", "cityDetails_005.png": "lamp_a", "cityDetails_006.png": "lamp_b",
             "cityDetails_002.png": "bench_a", "cityDetails_003.png": "bench_b"}
    for s in ET.parse(SRC / "isometriccity/Spritesheet/cityDetails_sheet.xml").getroot():
        if s.get("name") in names:
            x, y, w, h = (int(s.get(k)) for k in ("x", "y", "width", "height"))
            rel = f"props/{names[s.get('name')]}.png"
            (DST / "props").mkdir(parents=True, exist_ok=True)
            sheet.crop((x, y, x + w, y + h)).save(DST / rel)
            cat["props"][names[s.get("name")]] = rel
    for n in ICONS:
        copy(SRC / f"gameicons/PNG/White/2x/{n}.png", DST / f"icons/{n}.png")
    copy(FONT_SRC / "Fredoka.ttf", DST / "fonts/Fredoka.ttf")
    copy(FONT_SRC / "OFL.txt", DST / "fonts/OFL.txt")
    for name, rel in SOUNDS.items():
        copy(SRC / rel, DST / f"sfx/{name}.ogg")
    for lic, src in [("kenney_isometric_city.txt", "isometriccity/License.txt"),
                     ("kenney_isometric_buildings.txt", "isometric-buildings/License.txt"),
                     ("kenney_isometric_landscape.txt", "isometriclandscape/License.txt"),
                     ("kenney_car_kit.txt", "carkit_v1.4/License.txt"),
                     ("kenney_game_icons.txt", "gameicons/license.txt"),
                     ("kenney_audio.txt", "kenney_uiaudio/License.txt")]:
        copy(SRC / src, DST / "licenses" / lic)
    (DST / "catalog.json").write_text(json.dumps(cat, indent=1))
    print("ok", sum(1 for _ in DST.rglob("*") if _.is_file()), "arquivos")


main()
