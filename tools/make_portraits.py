"""Monta retratos (policiais, delegado, rivais) com o pacote Kenney Modular Characters (CC0).
Uso: python3 tools/make_portraits.py <kenney.nl>/modularcharacters/PNG
Saída: assets/portraits/*.png"""
import os, sys
from PIL import Image, ImageDraw, ImageFont

R = sys.argv[1]
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "portraits")
FONT = os.path.join(os.path.dirname(__file__), "..", "assets", "fonts", "Fredoka.ttf")
os.makedirs(OUT, exist_ok=True)
SKINS = [1, 2, 3, 5, 7]
HAIRS = ["Black", "Brown 2", "Brown 1", "Blonde", "Grey"]
HAIR_FILE = {"Black": "black", "Brown 2": "brown2", "Brown 1": "brown1", "Blonde": "blonde", "Grey": "grey"}


def L(p):
    return Image.open(os.path.join(R, p)).convert("RGBA")


def arm_of(color, lower):
    a = f"Shirts/{color}/{lower}Arm_long.png"
    return L(a if os.path.exists(os.path.join(R, a)) else f"Shirts/{color}/arm{color}_long.png")


def bust(skin, shirt, hair=None, face="face1", cap=None, vest=False, badge=False, mustache=False, tie=False):
    W, H = 420, 460
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sh = L(f"Shirts/{shirt[0]}/{shirt[1]}Shirt1.png")
    arm = arm_of(*shirt)
    neck = L(f"Skin/Tint {skin}/tint{skin}_neck.png")
    head = L(f"Skin/Tint {skin}/tint{skin}_head.png")
    fc = L(f"Face/Completes/{face}.png")
    cx = W // 2
    sy = H - sh.height + 40
    la = arm.rotate(-58, expand=True, resample=Image.BICUBIC)
    ra = arm.transpose(Image.FLIP_LEFT_RIGHT).rotate(58, expand=True, resample=Image.BICUBIC)
    im.alpha_composite(la, (cx - sh.width // 2 - la.width + 70, sy - 6))
    im.alpha_composite(ra, (cx + sh.width // 2 - 70, sy - 6))
    im.alpha_composite(neck, (cx - neck.width // 2, sy - neck.height + 12))
    im.alpha_composite(sh, (cx - sh.width // 2, sy))
    hy = sy - neck.height - head.height + 30
    im.alpha_composite(head, (cx - head.width // 2, hy))
    im.alpha_composite(fc, (cx - fc.width // 2, hy + head.height // 2 - fc.height // 2 + 12))
    d = ImageDraw.Draw(im)
    if mustache:
        my = hy + head.height // 2 + 36
        d.rounded_rectangle([cx - 30, my, cx + 30, my + 12], radius=6, fill=(60, 40, 25, 255))
    if hair and not cap:
        hr = L(f"Hair/{hair[0]}/{hair[1]}.png")
        im.alpha_composite(hr, (cx - hr.width // 2, hy - 40))
    if tie:
        d.polygon([(cx - 10, sy + 8), (cx + 10, sy + 8), (cx + 14, sy + 90), (cx, sy + 104), (cx - 14, sy + 90)], fill=(170, 30, 40, 255))
    if vest:
        d.rounded_rectangle([cx - 62, sy + 20, cx + 62, sy + 140], radius=18, fill=(40, 40, 44, 255))
        f = ImageFont.truetype(FONT, 22)
        w = d.textlength("POLÍCIA", font=f)
        d.text((cx - w / 2, sy + 44), "POLÍCIA", font=f, fill=(255, 212, 71, 255))
    if badge:
        d.polygon([(cx + 38, sy + 46), (cx + 58, sy + 40), (cx + 58, sy + 66), (cx + 48, sy + 76), (cx + 38, sy + 66)], fill=(255, 212, 71, 255))
    if cap:
        col, brim = cap
        top = hy + 8
        d.rounded_rectangle([cx - 92, top - 44, cx + 92, top - 4], radius=20, fill=col)
        d.polygon([(cx - 92, top - 20), (cx + 92, top - 20), (cx + 76, top + 30), (cx - 76, top + 30)], fill=col)
        d.rectangle([cx - 77, top + 14, cx + 77, top + 24], fill=(0, 0, 0, 70))
        d.ellipse([cx - 90, top + 20, cx + 90, top + 52], fill=brim)
        d.ellipse([cx - 16, top - 30, cx + 16, top + 2], fill=(255, 212, 71, 255))
        d.ellipse([cx - 9, top - 23, cx + 9, top - 5], fill=(230, 170, 30, 255))
    bb = im.getbbox()
    im = im.crop(bb)
    s = max(im.size)
    sq = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    sq.alpha_composite(im, ((s - im.width) // 2, s - im.height))
    return sq.resize((256, 256), Image.LANCZOS)


NAVY = ((22, 36, 80, 255), (12, 20, 48, 255))
units = {
    "P": dict(skin=2, shirt=("Navy", "navy"), cap=NAVY, badge=True),
    "T": dict(skin=5, shirt=("Grey", "grey"), cap=((30, 30, 30, 255), (12, 12, 12, 255)), vest=True),
    "N": dict(skin=1, shirt=("White", "white"), hair=("Brown 1", "brown1Man3"), face="face3", badge=True, tie=True),
    "Pi": dict(skin=3, shirt=("Pine", "pine"), cap=((90, 60, 30, 255), (60, 40, 20, 255))),
    "Ad": dict(skin=7, shirt=("Green", "green"), face="face2", cap=((40, 90, 50, 255), (25, 60, 30, 255)), badge=True),
}
for k, v in units.items():
    bust(**v).save(os.path.join(OUT, f"unit_{k}.png"))

# Delegado (você) e chefes rivais: pele x cabelo x homem/mulher, com e sem bigode.
for si, skin in enumerate(SKINS):
    for hi, hc in enumerate(HAIRS):
        hf = HAIR_FILE[hc]
        for female in (False, True):
            hair = (hc, f"{hf}Woman1" if female else f"{hf}Man{1 + (si + hi) % 8}")
            for mus in ([False] if female else [False, True]):
                img = bust(skin, ("Navy", "navy"), hair=hair, face="face2" if female else "face1", badge=True, mustache=mus, tie=True)
                img.save(os.path.join(OUT, f"chief_{si}_{hi}_{'f' if female else 'm'}{'_b' if mus else ''}.png"))
print("ok")
