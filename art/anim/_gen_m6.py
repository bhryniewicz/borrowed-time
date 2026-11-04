"""Generator animacji M6 (Ocaleni, Chór, Alembik, pomocnicy) → art/anim/<rzecz>/<id>.json.

Uruchom: python3 art/anim/_gen_m6.py, potem python3 tools/art/anim.py build art/anim/<rzecz>/*.json.
Poprawka ruchu = zmiana liczby tutaj i ponowne uruchomienie (źródłem prawdy są potem pliki JSON).

Źródła klatek (D56 – system designu jest źródłem prawdy o wyglądzie):
- Kat / Spowiednik: `Animations/executioner_hd/*.png`, `confessor_hd/*.png` (kopia w docs/grafika/assets/) – idle,
  execute(+_reduced), spare 1:1; id w grze `helper_<klasa>_<anim>` (HelperView szuka `<art_id>_<anim>`,
  art_id z data/helpers/*.tres). Klatka 0 idle = sprite Grafika helper_<klasa> przesunięty o BASE_OFF (assert).
  `walk` (nowe, 2 kl.): klatka idle 0, na przemian jedna noga / połowa szaty skrócona = stopa uniesiona.
- Alembik (ekran, ×5): `Backroom/alembic-work-0..5.png` sklejone w taśmę; `ready` = kocioł wygaszony
  (`alembic-idle`) z pełną kolbą `grace` z klatki pracy 5 + błysk kropli. `_reduced`: płomień i krople bez
  liter krwi (r/R → flesh, D → flesh-dark; plamy na płycie → ash-light).
- Chór: nuta `bone` nad ławą (DO ZROBIENIA z 05_animacje.md §9) – rysowana tutaj.
"""
from __future__ import annotations

import json
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
DSA = ROOT / "docs/grafika/assets/Animations"
BACK = ROOT / "docs/grafika/assets/Backroom"

LETTERS = {"V": "void", "v": "void-2", "A": "panel", "w": "wall-seam", "p": "pause-stripe", "a": "ash-light",
           "B": "bone", "b": "bone-shade", "F": "flesh", "f": "flesh-dark", "R": "alarm", "r": "blood",
           "D": "scab", "G": "grace", "g": "grace-dark", "K": "ink"}
_TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "docs/grafika/tokens.json").read_text())["color"]["tokens"]}
RGB = {tuple(int(_TOK[n][i:i + 2], 16) for i in (1, 3, 5)): c for c, n in LETTERS.items() if _TOK[n].startswith("#")}


def grid(im: Image.Image, x0: int, w: int) -> list:
    rows = []
    for y in range(im.height):
        r = ""
        for x in range(x0, x0 + w):
            p = im.getpixel((x, y))
            r += "." if p[3] == 0 else RGB[p[:3]]
        rows.append(r)
    return rows


