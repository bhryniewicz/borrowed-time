"""Generator animacji M2 (Posadzka, Maszyny, Zsyp) → art/anim/<rzecz>/<id>.json.

Uruchom: python3 art/anim/_gen_m2.py, potem python3 tools/art/anim.py build art/anim/<rzecz>/*.json.
Poprawka ruchu = zmiana liczby tutaj i ponowne uruchomienie (źródłem prawdy są potem pliki JSON).

Źródła klatek (D56 – system designu jest źródłem prawdy o wyglądzie):
- Maszyny tier I: `Animations/machines_hd_b/<kod>Hd_strip.png` z systemu (9 klatek 48×48: 0 = spoczynek, 1–8 praca;
  kopia identyczna z blobem v124 w docs/grafika/assets/). Kolory spoza palety jak u Grafika (gen_m2_sprites.py):
  (45,44,54) → wall-seam, (124,66,68) → flesh-dark, cień alfa 150 → void. Klatka 0 = sprite Grafika machine_<id>.
- `_reduced` Maszyn: plama na płycie (wiersze 39–40, r/D) → ash-light (jak machine_<id>_reduced Grafika) +
  każdy piksel `blood` poza płytą → najczęstszy sąsiad bez krwi (ślady na szkle, kropka na ofierze).
- idle_pulse: machine_<id>_outline (50×50) / pusta klatka.
- Ofiary: art/src/victim_<w>.json (24×36, ×3) – idle (oddech 1 px), walk (krok), fall (ręce w górze, nogi w rozkroku).
- gore_splash: art/src/gore_splash.json (12×10) – klatka 0 = sprite Grafika; _reduced = puste klatki (brak rozbryzgu).
- cellar_chute_legs: art/src/cellar_chute_legs.json (52×50) – nogi drgają.
"""
from __future__ import annotations

import json
from collections import Counter
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
DS = ROOT / "docs/grafika/assets/Animations/machines_hd_b"

LETTERS = {"V": "void", "v": "void-2", "A": "panel", "w": "wall-seam", "p": "pause-stripe", "a": "ash-light",
           "B": "bone", "b": "bone-shade", "F": "flesh", "f": "flesh-dark", "R": "alarm", "r": "blood",
           "D": "scab", "G": "grace", "g": "grace-dark", "K": "ink"}
_TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "docs/grafika/tokens.json").read_text())["color"]["tokens"]}
RGB = {tuple(int(_TOK[n][i:i + 2], 16) for i in (1, 3, 5)): c for c, n in LETTERS.items() if _TOK[n].startswith("#")}
FIX = {(45, 44, 54): "w", (124, 66, 68): "f"}  # rozjazd taśm systemu z paletą (zgłoszony w KOLEJKA)
# litery Grafika (art/palette.json) → litery animatora (tools/art/anim.py)
G2A = {"W": "w", "P": "p"}


def src_grid(sid: str) -> list:
    rows = json.loads((ROOT / f"art/src/{sid}.json").read_text(encoding="utf-8"))["frames"][0]
    return ["".join(G2A.get(c, c) for c in r) for r in rows]


