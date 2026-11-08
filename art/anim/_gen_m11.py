"""Generator animacji M11 (Postacie) – wjazd na planszy odblokowania, część Animatora.

Uruchom: python3 art/anim/_gen_m11.py, potem python3 tools/art/anim.py build <wypisane json>.
Poprawka ruchu = zmiana liczby tutaj i ponowne uruchomienie (źródłem prawdy są potem pliki JSON).

Źródła klatek = szkice Grafika (M11, `art/characters/gen_m11.py`): `char_<id>.png` (kolor), `char_<id>_reduced.png`
(krew ograniczona) i `char_<id>_locked.png` (sylwetka `void` z krawędzią `panel`) – ta sama maska 128×200.

`char_<id>_unlock_enter` (kadr 128×200, ×4 na planszy, stopy w tym samym pikselu): sylwetka → kolor, 7 kl.
- kl. 0: sylwetka zablokowanej postaci (jak na ekranie wyboru) – czytelny stan wyjściowy.
- kl. 1: przygotowanie – krawędź sylwetki zapala się `bone-shade` (snop światła z góry ją łapie).
- kl. 2–5: światło schodzi z góry na dół: nad czołem fali kolor szkicu, czoło = 1 rząd `bone`, pod nim pas
  8 rzędów odsłaniany ditherem Bayera 4×4 (bez alfy), niżej sylwetka.
- kl. 6: poza szkicu 1:1 (koniec = statyczny `char_<id>`), `hit_frame` 6 = postać odsłonięta.
12 fps, bez pętli, tiki 3·2·2·2·2·2·1 (14 tików ≈ 1,17 s). `_reduced` (Skazaniec, Rzeźnik, Pokutnik) – te same
klatki, czasy i hit z kolorem z `char_<id>_reduced`. Hazardzista i Zegarmistrz: czerwień stroju to nie krew
(Grafik nie dał `_reduced`) → gore "none".
"""
from __future__ import annotations

import json
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
SPR = ROOT / "assets/sprites/characters"
TOKENS = ROOT / "docs/grafika/tokens.json"

LETTERS = {"V": "void", "v": "void-2", "A": "panel", "w": "wall-seam", "p": "pause-stripe", "a": "ash-light",
           "B": "bone", "b": "bone-shade", "F": "flesh", "f": "flesh-dark", "R": "alarm", "r": "blood",
           "D": "scab", "G": "grace", "g": "grace-dark", "K": "ink"}

CHARS = {"condemned": True, "butcher": True, "penitent": True, "gambler": False, "clockmaker": False}
NAMES = {"condemned": "Skazaniec", "butcher": "Rzeźnik", "penitent": "Pokutnik", "gambler": "Hazardzista",
         "clockmaker": "Zegarmistrz"}
FPS = 12
DURATIONS = [3, 2, 2, 2, 2, 2, 1]
HIT = 6
FRONTS = [0.22, 0.46, 0.70, 0.94]   # czoło fali (ułamek wysokości sylwetki) w kl. 2–5
BAND = 8                            # rzędy ditheru pod czołem
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def pal_rev() -> dict:
    t = json.loads(TOKENS.read_text(encoding="utf-8"))["color"]["tokens"]
    by_name = {x["name"]: x["value"] for x in t}
    out = {}
    for ch, name in LETTERS.items():
        v = by_name[name].lstrip("#")
        out[(int(v[0:2], 16), int(v[2:4], 16), int(v[4:6], 16))] = ch
    return out


REV = pal_rev()


def grid(name: str) -> list:
    img = Image.open(SPR / f"{name}.png").convert("RGBA")
    w, h = img.size
    px = img.load()
    g = []
    for y in range(h):
        row = []
        for x in range(w):
            p = px[x, y]
            if p[3] == 0:
                row.append(".")
            else:
                if p[:3] not in REV:
                    raise SystemExit(f"{name}.png ({x},{y}): kolor spoza 17 tokenów {p}")
                row.append(REV[p[:3]])
        g.append(row)
    return g


def frames_for(color: list, locked: list) -> list:
    h, w = len(color), len(color[0])
    ys = [y for y in range(h) if any(c != "." for c in color[y])]
    top, bot = ys[0], ys[-1]
    out = [[r[:] for r in locked]]
    # kl. 1: krawędź sylwetki (`panel`) → `bone-shade`
    f1 = [r[:] for r in locked]
    for y in range(h):
        for x in range(w):
            if f1[y][x] == "A":
                f1[y][x] = "b"
    out.append(f1)
    for fr in FRONTS:
        front = top + round(fr * (bot - top + 1))
        f = [r[:] for r in locked]
        for y in range(h):
            for x in range(w):
                if color[y][x] == ".":
                    continue
                d = front - y            # > 0 nad czołem
                if d > 0:
                    f[y][x] = color[y][x]
                elif d == 0:
                    f[y][x] = "B"
                elif -d <= BAND:
                    # im głębiej pod czołem, tym mniej odsłoniętych pikseli
                    thr = 16 * (1 - (-d) / (BAND + 1))
                    if BAYER[y % 4][x % 4] < thr:
                        f[y][x] = color[y][x]
                    elif locked[y][x] == "A":
                        f[y][x] = "b"
                elif locked[y][x] == "A":
                    f[y][x] = "b"       # krawędź pod falą wciąż w świetle
        out.append(f)
    out.append([r[:] for r in color])
    return [["".join(r) for r in f] for f in out]


