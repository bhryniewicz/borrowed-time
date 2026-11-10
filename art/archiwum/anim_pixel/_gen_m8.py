"""Generator animacji M8 (Koperty i Karty Losu) → art/anim/card/*.json, art/anim/env/*.json.

Uruchom: python3 art/anim/_gen_m8.py, potem python3 tools/art/anim.py build art/anim/card/*.json art/anim/env/*.json.
Poprawka ruchu = zmiana liczby tutaj i ponowne uruchomienie (źródłem prawdy są potem pliki JSON).

Id = kontrakt sceny (Q-153, `UiAssets.sprite_frames`): `card_*` → assets/anim/card/card.tres, `env_*` →
assets/anim/env/env.tres. Kanon: DECYZJE D108 (choreografia wg PRAWDZIWEJ rzadkości, bez fałszywego near-miss),
05_animacje.md §5, kamień M8 §9.

Źródła klatek (D56 – system designu): `docs/grafika/assets/Cards/hd/` (kopia `Cards/hd` z systemu, = atlasy Grafika
w assets/sprites/cards/):
- `env_<typ>_open` ×5, `env_black_idle` – `envelopes_open.png` 1:1 (klatka 0 = sprite `env_<typ>` 66×46 w dole
  kadru 66×90); czasy nowe: pęknięcie pieczęci = hit, ostatnia klatka trzymana ~0,5 s.
- `card_art_<id>_loop` ×16 (rz. 5–7) – `cards_art_anim.png` 1:1 (klatka 0 = ilustracja statyczna `card_art_<id>`).
- `card_burn` – `cards_fx.png` `burn:10` 1:1 (płomień od dołu, zostaje popiół `void`).
- Efekty odsłonięcia `card_reveal_r1..r7`, `card_reveal_bad` (+ `card_reveal_r5_reduced`) – rysowane tu od nowa
  (taśmy `cards_fx.png` robocze: klatka 0 = pełny rozbłysk zasłaniał kartę przy „Ogranicz ruch”). Nakładka
  144×196 = karta 120×172 + 12 px marginesu; KLATKA 0 PUSTA (karta widoczna bez zmian – stan końcowy przy
  „Ogranicz ruch”), hit = klatka 1 (pokazanie efektu). Efekt gra dopiero PO odwróceniu (D108).
- `card_hesitate` (rz. 5 i 6 – identyczne) i `card_hesitate_r7` – opcjonalne „wahanie” nad rewersem PRZED
  obrotem (research koperty-i-karty §5 p.4): grane dopiero, gdy wynik jest już ustalony; 5 i 6 nie różnią się
  niczym, 7 ma osobny kolor od pierwszej klatki (`bone` zamiast `bone-shade`) – wahanie 5–6 nie jest początkiem
  wahania 7, więc nie ma „prawie 7”. Złe karty: wahanie wg rzadkości jak dobre (dobre/złe widać dopiero po obrocie).
- `card_flip` – rewers zwęża się skokami (120 → 60 → 6 px) i neutralny awers 60 px (taki sam dla każdej
  rzadkości); kod podmienia na prawdziwy awers po ostatniej klatce. Zastępuje skalę X (ułamkową) w `FateCard`.
- `card_seal_break_<n>` (n = 1..3) – pieczęcie na rewersie złej karty Drobnego Druku pękają po `SIGN`
  (rewers `card_back_seal<n>` → `card_back`).
"""
from __future__ import annotations

import json
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
CARDS = ROOT / "docs/grafika/assets/Cards/hd"

LETTERS = {"V": "void", "v": "void-2", "A": "panel", "w": "wall-seam", "p": "pause-stripe", "a": "ash-light",
           "B": "bone", "b": "bone-shade", "F": "flesh", "f": "flesh-dark", "R": "alarm", "r": "blood",
           "D": "scab", "G": "grace", "g": "grace-dark", "K": "ink"}
_TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "docs/grafika/tokens.json").read_text())["color"]["tokens"]}
RGB = {tuple(int(_TOK[n][i:i + 2], 16) for i in (1, 3, 5)): c for c, n in LETTERS.items() if _TOK[n].startswith("#")}
ATLAS = json.loads((CARDS / "atlas.json").read_text(encoding="utf-8"))["atlases"]

FX_W, FX_H, PAD = 144, 196, 12  # nakładka efektu: karta 120×172 + 12 px
CW, CH = 120, 172


# ---------------------------------------------------------------- wspólne

def grid_of(img: Image.Image) -> list:
    im = img.convert("RGBA")
    px = im.load()
    return [["." if px[x, y][3] == 0 else RGB[px[x, y][:3]] for x in range(im.width)] for y in range(im.height)]


def crop(atlas: str, key: str, i: int = 0, n: int = 1) -> list:
    x, y, w, h = ATLAS[atlas][key]
    fw = w // n
    im = Image.open(CARDS / atlas).convert("RGBA").crop((x + i * fw, y, x + (i + 1) * fw, y + h))
    return grid_of(im)


def rows(g: list) -> list:
    return ["".join(r) for r in g]


def blank(w: int = FX_W, h: int = FX_H) -> list:
    return [["."] * w for _ in range(h)]


def put(g: list, x: int, y: int, c: str) -> None:
    if 0 <= y < len(g) and 0 <= x < len(g[0]):
        g[y][x] = c


def write(src: dict) -> None:
    d = HERE / src["character"]
    d.mkdir(parents=True, exist_ok=True)
    head = {k: v for k, v in src.items() if k != "frames"}
    s = json.dumps(head, ensure_ascii=False, indent=2)[:-2]
    fr = ",\n".join("    [\n" + ",\n".join(f'      "{r}"' for r in f) + "\n    ]" for f in src["frames"])
    (d / f"{src['id']}.json").write_text(s + ',\n  "frames": [\n' + fr + "\n  ]\n}\n", encoding="utf-8")


def anim(character, animation, frames, fps, loop, title, note, gore="none", hit=None, durations=None, scale=2):
    src = {"id": f"{character}_{animation}", "character": character, "animation": animation,
           "out": f"assets/anim/{character}/{character}_{animation}.png", "fps": fps, "loop": loop,
           "durations": durations or [1] * len(frames), "hit_frame": hit, "gore": gore, "preview_scale": scale,
           "title": title, "note": note, "frames": [rows(f) if isinstance(f[0], list) else f for f in frames]}
    write(src)


def h01(x: int, y: int, s: int = 0) -> float:
    """Deterministyczny szum 0..1 (grafika, nie logika – bez Rng)."""
    n = (x * 374761393 + y * 668265263 + s * 2147483647) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFF) / 65535.0


# ---------------------------------------------------------------- prymitywy efektów (kadr 144×196)

