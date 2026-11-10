"""Demon v7 „Zawoalowany” (decyzja autora 10.11.2026) – podmiana statycznych grafik demona w grze.

Źródła (dane niezaufane – tylko obrazy):
  V7 = ~/Downloads/borrowed-time-v3-demon/assets  (Demon/p1–p3, Characters/)
  V6 = ~/Downloads/borrowed-time-v3-game/assets   (puste sceny: Scenes/scene-counter, alembic-scene-empty,
                                                  karta kategorii UI/category-card-demon.png, sceny Warsztatu)
Zasady v7: faza 1 – czarna pustka pod kapturem; faza 2 – paszcza z krwawymi dziąsłami; faza 3 – paszcza z zielonym
światłem. `_reduced` (F4): krew dziąseł (p2, p3) i pieczęć/napisy zostają – deblood G8 tylko w owalu paszczy.
Obrazy z „wpalonym” demonem v6 składane od nowa z komponentów v7 na pustych tłach v6.

Użycie (z katalogu repo): python3 art/v3/gen_demon_v7.py
"""
import os
import shutil
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.join(os.getcwd(), "tools", "art"))
from anim_v3 import deblood  # noqa: E402

V7 = os.path.expanduser("~/Downloads/borrowed-time-v3-demon/assets")
V6 = os.path.expanduser("~/Downloads/borrowed-time-v3-game/assets")
A = "assets/sprites/v3"


def src(p: str) -> str:
    return os.path.join(V7, p)


def rgba(p: str) -> Image.Image:
    return Image.open(p).convert("RGBA")


def save(im: Image.Image, path: str) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    if path.endswith(".webp"):
        im.save(path, quality=92, method=6)
    else:
        im.save(path, optimize=True)
    print(path, im.size)


# 1) Podmiana 1:1 (ten sam rozmiar płótna, linia lady = dolna krawędź popiersia) – id → (plik w grze, źródło v7).
COPY = {
    "demon_portrait": ("cellar/demon_portrait.png", "Demon/p1/mini-neutral.png"),
    "demon_counter_centre": ("workshop/counter/demon-p1-bust-c.png", "Characters/demon-counter-centre.png"),
    "demon_counter_left": ("e6/demon_counter_left.png", "Characters/demon-counter-left.png"),
    "demon_counter_right": ("e6/demon_counter_right.png", "Characters/demon-counter-right.png"),
    "demon_counter_angry": ("e6/demon_counter_angry.png", "Characters/game/demon-counter-angry.png"),
    "demon_portrait_angry": ("demon/demon_portrait_angry.png", "Characters/game/demon-portrait-angry.png"),
    "menu_demon_full": ("menu/menu_demon_full.png", "Demon/p1/full.png"),
    "menu_demon_mini": ("menu/menu_demon_mini.png", "Demon/p1/mini-speaking.png"),
    "demon_veiled_bust_p1": ("years/demon/demon_veiled_bust_p1.png", "Demon/p1/bust-c.png"),
    "demon_veiled_bust_p2": ("years/demon/demon_veiled_bust_p2.png", "Demon/p2/bust-c.webp"),
    "demon_veiled_bust_p3": ("years/demon/demon_veiled_bust_p3.webp", "Characters/game/demon-counter-angry.png"),
    "demon_veiled_full_p3": ("years/demon/demon_veiled_full_p3.png", "Demon/p3/full.png"),
    "demon_veiled_mini_angry_p1": ("years/demon/demon_veiled_mini_angry_p1.png", "Demon/p1/mini-angry.png"),
    "demon_veiled_mini_angry_p2": ("years/demon/demon_veiled_mini_angry_p2.png", "Demon/p2/mini-angry.png"),
    "demon_veiled_mini_angry_p3": ("years/demon/demon_veiled_mini_angry_p3.png", "Demon/p3/mini-angry.png"),
    "demon_full_p2": ("demon/demon_full_p2.png", "Demon/p2/full.png"),
    "demon_full_p3": ("demon/demon_full_p3.png", "Demon/p3/full.png"),
}
for ph in (1, 2, 3):
    for mood in ("neutral", "speaking"):
        COPY["j4f_demon_mini_%s_p%d" % (mood, ph)] = ("j4f/demon_mini_%s_p%d.png" % (mood, ph),
                                                     "Demon/p%d/mini-%s.png" % (ph, mood))

