#!/usr/bin/env python3
"""HUD faz piętra (PhasePlaque, PhaseBossBar) – ROBOCZE, 24.12.2026.

phase_plaque.png    480×96 – NIEUŻYWANA (24.12.2026 zastąpił ją sztandar BannerCloth): tabliczka licznika fal: kamienna rama zegara z prawego panelu (side_panel_v6_top),
                    składana z niezmienionych pikseli (rogi + powtarzane brzegi), ścięte rogi, obrys i twardy cień.
phase_marks.png     6 klatek 12×11 (w grze ×2, na bordowym sztandarze): fala miniona, bieżąca, przyszła, horda miniona, bieżąca, przyszła.
phase_boss_skull.png 14×15 (w grze ×4) – rogata czaszka przy pasku życia bossa.

Użycie: python3 art/v3/gen_phase_hud.py && godot --headless --import   (wpisy w data/assets.json dopisuje brakujące)
"""
import json
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/ui/phase"
SRC = ROOT / "assets/ui/side_panel/v6/side-panel-top-wall.png"
NICHE = (157, 608, 363, 673)  # rama zegara w pliku panelu
CORNER = (26, 18)
SIZE = (480, 96)
SHADOW = (4, 5)
CHAMFER = 8
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
SKULL = ["b..........b", "bb........bb", "bbb......bbb", ".bbbbbbbbbb.", "..bbbbbbbb..", ".bbbbbbbbbb.", ".b...bb...b.",
         ".b.r.bb.r.b.", ".bb..bb..bb.", "..bbb..bbb..", "...bbbbbb...", "...b.bb.b...", "...b.bb.b..."]
CELL = (14, 15)
MARK = (12, 11)
SMALL_SKULL = ["b........b", "bb.bbbb.bb", ".bbbbbbbb.", "..brbbrb..", "..brbbrb..", "..bbbbbb..", "...bbbb...",
               "...bvvb..."]


def col(name):
    h = TOK[name]
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5)) + (255,)


