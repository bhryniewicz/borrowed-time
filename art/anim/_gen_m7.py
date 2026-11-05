"""Generator animacji M7 (rzadcy, Piec, Trofea, Haki, Naznaczony, pergamin) → art/anim/<rzecz>/<id>.json.

Uruchom: python3 art/anim/_gen_m7.py, potem python3 tools/art/anim.py build art/anim/<rzecz>/*.json.
Poprawka ruchu = zmiana liczby tutaj i ponowne uruchomienie (źródłem prawdy są potem pliki JSON).

Źródła klatek (D56 – system designu jest źródłem prawdy o wyglądzie; sprite'y Grafika z gen_m7_sprites.py):
- Rzadcy (`victim_<typ>_glow`): `assets/sprites/victims/victim_<typ>_glow_1/2.png` (kopia 1:1 Characters/
  victim-<typ>-glow-1/2) – 36×52, w grze ×2 (72×104); taśma ZASTĘPUJE zwykły sprite (Q1 M7), bez fall/walk.
- Piec (`furnace_burn`): `Backroom/furnace-burn-0..3.png` 1:1 (pętla). `furnace_flare` – własne: płomień
  wybucha w palenisku przy spaleniu Trofeum (hit = szczyt płomienia), potem wraca do klatki 0 pętli.
- Trofea (`trophy_pop`, `_special`): nakładka-iskry 25×25 wokół Trofeum przy `+1 TROPHY` (bez krwi).
- Haki (`hooks_sway_<rodzaj>`, `_reduced`): powieszone Trofeum kołysze się – dół przesuwa się o 1 px
  (podmiana wierszy, bez obrotu); kadr = sprite + 1 kolumna z prawej (lewy górny róg jak sprite statyczny).
- Naznaczony (`marked_hourglass_badge`): `assets/sprites/ui/icon_marked.png` – ziarno spada w szyjce.
- Pergamin (`schematics_parchment_burn`): nakładka 445×323 na pergamin + węzły – płonie od krawędzi do środka.
"""
from __future__ import annotations

import json
import math
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
BACK = ROOT / "docs/grafika/assets/Backroom"
SPR = ROOT / "assets/sprites"

LETTERS = {"V": "void", "v": "void-2", "A": "panel", "w": "wall-seam", "p": "pause-stripe", "a": "ash-light",
           "B": "bone", "b": "bone-shade", "F": "flesh", "f": "flesh-dark", "R": "alarm", "r": "blood",
           "D": "scab", "G": "grace", "g": "grace-dark", "K": "ink"}
_TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "docs/grafika/tokens.json").read_text())["color"]["tokens"]}
RGB = {tuple(int(_TOK[n][i:i + 2], 16) for i in (1, 3, 5)): c for c, n in LETTERS.items() if _TOK[n].startswith("#")}


def rows_of(path: Path) -> list:
    im = Image.open(path).convert("RGBA")
    return ["".join("." if im.getpixel((x, y))[3] == 0 else RGB[im.getpixel((x, y))[:3]]
                    for x in range(im.width)) for y in range(im.height)]


def write(src: dict) -> None:
    d = HERE / src["character"]
    d.mkdir(parents=True, exist_ok=True)
    head = {k: v for k, v in src.items() if k != "frames"}
    s = json.dumps(head, ensure_ascii=False, indent=2)[:-2]
    fr = ",\n".join("    [\n" + ",\n".join(f'      "{r}"' for r in f) + "\n    ]" for f in src["frames"])
    (d / f"{src['id']}.json").write_text(s + ',\n  "frames": [\n' + fr + "\n  ]\n}\n", encoding="utf-8")


def anim(character, animation, frames, fps, loop, title, note, gore="none", hit=None, durations=None, scale=None):
    src = {"id": f"{character}_{animation}", "character": character, "animation": animation,
           "out": f"assets/anim/{character}/{character}_{animation}.png", "fps": fps, "loop": loop,
           "durations": durations or [1] * len(frames), "hit_frame": hit, "gore": gore}
    if scale:
        src["preview_scale"] = scale
    src.update({"title": title, "note": note, "frames": frames})
    write(src)


