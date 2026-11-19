"""Grafiki statyczne M4 (kryształy, Lada Demona, Zaplecze, Kaplica) + wpisy w data/assets.json.

Źródło wyglądu (D56): system designu `https://claude.ai/artifact/DESBMqaefapz9UQQwYWv1K` (v136):
- PNG grupy Counter/, Backroom/, Characters/demon-counter-* (kopia 1:1 w docs/grafika/assets/, sprawdzona
  piksel w piksel z makietą views/ScreenDemonCounter.html) → kopiowane bez zmian do assets/sprites/<grupa>/.
- GRIDS z components/bundle.js (kopia: art/backroom/system_grids_m4.json) → art/src/<id>.json → PNG:
  kryształy, kłódki, ikony Warsztatu/Kaplicy, Lata, Spowiednik, części ciała Kaplicy (+_reduced, mini, rozbryzg).
Własne (DO NARYSOWANIA, 04_assety.md): Złomowisko zbudowane, Warsztat otwarty (D14b) – przemalowane z obiektów
systemu (ten sam obrys i płyta), żeby pasowały do mapy.

Klatki animacji (alembik, piec, świece Kaplicy, Złomowisko w pracy, demon za Ladą) składa Animator – tu tylko
klatka 0 / stan statyczny.

Użycie: python3 art/backroom/gen_m4_sprites.py
"""
from __future__ import annotations

import json
import shutil
import subprocess
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
PALJ = json.loads((ROOT / "art/palette.json").read_text(encoding="utf-8"))
LETTERS: dict = PALJ["letters"]
TOK2L = {v: k for k, v in LETTERS.items()}
RGB2L = {tuple(int(h[i:i + 2], 16) for i in (1, 3, 5)): TOK2L[t] for t, h in PALJ["colors"].items()}
DS = ROOT / "docs/grafika/assets"
SYS = json.loads((ROOT / "art/backroom/system_grids_m4.json").read_text(encoding="utf-8"))["grids"]

GRID_OUT: dict = {}   # id → (rows, folder, note)
COPY_OUT: dict = {}   # id → (źródło PNG, folder)
MANIFEST: list = []   # wpisy data/assets.json


def entry(sid, file, size, scale, category, source, note=None, status="placeholder", **extra):
    e = {"id": sid, "file": file, "size": list(size), "scale": scale, "frames": 1, "category": category,
         "status": status, "source": source}
    if note:
        e["note"] = note
    e.update(extra)
    MANIFEST.append(e)


def grid(sid, rows, folder, scale, category, note):
    GRID_OUT[sid] = (rows, folder, note)
    entry(sid, f"assets/sprites/{folder}/{sid}.png", (len(rows[0]), len(rows)), scale, category,
          f"art/src/{sid}.json", note)


def copy(sid, rel, folder, scale, category, note=None, status="placeholder"):
    src = DS / rel
    w, h = Image.open(src).size
    COPY_OUT[sid] = (src, folder)
    entry(sid, f"assets/sprites/{folder}/{sid}.png", (w, h), scale, category,
          f"docs/grafika/assets/{rel}", note, status)


def alias(sid, of, note):
    base = next(e for e in MANIFEST + json.loads((ROOT / "data/assets.json").read_text())["assets"] if e["id"] == of)
    e = {k: base[k] for k in ("file", "size", "scale", "frames", "category", "status", "source")}
    MANIFEST.append({"id": sid, **e, "alias_of": of, "note": note})


def png_rows(path: Path) -> list:
    im = Image.open(path).convert("RGBA")
    return ["".join("." if im.getpixel((x, y))[3] == 0 else RGB2L[im.getpixel((x, y))[:3]]
                    for x in range(im.width)) for y in range(im.height)]


# ---------------------------------------------------------------- Zasoby: kryształy (GRIDS)
for cid, key in (("quartz", "crystalQuartz"), ("onyx", "crystalOnyx"), ("opal", "crystalOpal")):
    grid(f"icon_crystal_{cid}", SYS[key], "ui", 2, "Zasoby",
         f"GRIDS.{key} (13×17): ×2 w HUD/CRYSTALS i na bryle Maszyny, ×3 w CrystalTile, ×5 na półce Lady")
