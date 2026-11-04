"""Generator animacji M5 (Schematy i 12 Maszyn) → art/anim/<rzecz>/<id>.json.

Uruchom: python3 art/anim/_gen_m5.py, potem python3 tools/art/anim.py build art/anim/<rzecz>/*.json.
Poprawka ruchu = zmiana liczby tutaj i ponowne uruchomienie (źródłem prawdy są potem pliki JSON).

Źródła klatek (D56 – system designu jest źródłem prawdy o wyglądzie):
- 9 Maszyn serii B (tier II/III + Klatka Wstydu itd.): `Animations/machines_hd_b/<kod>Hd_strip.png` (kopia w
  docs/grafika/assets/, w palecie 17 tokenów). Klatka 0 = sprite Grafika machine_<id> (sprawdzane assertem).
- `work_reduced`: algorytm Grafika z art/machines/gen_m5_sprites.py `reduced()` (plama na płycie → ash-light, świeża
  krew → kolor sąsiadów) powtarzany do zniknięcia `blood`/`alarm`; klatka 0 = machine_<id>_reduced (assert).
  Słój Krwi: płyn w słoju i rurka zostają (ruch = poziom rośnie), ale w kolorach nie-krwi (flesh-dark / flesh / panel).
- idle_pulse: machine_<id>_outline (50×50) / pusta klatka.
- schematics: kleks tuszu (ostatnia klatka = schem_ink_blot), opadająca pieczęć (ostatnia = schem_seal).
- machine_blood_jar backfire: błysk odbicia Słoja (3 kl.) na pełnym słoju.
"""
from __future__ import annotations

import json
import math
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
DS = ROOT / "docs/grafika/assets/Animations/machines_hd_b"

# Pomocnicze jak w _gen_m2.py (kopia – import _gen_m2 przegenerowałby źródła M2).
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



# ---------------------------------------------------------------- Maszyny serii B (M5)
MACHINES = {
    # art_id: (kod taśmy, fps, tytuł, opis ruchu)
    "iron_maiden": ("ironMaidenHd", 6, "Żelazna Panna · praca",
                    "Drzwi z ofiarą powoli się domykają, po zamknięciu spod drzwi wycieka krew."),
    "acid_vat": ("acidVatHd", 6, "Kwasowa Kadź · praca",
                 "Klatka z ofiarą opada w kwas (grace) i wraca, ofiara szarpie się, kwas bulgocze."),
    "rack": ("rackHd", 6, "Wielki Kołowrót · praca", "Koło się obraca, ręce i nogi naciągają się o piksel."),
    "needle_chair": ("needleChairHd", 8, "Krzesło Igieł · praca",
                     "Ofiara drży w pasach, błysk po igłach, zielona kropla z kroplówki do ramienia."),
    "gibbet": ("gibbetHd", 7, "Klatka Wstydu · praca", "Klatka się buja, ofiara szarpie pręty, krew kapie do kałuży."),
    "breath_chamber": ("breathChamberHd", 6, "Komora Oddechu · praca",
                       "Zielony gaz się kłębi, ofiara łapie się za gardło, wskazówka manometru rośnie."),
    "clock_collar": ("clockCollarHd", 4, "Obroża z Zegarem · praca", "Wskazówka obiega tarczę, ofiara szarpie obrożę."),
    "blood_jar": ("bloodJarHd", 5, "Słój Krwi · praca", "Krew płynie rurką z ramienia, poziom w słoju rośnie ku kluczowi."),
    "tesla_coil": ("teslaCoilHd", 8, "Cewka Losu · praca", "Zielone łuki między wieżami, przy trafieniu ofiara się wygina."),
}

N8 = ((0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (-1, -1), (1, -1), (-1, 1))


def reduce_machine(rows: list) -> list:
    """Jak reduced() Grafika (gen_m5_sprites.py), ale wypełnianie sąsiadami powtarzane do zniknięcia r/R."""
    g = [list(r) for r in rows]
    h, w = len(g), len(g[0])
    for y in (38, 39, 40):
        for x in range(w):
            if g[y][x] in "rD" and 2 < x < w - 3:
                around = [g[y + dy][x + dx] for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)) if 0 <= y + dy < h]
                if y >= 39 or sum(c in "avrD" for c in around) >= 3:
                    g[y][x] = "a"
    for _ in range(40):
        todo = [(x, y) for y in range(h) for x in range(w) if g[y][x] in "rR"]
        if not todo:
            break
        for x, y in todo:
            cnt: dict = {}
            for dy, dx in N8:
                if 0 <= y + dy < h and 0 <= x + dx < w:
                    c = g[y + dy][x + dx]
                    if c not in "rR.":
                        cnt[c] = cnt.get(c, 0) + 1
            if cnt:
                g[y][x] = max(sorted(cnt), key=lambda c: cnt[c])
    return ["".join(r) for r in g]