def strip(path: Path, w: int) -> list:
    im = Image.open(path).convert("RGBA")
    return [grid(im, n * w, w) for n in range(im.width // w)]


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


# ---------------------------------------------------------------- pomocnicy (Kat, Spowiednik)
# Kadr 53×74 (Kat) i 26×64 (Spowiednik); sprite Grafika 32×48 leży w kadrze z przesunięciem BASE_OFF
# (piksel sprite'a (x, y) = piksel kadru (x + dx, y + dy)). Stopy: dół kadru = dół sprite'a.
BASE_OFF = {"executioner": (0, 26), "confessor": (-3, 16)}
FRAME_W = {"executioner": 53, "confessor": 26}


def check_base(cls: str, frame0: list) -> None:
    im = Image.open(ROOT / f"assets/sprites/helpers/helper_{cls}.png").convert("RGBA")
    dx, dy = BASE_OFF[cls]
    for y in range(im.height):
        for x in range(im.width):
            p = im.getpixel((x, y))
            if p[3]:
                assert frame0[y + dy][x + dx] == RGB[p[:3]], f"{cls}: klatka 0 ≠ helper_{cls} w ({x},{y})"


def lift(rows: list, x0: int, x1: int, cut: list) -> list:
    """Unosi stopę: w kolumnach x0..x1 usuwa wiersze `cut` (nogawka krótsza), reszta poniżej podjeżdża w górę."""
    g = [list(r) for r in rows]
    h = len(g)
    top = min(cut)
    for x in range(x0, x1 + 1):
        col = [g[y][x] for y in range(top, h) if y not in cut]
        col += ["."] * (h - top - len(col))
        for i, y in enumerate(range(top, h)):
            g[y][x] = col[i]
    return ["".join(r) for r in g]


HELPERS = {
    # klasa: (folder DS, [(anim DS, anim w grze, fps, loop, durations, hit, gore, tytuł, opis)])
    "executioner": ("executioner_hd", [
        ("idle", "idle", 6, True, [3, 2, 3, 2, 1, 2], None, "none", "Kat · spoczynek",
         "Tors opada 1 px, kaptur i pelerynka klatkę później; topór stoi, dłoń zsuwa się po trzonku; oczy alarm "
         "przygasają raz."),
        ("execute", "execute", 12, False, [2, 3, 2, 4, 1, 2, 4, 3, 2, 3], 5, "full", "Kat · egzekucja",
         "Przysiad i chwyt oburącz, wzniesienie nad prawy bark (przytrzymanie 4 tiki), cięcie ze smugą bone-shade, "
         "uderzenie w podłogę z rozpryskiem (hit_frame), przytrzymanie z kroplami, powrót. Gra równolegle z pracą "
         "Maszyny – uderzenie w chwili wyniku."),
        ("execute_reduced", "execute_reduced", 12, False, [2, 3, 2, 4, 1, 2, 4, 3, 2, 3], 5, "reduced",
         "Kat · egzekucja (krew ograniczona)", "Ten sam ruch, czasy i hit_frame, bez rozprysku i plamy."),
    ]),
    "confessor": ("confessor_hd", [
        ("idle", "idle", 6, True, [3, 2, 3, 2, 2, 2], None, "none", "Spowiednik · spoczynek",
         "Oddech 1 px (dół szaty stoi), ognik grace zmienia kształt co klatkę, róg kartki unosi się z opóźnieniem."),
        ("spare", "spare", 12, False, [2, 3, 2, 2, 3, 4, 2, 2, 2, 3], 4, "none", "Spowiednik · ocalenie",
         "Pochylenie z przygaszonym ognikiem, uniesienie księgi, strony się rozświetlają, promień łaski grace z "
         "grzbietu z iskrami (hit_frame), przytrzymanie, promień gaśnie, powrót. Bez krwi – bez _reduced."),
    ]),
}
# walk: kolumny lewej i prawej nogi (Kat) / połówek szaty (Spowiednik) i usuwane wiersze (stopa w górę)
WALK = {
    "executioner": (((5, 11), [67, 68]), ((13, 20), [67, 68])),
    "confessor": (((1, 12), [57, 58]), ((13, 24), [57, 58])),
}
WALK_NOTE = {
    "executioner": "Krok w miejscu: na przemian lewa i prawa noga uniesiona o 2 px, topór niesiony jak laska "
                   "(trzonek przy podłodze). Przyprowadzanie ofiary – przesunięcie robi scena "
                   "skokami; w lewo flip_h.",
    "confessor": "Krok w miejscu: brzeg szaty unosi się o 2 px na przemian po lewej i prawej, ognik i księga stoją. "
                 "Przyprowadzanie ofiary – przesunięcie robi scena skokami; w lewo flip_h.",
}

for cls, (folder, items) in HELPERS.items():
    ch = f"helper_{cls}"
    w = FRAME_W[cls]
    idle0 = None
    for ds_anim, name, fps, loop, dur, hit, gore, title, note in items:
        frames = strip(DSA / folder / f"{folder}_{ds_anim}.png", w)
        assert len(frames) == len(dur), f"{ch}_{name}: {len(frames)} klatek ≠ durations"
        if name == "idle":
            check_base(cls, frames[0])
            idle0 = frames[0]
        anim(ch, name, frames, fps, loop, title, note, gore=gore, hit=hit, durations=dur, scale=2)
    (l0, l1), lc = WALK[cls][0]
    (r0, r1), rc = WALK[cls][1]
    walk = [lift(idle0, l0, l1, lc), lift(idle0, r0, r1, rc)]
    anim(ch, "walk", walk, 4, True, ("Kat" if cls == "executioner" else "Spowiednik") + " · chód", WALK_NOTE[cls],
         scale=2)


# ---------------------------------------------------------------- Alembik (ekran, kadr 48×48, ×5)
def back(name: str) -> list:
    return grid(Image.open(BACK / f"{name}.png").convert("RGBA"), 0, 48)


def reduce_alembic(rows: list) -> list:
    """Bez liter krwi: plamy na płycie (wiersze 37–44) → ash-light, płomień i zacieki → flesh / flesh-dark."""
    out = []
    for y, r in enumerate(rows):
        if 37 <= y <= 44:
            r = r.replace("D", "a").replace("r", "a").replace("R", "a")
        out.append(r.replace("r", "F").replace("R", "F").replace("D", "f"))
    return out


work = [back(f"alembic-work-{i}") for i in range(6)]
assert work[0] == back("alembic-work-0")
ALEM_W_NOTE = ("Kocioł nad ogniem: bąbel na kopule unosi się i pęka, płomień pod kotłem migocze, kolba pod "
               "chłodnicą napełnia się grace (substancja). Pętla 6 kl. · 4 fps (1,5 s), póki kocioł pracuje.")
anim("alembic", "work_anim", work, 4, True, "Alembik · praca", ALEM_W_NOTE, gore="full", scale=3)
anim("alembic", "work_anim_reduced", [reduce_alembic(f) for f in work], 4, True, "Alembik · praca (krew ograniczona)",
     "Ten sam ruch i czasy; płomień flesh zamiast blood, płyta bez plam.", gore="reduced", scale=3)

idle = back("alembic-idle")
FLASK = (34, 42, 29, 36)  # x0, x1, y0, y1 – kolba pod chłodnicą


def with_flask(base: list, src: list, glint: bool) -> list:
    x0, x1, y0, y1 = FLASK
    g = [list(r) for r in base]
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            g[y][x] = src[y][x]
    if glint:  # błysk na szkle + kropla grace na wylocie rurki
        g[33][37] = "B"
        g[34][38] = "B"
        g[30][39] = "G"
    else:
        g[33][37] = "G"
    return ["".join(r) for r in g]


ready = [with_flask(idle, work[5], False), with_flask(idle, work[5], True)]
ALEM_R_NOTE = ("Gotowe: ogień wygasł, kolba pełna grace, błysk na szkle i kropla na wylocie co "
               "0,5 s. 2 kl. · 2 fps, pętla; nad kotłem scena pokazuje wynik i COLLECT.")
anim("alembic", "ready", ready, 2, True, "Alembik · gotowe", ALEM_R_NOTE, gore="full", scale=3)
anim("alembic", "ready_reduced", [reduce_alembic(f) for f in ready], 2, True, "Alembik · gotowe (krew ograniczona)",
     "Ten sam ruch; płyta bez plam, zacieki flesh-dark.", gore="reduced", scale=3)


# ---------------------------------------------------------------- Chór: nuta nad ławą (kadr 11×14, ×3)
NOTE = [
    "....BB.",
    "....BbB",
    "....B.b",
    "....B..",
    "....B..",
    "....B..",
    ".BBBB..",
    "BBBBb..",
    "BBBb...",
    ".bb....",
]
NOTE2 = [  # chorągiewka odchylona (druga klatka)
    "....B..",
    "....BB.",
    "....BbB",
    "....B.b",
    "....B..",
    "....B..",
    ".BBBB..",
    "BBBBb..",
    "BBBb...",
    ".bb....",
]


def note_frame(shape: list, dy: int, w: int = 11, h: int = 14) -> list:
    g = [["."] * w for _ in range(h)]
    ox, oy = 2, 2 + dy
    for y, r in enumerate(shape):
        for x, c in enumerate(r):
            if c != ".":
                g[oy + y][ox + x] = c
    for y in range(h):  # obrys void 1 px
        for x in range(w):
            if g[y][x] == ".":
                if any(0 <= y + b < h and 0 <= x + a < w and g[y + b][x + a] not in ".V"
                       for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                    g[y][x] = "V"
    return ["".join(r) for r in g]


anim("choir", "sing", [note_frame(NOTE, 1), note_frame(NOTE2, 0)], 2, True, "Chór · nuta",
     "Nuta bone nad ławą śpiewającego członka: na przemian unosi się o 1 px i odchyla chorągiewkę. "
     "2 kl. · 2 fps, pętla; scena stawia ją nad ławą (bay) przy dochodzie Chóru albo stale nad zajętym miejscem.",
     scale=6)
print("M6: helper_executioner (idle, execute, execute_reduced, walk), helper_confessor (idle, spare, walk), "
      "alembic (work_anim, work_anim_reduced, ready, ready_reduced), choir (sing)")