grid("icon_years", SYS["years"], "ui", 3, "Zasoby", "GRIDS.years (8×12): Lata – ceny Lady PAID IN YEARS, opcja +1 YEAR")
# ZASTĄPIONE (19.11.2026): icon_confessor = pomocnicy v5 (helper-confessor-icon.png) – nie nadpisywać przy ponownym
# uruchomieniu (usuń/zakomentuj ten wiersz albo przywróć wpis v5 w data/assets.json).
grid("icon_confessor", SYS["confessorIcon"], "ui", 2, "Postacie",
     "GRIDS.confessorIcon: Spowiednik – HIRE A CONFESSOR na Ladzie (×5), para do icon_helper (Kat)")

# ---------------------------------------------------------------- Zaplecze: kłódki, pomieszczenia, Kaplica (GRIDS)
for sid, key, note in (("icon_lock_closed", "lockClosed", "kłódka pomieszczenia za Kluczem"),
                       ("icon_lock_open", "lockOpen", "kłódka otwarta"),
                       ("icon_room_workshop", "roomWorkshop", "Warsztat (kowadło) – ROOMS, okno Klucza OPEN · WORKSHOP, chip −15% SAND"),
                       ("icon_room_chapel", "roomChapel", "Kaplica (świeca w ostrołuku) – ROOMS, okno Klucza OPEN · CHAPEL")):
    grid(sid, SYS[key], "rooms", 2, "Zaplecze", f"GRIDS.{key} (16×16): {note}")
for part in ("finger", "ear", "eye", "hand"):
    k = "sacrifice" + part.capitalize()
    grid(f"icon_sacrifice_{part}", SYS[k], "rooms", 4, "Zaplecze",
         f"GRIDS.{k}: karta Kaplicy, krew pełna (kikut, krople) – ×4 w ramce")
    grid(f"icon_sacrifice_{part}_reduced", SYS[k + "Reduced"], "rooms", 4, "Zaplecze",
         f"GRIDS.{k}Reduced: krew ograniczona (opatrunek bone/bone-shade)")
    grid(f"icon_sacrifice_{part}_mini", SYS[k + "Mini"], "rooms", 2, "Zaplecze",
         f"GRIDS.{k}Mini (8×8): PenaltyBadge w HUD, bez krwi (oba tryby)")
grid("sacrifice_splash", SYS["sacrificeSplash"], "rooms", 2, "Zaplecze",
     "GRIDS.sacrificeSplash (32×20): rozbryzg na oddanej karcie – tylko krew pełna (w reduced ukryty)")

# ---------------------------------------------------------------- Lada (PNG systemu 1:1)
copy("counter_desk", "Counter/counter.png", "counter", 3, "Lada", "lada 178×42 ×3 = 534×126")
copy("counter_hands", "Counter/hands.png", "counter", 3, "Lada", "dłonie demona na blacie")
copy("counter_arrow", "Counter/arrow.png", "counter", 3, "Lada", "wskaźnik nad wybranym towarem")
for item, what in (("bloodlet", "Upust (discount)"), ("fury", "Szał (frenzy) – też ikona chipu"),
                   ("tribute", "Danina (M9)"), ("ransom", "Okup"), ("grace", "Łaska – też ikona chipu"),
                   ("seal", "Pieczęć (M9)"), ("shackles", "Zerwanie Kajdan (M9)"), ("lastchance", "Ostatnia Szansa (M9)")):
    copy(f"counter_item_{item}", f"Counter/item-{item}.png", "counter", 5, "Lada", f"towar ×5: {what}")
for st in ("centre", "left", "right", "pleased"):
    copy(f"demon_counter_{st}", f"Characters/demon-counter-{st}.png", "characters", 3, "Postacie",
         f"demon za Ladą wariant B (D73), 74×80 ×3 = 222×240; źródło siatki art/src/demon_counter_{st}.json",
         status="ok")

# ---------------------------------------------------------------- Zaplecze: tła i mapa (PNG systemu 1:1)
for room in ("counter", "chapel", "choir", "alembic", "hooks"):
    copy(f"bg_{room}", f"Backroom/bg-{room}.png", "backgrounds", 3, "Zaplecze",
         "tło 472×320 ×3 = 1416×960 w polu gry" + (" (room_stub M4)" if room in ("choir", "alembic", "hooks") else ""))
copy("map_floor", "Backroom/map-floor.png", "backroom", 1, "Zaplecze",
     "posadzka mapy 1416×960 – plik systemu jest już w skali ekranu (×1)")
for n in range(6):
    copy(f"map_choir_{n}", f"Backroom/map-choir-{n}.png", "backroom", 3, "Zaplecze", f"Chór: ławy z {n} śpiewającymi (stan)")
for n in range(3):
    copy(f"map_hooks_{n}", f"Backroom/map-hooks-{n}.png", "backroom", 3, "Zaplecze", f"Haki z {n} Trofeami (stan)")