JAR = (15, 41, 3, 33)  # x0, x1, y0, y1 – słój i rurka (Słój Krwi, klatki pracy)
JAR_LIQ = {"r": "f", "R": "F", "D": "A"}


def reduce_jar(rows: list) -> list:
    """Słój Krwi: płyn i rurka w kolorach nie-krwi (ten sam poziom = ten sam ruch), reszta jak reduce_machine."""
    x0, x1, y0, y1 = JAR
    g = [list(r) for r in rows]
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if g[y][x] in JAR_LIQ:
                g[y][x] = JAR_LIQ[g[y][x]]
    return reduce_machine(["".join(r) for r in g])


WORK = {}
WORK_RED = {}
for mid, (code, fps, title, note) in MACHINES.items():
    ch = f"machine_{mid}"
    frames = strip_frames(code)
    assert frames[0] == src_grid(ch), f"{mid}: klatka 0 taśmy ≠ sprite Grafika"
    n = len(frames) - 1
    common = ("Klatka 0 = spoczynek (sprite %s, pusta Maszyna, 1 kl.) = stan „Ogranicz ruch”; 1–%d pętla pracy "
              "(%d fps, %.2f s), powtarzana przez cały work_time; hit_frame = %d (ostatnia klatka pętli; w .tres "
              "metadata animacji work = %d). Zaczep (24, 45), ×2. " % (ch, n, fps, n / fps, n, n - 1))
    anim(ch, "work", frames, fps, True, title, common + note, gore="full", hit=n,
         split={"idle": [0, 0], "work": [1, n]}, scale=3)
    red = [reduce_machine(frames[0])] + [(reduce_jar if mid == "blood_jar" else reduce_machine)(f) for f in frames[1:]]
    assert red[0] == src_grid(f"{ch}_reduced"), f"{mid}: klatka 0 _reduced ≠ sprite Grafika"
    extra = (" Słój: płyn i rurka flesh-dark/flesh zamiast krwi – poziom nadal rośnie." if mid == "blood_jar" else "")
    anim(ch, "work_reduced", red, fps, True, title + " (krew ograniczona)",
         common + "Wariant bez krwi: płyta bez plamy, krew zastąpiona kolorem sąsiadów; ten sam ruch, czasy i "
         "hit_frame." + extra, gore="reduced", hit=n, split={"idle_reduced": [0, 0], "work_reduced": [1, n]}, scale=3)
    outline = src_grid(f"{ch}_outline")
    empty = ["." * len(outline[0]) for _ in outline]
    anim(ch, "idle_pulse", [outline, empty], 1, True, "Obrys · puls",
         "Nakładka 50×50 (przesunięcie −1,−1 względem Maszyny, osobny AnimatedSprite2D nad nią): obrys bone / brak, "
         "2 kl. · 1 fps. Wolna Maszyna przy zaznaczonej ofierze i po 15 s bezczynności. Ogranicz ruch = klatka 0.",
         scale=3)
    WORK[mid], WORK_RED[mid] = frames, red


# ---------------------------------------------------------------- Słój Krwi: błysk odbicia (backfire)
def jar_flash(rows: list, flash: str, dither: bool) -> list:
    """Obrys słoja (void przy wnętrzu) → kolor błysku, pionowy blik szkła → bone, 4 iskry w narożnikach."""
    x0, x1, y0, y1 = JAR[0] + 2, JAR[1], 2, 34
    g = [list(r) for r in rows]
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if dither and (x + y) % 2:
                continue
            if rows[y][x] == "V" and any(rows[y + dy][x + dx] not in "V." for dy, dx in N8[:4]):
                g[y][x] = flash
            elif rows[y][x] == "a" and x0 + 3 <= x <= x0 + 8:
                g[y][x] = "B"
    if not dither:
        for x, y in ((x0 - 1, y0), (x1 + 1, y0), (x0 - 1, y1 - 1), (x1 + 1, y1 - 1)):
            if g[y][x] == ".":
                g[y][x] = flash
    return ["".join(r) for r in g]