def outline(g: list) -> list:
    """Obrys 1 px `void` (4-sąsiedztwo) wokół wszystkiego, co nie jest przezroczyste ani void."""
    h, w = len(g), len(g[0])
    out = [r[:] for r in g]
    for y in range(h):
        for x in range(w):
            if g[y][x] == "." and any(0 <= y + b < h and 0 <= x + a < w and g[y + b][x + a] not in ".V"
                                      for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                out[y][x] = "V"
    return out


def h01(x: int, y: int, s: int = 0) -> float:
    """Deterministyczny szum 0..1 (bez Rng – to grafika, nie logika)."""
    n = (x * 374761393 + y * 668265263 + s * 2147483647) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFF) / 65535.0


# ---------------------------------------------------------------- rzadcy: poświata (36×52, ×2)
RARE = {"innocent": "Niewinny", "clockmaker": "Zegarmistrz", "smith": "Kowal", "usurer": "Lichwiarz",
        "gambler": "Hazardzista", "priest": "Kapłan"}
for typ, pl in RARE.items():
    fr = [rows_of(SPR / f"victims/victim_{typ}_glow_{n}.png") for n in (1, 2)]
    anim(f"victim_{typ}", "glow", fr, 2, True, f"{pl} · poświata",
         f"Rzadki stoi jako pełna postać z poświatą 36×52 (sprite'y victim_{typ}_glow_1/2 Grafika; w grze ×2 = "
         "72×104, ZASTĘPUJE zwykły sprite 24×36 – nie jest podkładem). Obwódka alarm/blood pulsuje: 2 kl. · 2 fps, "
         "pętla; bez taśm fall/walk – rzadki od razu stoi na klatce 0. Ogranicz ruch = klatka 0.", scale=4)

# ---------------------------------------------------------------- Piec (ekran, 48×48 ×5)
burn = [rows_of(BACK / f"furnace-burn-{n}.png") for n in range(4)]
anim("furnace", "burn", burn, 6, True, "Piec · pali",
     "Ogień w palenisku migocze (furnace-burn-0..3 z systemu 1:1). 4 kl. · 6 fps, pętla, gdy wybrane Trofeum "
     "(Piec gotów) albo zaraz po spaleniu; zimny Piec = sprite furnace_cold. Ogranicz ruch = klatka 0 "
     "(= furnace_burn_0).", scale=4)

MOUTH = (16, 31, 20, 33)  # x0, x1, y0, y1 – wnętrze paleniska (komórki V w klatce 0)
FIRE_BASE = 32            # dno paleniska (żar)


def flare(base: list, height: int, peak: bool, sparks: list) -> list:
    """Płomień o wysokości `height` px nad żarem: brzeg blood, środek flesh, rdzeń bone (na szczycie alarm)."""
    g = [list(r) for r in base]
    x0, x1, y0, y1 = MOUTH
    cx = (x0 + x1) / 2
    half = (x1 - x0) / 2
    tongue = (1.0, 0.65, 0.9, 0.55, 1.0, 0.8, 0.6, 1.0, 0.7, 0.95, 0.6, 0.85, 1.0, 0.65, 0.9, 0.7)
    for x in range(x0, x1 + 1):
        u = abs(x - cx) / half                          # 0 środek … 1 ściana
        hx = max(0, round(height * (1 - u * u) * tongue[(x + height) % len(tongue)]))
        for k in range(hx):
            y = FIRE_BASE - k
            if y < y0 or not (base[y][x] == "V" or (y >= 27 and 18 <= x <= 29 and base[y][x] in "BbFrD")):
                continue
            rel = k / max(1, hx)
            if k == 0:
                c = "D"                                 # żar na dnie
            elif rel > 0.72:
                c = "R" if peak and u < 0.5 and k == hx - 1 else "r"
            elif rel > 0.38 or u > 0.6:
                c = "F"
            else:
                c = "B" if u < 0.3 else "b"
            g[y][x] = c
    for (x, y) in sparks:
        if g[y][x] == "V":
            g[y][x] = "B"
    return ["".join(r) for r in g]


fl = [burn[0],
      flare(burn[0], 7, False, [(22, 23), (26, 22)]),
      flare(burn[0], 12, True, [(20, 20), (25, 20), (23, 21), (28, 22)]),
      flare(burn[0], 6, False, [(21, 24), (27, 23)])]
