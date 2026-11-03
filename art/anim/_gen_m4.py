"""Generator animacji M4 (Zaplecze – mapa, kryształy, demon za Ladą) → art/anim/<rzecz>/<id>.json.

Uruchom: python3 art/anim/_gen_m4.py, potem
  python3 tools/art/anim.py build art/anim/map/*.json art/anim/crystal/*.json art/anim/demon_counter/*.json
Poprawka ruchu = zmiana liczby tutaj i ponowne uruchomienie. Bez krwi w ruchu → bez _reduced.

Źródła (D56 – system designu = źródło prawdy; kopie 1:1 w docs/grafika/assets/, sprite'y Grafika z
art/backroom/gen_m4_sprites.py):
- map/alembic_work   – Backroom/map-alembic-0..5.png (48×48), 6 kl. · 6 fps, pętla (kapie z chłodnicy).
- map/furnace_burn   – Backroom/map-furnace-0..3.png, 4 kl. · 4 fps, pętla (ogień). Uwaga: 05_animacje.md §9 ma 6 fps
                       – 4 fps wg listy Grafika M4 (ROBOCZE).
- map/chapel_candles – Backroom/map-chapel-open-0..1.png, 2 kl. · 2 fps (świece migoczą). Id nie „map_chapel_open”,
                       bo to id statycznego sprite'a Grafika w data/assets.json.
- map/scrapyard_work – kl. 0 = map_scrapyard_built (Grafik), kl. 1 = prasa w wieży zjeżdża o 3 px, z hałdy odskakuje
                       wiór; 2 kl. · 2 fps.
- map/workshop_unlock, map/chapel_unlock – otwarcie kluczem: 0 = zamknięte (map-workshop / map-chapel, kłódka),
                       1 = kabłąk odpięty, kłódka zsuwa się o 2 px, 2 = otwarte (map_workshop_open / map-chapel-open-0)
                       = hit_frame 2. 3 kl. · 6 fps, bez pętli; „Ogranicz ruch” → klatka końcowa + natychmiast hit.
- crystal/glint_<id> – icon_crystal_<id> (13×17): kl. 0 = ikona, kl. 1 = błysk `bone` (krzyżyk na lewej ściance
                       + rozjaśniona krawędź). 2 kl. · 2 fps, tiki 3,1 (błysk co 2 s).
- demon_counter/{idle,look_left,look_right,pleased} – Characters/demon-counter-*.png (74×80) w kadrze 74×81:
                       kołysanie jak w makiecie (bob = floor(tick/6)%2, 3 px ekranu = 1 px grafiki ×3) – klatki
                       „góra” (y 0) / „dół” (y 1) po 4 tiki przy 4 fps (≈ 0,96 s makiety). idle: mrugnięcie raz na
                       pętlę (oczy z demon-counter-pleased, wiersze 24–29, x 26–48). Kadr: dół +1 px pod sprite'em.
"""
from __future__ import annotations

import json
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
PALJ = json.loads((ROOT / "art/palette.json").read_text(encoding="utf-8"))
TOK2L = {v: k for k, v in PALJ["letters"].items()}
RGB2L = {tuple(int(h[i:i + 2], 16) for i in (1, 3, 5)): TOK2L[t]
         for t, h in PALJ["colors"].items() if h.startswith("#") and t in TOK2L}
DS = ROOT / "docs/grafika/assets"


def rows(path: Path) -> list:
    im = Image.open(path).convert("RGBA")
    return ["".join("." if im.getpixel((x, y))[3] == 0 else RGB2L[im.getpixel((x, y))[:3]]
                    for x in range(im.width)) for y in range(im.height)]