# Owal paszczy (x0, y0, x1, y1) w płótnie danego kadru – tam deblood (krwawe dziąsła p2, czerwień dziąseł p3).
MOUTH_BUST = (318, 150, 572, 512)    # popiersie 888×960
MOUTH_FULL = (226, 80, 380, 285)     # cała postać 600×960
MOUTH_MINI = (34, 44, 158, 196)      # miniatura 192×192
MOUTH_PORTRAIT = MOUTH_MINI

# 2) Warianty `_reduced` (F4): id → (plik, źródło = id z COPY, owal).
REDUCED = {
    "demon_veiled_bust_p1_reduced": ("reduced/demon_veiled_bust_p1_reduced.png", "demon_veiled_bust_p1", None),
    "demon_veiled_bust_p2_reduced": ("reduced/demon_veiled_bust_p2_reduced.png", "demon_veiled_bust_p2", MOUTH_BUST),
    "demon_veiled_bust_p3_reduced": ("reduced/demon_veiled_bust_p3_reduced.png", "demon_veiled_bust_p3", MOUTH_BUST),
    "demon_veiled_full_p3_reduced": ("reduced/demon_veiled_full_p3_reduced.png", "demon_veiled_full_p3", MOUTH_FULL),
    "demon_full_p2_reduced": ("reduced/demon_full_p2_reduced.png", "demon_full_p2", MOUTH_FULL),
    "demon_full_p3_reduced": ("reduced/demon_full_p3_reduced.png", "demon_full_p3", MOUTH_FULL),
    "demon_counter_angry_reduced": ("reduced/demon_counter_angry_reduced.png", "demon_counter_angry", MOUTH_BUST),
    "demon_portrait_angry_reduced": ("reduced/demon_portrait_angry_reduced.png", "demon_portrait_angry",
                                     MOUTH_PORTRAIT),
    "demon_veiled_mini_angry_p2_reduced": ("reduced/demon_veiled_mini_angry_p2_reduced.png",
                                           "demon_veiled_mini_angry_p2", MOUTH_MINI),
    "demon_veiled_mini_angry_p3_reduced": ("reduced/demon_veiled_mini_angry_p3_reduced.png",
                                           "demon_veiled_mini_angry_p3", MOUTH_MINI),
}
for ph in (2, 3):
    for mood in ("neutral", "speaking"):
        i = "j4f_demon_mini_%s_p%d" % (mood, ph)
        REDUCED[i + "_reduced"] = ("reduced/%s_reduced.png" % i, i, MOUTH_MINI)


def oval_mask(size, box, feather=10) -> Image.Image:
    m = Image.new("L", size, 0)
    ImageDraw.Draw(m).ellipse(box, fill=255)
    return m.filter(ImageFilter.GaussianBlur(feather))


def reduce_mouth(im: Image.Image, box) -> Image.Image:
    if box is None:
        return im.copy()
    x0, y0, x1, y1 = box
    pad = 24
    crop_box = (max(0, x0 - pad), max(0, y0 - pad), min(im.width, x1 + pad), min(im.height, y1 + pad))
    part = im.crop(crop_box)
    db = deblood(part, "luma")
    m = oval_mask(part.size, (x0 - crop_box[0], y0 - crop_box[1], x1 - crop_box[0], y1 - crop_box[1]))
    out = im.copy()
    out.paste(Image.composite(db, part, m), crop_box[:2])
    return out


def place(base: Image.Image, spr: Image.Image, scale: float, cx: float, bottom: float) -> Image.Image:
    """Sprite przeskalowany (LANCZOS) na tle: środek x = cx, dół = bottom; część poza krawędzią przycięta."""
    w, h = round(spr.width * scale), round(spr.height * scale)
    s = spr.resize((w, h), Image.LANCZOS)
    x, y = round(cx - w / 2), round(bottom - h)
    s = s.crop((max(0, -x), max(0, -y), w, h))
    out = base.convert("RGBA").copy()
    layer = Image.new("RGBA", out.size, (0, 0, 0, 0))
    layer.paste(s, (max(0, x), max(0, y)))
    return Image.alpha_composite(out, layer)


def scene_counter(phase: int, reduced: bool = False) -> Image.Image:
    """Lada v6 bez demona (760×780) + popiersie v7; v6: demon y 170–559, oś x 380, blat y 560.
    reduced – popiersie z przygaszonymi dziąsłami (F4, jak `demon_veiled_bust_p<n>_reduced`)."""
    base = rgba(os.path.join(V6, "Scenes/scene-counter.webp"))
    bust = rgba(src({1: "Demon/p1/bust-c.png", 2: "Demon/p2/bust-c.webp",
                     3: "Characters/game/demon-counter-angry.png"}[phase]))
    if reduced and phase > 1:
        bust = reduce_mouth(bust, MOUTH_BUST)
    return place(base, bust, 0.43, 380, 561)