def tile(src, box, w, h):
    part = src.crop(box)
    out = Image.new("RGBA", (w, h))
    for y in range(0, h, part.height):
        for x in range(0, w, part.width):
            # co drugi kawałek odbity – brzegi się schodzą
            p = part.transpose(Image.FLIP_LEFT_RIGHT) if (x // part.width) % 2 else part
            p = p.transpose(Image.FLIP_TOP_BOTTOM) if (y // part.height) % 2 else p
            out.paste(p, (x, y))
    return out


def plaque():
    s = Image.open(SRC).convert("RGBA").crop(NICHE)
    sw, sh = s.size
    w, h = SIZE[0] - SHADOW[0] - 4, SIZE[1] - SHADOW[1] - 4
    cx, cy = CORNER
    p = Image.new("RGBA", (w, h))
    p.paste(tile(s, (cx, cy, sw - cx, sh - cy), w - 2 * cx, h - 2 * cy), (cx, cy))
    p.paste(tile(s, (cx, 0, sw - cx, cy), w - 2 * cx, cy), (cx, 0))
    p.paste(tile(s, (cx, sh - cy, sw - cx, sh), w - 2 * cx, cy), (cx, h - cy))
    p.paste(tile(s, (0, cy, cx, sh - cy), cx, h - 2 * cy), (0, cy))
    p.paste(tile(s, (sw - cx, cy, sw, sh - cy), cx, h - 2 * cy), (w - cx, cy))
    for sx, dx in ((0, 0), (sw - cx, w - cx)):
        for sy, dy in ((0, 0), (sh - cy, h - cy)):
            p.paste(s.crop((sx, sy, sx + cx, sy + cy)), (dx, dy))
    px = p.load()
    for y in range(h):
        for x in range(CHAMFER):
            if x + min(y, h - 1 - y) < CHAMFER:
                px[x, y] = px[w - 1 - x, y] = (0, 0, 0, 0)
    mask = p.getchannel("A").point(lambda v: 255 if v > 127 else 0)
    out = Image.new("RGBA", SIZE)
    for dx in range(5):
        for dy in range(5):
            out.paste(col("ink"), (dx, dy), mask)
    for k in range(1, 5):
        out.paste(col("ink"), (2 + k, 3 + k), mask)
    out.paste(p, (2, 2), mask)
    return out


def grid(rows, colors, size=CELL):
    """Wzór z obrysem void 1 px w klatce `size`."""
    im = Image.new("RGBA", size)
    px = im.load()
    pts = [(x + 1, y + 1, ch) for y, r in enumerate(rows) for x, ch in enumerate(r) if ch != "."]
    for x, y, _ in pts:
        for dx, dy in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            if 0 <= x + dx < size[0] and 0 <= y + dy < size[1]:
                px[x + dx, y + dy] = col("void")
    for x, y, ch in pts:
        px[x, y] = col(colors[ch])
    return im


def skull(light, dark, eye):
    rows = [list(r) for r in SKULL]
    for y in range(6, 9):
        for x in range(2, 10):
            if rows[y][x] == ".":
                rows[y][x] = "v"
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch == "b" and x + y >= 14:
                r[x] = "s"
    return grid(rows, {"b": light, "s": dark, "r": eye, "v": "void"})


def small_skull(light, dark, eye):
    rows = ["." * 10] + [r[:6] + r[6:].replace("b", "s") for r in SMALL_SKULL]
    return grid(rows, {"b": light, "s": dark, "r": eye, "v": "void"}, MARK)


def dot(kind):
    """Romb fali na bordowej tkaninie."""
    im = Image.new("RGBA", MARK)
    r = {"past": 2, "now": 3, "next": 2}[kind]
    fill, low = {"past": ("ash-light", "panel"), "now": ("bone", "bone-shade"), "next": ("flesh", "flesh-dark")}[kind]
    d = ImageDraw.Draw(im)
    for y in range(-r - 1, r + 2):
        for x in range(-r - 1, r + 2):
            if abs(x) + abs(y) <= r + 1:
                d.point((6 + x, 5 + y), fill=col("void"))
            if abs(x) + abs(y) <= r:
                d.point((6 + x, 5 + y), fill=col(low if x + y > 0 else fill))
    return im


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    plaque().save(OUT / "phase_plaque.png")
    cells = [dot("past"), dot("now"), dot("next"), small_skull("ash-light", "panel", "void"),
             small_skull("bone", "bone-shade", "alarm"), small_skull("flesh", "flesh-dark", "void")]
    marks = Image.new("RGBA", (MARK[0] * len(cells), MARK[1]))
    for i, c in enumerate(cells):
        marks.paste(c, (i * MARK[0], 0))
    marks.save(OUT / "phase_marks.png")
    skull("bone", "bone-shade", "alarm").save(OUT / "phase_boss_skull.png")
    src = "art/v3/gen_phase_hud.py (24.12.2026 – ROBOCZE)"
    rows = [
        {"id": "phase_plaque", "file": "assets/ui/phase/phase_plaque.png", "size": list(SIZE), "scale": 1,
         "display_scale": 1.0, "filter": "nearest", "frames": 1, "note": "Tabliczka licznika fal (PhasePlaque)."},
        {"id": "phase_marks", "file": "assets/ui/phase/phase_marks.png", "size": list(MARK), "scale": 2, "frames": 6,
         "note": "Znaczniki planu fal: fala / horda × miniona, bieżąca, przyszła (PhasePlaque)."},
        {"id": "phase_boss_skull", "file": "assets/ui/phase/phase_boss_skull.png", "size": list(CELL), "scale": 4,
         "frames": 1, "note": "Czaszka przy pasku życia bossa (PhaseBossBar)."},
    ]
    man = ROOT / "data/assets.json"
    text = man.read_text()
    have = {a["id"] for a in json.loads(text)["assets"]}
    add = [r | {"category": "Interfejs", "status": "placeholder", "source": src} for r in rows if r["id"] not in have]
    if add:  # dopisanie na końcu listy, reszta pliku bez zmian
        body = ",\n".join("    " + json.dumps(r, ensure_ascii=False, indent=2).replace("\n", "\n    ") for r in add)
        head = text.rstrip()
        assert head.endswith("}\n  ]\n}")
        text = head[:-len("\n  ]\n}")] + ",\n" + body + "\n  ]\n}\n"
        json.loads(text)
        man.write_text(text)


if __name__ == "__main__":
    main()