def write(character, anim, frames, fps, loop, durations, title, note, hit=None, scale=None):
    src = {"id": f"{character}_{anim}", "character": character, "animation": anim,
           "out": f"assets/anim/{character}/{character}_{anim}.png", "fps": fps, "loop": loop,
           "durations": durations, "gore": "none"}
    if hit is not None:
        src["hit_frame"] = hit
    if scale:
        src["preview_scale"] = scale
    src.update({"title": title, "note": note, "frames": frames})
    d = HERE / character
    d.mkdir(exist_ok=True)
    (d / f"{src['id']}.json").write_text(json.dumps(src, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")


def g(r):
    return [list(x) for x in r]


def s(gr):
    return ["".join(x) for x in gr]


B = DS / "Backroom"
SPR = ROOT / "assets/sprites"

# ---------------------------------------------------------------- mapa Zaplecza (48×48, ×3)
write("map", "alembic_work", [rows(B / f"map-alembic-{i}.png") for i in range(6)], 6, True, [1] * 6,
      "Alembik · praca (mapa)", "Kapie z chłodnicy; Backroom/map-alembic-0..5. Ogranicz ruch = kl. 0 (= map_alembic).", scale=4)
write("map", "furnace_burn", [rows(B / f"map-furnace-{i}.png") for i in range(4)], 4, True, [1] * 4,
      "Piec · ogień (mapa)", "Backroom/map-furnace-0..3. Ogranicz ruch = kl. 0 (= map_furnace).", scale=4)
write("map", "chapel_candles", [rows(B / f"map-chapel-open-{i}.png") for i in range(2)], 2, True, [1, 1],
      "Kaplica · świece (mapa)", "Kaplica otwarta, świece migoczą; Backroom/map-chapel-open-0..1. Ogranicz ruch = kl. 0 (= map_chapel_open).", scale=4)

# Złomowisko w pracy
f0 = rows(SPR / "backroom/map_scrapyard_built.png")
f1 = g(f0)
for y in range(19, 12, -1):          # blok prasy (wiersze 13–19, x 31–46) w dół o 3 px
    for x in range(31, 47):
        f1[y + 3][x] = f0[y][x]
for y in range(13, 16):              # odsłonięte prowadnice = wzór wiersza 12
    for x in range(31, 47):
        f1[y][x] = f0[12][x]
f1[26][15] = "f"                     # wiór odskakuje z hałdy (z 27,13 → 26,15)
f1[25][16] = "V"
write("map", "scrapyard_work", [f0, s(f1)], 2, True, [1, 1],
      "Złomowisko · praca (mapa)", "Kl. 0 = map_scrapyard_built; kl. 1 prasa zjeżdża o 3 px, wiór z hałdy. Ogranicz ruch = kl. 0.", scale=4)


OPEN_SHACKLE = ["..VVVV..", ".VaaaaV.", ".aV..Va.", ".aV..V..", ".aV....."]


def unlock(locked: list, opened: list, bg_top: str, bg_door: str) -> list:
    """Kłódka 8×10 (wiersze 14–23, x 20–27). Kl. 1: kabłąk odpięty (prawe ramię wyskakuje), kłódka spada o 2 px."""
    m = g(locked)
    body = [locked[y][20:28] for y in range(18, 24)]          # górna krawędź + korpus
    for y in range(14, 24):
        for x in range(20, 28):
            m[y][x] = bg_top if y < 19 else bg_door
    for x in range(20, 28):                                    # dolna rama drzwi pod kłódką zostaje
        m[18][x] = bg_top
    sprite = OPEN_SHACKLE + body
    for dy, row in enumerate(sprite):
        for dx, c in enumerate(row):
            if c != ".":
                m[15 + dy][20 + dx] = c
    return [locked, s(m), opened]


write("map", "workshop_unlock", unlock(rows(B / "map-workshop.png"), rows(SPR / "backroom/map_workshop_open.png"), "A", "v"),
      6, False, [3, 2, 2], "Warsztat · otwarcie kluczem (mapa)",
      "0 zamknięty (kłódka), 1 kabłąk odskakuje i kłódka spada, 2 otwarty (map_workshop_open) = hit. Ogranicz ruch = kl. 2 + hit.",
      hit=2, scale=4)
write("map", "chapel_unlock", unlock(rows(B / "map-chapel.png"), rows(B / "map-chapel-open-0.png"), "V", "V"),
      6, False, [3, 2, 2], "Kaplica · otwarcie kluczem (mapa)",
      "0 zamknięta (kłódka), 1 kabłąk odskakuje i kłódka spada, 2 otwarta (map_chapel_open, potem chapel_candles) = hit. Ogranicz ruch = kl. 2 + hit.",
      hit=2, scale=4)

# ---------------------------------------------------------------- kryształy (13×17, ×2/×3/×5)
for cid in ("quartz", "garnet", "onyx", "opal"):
    c0 = rows(SPR / f"ui/icon_crystal_{cid}.png")
    c1 = g(c0)
    for y in range(3, 11):           # krawędź światła (kolumna 4) rozjaśniona do bone
        c1[y][4] = "B"
    for x, y in ((3, 4), (5, 4), (4, 2), (4, 5), (3, 3), (5, 3)):   # krzyżyk błysku przy górnej ściance
        if c1[y][x] not in "V.":
            c1[y][x] = "B"
    write("crystal", f"glint_{cid}", [c0, s(c1)], 2, True, [3, 1],
          f"Kryształ · błysk ({cid})", f"Na icon_crystal_{cid}: 0 = ikona, 1 = błysk bone. Ogranicz ruch = kl. 0.", scale=10)

# ---------------------------------------------------------------- demon za Ladą (74×80 → kadr 74×81, ×3)
CH = DS / "Characters"
D = {k: rows(CH / f"demon-counter-{k}.png") for k in ("centre", "left", "right", "pleased")}
W = len(D["centre"][0])
EMPTY = "." * W


def up(r):
    return r + [EMPTY]


def down(r):
    return [EMPTY] + r


blink = g(D["centre"])
for y in range(24, 30):
    for x in range(26, 49):
        blink[y][x] = D["pleased"][y][x]
blink = s(blink)

write("demon_counter", "idle", [up(D["centre"]), down(D["centre"]), up(D["centre"]), up(blink), down(D["centre"])],
      4, True, [4, 4, 3, 1, 4], "Demon za Ladą · spoczynek",
      "Kołysanie 1 px (×3 = 3 px, jak bob w makiecie) co 4 tiki; mrugnięcie raz na pętlę (4 s). Ogranicz ruch = kl. 0.", scale=3)
for k, name in (("left", "look_left"), ("right", "look_right"), ("pleased", "pleased")):
    write("demon_counter", name, [up(D[k]), down(D[k])], 4, True, [4, 4], f"Demon za Ladą · {name}",
          f"demon-counter-{k} z kołysaniem 1 px co 4 tiki. Ogranicz ruch = kl. 0.", scale=3)

print("ok: art/anim/{map,crystal,demon_counter}/*.json")
