#!/usr/bin/env python3
"""Malowane pokazy wygranej: warstwy z maluj.mjs → obraz pędzlem → taśma gry.

python3 maluj.py krew DIR [--arkusz=plik.png [--co=6]] [--klatki=3,24] [--manifest]

Kadr 768×600 (1382×1080 px gry), 30 kl./s. Każda warstwa ma swój pędzel (LOOK): tło duży, bryły i płyny mały, mgiełka
miękki; potem wspólne barwy z ramp ilustracji. Pędzle (Kuwahara, smuga wzdłuż krawędzi, plamy jasności, rampy) są
z ../transitions/paint.py – tylko czytane. Taśma ma alfę PREMULTIPLIED (światło = barwa bez krycia), w grze rysuje ją
materiał BLEND_MODE_PREMULT_ALPHA. Wejście i wyjście z dymu robi `dissolve` – sceny się tym nie zajmują.
Bez --arkusz zapisuje assets/anim/reels_drum_prize/<nagroda>.webp + .tres (.import tworzy za pierwszym razem: BC3);
--manifest dopisuje `reel_drum_prize_<id>_paint` w data/assets.json."""
import json
import re
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
from types import SimpleNamespace

import cv2
import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[3]
SRC = HERE.parent / "transitions/paint.py"
_ns = {"__name__": "paint_lib", "__file__": str(SRC)}
exec(compile(SRC.read_text().rsplit("\nmain()", 1)[0], str(SRC), "exec"), _ns)  # bez uruchamiania main()
P = SimpleNamespace(**_ns)
OUT = ROOT / "assets/anim/reels_drum_prize"
W, H, FPS, COLS, SCALE = 768, 600, 30, 8, 1.8
IN_S, OUT_S = 0.17, 0.27     # wejście z dymu, wyjście w dym (s)
# id nagrody w grze i nieruchoma klatka „Ogranicz ruch” (s)
PRIZE = {"krew": ("big_blood", 1.33), "dusze": ("big_souls", None), "czas": ("big_sand", None),
    "schemat": ("schematic", None), "szef": ("jackpot", 1.93)}
# pędzel na warstwę: rag – strzępienie brzegów (px), r – promień pędzla, smear – długość pociągnięcia, flat – ile plam
# jasności zamiast gładkiego cieniowania, tone – ile barwy bierze rampa ilustracji (0 = barwa renderu)
LOOK = {"back": {"rag": 2.0, "r": 6, "smear": 6, "flat": 0.45, "tone": 0.75},
    "body": {"rag": 1.0, "r": 3, "smear": 3, "flat": 0.5, "tone": 0.6},
    "front": {"rag": 1.2, "r": 3, "smear": 3, "flat": 0.2, "tone": 0.6}}
# odstępstwa pojedynczych scen, np. {"szef": {"body": {"flat": 0.4}}}
LOOK_SCENE = {}
# rozmiar klatki w taśmie, gdy scena ma więcej klatek po uderzeniu (bez zwalniania) – malowana i tak w 768×600
SIZE_SCENE = {"krew": (640, 500), "szef": (704, 550)}