anim("furnace", "flare", fl, 12, False, "Piec · spalenie Trofeum",
     "Trofeum wpada do paleniska: płomień wyskakuje (2) i sięga łuku z czubkami alarm (3 = hit_frame: Trofeum "
     "spłonęło – gra pokazuje +0:20 / efekt specjalny), opada (4), potem scena wraca do pętli furnace_burn. "
     "Tiki 1, 2, 3, 2 przy 12 fps. Ogranicz ruch: od razu hit, bez taśmy.", hit=2, durations=[1, 2, 3, 2], scale=4)

# ---------------------------------------------------------------- Trofea: +1 TROPHY (nakładka 25×25, ×3)
POP = 25
C = POP // 2


def pop_frame(r_in: int, r_out: int, tip: str, diag: int, dots: bool) -> list:
    """Promienie w 4 strony od r_in do r_out (bone, czubek `tip`) + iskry na przekątnych w odległości `diag`."""
    g = [["."] * POP for _ in range(POP)]
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        for r in range(r_in, r_out + 1):
            g[C + dy * r][C + dx * r] = tip if r == r_out else "B"
    if diag:
        for dx, dy in ((1, 1), (-1, 1), (1, -1), (-1, -1)):
            g[C + dy * diag][C + dx * diag] = "b" if dots else tip
    if dots:  # wygasanie: same kropki ditherem bez obrysu
        return ["".join(r) for r in g]
    return ["".join(r) for r in outline(g)]


def pop_frames(tip: str) -> list:
    return [pop_frame(8, 9, tip, 6, False),
            pop_frame(8, 11, tip, 8, False),
            pop_frame(10, 11, tip, 9, False),
            pop_frame(11, 11, "b", 10, True)]


anim("trophy", "pop", pop_frames("F"), 12, False, "Trofeum · +1 TROPHY",
     "Nakładka wokół Trofeum (środek kadru = środek Trofeum, ta sama skala ×3): krótkie promienie bone wyskakują, "
     "wydłużają się, odrywają i gasną kropkami bone-shade. Tiki 2, 2, 2, 3 (12 fps), raz; plakietkę unosi kod "
     "(3 skoki). Bez krwi. Ogranicz ruch: nakładka pominięta.", durations=[2, 2, 2, 3], scale=6)
anim("trophy", "pop_special", pop_frames("R"), 12, False, "Trofeum specjalne · +1 TROPHY !",
     "Jak pop, czubki promieni i iskry alarm (błysk) – specjalne Trofeum Szczególnego. Tiki 2, 2, 2, 3.",
     durations=[2, 2, 2, 3], scale=6)

# ---------------------------------------------------------------- Haki: kołysanie powieszonych (×5)
HANG = {"tooth": "Ząb", "mask": "Maska", "hair": "Pukiel", "clock": "Zegar", "hammer": "Młot",
        "purse": "Sakiewka", "deck": "Talia", "rosary": "Różaniec"}  # Klepsydra (glass) nie wisi
BLOODY = ("tooth", "mask", "hair", "clock")