def write(src: dict) -> Path:
    d = HERE / src["character"]
    d.mkdir(parents=True, exist_ok=True)
    head = {k: v for k, v in src.items() if k != "frames"}
    s = json.dumps(head, ensure_ascii=False, indent=2)[:-2]
    fr = ",\n".join("    [\n" + ",\n".join(f'      "{r}"' for r in f) + "\n    ]" for f in src["frames"])
    p = d / f"{src['id']}.json"
    p.write_text(s + ',\n  "frames": [\n' + fr + "\n  ]\n}\n", encoding="utf-8")
    return p


SEALS = {"pact_of_hours": "Pakt Godzin", "pact_of_flesh": "Pakt Ciała", "pact_of_the_flock": "Pakt Trzody"}
SEAL_DUR = [2, 2, 3, 2, 2, 1]
SEAL_HIT = 2


def seal_frames(seal: list, reduced: bool = False) -> list:
    """Pieczęć lakowa przy `SEAL THE PACT` (24×24 ×3): kropla laku → plama → odcisk z rozpryskiem wosku (hit)
    → blik `bone` gaśnie → pieczęć statyczna 1:1."""
    n = len(seal)
    c = (n - 1) / 2

    def blob(r: float) -> list:
        g = [["."] * n for _ in range(n)]
        for y in range(n):
            for x in range(n):
                d = ((x - c) ** 2 + (y - c) ** 2) ** 0.5
                if d <= r - 1:
                    g[y][x] = "r" if (x - c) + (y - c) < -r * 0.6 and not reduced else "D"
                elif d <= r:
                    g[y][x] = "K"
        return g

    base = [list(r) for r in seal]
    hit = [r[:] for r in base]
    for y in range(n):            # wosk wypycha się spod stempla: 1 px `scab` na zewnątrz obrysu, co drugi
        for x in range(n):
            if base[y][x] != ".":
                continue
            near = [(x + dx, y + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))
                    if 0 <= x + dx < n and 0 <= y + dy < n and base[y + dy][x + dx] == "K"]
            if near and (x + y) % 2 == 0:
                hit[y][x] = "D"
    glint = [r[:] for r in base]
    small = [r[:] for r in base]
    gl = [(6, 6), (7, 6), (6, 7), (8, 5), (5, 8)]
    for i, (x, y) in enumerate(gl):
        if glint[y][x] not in ".KV":
            glint[y][x] = "B"
            if i < 2:
                small[y][x] = "b"
    return [["".join(r) for r in f] for f in (blob(3.2), blob(6.4), hit, glint, small, base)]


def main() -> None:
    out = []
    for sid, sname in SEALS.items():
        for red in (False, True):
            suf = "_reduced" if red else ""
            js = json.loads((ROOT / f"art/src/pact_seal_{sid}{suf}.json").read_text(encoding="utf-8"))
            seal = (js.get("frames") or [js.get("grid")])[0]
            src = {"id": f"pact_seal_{sid}_stamp{suf}", "character": "pact_seal", "animation": f"{sid}_stamp{suf}",
                   "out": f"assets/anim/pact_seal/pact_seal_{sid}_stamp{suf}.png", "fps": FPS, "loop": False,
                   "durations": SEAL_DUR, "hit_frame": SEAL_HIT, "gore": "reduced" if red else "full",
                   "preview_scale": 8, "title": f"Pieczęć · {sname}" + (" (krew ograniczona)" if red else ""),
                   "note": "M11 Q-209: hook `PactCard.play_stamp()` przy SEAL THE PACT (24×24 ×3). Kl. 0 kropla laku, "
                           "kl. 1 plama, kl. 2 odcisk + wosk wypchnięty spod stempla (hit), kl. 3–4 blik `bone` gaśnie, "
                           "kl. 5 = pieczęć statyczna 1:1. 12 fps, tiki 2·2·3·2·2·1, bez pętli. Krew ograniczona: "
                           "pieczęć `_reduced` Grafika (scab zamiast blood), kropla bez `blood`. Ogranicz ruch → od razu pieczęć.",
                   "frames": seal_frames(seal, red)}
            out.append(write(src))
    for cid, gore in CHARS.items():
        character = f"char_{cid}"
        locked = grid(f"char_{cid}_locked")
        variants = [("unlock_enter", f"char_{cid}", "full" if gore else "none")]
        if gore:
            variants.append(("unlock_enter_reduced", f"char_{cid}_reduced", "reduced"))
        for animation, color_id, g in variants:
            src = {"id": f"{character}_{animation}", "character": character, "animation": animation,
                   "out": f"assets/anim/{character}/{character}_{animation}.png", "fps": FPS, "loop": False,
                   "durations": DURATIONS, "hit_frame": HIT, "gore": g, "preview_scale": 2,
                   "title": f"Wjazd · {NAMES[cid]}" + (" (krew ograniczona)" if g == "reduced" else ""),
                   "note": "M11 plansza odblokowania (hook `play_enter()` na węźle Portrait ×4). Kl. 0 sylwetka "
                           "`_locked`, kl. 1 krawędź `bone-shade`, kl. 2–5 światło z góry: czoło `bone` + pas "
                           "8 rzędów ditheru Bayera, kl. 6 = szkic 1:1 (hit). 12 fps, tiki 3·2·2·2·2·2·1, bez "
                           "pętli. Ogranicz ruch → bez wjazdu (postać od razu).",
                   "frames": frames_for(grid(color_id), locked)}
            out.append(write(src))
    for p in out:
        print(p.relative_to(ROOT))


if __name__ == "__main__":
    main()