def ring(g: list, k: int, c: str, dash: int = 0, phase: int = 0) -> None:
    """Prostokąt 1 px w odległości k px na zewnątrz karty (k = 0: krawędź karty). dash > 0 – kreski co dash."""
    x0, y0, x1, y1 = PAD - k, PAD - k, PAD + CW - 1 + k, PAD + CH - 1 + k
    pts = [(x, y0) for x in range(x0, x1 + 1)] + [(x1, y) for y in range(y0 + 1, y1 + 1)] + \
          [(x, y1) for x in range(x1 - 1, x0 - 1, -1)] + [(x0, y) for y in range(y1 - 1, y0, -1)]
    for i, (x, y) in enumerate(pts):
        if dash == 0 or ((i + phase) // dash) % 2 == 0:
            put(g, x, y, c)


def dither(g: list, c: str, level: int, inset: int = 0) -> None:
    """Rozbłysk ditherem na karcie: level 2 = 50% (szachownica), 1 = 25%, 3 = 75%."""
    for y in range(PAD + inset, PAD + CH - inset):
        for x in range(PAD + inset, PAD + CW - inset):
            on = {1: x % 2 == 0 and y % 2 == 0, 2: (x + y) % 2 == 0, 3: not (x % 2 == 1 and y % 2 == 1)}[level]
            if on:
                g[y][x] = c


def corners(g: list, k: int, ln: int, c: str) -> None:
    """Narożniki „L” o ramieniu ln w odległości k od karty."""
    x0, y0, x1, y1 = PAD - k, PAD - k, PAD + CW - 1 + k, PAD + CH - 1 + k
    for i in range(ln):
        for (x, y) in ((x0 + i, y0), (x0, y0 + i), (x1 - i, y0), (x1, y0 + i),
                       (x0 + i, y1), (x0, y1 - i), (x1 - i, y1), (x1, y1 - i)):
            put(g, x, y, c)


def spark(g: list, x: int, y: int, c: str, big: bool) -> None:
    put(g, x, y, c)
    if big:
        for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            put(g, x + a, y + b, c)


def sparks(seed: int, n: int) -> list:
    """Iskry startujące z krawędzi karty: (x, y, vx, vy). Ruch skokami w klatkach, bez interpolacji."""
    out = []
    for i in range(n):
        side = int(h01(i, 1, seed) * 4)
        t = h01(i, 2, seed)
        if side == 0:
            x, y, vx, vy = PAD + int(t * CW), PAD, int(h01(i, 3, seed) * 5) - 2, -3
        elif side == 1:
            x, y, vx, vy = PAD + CW - 1, PAD + int(t * CH), 3, int(h01(i, 3, seed) * 5) - 3
        elif side == 2:
            x, y, vx, vy = PAD + int(t * CW), PAD + CH - 1, int(h01(i, 3, seed) * 5) - 2, 2
        else:
            x, y, vx, vy = PAD, PAD + int(t * CH), -3, int(h01(i, 3, seed) * 5) - 3
        out.append((x, y, vx, vy))
    return out


def draw_sparks(g: list, sp: list, age: int, head: str, tail: str, grav: int = 1, big_until: int = 2) -> None:
    """Iskra w wieku `age` klatek: głowa (krzyżyk przez pierwsze klatki, potem 1 px) + ogon 1 px za nią."""
    for i, (x, y, vx, vy) in enumerate(sp):
        if age >= 6 + (i % 3):
            continue  # gaśnie
        px = x + vx * age
        py = y + vy * age + grav * age * (age - 1) // 2
        qx = x + vx * (age - 1) if age else x
        qy = y + vy * (age - 1) + grav * (age - 1) * (age - 2) // 2 if age else y
        put(g, qx, qy, tail)
        put(g, (px + qx) // 2, (py + qy) // 2, tail)
        spark(g, px, py, head, age < big_until or i % 4 == 0)


def drops(g: list, seed: int, age: int, c: str, n: int = 10) -> None:
    """Krople spływające po bokach karty (r5, krew): 1×2 px, opadają skokami."""
    for i in range(n):
        side_x = PAD - 2 if i % 2 == 0 else PAD + CW + 1
        y0 = PAD + 4 + int(h01(i, 7, seed) * 50)
        if age < 1 + i % 3:
            continue
        y = y0 + (age - 1 - i % 3) * 7
        if y + 1 < FX_H:
            put(g, side_x, y, c)
            put(g, side_x, y + 1, c)


def band(g: list, pos: int, width: int = 4) -> None:
    """Holo rz. 7: ukośny pas przez kartę (x + y = pos), środek `bone`, brzegi `bone-shade`."""
    for y in range(PAD, PAD + CH):
        for x in range(PAD, PAD + CW):
            d = (x - PAD) + (y - PAD) - pos
            if 0 <= d < width:
                g[y][x] = "B"
            elif d in (-1, width):
                g[y][x] = "b"


def cracks(g: list, length: int, c: str) -> None:
    """Pęknięcia z narożników karty (zła karta): łamana linia 2 px (rysa `c` + cień `void`), rośnie o 6 px na krok."""
    for s_, (cx, cy, dx, dy) in enumerate(((PAD, PAD, 1, 1), (PAD + CW - 1, PAD, -1, 1),
                                           (PAD, PAD + CH - 1, 1, -1), (PAD + CW - 1, PAD + CH - 1, -1, -1))):
        x, y = cx, cy
        for i in range(length * 6):
            r = h01(i, s_, 9)
            if r < 0.45:
                x += dx
                y += dy
            elif r < 0.75:
                y += dy
            else:
                x += dx
            put(g, x, y, c)
            put(g, x + dx, y, "V")
            if i % 9 == 4:  # odnoga
                put(g, x - dx, y + dy, c)
                put(g, x - 2 * dx, y + 2 * dy, c)


# ---------------------------------------------------------------- efekty odsłonięcia (D108)

NOTE_FX = ("Nakładka 144×196 wokół karty (−12, −12 px; ×2 = 288×392 na −24, −24). Klatka 0 pusta = karta bez "
           "zmian (stan przy „Ogranicz ruch”). Gra dopiero PO odwróceniu, wg prawdziwej rzadkości (D108). ")


def fx_r1():
    f = [blank() for _ in range(3)]
    for k, g in enumerate(f[1:], 1):
        for i in range(6):  # kurz pod kartą przy „lądowaniu”
            x = PAD + 6 + int(h01(i, k, 11) * (CW - 12))
            put(g, x, PAD + CH + k, "b" if k == 1 else "w")
    return f


def fx_r2():
    f = [blank() for _ in range(3)]
    corners(f[1], 1, 4, "b")
    corners(f[2], 2, 2, "b")
    return f


def fx_r3():
    f = [blank() for _ in range(4)]
    ring(f[1], 1, "b")
    ring(f[2], 2, "b", dash=3)
    corners(f[3], 3, 3, "b")
    return f


def fx_r4():
    f = [blank() for _ in range(5)]
    ring(f[1], 1, "B")
    ring(f[1], 0, "B")
    ring(f[2], 3, "B")
    ring(f[3], 6, "b")
    ring(f[4], 9, "b", dash=2)
    return f


def fx_r5(reduced: bool):
    """Rozbłysk krwi + iskry; reduced: ten sam ruch w `flesh`/`flesh-dark`/`bone-shade`, bez kropli."""
    flash, ring_c, head, tail, drop = ("f", "F", "F", "b", None) if reduced else ("r", "R", "R", "r", "r")
    sp = sparks(55, 40)
    f = [blank() for _ in range(10)]
    dither(f[1], flash, 2)
    ring(f[1], 1, ring_c)
    dither(f[2], flash, 1)
    ring(f[2], 3, ring_c)
    for k in range(2, 9):
        draw_sparks(f[k], sp, k - 2, head, tail)
        if drop:
            drops(f[k], 55, k - 1, drop)
    ring(f[3], 6, ring_c, dash=3)
    return f


def fx_r6():
    sp = sparks(66, 44)
    f = [blank() for _ in range(12)]
    dither(f[1], "B", 2)
    ring(f[1], 1, "R")
    dither(f[2], "B", 1)
    ring(f[2], 1, "R")
    ring(f[2], 3, "B")
    # puls ramek alarm/bone ×2
    for k, (a, b) in zip((3, 4, 5, 6, 7), ((1, 4), (3, 6), (1, 4), (3, 6), (5, 8))):
        ring(f[k], a, "R")
        ring(f[k], b, "B" if k < 7 else "b", dash=0 if k < 7 else 2)
    for k in range(3, 11):
        draw_sparks(f[k], sp, k - 3, "B", "b", grav=1, big_until=3)
    return f


def fx_r7():
    sp = sparks(77, 48)
    f = [blank() for _ in range(14)]
    dither(f[1], "B", 3)
    ring(f[1], 1, "B")
    ring(f[1], 2, "R")
    dither(f[2], "B", 2)
    ring(f[2], 2, "B")
    ring(f[2], 4, "R")
    # pas holo ukośnie przez kartę: od lewego-górnego do prawego-dolnego rogu, skokami po 40 px
    for k, pos in zip(range(3, 10), (-10, 30, 70, 110, 150, 190, 230)):
        band(f[k], pos)
        ring(f[k], 1, "B" if k % 2 else "b")
        ring(f[k], 3, "R", dash=4, phase=k)
    for k in range(4, 13):
        draw_sparks(f[k], sp, k - 4, "B", "b", grav=0, big_until=3)
    for k, (a, b, c) in zip((10, 11, 12), ((2, 5, 8), (4, 8, 11), (7, 11, 11))):
        ring(f[k], a, "B")
        ring(f[k], b, "R", dash=3)
        ring(f[k], c, "b", dash=2)
    return f


def fx_bad():
    """Zła karta „zgrzyta” PO odwróceniu: rozbłysk alarm, pęknięcia z rogów rosną i ciemnieją do scab."""
    f = [blank() for _ in range(10)]
    dither(f[1], "R", 2)
    ring(f[1], 1, "R")
    dither(f[2], "R", 1)
    ring(f[2], 1, "R")
    for k, (ln, c) in zip(range(3, 10), ((2, "R"), (4, "R"), (6, "R"), (8, "D"), (10, "D"), (10, "D"), (10, "D"))):
        cracks(f[k], ln, c)
        if k in (3, 4):
            ring(f[k], 1, "R", dash=2, phase=k)
    return f


def hesitate(r7: bool):
    """Wahanie przed obrotem (nad rewersem). 5–6: `bone-shade`, 4 kl. (0,33 s); 7: `bone`, 8 kl. (0,67 s)."""
    c = "B" if r7 else "b"
    n = 8 if r7 else 4
    f = [blank() for _ in range(n)]
    for k in range(1, n):
        ring(f[k], 1 + (k % 2), c, dash=2, phase=k)
        if r7 and k >= 3:
            corners(f[k], 3 + (k % 2), 3, "B")
        if r7 and k >= 5:
            ring(f[k], 5 + (k % 2) * 2, "b", dash=3, phase=k)
    return f


# ---------------------------------------------------------------- obrót, pieczęcie, Koperty

def squeeze(g: list, w: int) -> list:
    """Kartę 120 px zwęża do w px (kolumny wybierane co krok, środek kadru) + obrys `void` po bokach."""
    out = blank(CW, CH)
    x0 = (CW - w) // 2
    for x in range(w):
        sx = min(CW - 1, x * CW // w + (CW // w) // 2) if w > 1 else CW // 2
        for y in range(CH):
            out[y][x0 + x] = g[y][sx]
    for y in range(CH):
        out[y][x0] = "V"
        out[y][x0 + w - 1] = "V"
    return out


def neutral_face() -> list:
    """Neutralny awers (taki sam dla każdej rzadkości): tło `void-2`, ramka `bone-shade`, okno ilustracji."""
    g = [["v"] * CW for _ in range(CH)]
    for y in range(CH):
        for x in range(CW):
            if x in (0, CW - 1) or y in (0, CH - 1):
                g[y][x] = "V"
            elif x in (2, CW - 3) or y in (2, CH - 3):
                g[y][x] = "b"
            elif 6 <= x < CW - 6 and 16 <= y < 16 + 72 and (x in (6, CW - 7) or y in (16, 87)):
                g[y][x] = "w"
    return g


def flip():
    back = crop("cards_frames.png", "card_back")
    return [back, squeeze(back, 60), squeeze(back, 6), squeeze(neutral_face(), 60)]


def seal_break(n: int):
    sealed = crop("cards_frames.png", f"card_back_seal{n}")
    back = crop("cards_frames.png", "card_back")
    diff = [(x, y) for y in range(CH) for x in range(CW) if sealed[y][x] != back[y][x]]
    xmin, xmax = min(x for x, _ in diff), max(x for x, _ in diff)
    step = (xmax - xmin + 1) / n  # n pieczęci w równych odstępach
    groups = [[int(xmin + i * step), int(xmin + (i + 1) * step) - 1] for i in range(n)]
    seals = []
    for gcols in groups:
        pts = [(x, y) for x, y in diff if gcols[0] <= x <= gcols[-1]]
        cx = (gcols[0] + gcols[-1]) // 2
        cy = (min(y for _, y in pts) + max(y for _, y in pts)) // 2
        seals.append((cx, cy, pts))
    f1 = [r[:] for r in sealed]  # pęknięcie: rysa `void` przez środek + błysk `bone`
    for cx, cy, pts in seals:
        top = min(y for _, y in pts)
        bot = max(y for _, y in pts)
        for y in range(top + 1, bot):
            f1[y][cx + (1 if (y // 3) % 2 else 0)] = "V"
        f1[top + 2][cx - 3] = "B"
    f2 = [r[:] for r in back]  # połówki rozchodzą się o 2 px i opadają o 1 px
    for cx, cy, pts in seals:
        for x, y in pts:
            nx = x - 3 if x <= cx else x + 3
            if 0 <= nx < CW and y + 2 < CH:
                f2[y + 2][nx] = sealed[y][x]
    f3 = [r[:] for r in back]  # okruchy `scab` spadają
    for cx, cy, pts in seals:
        bot = max(y for _, y in pts)
        for i, dx in enumerate((-6, -3, 2, 5)):
            yy = bot - 4 + (i % 2) * 3
            for a, b in ((0, 0), (1, 0), (0, 1), (1, 1)):
                if yy + b < CH - 2:
                    f3[yy + b][cx + dx + a] = "D" if (a + b) else "R"
    return [sealed, f1, f2, f3, back]


def env_open(kind: str):
    return [crop("envelopes_open.png", f"env_{kind}_open:8", i, 8) for i in range(8)]


# ---------------------------------------------------------------- zapis

def main() -> None:
    R = "Wg D108: efekt rzadkości startuje dopiero po odwróceniu, nic nie sugeruje wyższej rzadkości. "
    anim("card", "reveal_r1", fx_r1(), 12, False, "Reveal r1",
         NOTE_FX + R + "Rz. 1: kurz pod kartą przy lądowaniu (0,25 s).", hit=1)
    anim("card", "reveal_r2", fx_r2(), 12, False, "Reveal r2",
         NOTE_FX + R + "Rz. 2: narożniki `bone-shade` (0,25 s).", hit=1)
    anim("card", "reveal_r3", fx_r3(), 12, False, "Reveal r3",
         NOTE_FX + R + "Rz. 3: obwódka `bone-shade` rozchodzi się (0,33 s).", hit=1)
    anim("card", "reveal_r4", fx_r4(), 12, False, "Reveal r4",
         NOTE_FX + R + "Rz. 4: ramka `bone` rozchodzi się i gaśnie (0,42 s).", hit=1, durations=[1, 1, 1, 1, 1])
    d5 = [1, 1, 1, 1, 1, 1, 1, 1, 1, 2]
    anim("card", "reveal_r5", fx_r5(False), 12, False, "Reveal r5",
         NOTE_FX + R + "Rz. 5: rozbłysk ditherem `blood`, ramka `alarm`, iskry i krople spływają (0,92 s).",
         gore="full", hit=1, durations=d5)
    anim("card", "reveal_r5_reduced", fx_r5(True), 12, False, "Reveal r5 (reduced)",
         NOTE_FX + "Krew ograniczona: ten sam ruch, rozbłysk `flesh-dark`, iskry `flesh`, bez kropli.",
         gore="reduced", hit=1, durations=d5)
    anim("card", "reveal_r6", fx_r6(), 12, False, "Reveal r6",
         NOTE_FX + R + "Rz. 6: rozbłysk `bone`, dwa pulsy ramek `alarm`/`bone`, iskry (1,08 s); wstrząs 2 px – kod.",
         hit=1, durations=[1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2])
    anim("card", "reveal_r7", fx_r7(), 12, False, "Reveal r7",
         NOTE_FX + R + "Rz. 7: rozbłysk `bone`, ukośny pas holo przez kartę, iskry, potrójne ramki (1,33 s); "
         "potem holo ramki zostaje (shader `demonic_holo`).",
         hit=1, durations=[1, 1, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2])
    anim("card", "reveal_bad", fx_bad(), 12, False, "Reveal bad",
         NOTE_FX + "Zła karta „zgrzyta” PO odwróceniu (nigdy przed): rozbłysk `alarm`, pęknięcia z rogów rosną i "
         "ciemnieją do `scab` (0,92 s); drganie 1 px ×4 – kod.", hit=1, durations=[1, 1, 1, 1, 1, 1, 1, 1, 1, 2])
    anim("card", "hesitate", hesitate(False), 12, False, "Hesitate r5–6",
         "Opcjonalne wahanie nad rewersem PRZED obrotem dla rz. 5 i 6 (identyczne dla obu, dobre i złe), 0,33 s; "
         "grane, gdy wynik jest już ustalony. Klatka 0 pusta.", durations=[1, 1, 1, 1])
    anim("card", "hesitate_r7", hesitate(True), 12, False, "Hesitate r7",
         "Opcjonalne wahanie przed obrotem tylko dla rz. 7, 0,67 s; od pierwszej klatki inny kolor (`bone`) niż "
         "wahanie 5–6, więc 5–6 nigdy nie wygląda jak początek 7 (bez near-miss).", durations=[1] * 8)
    anim("card", "flip", flip(), 25, False, "Flip",
         "Obrót karty skokami (0,16 s): rewers 120 → 60 → 6 px → neutralny awers 60 px (ten sam dla każdej "
         "rzadkości); po ostatniej klatce kod pokazuje prawdziwy awers. hit = krawędź (podmiana). Zastępuje skalę X.",
         hit=2)
    for n in (1, 2, 3):
        anim("card", f"seal_break_{n}", seal_break(n), 12, False, f"Seal break ×{n}",
             f"Drobny Druk po `SIGN`: {n} piecz. `alarm` na rewersie pęka (rysa + błysk), połówki odpadają, okruchy "
             "`scab`; ostatnia klatka = `card_back`, potem obrót. hit = rozpad.", hit=2, durations=[2, 2, 2, 2, 1])
    anim("card", "burn", [crop("cards_fx.png", "burn:10", i, 10) for i in range(10)], 12, False, "Burn",
         "Import `cards_fx.png` `burn:10`: płomień `alarm`/`flesh` od dołu, zostaje popiół `void` (Popielata – karty "
         "niewybrane; pełna Ręka – odrzucona). hit = karta spalona (ostatnia klatka, trzymana).",
         hit=9, durations=[1] * 9 + [4])
    for key in ATLAS["cards_art_anim.png"]:
        cid = key.split(":")[0]
        anim("card", f"art_{cid}_loop", [crop("cards_art_anim.png", key, i, 8) for i in range(8)], 8, True,
             f"Art loop {cid}", "Import `cards_art_anim.png`: pętla ilustracji rz. 5–7 (8 kl. 8 fps); klatka 0 = "
             f"`card_art_{cid}`.")
    names = {"grey": "Szara", "red": "Czerwona", "ash": "Popielata", "black": "Czarna", "fine_print": "Drobny Druk"}
    for k, nm in names.items():
        anim("env", f"{k}_open", env_open(k), 10, False, f"Open {nm}",
             f"Import `envelopes_open.png`: {nm} – pieczęć cała → pęka (hit) → rozpada się → klapa w połowie → "
             "otwarta → trzy rewersy wysuwają się w 3 krokach; ostatnia klatka trzymana 0,5 s. Kadr 66×90, klatka 0 = "
             f"`env_{k}` (66×46) w dole kadru. ×3.", hit=1, durations=[3, 2, 2, 1, 2, 1, 1, 5], scale=3)
    anim("env", "black_idle", [crop("envelopes_open.png", "env_black_idle:4", i, 4) for i in range(4)], 4, True,
         "Black eye idle", "Import: oko w pieczęci Czarnej Koperty mruga; klatka 0 = `env_black`. ×3.", scale=3)


if __name__ == "__main__":
    main()
