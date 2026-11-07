"""Grafiki statyczne M8 (Koperty, Karty Losu, Ręka, żetony efektów kart) + wpisy w data/assets.json.

Źródło wyglądu (D56): system designu `https://claude.ai/artifact/DESBMqaefapz9UQQwYWv1K`, grupa `Cards` (kopia
docs/grafika/assets/Cards/hd/ z 28.10.2026):
- atlasy statyczne 1:1 do assets/sprites/cards/: `cards_art.png` (48 ilustracji 108×72), `cards_frames.png`
  (ramki rz. 1–7, złe rz. 1–6, rewers wspólny, rewers z 1–3 pieczęciami – 120×172), `envelopes.png` (5 Kopert
  66×46 + ikony 34×24), `effect_icons.png` (boon/curse/blessing/key/debt 16×16) + `atlas.json`;
- w manifeście każdy wycinek to osobne `id` z polem `region` [x, y, w, h] (UiAssets robi AtlasTexture) – kod bierze
  `card_art_<id>`, `card_frame_r<n>`, `card_frame_bad_r<n>`, `card_back`, `card_back_seal<n>`, `env_<id>`,
  `env_<id>_small`, `icon_effect_<k>`; podmiana atlasu w tym samym układzie nie rusza kodu.
- Taśmy (`cards_art_anim`, `cards_frame_holo`, `envelopes_open`, `cards_fx`) – Animator (assets/anim/cards/).

Własne (DO NARYSOWANIA, kamień M8 §9): żetony efektów kart 16×16 ×2 (`chip_oil`, `chip_hands`, `chip_luck`,
`chip_hook` + `_reduced`, `chip_whetstone`, `chip_streak`, `chip_quiet`, `chip_candour`, `chip_cell`,
`chip_mercy`, `chip_veil`, `chip_atonement`, `chip_stilled`, `chip_wax` – D109; `chip_loan` = `icon_effect_debt`),
pieczęć `icon_seal_alarm` (Drobny Druk), ikona Ręki `icon_hand`, Theme `9p_slot_dashed` (pusty slot Ręki).
Rysowane kształtami z rdzenia; obrys 1 px `void` dokładany automatycznie (4-sąsiedztwo), światło z lewej-góry.

Użycie: python3 art/cards/gen_m8_cards.py
"""
from __future__ import annotations

import json
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PALJ = json.loads((ROOT / "art/palette.json").read_text(encoding="utf-8"))
LETTERS: dict = PALJ["letters"]
DS = ROOT / "docs/grafika/assets/Cards/hd"
OUT = "assets/sprites/cards"
CAT = "Koperty i karty"

GRID_OUT: dict = {}   # id → (rows, out, note)
MANIFEST: list = []


def entry(sid, file, size, scale, category, source, note=None, region=None, alias=None):
    e = {"id": sid, "file": file, "size": list(size), "scale": scale, "frames": 1, "category": category,
         "status": "placeholder", "source": source}
    if region:
        e["region"] = list(region)
    if alias:
        e["alias_of"] = alias
    if note:
        e["note"] = note
    MANIFEST.append(e)


# ---------------------------------------------------------------- kształty (siatka 16×16)
N = 16


def canvas(w=N, h=N) -> list:
    return [["."] * w for _ in range(h)]