def strip_frames(code: str, size: int = 48) -> list:
    im = Image.open(DS / f"{code}_strip.png").convert("RGBA")
    out = []
    for n in range(im.width // size):
        rows = []
        for y in range(size):
            r = ""
            for x in range(n * size, n * size + size):
                p = im.getpixel((x, y))
                r += "." if p[3] == 0 else "V" if p[3] < 255 else (RGB.get(p[:3]) or FIX[p[:3]])
            rows.append(r)
        out.append(rows)
    return out


def reduce_blood(rows: list) -> list:
    g = [list(r) for r in rows]
    h, w = len(g), len(g[0])
    for y in (39, 40):  # plama na płycie (jak machine_<id>_reduced)
        for x in range(w):
            if g[y][x] in "rD":
                g[y][x] = "a"
    for y in range(h):
        for x in range(w):
            if rows[y][x] != "r" or y in (39, 40):
                continue
            nb = [rows[y + dy][x + dx] for dy, dx in ((0, -1), (0, 1), (-1, 0), (1, 0), (-1, -1), (-1, 1), (1, -1), (1, 1))
                  if 0 <= y + dy < h and 0 <= x + dx < w]
            nb = [c for c in nb if c not in "rRD.V"] or [c for c in nb if c not in "rRD."] or ["a"]
            g[y][x] = Counter(nb).most_common(1)[0][0]
    return ["".join(r) for r in g]


def write(src: dict) -> None:
    d = HERE / src["character"]
    d.mkdir(parents=True, exist_ok=True)
    head = {k: v for k, v in src.items() if k != "frames"}
    s = json.dumps(head, ensure_ascii=False, indent=2)[:-2]
    fr = ",\n".join("    [\n" + ",\n".join(f'      "{r}"' for r in f) + "\n    ]" for f in src["frames"])
    (d / f"{src['id']}.json").write_text(s + ',\n  "frames": [\n' + fr + "\n  ]\n}\n", encoding="utf-8")


def anim(character, animation, frames, fps, loop, title, note, gore="none", hit=None, split=None, durations=None,
         scale=None):
    src = {"id": f"{character}_{animation}", "character": character, "animation": animation,
           "out": f"assets/anim/{character}/{character}_{animation}.png", "fps": fps, "loop": loop,
           "durations": durations or [1] * len(frames), "hit_frame": hit, "gore": gore, "split": split}
    if scale:
        src["preview_scale"] = scale
    src.update({"title": title, "note": note, "frames": frames})
    write(src)


# ---------------------------------------------------------------- Maszyny tier I
MACHINES = {
    # id: (kod taśmy, fps, hit (indeks taśmy), tytuł, opis ruchu)
    "key_box": ("keyBoxHd", 5, 8, "Skrzynia Kluczy · praca",
                "Ofiara klęczy przy skrzyni i sięga po klucze, błysk przeskakuje z klucza na klucz, lampka grace się "
                "zapala. hit_frame = ostatnia klatka (wynik losu Próby)."),
    "sand_cage": ("sandCageHd", 5, 8, "Klatka z Piaskiem · praca",
                  "Ofiara wali w szybę z rękami w górze, piasek z leja zasypuje ją od dołu. hit_frame = klatka 8 "
                  "(głowa znika pod piaskiem – zgon)."),
    "glass_path": ("glassPathHd", 6, 8, "Szklana Ścieżka · praca",
                   "Ofiara idzie po szkle w głąb ku dzwonkowi, zostawia ślady, dzwonek się kołysze. hit_frame = "
                   "ostatnia klatka (ofiara dochodzi do bramy – wyjście żywej ofiary)."),
}

for mid, (code, fps, hit, title, note) in MACHINES.items():
    ch = f"machine_{mid}"
    frames = strip_frames(code)
    base = src_grid(f"machine_{mid}")
    assert frames[0] == base, f"{mid}: klatka 0 taśmy ≠ sprite Grafika"
    n = len(frames) - 1
    common = ("Klatka 0 = spoczynek (sprite machine_%s, pusta Maszyna, 1 kl.) = stan „Ogranicz ruch”; "
              "1–%d pętla pracy (%d fps, %.2f s), powtarzana przez cały work_time. Zaczep (24, 45), ×2. " % (mid, n, fps, n / fps))
    anim(ch, "work", frames, fps, True, title, common + note, gore="full", hit=hit,
         split={"idle": [0, 0], "work": [1, n]}, scale=3)
    red = [reduce_blood(f) for f in frames]
    assert red[0] == src_grid(f"machine_{mid}_reduced"), f"{mid}: klatka 0 _reduced ≠ sprite Grafika"
    anim(ch, "work_reduced", red, fps, True, title + " (krew ograniczona)",
         common + "Wariant bez krwi: płyta bez plamy, ślady krwi zastąpione kolorem tła; ten sam ruch, czasy i hit_frame.",
         gore="reduced", hit=hit, split={"idle_reduced": [0, 0], "work_reduced": [1, n]}, scale=3)
    outline = src_grid(f"machine_{mid}_outline")
    empty = ["." * len(outline[0]) for _ in outline]
    anim(ch, "idle_pulse", [outline, empty], 1, True, "Obrys · puls",
         "Nakładka 50×50 (przesunięcie −1,−1 względem Maszyny, osobny AnimatedSprite2D nad nią): obrys bone / brak, "
         "2 kl. · 1 fps. Wolna Maszyna przy zaznaczonej ofierze i po 15 s bezczynności. Ogranicz ruch = klatka 0 (obrys stały).",
         scale=3)


# ---------------------------------------------------------------- Ofiary
def shift_rows(rows: list, y0: int, y1: int, dy: int) -> list:
    """Przesuwa wiersze [y0, y1) o dy (w górę < 0); zwolnione wiersze przezroczyste."""
    g = [list(r) for r in rows]
    w = len(rows[0])
    for y in range(y0, y1):
        g[y] = ["."] * w
    for y in range(y0, y1):
        ny = y + dy
        if 0 <= ny < len(rows):
            g[ny] = list(rows[y])
    return ["".join(r) for r in g]


def legs_row(rows: list) -> int:
    for y in range(20, len(rows)):
        if rows[y][11] == "V" and rows[y][12] == "V" and rows[y][10] != ".":
            return y
    raise ValueError("brak nóg")


def feet_row(rows: list) -> int:
    return max(y for y, r in enumerate(rows) if r.strip("."))


def breathe(rows: list) -> list:
    """Oddech 1 px: głowa i bark w dół o 1, tułów krótszy o wiersz w talii, nogi stoją."""
    ly = legs_row(rows)
    waist = ly - 3
    g = rows[:]
    top = min(y for y, r in enumerate(rows) if r.strip("."))
    for y in range(waist, top, -1):
        g[y] = rows[y - 1]
    g[top] = "." * len(rows[0])
    return g


def step(rows: list) -> list:
    """Krok (front): tułów i głowa 1 px w górę, lewa noga uniesiona (krótsza o 1), prawa wyprostowana."""
    ly = legs_row(rows)
    fy = feet_row(rows)
    w = len(rows[0])
    g = [list(r) for r in shift_rows(rows, 0, ly, -1)]
    # prawa noga (x ≥ 12): wiersz ly−1 = kopia pierwszego wiersza nogi (noga dłuższa, stopa na ziemi)
    for x in range(12, w):
        g[ly - 1][x] = rows[ly][x] if rows[ly][x] != "." else g[ly - 1][x]
    # lewa noga (x < 12): w górę o 1 – stopa nad ziemią
    for y in range(ly, fy + 1):
        for x in range(0, 12):
            g[y - 1][x] = rows[y][x] if (y < fy + 1) else "."
    for x in range(0, 12):
        g[fy][x] = "."
    return ["".join(r) for r in g]


def arms_up(rows: list) -> list:
    """Ręce w górze (spadanie): ramię 1 px flesh z obrysem void po obu stronach głowy."""
    g = [list(r) for r in rows]
    sh = legs_row(rows) - 12  # bark (pierwszy wiersz tułowia)
    torso = rows[sh + 1]
    x0 = torso.index("V")
    x1 = torso.rindex("V")
    top = min(y for y, r in enumerate(rows) if r.strip("."))
    for x, ox in ((x0 - 1, x0 - 2), (x1 + 1, x1 + 2)):
        for y in range(top + 1, sh + 2):
            g[y][x] = "F" if y > top + 1 else "f"
            g[y][ox] = "V"
            inner = x + 1 if x < x0 else x - 1
            if g[y][inner] == ".":
                g[y][inner] = "V"
        g[top][x] = "V"
    return ["".join(r) for r in g]


def spread(rows: list) -> list:
    """Nogi w rozkroku: od wiersza nóg lewa połowa −1 px, prawa +1 px."""
    ly = legs_row(rows)
    w = len(rows[0])
    g = [list(r) for r in rows]
    for y in range(ly, len(rows)):
        row = ["."] * w
        for x in range(w):
            c = rows[y][x]
            if c == ".":
                continue
            nx = x - 1 if x < 12 else x + 1
            if 0 <= nx < w:
                row[nx] = c
        g[y] = row
    return ["".join(r) for r in g]


WNAME = {"light": "Lekki", "medium": "Średni", "heavy": "Ciężki", "innocent": "Niewinny"}
for wgt in ("light", "medium", "heavy", "innocent"):
    ch = f"victim_{wgt}"
    wn = WNAME[wgt]
    base = src_grid(ch)
    anim(ch, "idle", [base, breathe(base)], 2, True, wn + " · spoczynek",
         "Stoi przy pierścieniu: klatka 0 = sprite %s, klatka 1 oddech (głowa i barki 1 px w dół, stopy stoją). "
         "2 kl. · 2 fps. Ogranicz ruch = klatka 0." % ch, scale=4)
    anim(ch, "walk", [base, step(base)], 4, True, wn + " · chód",
         "Pierścień → Maszyna (place_walk_s): klatka 1 = tułów 1 px w górę, lewa stopa uniesiona. Przesunięcie po "
         "posadzce robi scena całymi pikselami. 2 kl. · 4 fps. Ogranicz ruch = klatka 0.", scale=4)
    up = arms_up(base)
    anim(ch, "fall", [base, up, spread(up)], 8, False, wn + " · spadanie",
         "Zsyp → pierścień: 0 zsunięcie (sprite), 1 ręce w górze, 2 ręce w górze i rozkrok – ostatnia klatka trwa do "
         "lądowania (scena przełącza na idle). 3 kl. · 8 fps, bez pętli. Ogranicz ruch = klatka końcowa.", scale=4)

glow = [src_grid("victim_innocent_glow_1"), src_grid("victim_innocent_glow_2")]
anim("victim_innocent", "glow", glow, 2, True, "Niewinny · poświata",
     "Ofiara z poświatą 36×52 (sprite'y victim_innocent_glow_1/2; zamiast 24×36, przesunięcie −6,−8, stopy w tym samym pikselu): "
     "2 kl. · 2 fps. Ogranicz ruch = klatka 0.",
     scale=4)

# ---------------------------------------------------------------- Rozbryzg
sp0 = src_grid("gore_splash")
sp1 = [
    "r....r.....r",
    "..r.....r...",
    ".r..r..r..r.",
    "....rRRr....",
    "r..rR.RRr..r",
    "...rRRR.r...",
    ".r..rRr...r.",
    "....r.r.....",
    "r.........r.",
    "...r....r...",
]
sp2 = [
    "D..........D",
    "............",
    "..D......D..",
    ".....r......",
    "D...r..D...D",
    "......r.....",
    "..D.....D...",
    "............",
    "D..........D",
    "....D...D...",
]
anim("gore_splash", "splash", [sp0, sp1, sp2], 12, False, "Rozbryzg",
     "Przy hit_frame Maszyny Wyroku (12×10, ×3, nad ofiarą): 0 wybuch (sprite gore_splash) = hit_frame, 1 krople "
     "rozlatują się, 2 ostatnie krople scab gasną; potem węzeł znika. 3 kl. · 12 fps, bez pętli. Plama na podłodze "
     "to BloodStain, nie ta taśma.", gore="full", hit=0, scale=6)
empty = ["." * 12 for _ in range(10)]
anim("gore_splash", "splash_reduced", [empty, empty, empty], 12, False, "Rozbryzg (krew ograniczona)",
     "Krew ograniczona: brak rozbryzgu – puste klatki o tych samych czasach i hit_frame (scena może też nie tworzyć węzła).",
     gore="reduced", hit=0, scale=6)

# ---------------------------------------------------------------- Nogi w rynnie Zsypu
lg0 = src_grid("cellar_chute_legs")
g = [list(r) for r in lg0]
# lewa noga (x 22–24) kopie w dół o 1 px, prawa (x 28–30) podkurcza się o 1 px
for x in range(22, 25):
    col = [lg0[y][x] for y in range(len(lg0))]
    for y in range(len(lg0)):
        g[y][x] = col[y - 1] if y >= 13 else col[y]
    g[12][x] = lg0[12][x]
for x in range(28, 31):
    bottom = max(y for y in range(len(lg0)) if lg0[y][x] != ".")
    g[bottom][x] = "."
lg1 = ["".join(r) for r in g]
anim("cellar_chute_legs", "legs", [lg0, lg1], 2, True, "Zsyp · nogi w rynnie",
     "Nakładka 52×50 na Zsyp przy pełnej posadzce: lewa noga kopie 1 px w dół, prawa podkurcza się. 2 kl. · 2 fps. "
     "Ogranicz ruch = klatka 0.", scale=4)

print("Zapisano źródła M2 w art/anim/")