full, red = WORK["blood_jar"][-1], WORK_RED["blood_jar"][-1]
BF_NOTE = ("Wynik odbicia Słoja (outcome backfire, −0:15): 0 pełny słój (ostatnia klatka pracy), 1 błysk – obrys słoja %s, "
           "blik szkła bone, iskry w narożnikach = hit_frame (gra: hit-stop, napis −0:15), 2 przygasanie (dither). "
           "3 kl. · 12 fps, bez pętli; potem idle. Ogranicz ruch = klatka 0 + natychmiastowy hit. Zaczep (24, 45), ×2.")
anim("machine_blood_jar", "backfire", [full, jar_flash(full, "R", False), jar_flash(full, "R", True)], 12, False,
     "Słój Krwi · błysk odbicia", BF_NOTE % "alarm", gore="full", hit=1, durations=[1, 2, 2], scale=3)
anim("machine_blood_jar", "backfire_reduced", [red, jar_flash(red, "B", False), jar_flash(red, "B", True)], 12, False,
     "Słój Krwi · błysk odbicia (krew ograniczona)", BF_NOTE % "bone (bez alarm/krwi)", gore="reduced", hit=1,
     durations=[1, 2, 2], scale=3)


# ---------------------------------------------------------------- Stół kreślarski: tusz i pieczęć
def g2a(rows: list) -> list:
    return ["".join({"W": "w", "P": "p"}.get(c, c) for c in r) for r in rows]


BLOT = g2a(src_grid("schem_ink_blot"))  # 13×9, klatka końcowa
bh, bw = len(BLOT), len(BLOT[0])
cx, cy = 5.0, 4.0
RADII = [0.6, 1.5, 2.6, 3.7, 5.0, 99]


def blot_frame(r: float) -> list:
    return ["".join(c if c != "." and math.hypot((x - cx) / 1.35, y - cy) <= r else "." for x, c in enumerate(row))
            for y, row in enumerate(BLOT)]


blot = [blot_frame(r) for r in RADII]
assert blot[-1] == BLOT and all(any(c != "." for r in f for c in r) for f in blot)
anim("schematics", "ink_blot", blot, 12, False, "Tusz · rozlewanie",
     "Zakup schematu: kropla tuszu void rozlewa się po pergaminie od środka (elipsa), w 5. klatce dochodzą odpryski; "
     "klatka 5 = sprite schem_ink_blot (13×9, ×3) – zostaje na węźle. 6 kl. · 12 fps · po 2 tiki (1 s), bez pętli. "
     "Ogranicz ruch = klatka końcowa (kleks).", durations=[2, 2, 2, 2, 2, 2], scale=8)

SEAL = g2a(src_grid("schem_seal"))  # 11×11
SQUASH = [
    "....VVVVV....",
    "..VVDrrrrDVV.",
    ".VDrBrrrrrrDV",
    "VDrBrrrrrrrrD",
    "VDrrrrrbrrrrD",
    "VDrrrrbBbrrrD",
    ".VDrrrrbrrrDV",
    "..VVDDDDDDVV.",
    "....VVVVV....",
]
SW, SH = 13, 16  # kadr: pieczęć spada 5 px, dół kadru = pergamin


def seal_canvas(sprite: list, ox: int, oy: int, shadow: bool = False) -> list:
    g = [["."] * SW for _ in range(SH)]
    if shadow:  # cień na pergaminie (dither void) pod spadającą pieczęcią
        for y in (14, 15):
            for x in range(3, 10):
                if (x + y) % 2 == 0:
                    g[y][x] = "V"
    for y, row in enumerate(sprite):
        for x, c in enumerate(row):
            if c != ".":
                g[oy + y][ox + x] = c
    return ["".join(r) for r in g]


assert all(len(r) == SW for r in SQUASH)
seal = [seal_canvas(SEAL, 1, 0, shadow=True), seal_canvas(SQUASH, 0, 7), seal_canvas(SEAL, 1, 5)]
anim("schematics", "seal_stamp", seal, 12, False, "Pieczęć · opadanie",
     "Po tuszu (zakup schematu): 0 pieczęć 5 px nad miejscem, cień dither void; 1 uderzenie – lak spłaszczony 13×9 = "
     "hit_frame (gra: wstrząs ≤ 1 px, stuk); 2 pieczęć leży (sprite schem_seal, prawy dolny róg węzła). Kadr 13×16, "
     "dół = pergamin, ×3. 3 kl. · 12 fps (1 + 2 + 4 tiki), bez pętli. Lak to nie krew – bez wariantu _reduced. "
     "Ogranicz ruch = klatka końcowa + natychmiastowy hit.", hit=1, durations=[1, 2, 4], scale=8)

print("Zapisano źródła M5 w art/anim/")