def disc(cx, cy, r) -> set:
    return {(x, y) for x in range(N) for y in range(N) if (x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2 <= r * r}


def rect(x0, y0, x1, y1) -> set:
    return {(x, y) for x in range(x0, x1 + 1) for y in range(y0, y1 + 1)}


def rows_mask(spec: dict) -> set:
    """{y: (x0, x1)} → maska."""
    m = set()
    for y, (a, b) in spec.items():
        m |= {(x, y) for x in range(a, b + 1)}
    return m


def line(x0, y0, x1, y1) -> set:
    pts = set()
    dx, dy = abs(x1 - x0), -abs(y1 - y0)
    sx, sy = (1 if x0 < x1 else -1), (1 if y0 < y1 else -1)
    err = dx + dy
    while True:
        pts.add((x0, y0))
        if x0 == x1 and y0 == y1:
            break
        e2 = 2 * err
        if e2 >= dy:
            err += dy
            x0 += sx
        if e2 <= dx:
            err += dx
            y0 += sy
    return pts


def shade(g, m: set, fill, lit=None, dark=None) -> None:
    """Bryła ze światłem z lewej-góry: krawędź lewa/górna `lit`, prawa/dolna `dark`."""
    for (x, y) in m:
        c = fill
        if dark and ((x + 1, y) not in m or (x, y + 1) not in m):
            c = dark
        if lit and ((x - 1, y) not in m or (x, y - 1) not in m):
            c = lit
        g[y][x] = c


def put(g, pts, c) -> None:
    for (x, y) in pts:
        g[y][x] = c


def outline(g) -> list:
    h, w = len(g), len(g[0])
    out = [r[:] for r in g]
    for y in range(h):
        for x in range(w):
            if g[y][x] != ".":
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and g[ny][nx] not in ".V":
                    out[y][x] = "V"
                    break
    return ["".join(r) for r in out]


def icon(sid, g, note, folder=OUT, scale=2, category=CAT):
    rows = outline(g)
    GRID_OUT[sid] = (rows, f"{folder}/{sid}.png", note)
    entry(sid, f"{folder}/{sid}.png", (len(rows[0]), len(rows)), scale, category, f"art/src/{sid}.json", note)


def hourglass(g, x0) -> None:
    """Klepsydra 10 px szer. od x0: belki drewno, szkło `void-2`, piasek `flesh`."""
    put(g, rect(x0, 2, x0 + 9, 2), "F")
    put(g, rect(x0, 13, x0 + 9, 13), "f")
    glass = rows_mask({3: (x0 + 1, x0 + 8), 4: (x0 + 1, x0 + 8), 5: (x0 + 2, x0 + 7), 6: (x0 + 3, x0 + 6),
                       7: (x0 + 4, x0 + 5), 8: (x0 + 4, x0 + 5), 9: (x0 + 3, x0 + 6), 10: (x0 + 2, x0 + 7),
                       11: (x0 + 1, x0 + 8), 12: (x0 + 1, x0 + 8)})
    shade(g, glass, "v", "a", "A")
    put(g, rows_mask({4: (x0 + 2, x0 + 7), 5: (x0 + 3, x0 + 6)}), "F")
    put(g, {(x0 + 4, 7), (x0 + 4, 8), (x0 + 5, 9)}, "F")
    put(g, rows_mask({10: (x0 + 4, x0 + 5), 11: (x0 + 2, x0 + 7), 12: (x0 + 2, x0 + 7)}), "F")
    put(g, {(x0 + 2, 11), (x0 + 3, 4)}, "b")


# ---------------------------------------------------------------- żetony efektów kart
def chip_oil():
    g = canvas()
    body = disc(6.5, 9.5, 3.7)
    for (dx, dy) in ((0, -5), (0, 4), (-5, 0), (4, 0), (-4, -4), (3, -4), (-4, 3), (3, 3)):
        body |= rect(6 + dx, 9 + dy, 7 + dx, 10 + dy) & {(x, y) for x in range(1, 15) for y in range(1, 15)}
    shade(g, body, "a", "f", "A")
    put(g, disc(6.5, 9.5, 1.4), "V")
    drop = disc(12.0, 5.0, 1.8) | {(11, 2), (11, 1)}
    shade(g, drop, "f", "b", "D")
    return g


def chip_hands():
    g = canvas()
    hand = rect(3, 8, 10, 13)
    for x0 in (3, 6, 9):
        hand |= rect(x0, 3, x0 + 1, 7)
    hand |= rect(11, 8, 12, 10) | {(13, 7), (12, 7)}
    shade(g, hand, "F", "b", "f")
    for x in (5, 8):  # szczeliny między palcami
        for y in range(3, 8):
            g[y][x] = "."
    return g


def chip_luck():
    g = canvas()
    shade(g, rect(3, 3, 12, 12), "b", "B", "F")
    for (x, y) in ((5, 5), (9, 5), (7, 7), (5, 9), (9, 9)):
        put(g, rect(x, y, x + 1, y + 1), "v")
    return g


def chip_hook(bloody=True):
    g = canvas()
    shank = rect(10, 3, 11, 10)
    eye = {(x, y) for x in range(N) for y in range(N)
           if 1.1 <= ((x + 0.5 - 10.5) ** 2 + (y + 0.5 - 2.5) ** 2) ** 0.5 <= 2.2}
    curve = {(x, y) for x in range(N) for y in range(N)
             if 2.0 <= ((x + 0.5 - 7.5) ** 2 + (y + 0.5 - 10.0) ** 2) ** 0.5 <= 3.7 and y + 0.5 >= 10.0}
    tip = rect(4, 7, 5, 10) | {(5, 6)}
    m = shank | eye | curve | tip
    shade(g, m, "a", "f", "A")
    if bloody:
        put(g, {(6, 13), (7, 13)}, "r")
        put(g, {(8, 13), (5, 12)}, "D")
        put(g, {(4, 7), (5, 6)}, "r")
    return g


def chip_whetstone():
    g = canvas()
    shade(g, rect(2, 10, 13, 13), "f", "F", "D")
    blade = set()
    for (x, y) in line(3, 8, 12, 2):
        blade |= {(x, y), (x, y + 1)}
    shade(g, blade, "a", "b", "A")
    put(g, {(12, 2), (11, 2)}, "B")
    put(g, {(3, 8), (3, 9), (2, 9)}, "f")
    return g


def chip_streak():
    g = canvas()
    flame = rows_mask({1: (8, 8), 2: (7, 8), 3: (7, 9), 4: (6, 9), 5: (5, 10), 6: (5, 10), 7: (4, 11), 8: (4, 11),
                       9: (3, 11), 10: (3, 12), 11: (3, 12), 12: (4, 11), 13: (5, 10)})
    flame |= {(11, 4), (11, 5), (12, 6), (3, 6)}
    shade(g, flame, "r", "F", "D")
    put(g, rows_mask({8: (7, 7), 9: (6, 8), 10: (6, 9), 11: (6, 9), 12: (7, 8)}), "F")
    put(g, {(7, 10), (7, 11), (8, 11)}, "b")
    return g


def chip_quiet():
    g = canvas()
    hourglass(g, 3)
    return g


def chip_candour():
    g = canvas()
    hood = rows_mask({2: (6, 9), 3: (5, 10), 4: (4, 11), 5: (3, 12), 6: (3, 12), 7: (3, 12), 8: (3, 12),
                      9: (3, 12), 10: (3, 12), 11: (3, 12), 12: (2, 13), 13: (2, 13)})
    shade(g, hood, "A", "a", "v")
    put(g, rows_mask({5: (6, 9), 6: (5, 10), 7: (5, 10), 8: (5, 10), 9: (6, 9), 10: (6, 9)}), "V")
    put(g, {(6, 7), (9, 7)}, "G")
    put(g, {(6, 8), (9, 8)}, "g")
    return g


def chip_cell():
    g = canvas()
    shade(g, rect(6, 7, 9, 13), "b", "B", "F")
    put(g, rect(4, 14, 11, 14), "f")
    put(g, {(4, 14), (5, 14)}, "F")
    put(g, {(7, 6)}, "V")
    flame = rows_mask({1: (7, 7), 2: (7, 8), 3: (6, 8), 4: (6, 8), 5: (7, 7)})
    shade(g, flame, "F", "B", "f")
    put(g, {(7, 4)}, "B")
    return g


def chip_mercy():
    g = canvas()
    shade(g, disc(7.5, 7.5, 5.6), "F", "b", "f")
    put(g, rect(7, 4, 8, 11) | rect(4, 7, 11, 8), "G")
    put(g, {(9, 8), (12 - 1, 8), (8, 11), (10, 8)}, "g")
    put(g, {(8, 9), (8, 10), (9, 7), (10, 7), (11, 7)}, "G")
    put(g, {(8, 11), (11, 8), (9, 8), (10, 8), (8, 9), (8, 10)}, "g")
    return g


def chip_veil():
    g = canvas()
    shade(g, disc(7.5, 9.0, 3.4), "b", "B", "F")
    veil = rows_mask({2: (6, 9), 3: (5, 10), 4: (4, 11), 5: (3, 12), 6: (3, 5), 7: (2, 4), 8: (2, 4), 9: (2, 4),
                      10: (2, 4), 11: (2, 4), 12: (1, 4), 13: (1, 4)})
    veil |= rows_mask({6: (10, 12), 7: (11, 13), 8: (11, 13), 9: (11, 13), 10: (11, 13), 11: (11, 13),
                       12: (11, 14), 13: (11, 14)})
    shade(g, veil, "A", "a", "v")
    put(g, {(6, 9), (9, 9)}, "f")
    return g


def chip_atonement():
    g = canvas()
    soul = disc(8.0, 9.5, 4.2) | {(10, 4), (10, 3), (9, 2), (11, 5), (9, 5), (10, 5)}
    shade(g, soul, "b", "B", "F")
    put(g, {(6, 8), (10, 8)}, "f")
    put(g, {(3, 2), (2, 3), (3, 3), (4, 3), (3, 4)}, "G")
    return g


def chip_stilled():
    g = canvas()
    hourglass(g, 1)
    ring = {(x, y) for x in range(N) for y in range(N)
            if 1.0 <= ((x + 0.5 - 11.5) ** 2 + (y + 0.5 - 9.5) ** 2) ** 0.5 <= 2.2 and y + 0.5 <= 10}
    shade(g, ring, "a", "a", "A")
    shade(g, rect(9, 10, 14, 14), "b", "B", "f")
    put(g, {(11, 12), (12, 12), (11, 13)}, "V")
    return g


def chip_wax():
    g = canvas()
    seal = disc(7.5, 7.5, 5.3) | {(2, 7), (13, 8), (7, 2), (8, 13), (3, 3), (12, 12)}
    shade(g, seal, "r", "F", "D")
    put(g, rows_mask({5: (6, 9), 6: (6, 9), 7: (6, 9), 8: (6, 9), 9: (7, 8)}), "D")
    put(g, {(6, 5), (6, 6)}, "r")
    put(g, {(5, 4), (4, 5)}, "b")
    return g


def icon_seal_alarm():
    g = canvas()
    seal = disc(7.5, 7.5, 5.3) | {(2, 7), (13, 8), (7, 2), (8, 13), (3, 3), (12, 12), (12, 3), (3, 12)}
    shade(g, seal, "R", "R", "r")
    put(g, {(5, 4), (4, 5), (5, 5)}, "B")
    put(g, {(5, 8), (7, 8), (9, 8)}, "B")
    put(g, {(6, 9), (8, 9), (10, 9)}, "r")
    return g


def icon_hand():
    g = canvas()
    back = rect(1, 1, 8, 11)
    shade(g, back, "v", "A", "D")
    front = rect(6, 4, 13, 14)
    for (x, y) in front:
        g[y][x] = "v"
    for x in range(5, 15):
        for y in (3, 15 - 0):
            if y < N:
                g[y][x] = "V"
    for y in range(3, 16):
        for x in (5, 14):
            g[y][x] = "V"
    shade(g, front, "v", "r", "D")
    put(g, {(9, 7), (10, 7), (8, 8), (9, 8), (10, 8), (11, 8), (8, 9), (9, 9), (10, 9), (11, 9), (9, 10), (10, 10)}, "r")
    put(g, {(9, 8), (10, 9)}, "b")
    return g


def slot_dashed():
    """9-patch pustego slotu Ręki 12×12 (makieta .eo-hand div.empty: 3 px dashed `panel`): rogi 3×3, krawędzie
    kreska 3 / przerwa 3 (środek 6 px – kafel `Tile`), środek przezroczysty."""
    g = [["."] * 12 for _ in range(12)]
    for i in range(12):
        on = i < 3 or i >= 9 or (i - 3) < 3
        for t in range(3):
            if on:
                g[t][i] = "A"
                g[11 - t][i] = "A"
                g[i][t] = "A"
                g[i][11 - t] = "A"
    return ["".join(r) for r in g]


ICONS = [
    ("chip_oil", chip_oil, "OILED GEARS – zębatka `panel`/`ash-light` + kropla oleju (drewno/lakier)"),
    ("chip_hands", chip_hands, "FULL HANDS – otwarta dłoń `flesh` (łup ×1,25 na n Maszyn)"),
    ("chip_luck", chip_luck, "STROKE OF LUCK – kość `bone` z oczkami `void-2` (+pkt Próby)"),
    ("chip_hook", chip_hook, "BUTCHER'S HOOK – hak `ash-light` z kroplami `blood` (ładunki Wyroku); `_reduced` bez krwi"),
    ("chip_whetstone", chip_whetstone, "WHETSTONE – ostrze `ash-light` na osełce (drewno)"),
    ("chip_streak", chip_streak, "HOT STREAK – płomień `blood`/`flesh` (Passa)"),
    ("chip_quiet", chip_quiet, "QUIET SAND – klepsydra (Łaska: piasek wolniej)"),
    ("chip_candour", chip_candour, "CANDOUR – kaptur Spowiednika z oczami `grace` (rekrutacja taniej)"),
    ("chip_cell", chip_cell, "WARM CHOIR (warm_cell) – świeca `bone` (+1 miejsce w Chórze)"),
    ("chip_mercy", chip_mercy, "MERCY OF TRIALS – moneta Próby `flesh` z plusem `grace`"),
    ("chip_veil", chip_veil, "MOURNING VEIL – welon `panel` nad duszą `bone`"),
    ("chip_atonement", chip_atonement, "ATONEMENT – dusza `bone` z iskrą `grace`"),
    ("chip_stilled", chip_stilled, "STILLED GLASS – klepsydra z kłódką (Zatrzymana Klepsydra)"),
    ("chip_wax", chip_wax, "D109 LAK (`shield_bad_card`) – pieczęć lakowa `blood`/`scab` z tarczą; żeton `WAX 1×`"),
    ("icon_seal_alarm", icon_seal_alarm, "pieczęć Drobnego Druku `alarm` 16×16 (licznik pieczęci, D106 – bez rodzaju klątwy)"),
    ("icon_hand", icon_hand, "Ręka – dwa rewersy kart (przycisk `HAND n/m` na dolnym pasku)"),
]


def build_icons() -> None:
    for sid, fn, note in ICONS:
        icon(sid, fn(), note)
    icon("chip_hook_reduced", chip_hook(False), "BUTCHER'S HOOK – wariant krwi ograniczonej (bez kropel)")
    rows = slot_dashed()
    GRID_OUT["theme_9p_slot_dashed"] = (rows, "assets/theme/9p_slot_dashed.png",
                                        "pusty slot Ręki – 3 px dashed `panel` (makieta .eo-hand div.empty)")
    entry("theme_9p_slot_dashed", "assets/theme/9p_slot_dashed.png", (12, 12), 1, "Interfejs",
          "art/src/theme_9p_slot_dashed.json", "9-patch 3/3/3/3, krawędzie Tile (kreska 3 / przerwa 3)")


# ---------------------------------------------------------------- atlasy systemu
OLD_MOTIF = {"mechanism": "stary motyw (Mechanizm – D14): DO NARYSOWANIA",
             "tinkers_crate": "stary motyw (Mechanizm – D14): DO NARYSOWANIA",
             "warm_cell": "stary motyw (Cela → Chór): DO NARYSOWANIA"}


def build_atlases() -> None:
    atlas = json.loads((DS / "atlas.json").read_text(encoding="utf-8"))
    A = atlas["atlases"]
    src = "docs/grafika/assets/Cards/hd/"
    for cid, reg in A["cards_art.png"].items():
        entry(f"card_art_{cid}", f"{OUT}/cards_art.png", reg[2:], 2, CAT, src + "cards_art.png",
              OLD_MOTIF.get(cid, "ilustracja karty 108×72 ×2 (okno ramki 216×144)"), region=reg)
    for fid, reg in A["cards_frames.png"].items():
        sid = fid if fid.startswith("card_") else f"card_{fid}"
        entry(sid, f"{OUT}/cards_frames.png", reg[2:], 2, CAT, src + "cards_frames.png",
              "ramka/rewers 120×172 ×2 = 240×344 (okno ilustracji przezroczyste: 6,18 108×72)", region=reg)
    for eid, reg in A["envelopes.png"].items():
        small = eid.endswith("_small")
        entry(eid, f"{OUT}/envelopes.png", reg[2:], 2 if small else 3, CAT, src + "envelopes.png",
              "ikona Koperty 34×24 ×2 (EnvelopeRow, FINE PRINT)" if small else
              "Koperta na stole 66×46 ×3 = 198×138 (zamknięta; rozerwanie – taśma Animatora)", region=reg)
    for k, reg in A["effect_icons.png"].items():
        entry(f"icon_effect_{k}", f"{OUT}/effect_icons.png", reg[2:], 2, CAT, src + "effect_icons.png",
              f"ikona rodzaju efektu `{k}` 16×16 (EffectChip)", region=reg)
    reg = A["effect_icons.png"]["debt"]
    entry("chip_loan", f"{OUT}/effect_icons.png", reg[2:], 2, CAT, src + "effect_icons.png",
          "DEMON'S LOAN – dług (= icon_effect_debt)", region=reg, alias="icon_effect_debt")
    MANIFEST.append({"id": "card_art_missing", "file": "", "size": [108, 72], "scale": 2, "frames": 1,
                     "category": CAT, "status": "missing", "source": "",
                     "note": "ilustracja nowych kart D107 (ok. 22 warianty) – DO NARYSOWANIA; FateCard rysuje placeholder Pal"})
    for name in ("cards_art.png", "cards_frames.png", "envelopes.png", "effect_icons.png", "atlas.json"):
        (ROOT / OUT).mkdir(parents=True, exist_ok=True)
        shutil.copyfile(DS / name, ROOT / OUT / name)


def write_manifest() -> None:
    p = ROOT / "data/assets.json"
    data = json.loads(p.read_text(encoding="utf-8"))
    by_id = {e["id"]: i for i, e in enumerate(data["assets"])}
    for e in MANIFEST:
        if e["id"] in by_id:
            old = data["assets"][by_id[e["id"]]]
            if old.get("status") == "ok":
                e["status"] = "ok"
            data["assets"][by_id[e["id"]]] = e
        else:
            data["assets"].append(e)
    p.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def main() -> int:
    build_atlases()
    build_icons()
    for sid, (rows, out, note) in GRID_OUT.items():
        w = len(rows[0])
        assert all(len(r) == w for r in rows), sid
        used = sorted({c for r in rows for c in r} - {"."})
        legend = {".": None}
        legend.update({c: LETTERS[c] for c in used})
        src = {"id": sid, "out": out, "note": note + " (M8, placeholder)", "legend": legend, "frames": [rows]}
        sp = ROOT / f"art/src/{sid}.json"
        sp.write_text(json.dumps(src, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
        (ROOT / out).parent.mkdir(parents=True, exist_ok=True)
        r = subprocess.run([sys.executable, str(ROOT / "tools/art/grid_to_png.py"), str(sp), "--preview", "8"],
                           capture_output=True, text=True)
        if r.returncode:
            print(sid, r.stdout, r.stderr, file=sys.stderr)
            return 1
    write_manifest()
    print(f"M8: {len(GRID_OUT)} z siatek, {len(MANIFEST)} wpisów manifestu")
    return 0


if __name__ == "__main__":
    sys.exit(main())