def premul_brush(a, lk, k_noise):
    """Warstwa RGBA premultiplied (0…255) po malowaniu: brzegi, pędzel, smuga, plamy jasności, barwy."""
    f = lambda cell, seed: P.noise(H, W, cell, seed + k_noise)
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    ax = (f(22, 1) * 0.6 + f(6, 2) * 0.55 + f(3, 3) * 0.3) * lk["rag"]
    ay = (f(22, 4) * 0.6 + f(6, 5) * 0.55 + f(3, 6) * 0.3) * lk["rag"]
    a = cv2.remap(a, (x + ax).astype(np.float32), (y + ay).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
    a = P.blur(a, 0.7)
    cover = a[..., 3:] / 255.0
    solid = lk["r"] < 6 and cover.max() > 0.5
    # barwa dociągnięta poza brzeg, żeby pędzel nie wciągał czerni
    soft = P.blur(a, 5.0)
    under = soft[..., :3] / np.maximum(soft[..., 3:] / 255.0, 0.02)
    rgb = a[..., :3] + under * (1 - cover) if solid else a[..., :3]
    rgb = P.kuwahara(rgb, lk["r"], 5.0)
    u, v = P.flow(P.blur(rgb.mean(2), 1.4), 5)
    rgb = P.smear(rgb, u, v, lk["smear"], 1.0)
    lum = P.blur(rgb.mean(2), 0.7)
    jit = P.smear(f(64, 41) * 0.12 + f(20, 42) * 0.08, u, v, 7, 1.5)
    flat = P.blur(P.masses(lum, jit), 0.9)
    k = (lum * (1 - lk["flat"]) + flat * lk["flat"] + 0.6) / (lum + 0.6)
    rgb = rgb * np.clip(k, 0.5, 1.6)[..., None]
    rgb = tone(rgb, lk["tone"]) * (1 + f(3, 61) * 0.02)[..., None]
    if solid:
        rgb = rgb * cover
    return np.concatenate([rgb, a[..., 3:]], 2)


def tone(rgb, k):
    """Barwy ilustracji: ta sama jasność, kolor z rampy nocy, krwi albo zieleni – zależnie od nasycenia."""
    lum, r, g, b = rgb.mean(2), rgb[..., 0], rgb[..., 1], rgb[..., 2]
    red = np.clip((r - np.maximum(g, b)) / (r + 12.0) * 2.4 - 0.35, 0, 1)
    green = np.clip((g - np.maximum(r, b)) / (g + 12.0) * 3.0 - 0.15, 0, 1)
    warm = np.clip((r - b) / (r + 12.0) * 2.0, 0, 1) * np.clip((lum - 90) / 60, 0, 1) * (1 - red)     # kość, papier
    cold = P.ramp(lum, P.NIGHT) * (1 - warm[..., None]) + P.ramp(lum, P.PAGE) * warm[..., None]
    out = cold * (1 - red - green)[..., None].clip(0, 1) + P.ramp(lum * 1.1, P.REDS) * red[..., None] \
        + P.ramp(lum * 1.05, P.GREENS) * green[..., None]
    out *= ((lum + 1) / (out.mean(2) + 1)).clip(0.7, 1.35)[..., None]
    return rgb * (1 - k) + out * k


def dissolve(t, T):
    """Krycie całego obrazu: wyłania się z dymu i w dym odchodzi, postrzępione jak pędzlem (0…1 na piksel)."""
    n = P.noise(H, W, 90, 91) * 0.5 + P.noise(H, W, 26, 92) * 0.3 + P.noise(H, W, 7, 93) * 0.12
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    d = np.hypot((x / W - 0.5) * 1.25, y / H - 0.44) * 2.2
    k = min(1.0, 0.25 + 0.75 * t / IN_S) if t < IN_S else 1 - max(0.0, min(1.0, (t - T["out"]) / OUT_S))
    if k >= 1.0:
        return np.ones((H, W, 1), np.float32)
    m = np.clip((k * 3.6 - 0.7 - d - n * 0.4) / 1.0 + 0.5, 0, 1)
    return (m * m * (3 - 2 * m))[..., None].astype(np.float32) * min(1.0, k * 2.5)


def edges():
    """Tło gaśnie w stronę brzegów kadru nierówno, jak niedomalowana kartka; nic nie urywa się równą linią."""
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    n = P.noise(H, W, 60, 95) * 14 + P.noise(H, W, 14, 96) * 5
    e = np.minimum(np.minimum(x, W - 1 - x), np.minimum(y, H - 1 - y))
    back = np.clip((e + n + 8) / 90, 0, 1)
    return (back * back * (3 - 2 * back))[..., None], np.clip(e / 6, 0, 1)[..., None]


def paint(job):
    src, i, scene, T = job
    cv2.setNumThreads(1)
    lay = np.fromfile(src / f"{i:03d}.raw", np.uint8).reshape(3, H, W, 4)[:, ::-1].astype(np.float32)
    soft, hard = edges()
    look = {k: {**LOOK[k], **LOOK_SCENE.get(scene, {}).get(k, {})} for k in LOOK}
    out = np.zeros((H, W, 4), np.float32)
    for k, a in zip(("back", "body", "front"), lay):
        a = premul_brush(np.ascontiguousarray(a), look[k], 0) * (soft if k == "back" else hard)
        out = a + out * (1 - a[..., 3:] / 255.0)
    return i, np.clip(out * dissolve(i / FPS, T) + 0.5, 0, 255).astype(np.uint8)


def tres(k, n, img, w=W, h=H):
    s = [f'[gd_resource type="SpriteFrames" load_steps={n + 2} format=3]\n',
         f'[ext_resource type="Texture2D" path="res://{img}" id="1"]\n']
    for i in range(n):
        s.append(f'[sub_resource type="AtlasTexture" id="A{i}"]\natlas = ExtResource("1")\n'
                 f"region = Rect2({i % COLS * w}, {i // COLS * h}, {w}, {h})\nfilter_clip = true\n")
    fr = ", ".join(f'{{\n"duration": 1.0,\n"texture": SubResource("A{i}")\n}}' for i in range(n))
    s.append(f'[resource]\nanimations = [{{\n"frames": [{fr}],\n"loop": false,\n"name": &"{k}",\n"speed": {FPS}.0\n}}]\n')
    (OUT / f"{k}.tres").write_text("\n".join(s))


def manifest(e):
    p = ROOT / "data/assets.json"
    s = p.read_text()
    body = "\n".join("    " + ln for ln in json.dumps(e, ensure_ascii=False, indent=2).split("\n"))
    at = re.search(r'    \{\n      "id": "%s".*?\n    \}' % e["id"], s, re.S)
    if at:
        s = s[:at.start()] + body + s[at.end():]
    else:
        a = re.search(r'    \{\n      "id": "reel_drum_prize_big_blood"', s).start()
        s = s[:a] + body + ",\n" + s[a:]
    json.loads(s)
    p.write_text(s)


def main():
    scene, src = sys.argv[1], Path(sys.argv[2])
    opt = dict((a[2:].split("=", 1) + [""])[:2] for a in sys.argv[3:])
    info = json.loads((src / "data.json").read_text())
    T, n = info["T"], info["frames"]
    ids = [int(f.stem) for f in sorted(src.glob("*.raw"))]
    if opt.get("klatki"):
        ids = [int(v) for v in opt["klatki"].split(",")]
    elif "arkusz" in opt:
        ids = ids[::int(opt.get("co") or 1)]
    with ProcessPoolExecutor(4) as ex:
        done = dict(ex.map(paint, [(src, i, scene, T) for i in ids]))
    if "arkusz" in opt:
        bg = np.array([14, 13, 18], np.float32)     # przyciemnione pole gry
        ims = [done[i][..., :3] + bg * (1 - done[i][..., 3:] / 255.0) for i in ids]
        ims += [np.zeros((H, W, 3))] * (-len(ims) % 3)
        rows = [np.concatenate(ims[i:i + 3], 1) for i in range(0, len(ims), 3)]
        Image.fromarray(np.clip(np.concatenate(rows), 0, 255).astype(np.uint8)).save(opt["arkusz"])
        return
    assert len(ids) == n, f"brak klatek: {len(ids)} z {n}"
    w, h = SIZE_SCENE.get(scene, (W, H))
    sheet = np.zeros((h * -(-n // COLS), w * COLS, 4), np.uint8)
    for i, a in done.items():
        sheet[i // COLS * h:(i // COLS + 1) * h, i % COLS * w:(i % COLS + 1) * w] = \
            a if (w, h) == (W, H) else cv2.resize(a, (w, h), interpolation=cv2.INTER_AREA)
    img = f"assets/anim/reels_drum_prize/{scene}.webp"
    # `exact` – barwa bez krycia (światło) musi przetrwać zapis
    Image.fromarray(sheet).save(ROOT / img, quality=90, alpha_quality=95, method=5, exact=True)
    tres(scene, n, img, w, h)
    imp = ROOT / (img + ".import")
    if not imp.exists():
        imp.write_text('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\n'
            f'source_file="res://{img}"\n\n[params]\n\ncompress/mode=2\ncompress/high_quality=false\n'
            "mipmaps/generate=false\nprocess/fix_alpha_border=false\nprocess/premult_alpha=false\ndetect_3d/compress_to=0\n")
    ev = {k: round(v * FPS) for k, v in T.items() if k != "end"}
    pid, still = PRIZE[scene]
    ev["still"] = round((still if still is not None else T["slow"]) * FPS)
    print(img, sheet.shape[1::-1], n, "kl.", f"{(ROOT / img).stat().st_size / 1e6:.1f} MB,",
          f"VRAM (BC3) {sheet.shape[0] * sheet.shape[1] / 1e6:.1f} MB", ev)
    if "manifest" in opt:
        manifest({"id": f"reel_drum_prize_{pid}_paint", "file": img, "category": "Animacje", "size": [w, h],
            "anchor": [w // 2, h // 2], "filter": "linear", "display_scale": round(SCALE * W / w, 4), "frames": n, "fps": FPS, "loop": False,
            "hit_frame": ev["hit"], "gore": "full", "events": ev, "spriteframes": f"assets/anim/reels_drum_prize/{scene}.tres",
            "animations": [scene], "layer": "prize_scene", "status": "placeholder",
            "source": f"three.js: art/v3/three/drum_prize/scenes/{scene}.js",
            "note": "malowany pokaz wygranej wielkiego bębna, całe pole gry; alfa premultiplied"})


if __name__ == "__main__":
    main()