copy("map_alembic", "Backroom/map-alembic-0.png", "backroom", 3, "Zaplecze", "Alembik – klatka 0 (praca: animacja Animatora)")
copy("map_furnace", "Backroom/map-furnace-0.png", "backroom", 3, "Zaplecze", "Piec – klatka 0 (ogień: animacja Animatora)")
copy("map_tray", "Backroom/map-tray.png", "backroom", 3, "Zaplecze", "Taca Trofeów")
copy("map_scrapyard", "Backroom/map-scrapyard.png", "backroom", 3, "Zaplecze", "Złomowisko niezbudowane (zarys, BUILD)")
copy("map_workshop", "Backroom/map-workshop.png", "backroom", 3, "Zaplecze", "Warsztat zamknięty (kłódka)")
copy("map_chapel", "Backroom/map-chapel.png", "backroom", 3, "Zaplecze", "Kaplica zamknięta (kłódka)")
copy("map_chapel_open", "Backroom/map-chapel-open-0.png", "backroom", 3, "Zaplecze",
     "Kaplica otwarta – klatka 0 (świece: animacja Animatora)")
copy("map_door", "Backroom/door.png", "backroom", 3, "Zaplecze", "drzwi na ścianie (Próg – M6)")


# ---------------------------------------------------------------- własne: Złomowisko zbudowane, Warsztat otwarty
def _edge(g, x, y, side):
    dx, dy = side
    nx, ny = x + dx, y + dy
    return not (0 <= nx < 48 and 0 <= ny < 48) or g[ny][nx] in ".V"


def scrapyard_built() -> list:
    """Z zarysu systemu: hałda złomu w rdzy (bone-shade/flesh/flesh-dark/scab), dźwig i hak w żelazie
    (ash-light/panel/void-2), zębatka; światło z lewej-góry – lewa i górna krawędź jaśniejsza, prawa ciemniejsza."""
    src = png_rows(DS / "Backroom/map-scrapyard.png")
    g = [list(r) for r in src]
    for y in range(36):
        for x in range(48):
            if src[y][x] not in "Wv":
                continue
            lit = _edge(src, x, y, (-1, 0)) or _edge(src, x, y, (0, -1))
            dark = _edge(src, x, y, (1, 0))
            if x < 27 and y >= 26:                          # hałda złomu (rdza)
                g[y][x] = "b" if lit and y < 30 else "F" if lit else "D" if dark else "f"
            else:                                           # dźwig, hak, zębatka, belka
                g[y][x] = "a" if lit else "v" if dark else "A"
    # odłamki na hałdzie: śruby i blacha, rdzawe plamy
    for (x, y, c) in ((9, 31, "a"), (10, 31, "a"), (10, 32, "A"), (17, 31, "a"), (18, 31, "A"), (6, 33, "a"),
                      (21, 33, "D"), (14, 33, "a"), (15, 33, "a"), (15, 34, "A"), (19, 29, "a"), (12, 29, "D")):
        if src[y][x] in "Wv":
            g[y][x] = c
    for y in range(17, 21):                                 # lina z haka dźwigu
        if g[y][44] == ".":
            g[y][44] = "V"
    return ["".join(r) for r in g]