def sway(rows: list) -> list:
    w = len(rows[0])
    pivot = max(2, len(rows) // 3)          # górna 1/3 (zaczep) stoi
    f0 = [r + "." for r in rows]
    f1 = [r + "." if y < pivot else "." + r for y, r in enumerate(rows)]
    assert all(len(r) == w + 1 for r in f0 + f1)
    return [f0, f1]


for kind, pl in HANG.items():
    variants = [("", "full" if kind in BLOODY else "none")]
    if kind in BLOODY:
        variants.append(("_reduced", "reduced"))
    for suf, gore in variants:
        fr = sway(rows_of(SPR / f"trophies/trophy_{kind}{suf}.png"))
        title = f"Hak · {pl}" + (" (krew ograniczona)" if suf else "")
        anim("hooks", f"sway_{kind}{suf}", fr, 1, True, title,
             f"Powieszone Trofeum ({pl}) kołysze się: górna 1/3 (zaczep) stoi, dół przesuwa się o 1 px w prawo. "
             "2 kl. · 1 fps, pętla; kadr = sprite trophy_" + kind + suf + " + 1 kolumna z prawej (lewy górny róg "
             "jak sprite statyczny, ×5). Scena startuje haki od różnych klatek. Ogranicz ruch = klatka 0 "
             "(= sprite statyczny)." + (" Ten sam ruch co pełna wersja, bez kropli krwi." if suf else ""),
             gore=gore, scale=6)

# ---------------------------------------------------------------- Naznaczony: klepsydra (16×16 ×2)
mk = rows_of(SPR / "ui/icon_marked.png")
mk1 = [list(r) for r in mk]
mk1[9][8] = "v"      # przerwa w strudze – ziarno spada
mk1[3][4] = "b"      # ubywa piasku u góry (róg czaszy)
mk1[11][9] = "R"     # przybywa w dolnej kupce
anim("marked", "hourglass_badge", [mk, ["".join(r) for r in mk1]], 2, True, "Naznaczony · klepsydra",
     "Klepsydra Naznaczonego przy wycenie ofiary: piasek alarm sypie się w szyjce – w 2. klatce przerwa w strudze, "
     "u góry ubywa, na dole przybywa 1 px. 2 kl. · 2 fps, pętla. Ogranicz ruch = klatka 0 (= icon_marked).",
     scale=8)

# ---------------------------------------------------------------- pergamin płonie (nakładka 445×323, ×3)
par = Image.open(SPR / "schematics/schem_parchment.png").convert("RGBA")
PW, PH = par.size
CELL = 24


def vnoise(x: int, y: int) -> float:
    """Szum wartości (siatka 24 px, interpolacja dwuliniowa) – postrzępiony front ognia."""
    gx, gy = x / CELL, y / CELL
    ix, iy = int(gx), int(gy)
    fx, fy = gx - ix, gy - iy
    a, b = h01(ix, iy, 1), h01(ix + 1, iy, 1)
    c, d = h01(ix, iy + 1, 1), h01(ix + 1, iy + 1, 1)
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


T = [-4, 18, 40, 62, 86, 112, 142, 999]   # front ognia (px od krawędzi) w klatkach 0..7
burn_t = [[0.0] * PW for _ in range(PH)]
for y in range(PH):
    for x in range(PW):
        d = min(x, PW - 1 - x, y, PH - 1 - y)
        burn_t[y][x] = d - 28 * (y / PH) + 30 * (vnoise(x, y) - 0.5) + 4 * (h01(x, y, 2) - 0.5)


def parchment_frame(front: float) -> list:
    out = []
    for y in range(PH):
        r = []
        for x in range(PW):
            if par.getpixel((x, y))[3] == 0:
                r.append(".")
                continue
            s = front - burn_t[y][x]          # > 0 = już spłonęło (o ile px za frontem)
            n = h01(x, y, 3)
            if s < -7:
                c = "."
            elif s < -3:
                c = "f" if (x + y) % 2 == 0 and s >= -5 else ("." if (x + y) % 2 else ("f" if n < 0.4 else "."))
            elif s < -1:
                c = "D"
            elif s < 1:
                c = "B" if n > 0.88 else ("R" if n > 0.35 else "F")
            elif s < 3:
                c = "r" if n > 0.3 else "D"
            else:
                c = "v" if n < 0.06 else ("R" if n > 0.996 and s < 24 else "V")
            r.append(c)
        out.append("".join(r))
    return out


anim("schematics", "parchment_burn", [parchment_frame(t) for t in T], 8, False, "Pergamin · płonie",
     "Koniec życia (09_schematy: zakupy i cele przepadają): nakładka na cały pergamin RAZEM z węzłami i liniami "
     "(445×323, ×3, lewy górny róg jak schem_parchment). Ogień idzie od krawędzi do środka, od dołu szybciej: "
     "przypalenie flesh-dark ditherem → zwęglony brzeg scab → żarząca się linia alarm/flesh/bone → popiół void z "
     "drobinami void-2 i gasnącymi iskrami. Ostatnia klatka = cały pergamin spalony (hit_frame: przejście dalej). "
     "Tiki 2, 1, 1, 1, 1, 1, 1, 4 przy 8 fps (1,5 s). Bez krwi – bez _reduced (krew ograniczona: pod spodem "
     "schem_parchment_reduced). Ogranicz ruch: od razu ostatnia klatka.",
     hit=7, durations=[2, 1, 1, 1, 1, 1, 1, 4], scale=1)

print("M7: victim_<6 rzadkich> (glow), furnace (burn, flare), trophy (pop, pop_special), "
      "hooks (sway_<8> + 4 _reduced), marked (hourglass_badge), schematics (parchment_burn)")