def main() -> None:
    made = {}
    for id_, (dst, s) in COPY.items():
        im = rgba(src(s))
        p = os.path.join(A, dst)
        if s.endswith(".webp") and dst.endswith(".webp"):
            shutil.copyfile(src(s), p)
            print(p, im.size, "(kopia)")
        else:
            save(im, p)
        made[id_] = im
    for id_, (dst, base, box) in REDUCED.items():
        save(reduce_mouth(made[base], box), os.path.join(A, dst))

    # 3) Sceny z demonem – złożone z komponentów v7.
    # Koniec życia: Lada v6 bez demona + popiersie p3 (jak dotąd faza 3).
    ls = scene_counter(3).convert("RGB")
    save(ls, os.path.join(A, "meta/life_summary_demon.png"))
    save(scene_counter(3, True).convert("RGB"), os.path.join(A, "reduced/life_summary_demon_reduced.png"))
    # Tło meta (Koniec życia, Pakt): ta sama scena, cover 1920, środek, blur 16, ×0,31 (parametry dopasowane do G3).
    big = ls.resize((1920, round(780 * 1920 / 760)), Image.LANCZOS)
    oy = (big.height - 1080) // 2
    bd = big.crop((0, oy, 1920, oy + 1080)).filter(ImageFilter.GaussianBlur(16))
    bd = Image.fromarray(np.clip(np.asarray(bd).astype(float) * 0.31, 0, 255).astype(np.uint8))
    save(bd, os.path.join(A, "meta/meta_backdrop.png"))

    # Alembik: pusty Alembik v6 (1520×1560) + cała postać p1 przy kotle (v6: demon x 35–738, y 307–dół).
    alb = rgba(os.path.join(V6, "Scenes/alembic-scene-empty.webp"))
    full1 = rgba(src("Demon/p1/full.png"))
    save(place(alb, full1, 1.40, 300, 1560 + 40).convert("RGB"), os.path.join(A, "scenes/alembic-scene-demon.png"))

    # Karta kategorii DEMON (276×234): ramka z karty v6 (wnętrze x 40–235, y 20–215) + odznaka p1.
    card = np.asarray(Image.open(os.path.join(V6, "UI/category-card-demon.png")).convert("RGB")).copy()
    cat = Image.fromarray(card[18:252, 18:294]).convert("RGBA")
    badge = rgba(src("Demon/p1/badge.png")).resize((196, 196), Image.LANCZOS)
    cat.alpha_composite(badge, (40, 20))
    save(cat, os.path.join(A, "j4/j4_cat_demon.png"))

    # Warsztat (1520×1760, 3 rodziny): demon v6 na lewym brzegu zakryty cieniem, na nim cała postać p1.
    for fam, f in (("verdict", "workshop-scene.webp"), ("trial", "workshop-scene-trial.webp"),
                   ("penance", "workshop-scene-penance.webp")):
        ws = rgba(os.path.join(V6, "Scenes", f))
        save(workshop(ws, full1).convert("RGB"), os.path.join(A, "e6/workshop_scene_%s.webp" % fam))


# Sylwetka demona v6 w Warsztacie (wielokąt 1520×1760) – zamalowana ciemnym cieniem pod postacią v7.
WS_V6 = [(0, 400), (120, 400), (190, 470), (230, 640), (330, 820), (380, 1000), (420, 1300), (460, 1760), (0, 1760)]


# Postać p1: kaptur ok. (130, 430) jak u v6, prawa krawędź szaty ≈ x 490 – ogień i kowadło zostają widoczne.
WS_SCALE, WS_CX, WS_BOTTOM = 1.35, 144, 1660


def workshop(ws: Image.Image, full: Image.Image) -> Image.Image:
    m = Image.new("L", ws.size, 0)
    ImageDraw.Draw(m).polygon(WS_V6, fill=255)
    m = m.filter(ImageFilter.GaussianBlur(18))
    dark = Image.new("RGBA", ws.size, (16, 14, 18, 255))
    out = Image.composite(dark, ws, m)
    return place(out, full, WS_SCALE, WS_CX, WS_BOTTOM)


if __name__ == "__main__":
    main()