def workshop_open() -> list:
    """Z Warsztatu zamkniętego: kłódka zdjęta, drzwiczki szafki otwarte na lewo, wnętrze void z narzędziami
    (młotek, piła, obcęgi, fartuch scab), blat z drewna (flesh/flesh-dark); bez wnętrza/ekranu (D14b)."""
    g = [list(r) for r in png_rows(DS / "Backroom/map-workshop.png")]
    for y in range(15, 24):                                 # otwarte wnętrze szafki
        for x in range(17, 44):
            g[y][x] = "V"
    for y in range(14, 25):                                 # skrzydło drzwiczek otwarte w lewo (lewa krawędź jasna)
        g[y][15] = "V"
        g[y][16] = "a"
    tools = [
        # młotek: głowica ash-light/panel, trzonek drewno
        (19, 16, "a"), (20, 16, "a"), (21, 16, "a"), (19, 17, "A"), (20, 17, "A"), (21, 17, "A"),
        (20, 18, "F"), (20, 19, "f"), (20, 20, "f"), (20, 21, "f"),
        # piła: ostrze bone/bone-shade, rączka drewno
        (24, 16, "f"), (25, 16, "f"), (24, 17, "f"), (26, 17, "B"), (27, 17, "B"), (28, 17, "b"), (29, 17, "b"),
        (30, 17, "b"), (26, 18, "b"), (27, 18, "b"), (28, 18, "b"), (29, 18, "A"), (30, 18, "A"), (31, 17, "b"),
        # obcęgi
        (34, 16, "a"), (36, 16, "a"), (34, 17, "a"), (36, 17, "a"), (35, 18, "a"), (34, 19, "A"), (36, 19, "A"),
        (34, 20, "A"), (36, 20, "A"), (34, 21, "A"), (36, 21, "A"),
        # fartuch na haku
        (40, 15, "a"), (39, 16, "F"), (40, 16, "f"), (41, 16, "D"), (39, 17, "F"), (40, 17, "f"), (41, 17, "D"),
        (39, 18, "F"), (40, 18, "f"), (41, 18, "D"), (39, 19, "F"), (40, 19, "f"), (41, 19, "D"),
        (39, 20, "f"), (41, 20, "D"),
        # półka w szafce
        *[(x, 22, "F") for x in range(17, 44)], *[(x, 23, "f") for x in range(17, 44)],
    ]
    for (x, y, c) in tools:
        g[y][x] = c
    for x in range(19, 42):                                 # blat warsztatu z drewna
        if g[30][x] == "v":
            g[30][x] = "F"
        if g[31][x] == "v":
            g[31][x] = "f"
    for (x, y) in ((1, 18), (2, 18), (3, 18), (4, 18), (5, 18)):  # blik na kowadle
        if g[y][x] == "A":
            g[y][x] = "a"
    return ["".join(r) for r in g]


grid("map_scrapyard_built", scrapyard_built(), "backroom", 3, "Zaplecze",
     "WŁASNE (DO NARYSOWANIA): Złomowisko zbudowane – hałda w rdzy, dźwig w żelazie; klatka 0 dla scrapyard_work")
grid("map_workshop_open", workshop_open(), "backroom", 3, "Zaplecze",
     "WŁASNE (DO NARYSOWANIA, D14b): Warsztat otwarty – kłódka zdjęta, szafka z narzędziami, blat z drewna")

# ---------------------------------------------------------------- aliasy (ikony chipów i okna Klucza)
ALIASES = [
    ("icon_chip_frenzy", "counter_item_fury", "EffectChip Szał (FURY): towar Lady ×2"),
    ("icon_chip_grace", "counter_item_grace", "EffectChip Łaska (GRACE): towar Lady ×2"),
    ("icon_chip_workshop", "icon_room_workshop", "EffectChip stały −15% SAND po otwarciu Warsztatu (D14b)"),
    ("icon_key_opt_workshop", "icon_room_workshop", "KeyChoicePopup: OPEN · WORKSHOP (D1), ×2"),
    ("icon_key_opt_chapel", "icon_room_chapel", "KeyChoicePopup: OPEN · CHAPEL (D1), ×2"),
    ("icon_key_opt_slot", "icon_slot", "KeyChoicePopup: +1 SLOT (D1), ×2"),
    ("icon_key_opt_year", "icon_years", "KeyChoicePopup: +1 YEAR (D1, M9), ×3"),
    ("icon_part_scrap", "icon_scrap", "PartDef scrap – ta sama ikona co zasób Złomu (D14c)"),
]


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
    srcs = []
    for sid, (rows, folder, note) in GRID_OUT.items():
        w = len(rows[0])
        assert all(len(r) == w for r in rows), sid
        used = sorted({c for r in rows for c in r} - {"."})
        legend = {".": None}
        legend.update({c: LETTERS[c] for c in used})
        src = {"id": sid, "out": f"assets/sprites/{folder}/{sid}.png", "note": note + " (M4, placeholder)",
               "legend": legend, "frames": [rows]}
        p = ROOT / f"art/src/{sid}.json"
        p.write_text(json.dumps(src, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
        srcs.append(p)
    for p in srcs:
        r = subprocess.run([sys.executable, str(ROOT / "tools/art/grid_to_png.py"), str(p), "--preview", "8"],
                           capture_output=True, text=True)
        if r.returncode:
            print(p.name, r.stdout, r.stderr, file=sys.stderr)
            return 1
    for sid, (src, folder) in COPY_OUT.items():
        dst = ROOT / f"assets/sprites/{folder}/{sid}.png"
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(src, dst)
    for sid, of, note in ALIASES:
        alias(sid, of, note)
    write_manifest()
    print(f"M4: {len(srcs)} z siatek, {len(COPY_OUT)} PNG z systemu, {len(ALIASES)} aliasów")
    return 0


if __name__ == "__main__":
    sys.exit(main())
