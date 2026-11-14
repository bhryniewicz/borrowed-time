"""Z20 (14.11.2026): nowa ikona Dusz – biały płomyk w kształcie łzy z zielonym rdzeniem (`grace`) i małym ogonkiem
na czubku; ilustracja v3 (gładka, filtr liniowy w grze). Krew zostaje kroplą (`icon_blood` bez zmian).
Wyjście (te same id w data/assets.json, pliki nadpisane):
  assets/sprites/v3/cellar/icon_soul.png        – icon_soul (64×64, display_scale 0.375 = 24 px; panel 32, tooltip 24–48)
  assets/sprites/v3/resources/soulNone.png      – icon_soul_none (szary płomyk przekreślony – „tej waluty ofiara nie da”)
Użycie: python3 art/v3/gen_soul_icon.py [--preview <katalog>]
"""
import json
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
SS = 8  # supersampling
N = 64
TOK = {t["name"]: t["value"] for t in json.load(open(ROOT / "docs/grafika/tokens.json"))["color"]["tokens"]} \
    if isinstance(json.load(open(ROOT / "docs/grafika/tokens.json")).get("color"), dict) else {}


def col(name, fallback):
    v = TOK.get(name, fallback)
    if isinstance(v, dict):
        v = next(iter(v.values()))
    v = str(v).lstrip("#")
    return tuple(int(v[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


INK = col("ink", "#000000")
BONE = col("bone", "#f3d8d8")
BONE_S = col("bone-shade", "#d8b5b5")
GRACE = col("grace", "#9ad37f")
GRACE_D = col("grace-dark", "#4f8a4c")
PANEL = col("panel", "#353441")
ASH = col("ash-light", "#4b4a5a")
FLESH_D = col("flesh-dark", "#8a6a6c")


def bez(p0, p1, p2, p3, n=40):
    out = []
    for i in range(n + 1):
        t = i / n
        u = 1 - t
        out.append((u**3 * p0[0] + 3 * u * u * t * p1[0] + 3 * u * t * t * p2[0] + t**3 * p3[0],
                    u**3 * p0[1] + 3 * u * u * t * p1[1] + 3 * u * t * t * p2[1] + t**3 * p3[1]))
    return out


def flame(cx=32.0, cy=40.0, r=16.0, k=1.0):
    """Łza: dół – półkole, boki – krzywe do czubka; czubek przegięty w prawo z ogonkiem."""
    def tr(p):
        return (cx + (p[0] - 32.0) * k, cy + (p[1] - 40.0) * k)
    tip = (39.0, 5.5)
    left = (32.0 - r, 40.0)
    right = (32.0 + r, 40.0)
    pts = []
    # dół: półkole od prawej przez dół do lewej
    for i in range(0, 61):
        a = math.radians(i * 3)  # 0..180
        pts.append((32.0 + r * math.cos(a), 40.0 + r * math.sin(a)))
    pts += bez(left, (15.0, 26.0), (26.0, 18.0), (30.0, 12.0))[1:]
    pts += bez((30.0, 12.0), (33.0, 8.0), (33.0, 5.0), tip)[1:]  # ogonek: czubek ucieka w prawo
    pts += bez(tip, (40.0, 10.0), (37.0, 13.0), (41.0, 18.0))[1:]
    pts += bez((41.0, 18.0), (46.0, 24.0), (49.0, 31.0), right)[1:]
    return [tr(p) for p in pts]


FILL = 1.13  # powiększenie całego płomyka, by wypełnił kadr 64×64 (czytelny w 24 px)


def scale(pts):
    return [(((x - 32.0) * FILL + 32.0) * SS, ((y - 31.0) * FILL + 31.0) * SS) for x, y in pts]


def draw_icon(none=False):
    im = Image.new("RGBA", (N * SS, N * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    body_hi = ASH if none else BONE
    body_lo = PANEL if none else BONE_S
    core = FLESH_D if none else GRACE
    core_d = PANEL if none else GRACE_D
    outer = flame()
    d.polygon(scale(outer), fill=INK, outline=INK, width=int(5 * SS))
    d.line(scale(outer + outer[:1]), fill=INK, width=int(5 * SS), joint="curve")
    d.polygon(scale(outer), fill=body_lo)
    d.polygon(scale(flame(29.5, 39.0, 13.5, 0.86)), fill=body_hi)  # światło z lewej-góry, cień po prawej
    d.polygon(scale(flame(33.0, 42.5, 10.0, 0.58)), fill=core_d)
    d.polygon(scale(flame(32.0, 42.0, 8.5, 0.47)), fill=core)
    # blik
    d.ellipse([20 * SS, 28 * SS, 25 * SS, 36 * SS], fill=(255, 255, 255, 230) if not none else ASH)
    if none:
        d.line([(15 * SS, 54 * SS), (50 * SS, 10 * SS)], fill=INK, width=int(7 * SS))
        d.line([(15 * SS, 54 * SS), (50 * SS, 10 * SS)], fill=FLESH_D, width=int(3 * SS))
    return im.resize((N, N), Image.LANCZOS)


def main():
    out = {"assets/sprites/v3/cellar/icon_soul.png": False, "assets/sprites/v3/resources/soulNone.png": True}
    prev = None
    if "--preview" in sys.argv:
        prev = Path(sys.argv[sys.argv.index("--preview") + 1])
        prev.mkdir(parents=True, exist_ok=True)
    for path, none in out.items():
        im = draw_icon(none)
        im.save(ROOT / path)
        if prev is not None:
            bg = Image.new("RGBA", (N, N), col("void", "#1b1a1d"))
            bg.alpha_composite(im)
            name = Path(path).stem
            bg.resize((N * 4, N * 4), Image.NEAREST).save(prev / f"{name}_x4.png")
            for px in (24, 32, 48):
                bg.resize((px, px), Image.LANCZOS).save(prev / f"{name}_{px}.png")
        print("zapisano", path)


if __name__ == "__main__":
    main()
