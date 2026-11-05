"""Grafiki statyczne M7 (rzadcy, Hakownia i Piec, Trofea, ikony zawodów, Naznaczonego, Tłumu i Sita) + wpisy
w data/assets.json.

Źródło wyglądu (D56): system designu `https://claude.ai/artifact/DESBMqaefapz9UQQwYWv1K` (v148):
- PNG z Characters/ (rzadcy 24×36 + poświata 36×52) i Backroom/ (hak, belka, gwóźdź, piec, Trofea) – kopia 1:1
  z docs/grafika/assets/ do assets/sprites/<grupa>/.
- Rozmiar rzadkich (Q1 M7, D83): jak w makietach systemu (ScreenCellar / ScreenHooks / ScreenChoir v3) – w grze
  stoi sprite z poświatą `victim-<typ>-glow-1/2` 36×52 **×2** (72×104) zamiast zwykłego 24×36 ×3; zwykły
  sprite rzadkiego zostaje (miniatury, Próg ×2 jak w makiecie `small`).
- Skale z makiety ScreenHooks: belka ×3 (906×36), hak ×4 (36×68), gwóźdź ×3, piec ×5 (240×240), Trofea ×5 na
  hakach i w karcie tacy, ×4 na tacy mapy / +1 TROPHY (×3).

Własne (DO NARYSOWANIA, 04_assety.md): Trofea specjalne Kowala / Lichwiarza / Hazardzisty / Kapłana (młot,
sakiewka, talia, różaniec), warianty `_reduced` Trofeów z krwią, ikony zawodów 16×16, Naznaczony (klepsydra),
Tłum i Sito (ikony Zsypu). Rysowane z rdzenia, obrys 1 px `void` dokładany automatycznie (4-sąsiedztwo).

Klatki animacji (poświata 2 kl., piec 4 kl., kołysanie Trofeum) składa Animator – tu tylko klatki statyczne.

Użycie: python3 art/backroom/gen_m7_sprites.py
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

GRID_OUT: dict = {}   # id → (rows, folder, note)
COPY_OUT: dict = {}   # id → (źródło PNG, folder)
MANIFEST: list = []   # wpisy data/assets.json
SPECIALS = ("clockmaker", "smith", "usurer", "gambler", "priest")


def entry(sid, file, size, scale, category, source, note=None, status="placeholder"):
    e = {"id": sid, "file": file, "size": list(size), "scale": scale, "frames": 1, "category": category,
         "status": status, "source": source}
    if note:
        e["note"] = note
    MANIFEST.append(e)


def grid(sid, rows, folder, scale, category, note):
    w = len(rows[0])
    assert all(len(r) == w for r in rows), (sid, [len(r) for r in rows])
    GRID_OUT[sid] = (rows, folder, note)
    entry(sid, f"assets/sprites/{folder}/{sid}.png", (w, len(rows)), scale, category, f"art/src/{sid}.json", note)


def copy(sid, rel, folder, scale, category, note=None):
    src = DS / rel
    w, h = Image.open(src).size
    COPY_OUT[sid] = (src, folder)
    entry(sid, f"assets/sprites/{folder}/{sid}.png", (w, h), scale, category, f"docs/grafika/assets/{rel}", note)


def png_rows(path: Path) -> list:
    im = Image.open(path).convert("RGBA")
    return ["".join("." if im.getpixel((x, y))[3] == 0 else RGB2L[im.getpixel((x, y))[:3]]
                    for x in range(im.width)) for y in range(im.height)]


def outline(rows: list) -> list:
    """Obrys 1 px `void` (4-sąsiedztwo) wokół rdzenia – zasada 1."""
    g = [list(r) for r in rows]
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


def canvas(w, h) -> list:
    return [["."] * w for _ in range(h)]


def card(g, x0, y0, w, h, fill, lit, dark, pip=None, edge=True):
    """Karta: wypełnienie, lewa/górna krawędź jaśniejsza, prawa/dolna ciemniejsza (światło z lewej-góry),
    `edge` – obrys `void` własny (karta z przodu nachodzi na tylną)."""
    for y in range(y0, y0 + h):
        for x in range(x0, x0 + w):
            c = fill
            if x == x0 or y == y0:
                c = lit
            if x == x0 + w - 1 or y == y0 + h - 1:
                c = dark
            g[y][x] = c
    if edge:
        for x in range(x0 - 1, x0 + w + 1):
            for y in (y0 - 1, y0 + h):
                if 0 <= y < len(g) and 0 <= x < len(g[0]):
                    g[y][x] = "V"
        for y in range(y0 - 1, y0 + h + 1):
            for x in (x0 - 1, x0 + w):
                if 0 <= y < len(g) and 0 <= x < len(g[0]):
                    g[y][x] = "V"
    if pip:
        cx, cy = x0 + w // 2, y0 + h // 2
        for dx, dy in ((0, -1), (-1, 0), (0, 0), (1, 0), (0, 1)):
            g[cy + dy][cx + dx] = pip


def rows_of(g) -> list:
    return ["".join(r) for r in g]


# ---------------------------------------------------------------- rzadcy (PNG systemu 1:1)
copy_note = {
    "innocent": "Niewinny", "clockmaker": "Szczególny: Zegarmistrz (zegarek)", "smith": "Szczególny: Kowal (młot)",
    "usurer": "Szczególny: Lichwiarz (sakiewka)", "gambler": "Szczególny: Hazardzista (karty)",
    "priest": "Szczególny: Kapłan (krzyżyk)",
}
for sp in SPECIALS:
    copy(f"victim_{sp}", f"Characters/victim-{sp}.png", "victims", 3, "Postacie",
         f"{copy_note[sp]} – zwykły sprite 24×36 (Próg, miniatury ×2); w Piwnicy stoi wersja z poświatą")
for sp in SPECIALS:
    for n in (1, 2):
        copy(f"victim_{sp}_glow_{n}", f"Characters/victim-{sp}-glow-{n}.png", "victims", 2, "Postacie",
             f"{copy_note[sp]} z poświatą `alarm`/`blood` – klatka {n} (36×52 ×2 = 72×104, jak makiety "
             "ScreenCellar/ScreenHooks; puls 2 kl. 2 fps – Animator `rare_glow`)")

# ---------------------------------------------------------------- Hakownia i Piec (PNG systemu 1:1)
copy("hooks_beam", "Backroom/beam.png", "backroom", 3, "Zaplecze", "belka Hakowni 302×12 ×3 = 906×36 (ScreenHooks)")
copy("hooks_hook", "Backroom/hook.png", "backroom", 4, "Zaplecze", "hak 9×17 ×4 = 36×68 (ScreenHooks), Trofeum wisi od wiersza 13")
copy("hooks_nail", "Backroom/nail.png", "backroom", 3, "Zaplecze", "gwóźdź pod niekupionym hakiem ×3")
copy("furnace_cold", "Backroom/furnace-cold.png", "backroom", 5, "Zaplecze", "Piec zimny 48×48 ×5 = 240×240")
for n in range(4):
    copy(f"furnace_burn_{n}", f"Backroom/furnace-burn-{n}.png", "backroom", 5, "Zaplecze",
         f"Piec pali – klatka {n} (taśma `furnace_burn` 4 kl. – Animator)")

# ---------------------------------------------------------------- Trofea systemu + warianty bez krwi
TROPHY_SYS = {
    "tooth": "Ząb (zwykłe Trofeum)", "mask": "Maska (zwykłe Trofeum)", "hair": "Pukiel włosów (zwykłe Trofeum)",
    "clock": "Zegar – specjalne Trofeum Zegarmistrza", "glass": "Klepsydra Naznaczonego (nie wisi, spalenie +2 lata)",
}
# krew w Trofeach → wariant ograniczony (F4): krople/plamy na kolor materiału albo obrys
REDUCE = {
    "tooth": {"r": "F"},           # korzenie bez krwi – rdzeń zęba
    "mask": {"r": "b"},            # kropla pod brodą → cień maski
    "hair": {"r": "f", "D": "f"},  # wstążka z krwi → sznurek z płótna
    "clock": {"r": "V"},           # kapka pod kopertą → obrys
}
for k, what in TROPHY_SYS.items():
    copy(f"trophy_{k}", f"Backroom/trophy-{k}.png", "trophies", 5, "Zaplecze",
         f"{what}; ×5 na haku i w karcie tacy, ×3–×4 na mapie i w +1 TROPHY")
    if k in REDUCE:
        rows = png_rows(DS / f"Backroom/trophy-{k}.png")
        red = ["".join(REDUCE[k].get(c, c) for c in r) for r in rows]
        grid(f"trophy_{k}_reduced", red, "trophies", 5, "Zaplecze",
             f"{what} – krew ograniczona (bez kropli `blood`/`scab`), ten sam kształt")

# ---------------------------------------------------------------- Trofea specjalne – własne
HAMMER = outline([
    "...........",
    ".aaaaaa....",
    ".aAAAAAv...",
    ".vvvFfvv...",
    "....Ff.....",
    "....Ff.....",
    "....Ff.....",
    "....Ff.....",
    "....Ff.....",
    "....fD.....",
    "...........",
])
PURSE = outline([
    "...........",
    "...D...D...",
    "....DDD....",
    "....fFf....",
    "...FFFFf...",
    "..FbFFFff..",
    ".FbFFFFFff.",
    ".FFFbBFFff.",
    ".FFFFFFFff.",
    ".fFFFFFfff.",
    "..fffffff..",
    "...........",
])
_g = canvas(11, 13)
card(_g, 4, 1, 5, 8, "b", "B", "F", edge=False)
card(_g, 2, 3, 5, 8, "B", "B", "b", pip="r")
DECK = outline(rows_of(_g))
ROSARY = outline([
    "...........",
    ".b.......b.",
    ".B.......B.",
    ".b.......b.",
    "..B.....B..",
    "..b.....b..",
    "...B...B...",
    "....bBb....",
    ".....b.....",
    ".....F.....",
    "...FFFFf...",
    ".....f.....",
    ".....f.....",
    ".....D.....",
    "...........",
])
for k, rows, what in (("hammer", HAMMER, "Młot – specjalne Trofeum Kowala (spalenie: Złom)"),
                      ("purse", PURSE, "Sakiewka – specjalne Trofeum Lichwiarza (spalenie: Krew)"),
                      ("deck", DECK, "Talia – specjalne Trofeum Hazardzisty (spalenie: darmowa Koperta)"),
                      ("rosary", ROSARY, "Różaniec – specjalne Trofeum Kapłana (spalenie: pomocnik z Chóru)")):
    grid(f"trophy_{k}", rows, "trophies", 5, "Zaplecze",
         f"{what}; bez krwi – bez wariantu _reduced; ×5 jak Trofea systemu")

# ---------------------------------------------------------------- ikony zawodów Szczególnych 16×16 ×2
ICON_CLOCK = outline([
    "................",
    ".......aA.......",
    "......aVVA......",
    "......aAAA......",
    ".......aA.......",
    ".....FFFFff.....",
    "....FBBBBBbf....",
    "...FBBBVBBBbf...",
    "...FBBBVBBBbf...",
    "...FBBBVVVBbf...",
    "...FBBBBBBBbf...",
    "...fBBBBBBbbf...",
    "....fbbbbbbf....",
    ".....ffffff.....",
    "................",
    "................",
])
ICON_SMITH = outline([
    "................",
    "................",
    "...aaaaaaaaa....",
    "...aAAAAAAAv....",
    "...AAAAAAAAv....",
    "...vvvvFfvvv....",
    ".......Ff.......",
    ".......Ff.......",
    ".......Ff.......",
    ".......Ff.......",
    ".......Ff.......",
    ".......Ff.......",
    ".......fD.......",
    "................",
    "................",
    "................",
])
ICON_USURER = outline([
    "................",
    "................",
    ".....D....D.....",
    "......DDDD......",
    "......fFFf......",
    ".....FFFFFf.....",
    "....FbFFFFff....",
    "...FbFFFFFFff...",
    "...FFFFbBFFff...",
    "...FFFFbbFFff...",
    "...FFFFFFFFff...",
    "...fFFFFFFfff...",
    "....ffffffff....",
    "................",
    "................",
    "................",
])
_g = canvas(16, 16)
card(_g, 8, 1, 6, 10, "b", "B", "F", edge=False)
card(_g, 3, 4, 7, 10, "B", "B", "b", pip="r")
ICON_GAMBLER = outline(rows_of(_g))
ICON_PRIEST = outline([
    "................",
    "................",
    ".......FF.......",
    ".......Ff.......",
    ".......Ff.......",
    "....FFFFfffD....",
    "....fffffffD....",
    ".......Ff.......",
    ".......Ff.......",
    ".......Ff.......",
    ".......Ff.......",
    ".......Ff.......",
    ".......fD.......",
    "................",
    "................",
    "................",
])
for sp, rows, what in (("clockmaker", ICON_CLOCK, "zegarek"), ("smith", ICON_SMITH, "młot"),
                       ("usurer", ICON_USURER, "sakiewka"), ("gambler", ICON_GAMBLER, "karty"),
                       ("priest", ICON_PRIEST, "krzyżyk")):
    grid(f"icon_special_{sp}", rows, "ui", 2, "Postacie",
         f"znak zawodu Szczególnego ({what}) – plakietka pod ofiarą, karta Trofeum, miejsce Szczególnego w Chórze; "
         "16×16 ×2 jak ikony grzechów")

# ---------------------------------------------------------------- Naznaczony, Tłum, Sito 16×16
ICON_MARKED = outline([
    "................",
    "..FFFFFFFFFFFf..",
    "..fffffffffffD..",
    "...bRRRRRRRRb...",
    "...bRRRRRRRRb...",
    "....bRRRRRRb....",
    ".....bRRRRb.....",
    "......bRRb......",
    "......bvRb......",
    ".....bvvRvb.....",
    "....bvvvRvvb....",
    "...bvvvRRRvvb...",
    "...bRRRRRRRRb...",
    "..FFFFFFFFFFFf..",
    "..fffffffffffD..",
    "................",
])


def crowd() -> list:
    """Trzy postacie: dwie z tyłu w workach (`flesh-dark`/`scab`), przednia w łachmanach (`bone`/`bone-shade`),
    oddzielona obrysem `void`."""
    return outline([
        "................",
        "................",
        "......BBBb......",
        ".ff..BBBBbb..ff.",
        ".ffD..BBbb..ffD.",
        "..D....Bb....D..",
        "ffffVBBBBbbVffff",
        "fffDVBBbbbFVfffD",
        "fffDVBbbbbFVfffD",
        "fffDVBbbbbFVfffD",
        "fffDVBbbbbFVfffD",
        "fffDVBbbbbFVfffD",
        "fffDVBbbbbFVfffD",
        "DDDDVFFFFFFVDDDD",
        "................",
        "................",
    ])


def sieve() -> list:
    g = canvas(16, 16)
    cx, cy = 7, 8
    for y in range(16):
        for x in range(16):
            d = ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5
            if 5.0 <= d < 6.4:
                g[y][x] = "a" if (x - cx) + (y - cy) < 0 else "A" if (x - cx) + (y - cy) < 4 else "v"
            elif d < 5.0:
                g[y][x] = "A" if (x % 2 == 0 or y % 2 == 0) else "V"
    for x in range(13, 16):  # rączka z drewna
        g[cy][x] = "F"
        g[cy + 1][x] = "f"
    return outline(rows_of(g))


grid("icon_marked", ICON_MARKED, "ui", 2, "Zasoby",
     "Naznaczony – klepsydra przy wycenie ofiary (niesie lata); 16×16 ×2, piasek `alarm` jak ikona Lat")
grid("icon_crowd", crowd(), "ui", 2, "Zasoby", "Tłum (ulepszenie Zsypu, poziom = pierścień) – tooltip Zsypu, 16×16 ×2")
grid("icon_sieve", sieve(), "ui", 2, "Zasoby", "Sito (ulepszenie Zsypu, Dusze) – tooltip Zsypu, 16×16 ×2")


def write_manifest() -> None:
    p = ROOT / "data/assets.json"
    data = json.loads(p.read_text(encoding="utf-8"))
    by_id = {e["id"]: i for i, e in enumerate(data["assets"])}
    for n in (1, 2):  # Niewinny z poświatą (M2, siatka art/src) – ta sama skala ×2 co Szczególni (Q1 M7)
        e = data["assets"][by_id[f"victim_innocent_glow_{n}"]]
        e["scale"] = 2
        e["note"] = (f"Niewinny z poświatą – klatka {n} (36×52 ×2 = 72×104 jak makiety ScreenCellar/ScreenHooks, "
                     "Q1 M7); puls 2 kl. 2 fps – Animator `victim_innocent_glow`")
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
        used = sorted({c for r in rows for c in r} - {"."})
        legend = {".": None}
        legend.update({c: LETTERS[c] for c in used})
        src = {"id": sid, "out": f"assets/sprites/{folder}/{sid}.png", "note": note + " (M7, placeholder)",
               "legend": legend, "frames": [rows]}
        p = ROOT / f"art/src/{sid}.json"
        p.write_text(json.dumps(src, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
        srcs.append(p)
    for p in srcs:
        (ROOT / json.loads(p.read_text())["out"]).parent.mkdir(parents=True, exist_ok=True)
        r = subprocess.run([sys.executable, str(ROOT / "tools/art/grid_to_png.py"), str(p), "--preview", "8"],
                           capture_output=True, text=True)
        if r.returncode:
            print(p.name, r.stdout, r.stderr, file=sys.stderr)
            return 1
    for sid, (src, folder) in COPY_OUT.items():
        dst = ROOT / f"assets/sprites/{folder}/{sid}.png"
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(src, dst)
    write_manifest()
    print(f"M7: {len(srcs)} z siatek, {len(COPY_OUT)} PNG z systemu")
    return 0


if __name__ == "__main__":
    sys.exit(main())
