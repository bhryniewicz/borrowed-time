"""Generator animacji M10 (Drzewko Maszyny) – Q-191, część Animatora.

Uruchom: python3 art/anim/_gen_m10.py, potem python3 tools/art/anim.py build <wypisane json>.
Poprawka ruchu = zmiana liczby tutaj i ponowne uruchomienie (źródłem prawdy są potem pliki JSON).

Źródła klatek = sprite'y statyczne Grafika z fazy A (art/src/cog_gear_<kind>_installed.json, art/src/cog_hub.json).
Obrót tylko podmianą klatek, bez obrotu bitmapy: korpus zębatki (światło z lewej-góry, stałe względem świata)
zostaje 1:1 ze sprite'a, a zęby (i szprychy napędu) są RYSOWANE na nowo w każdej klatce w położeniu przesuniętym
o ćwierć zęba. Kolor zęba bierzemy z mapy światła odczytanej ze sprite'a (kąt świata × promień), więc zęby
u góry-lewej są jasne (`bone`), u dołu-prawej ciemne (`flesh-dark`) w każdej klatce. Obrys 1 px `void`.

- `cog_gear_<kind>_spin` (normal 32 / notable 40 / keystone 48): 4 kl. = jeden ząb, pętla, 6 fps; zgodnie
  z ruchem wskazówek zegara. `_spin_rev` = te same klatki wstecz (0, 3, 2, 1) – `dir = -1`. Ten sam fps
  i ćwierć zęba na klatkę = ta sama prędkość obwodowa na wszystkich rozmiarach (zębatki „zazębiają się”).
- `cog_hub_spin` (60×60): 16 zębów i 8 szprych – ćwierć zęba = 5,625°, pętla 8 kl. (45° – szprycha i dwa
  zęby wracają razem), 6 fps. Klepsydra w środku stoi pionowo (godło).
- `cog_install_flash[_notable|_keystone]` (32 / 40 / 48 = kadr GearNode): błysk płytki przy `upgrade_installed`
  – kl. 0 ramka `bone` na krawędzi płytki + promienie (hit), kl. 1 ramka rozchodzi się `bone-shade` + iskry
  na skosach, kl. 2 ślad ditherem `ash-light`. 12 fps, tiki 1·2·2 (0,42 s), bez pętli. Środek kadru pusty
  (ikona i płytka widoczne pod spodem).
Metal bez krwi → gore "none", bez `_reduced`.
"""
from __future__ import annotations

import json
import math
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
SRC = ROOT / "art/src"

FPS_GEAR = 6
FPS_HUB = 6
FPS_FLASH = 12

# kind: (kadr, promień korpusu, promień wierzchołka zęba, liczba zębów, pół-szerokość zęba u podstawy / u szczytu)
GEARS = {
    "normal": (32, 12.6, 15.8, 10, 3.1, 2.8),
    "notable": (40, 16.6, 19.8, 12, 3.1, 2.7),
    "keystone": (48, 20.6, 23.8, 14, 3.2, 3.0),
}
HUB = (60, 26.6, 29.8, 16, 3.6, 3.3)
HUB_SPOKES = 8
HUB_FRAMES = 8      # 16 zębów: ćwierć zęba = 5,625°; 8 kl. = 45° = 2 zęby = 1 szprycha
HUB_CORE = 12.6       # tarcza z klepsydrą (kopiowana 1:1, stoi)
HUB_RIM_IN = 21.6     # wewnętrzna krawędź wieńca
PLATES = {"normal": 24, "notable": 30, "keystone": 34}


def grid(name: str) -> list:
    return [list(r) for r in json.loads((SRC / f"{name}.json").read_text(encoding="utf-8"))["frames"][0]]


def rows(g: list) -> list:
    return ["".join(r) for r in g]


def write(src: dict) -> Path:
    d = HERE / src["character"]
    d.mkdir(parents=True, exist_ok=True)
    head = {k: v for k, v in src.items() if k != "frames"}
    s = json.dumps(head, ensure_ascii=False, indent=2)[:-2]
    fr = ",\n".join("    [\n" + ",\n".join(f'      "{r}"' for r in f) + "\n    ]" for f in src["frames"])
    p = d / f"{src['id']}.json"
    p.write_text(s + ',\n  "frames": [\n' + fr + "\n  ]\n}\n", encoding="utf-8")
    return p


OUT: list = []


def anim(animation, frames, fps, loop, title, note, hit=None, durations=None, scale=6):
    character = "cog"
    src = {"id": f"{character}_{animation}", "character": character, "animation": animation,
           "out": f"assets/anim/{character}/{character}_{animation}.png", "fps": fps, "loop": loop,
           "durations": durations or [1] * len(frames), "hit_frame": hit, "gore": "none", "preview_scale": scale,
           "title": title, "note": note, "frames": [rows(f) for f in frames]}
    OUT.append(write(src))


# ---------------------------------------------------------------- geometria

def polar(x: int, y: int, c: float):
    dx, dy = x + 0.5 - c, y + 0.5 - c
    return math.hypot(dx, dy), math.atan2(dy, dx)


def in_tooth(x, y, c, rb, rt, n, hw0, hw1, phase) -> bool:
    """Ząb = prostokąt promieniowy zwężający się ku wierzchołkowi; `phase` w radianach (zgodnie z zegarem)."""
    r, a = polar(x, y, c)
    if r <= rb - 1.0 or r > rt:
        return False
    per = 2 * math.pi / n
    k = round((a - phase) / per)
    ac = phase + k * per
    dx, dy = x + 0.5 - c, y + 0.5 - c
    t = -dx * math.sin(ac) + dy * math.cos(ac)          # odległość styczna od osi zęba
    rr = dx * math.cos(ac) + dy * math.sin(ac)           # odległość wzdłuż osi
    f = min(1.0, max(0.0, (rr - rb) / max(0.1, rt - rb)))
    return abs(t) <= hw0 + (hw1 - hw0) * f


def light_map(g: list, c: float, rmin: float):
    """Mapa koloru (kąt świata co 15°, promień całkowity) z pikseli sprite'a poza korpusem (bez obrysu)."""
    m: dict = {}
    for y, row in enumerate(g):
        for x, ch in enumerate(row):
            if ch in (".", "V"):
                continue
            r, a = polar(x, y, c)
            if r < rmin:
                continue
            key = (int(((math.degrees(a) % 360) // 15)), int(r))
            m.setdefault(key, {}).setdefault(ch, 0)
            m[key][ch] += 1
    return {k: max(v, key=v.get) for k, v in m.items()}


def light_at(lm: dict, x, y, c) -> str:
    r, a = polar(x, y, c)
    b = int(((math.degrees(a) % 360) // 15))
    ri = int(r)
    for d in range(0, 12):
        for bb in ((b + d) % 24, (b - d) % 24):
            for rr in (ri, ri - 1, ri + 1, ri - 2, ri + 2):
                if (bb, rr) in lm:
                    return lm[(bb, rr)]
    return "F"


def outline(g: list) -> None:
    h, w = len(g), len(g[0])
    edge = []
    for y in range(h):
        for x in range(w):
            if g[y][x] == ".":
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if not (0 <= nx < w and 0 <= ny < h) or g[ny][nx] == ".":
                    edge.append((x, y))
                    break
    for x, y in edge:
        g[y][x] = "V"


def best_phase(g, c, rb, rt, n, hw0, hw1) -> float:
    """Faza zębów najbliższa sprite'owi Grafika (kl. 0 ≈ klatka statyczna)."""
    per = 2 * math.pi / n
    best, bp = -1, 0.0
    for i in range(48):
        ph = per * i / 48
        s = 0
        for y in range(len(g)):
            for x in range(len(g)):
                r, _ = polar(x, y, c)
                if r <= rb:
                    continue
                t = in_tooth(x, y, c, rb, rt, n, hw0, hw1, ph)
                s += 1 if t == (g[y][x] != ".") else 0
        if s > best:
            best, bp = s, ph
    return bp


def gear_frame(base, lm, size, rb, rt, n, hw0, hw1, phase, keep_r=None):
    c = size / 2
    keep_r = rb - 1.0 if keep_r is None else keep_r
    g = [["."] * size for _ in range(size)]
    for y in range(size):
        for x in range(size):
            r, _ = polar(x, y, c)
            if r <= keep_r:
                g[y][x] = base[y][x] if base[y][x] != "V" else light_at(lm, x, y, c)
            elif r <= rb or in_tooth(x, y, c, rb, rt, n, hw0, hw1, phase):
                g[y][x] = light_at(lm, x, y, c)
    outline(g)
    return g


# ---------------------------------------------------------------- zębatki węzłów

def gears():
    for kind, (size, rb, rt, n, hw0, hw1) in GEARS.items():
        base = grid(f"cog_gear_{kind}_installed")
        c = size / 2
        lm = light_map(base, c, rb - 3)
        ph0 = best_phase(base, c, rb, rt, n, hw0, hw1)
        per = 2 * math.pi / n
        frames = [gear_frame(base, lm, size, rb, rt, n, hw0, hw1, ph0 + per * i / 4) for i in range(4)]
        rev = [frames[0]] + frames[1:][::-1]
        common = (f"Zębatka {kind} {size}×{size} (kupiony węzeł, `flesh`): korpus 1:1 z cog_gear_{kind}_installed, "
                  f"{n} zębów rysowanych na nowo co ćwierć zęba ({360 / n / 4:g}°/kl.), światło z lewej-góry stałe. "
                  f"Pętla 4 kl. · {FPS_GEAR} fps = 1 ząb / 0,67 s. Ogranicz ruch = kl. 0.")
        anim(f"gear_{kind}_spin", frames, FPS_GEAR, True, f"Zębatka {kind} · obrót",
             common + " Zgodnie z zegarem (pierścień parzysty).", scale=8)
        anim(f"gear_{kind}_spin_rev", rev, FPS_GEAR, True, f"Zębatka {kind} · obrót wstecz",
             common + " Wstecz: te same klatki 0·3·2·1 (dir = -1, pierścień nieparzysty).", scale=8)


# ---------------------------------------------------------------- napęd

def hub():
    size, rb, rt, n, hw0, hw1 = HUB
    base = grid("cog_hub")
    c = size / 2
    lm = light_map(base, c, HUB_RIM_IN)
    ph0 = best_phase(base, c, rb, rt, n, hw0, hw1)
    per = 2 * math.pi / n
    frames = []
    for i in range(HUB_FRAMES):
        ph = ph0 + per * i / 4
        g = gear_frame(base, lm, size, rb, rt, n, hw0, hw1, ph)
        sph = math.radians(360 / n / 4 * i)
        for y in range(size):
            for x in range(size):
                r, a = polar(x, y, c)
                if r <= HUB_CORE or r > HUB_RIM_IN:
                    continue
                # wnęka między szprychami: void-2, cień 1 px void przy wieńcu i tarczy
                ch = "V" if (r > HUB_RIM_IN - 1.2 or r < HUB_CORE + 1.0) else "v"
                dx, dy = x + 0.5 - c, y + 0.5 - c
                spk = 2 * math.pi / HUB_SPOKES
                k = round((a - sph) / spk)
                ac = sph + k * spk
                t = abs(-dx * math.sin(ac) + dy * math.cos(ac))
                if t <= 1.6:
                    lit = math.cos(ac - math.radians(-135))   # światło z lewej-góry
                    ch = "B" if (lit > 0.6 and t <= 0.6) else "b"
                elif t <= 2.6:
                    ch = "V"
                g[y][x] = ch
        frames.append(g)
    anim("hub_spin", frames, FPS_HUB, True, "Napęd · obrót",
         f"Napęd 60×60 (cog_hub): wieniec i tarcza z klepsydrą 1:1, {n} zębów co ćwierć zęba ({360 / n / 4:g}°/kl.), "
         f"8 szprych `bone-shade` rysowanych na nowo. Pętla {HUB_FRAMES} kl. = 45° · {FPS_HUB} fps ({HUB_FRAMES / FPS_HUB:.2f} s). "
         "Gra, gdy kupiono ≥ 1 zębatkę. Ogranicz ruch = kl. 0.", scale=6)


# ---------------------------------------------------------------- błysk instalacji

def ring(g, o, ch, dither=False, gap=0):
    s = len(g)
    lo, hi = o, s - 1 - o
    for i in range(lo, hi + 1):
        for (x, y) in ((i, lo), (i, hi), (lo, i), (hi, i)):
            if dither and (x + y) % 2:
                continue
            if gap and min(abs(x - s // 2 + 0.5), abs(y - s // 2 + 0.5)) < gap:
                continue
            g[y][x] = ch


def flash(kind: str):
    size = {"normal": 32, "notable": 40, "keystone": 48}[kind]
    p = PLATES[kind]
    o = (size - p) // 2
    m = size // 2
    f0 = [["."] * size for _ in range(size)]
    ring(f0, o, "B")
    ring(f0, o + 1, "b")
    ring(f0, o - 1, "V")
    for d in range(1, o):           # promienie ze środków krawędzi
        for (x, y) in ((m - 1, o - 1 - d), (m, o - 1 - d), (m - 1, size - o + d), (m, size - o + d),
                       (o - 1 - d, m - 1), (o - 1 - d, m), (size - o + d, m - 1), (size - o + d, m)):
            if 0 <= x < size and 0 <= y < size:
                f0[y][x] = "B" if d <= 2 else "b"
    f1 = [["."] * size for _ in range(size)]
    o1 = max(1, o - 2)
    ring(f1, o1, "b", gap=3)
    ring(f1, o1 - 1, "V", gap=3)
    for d in range(0, 3):           # iskry na skosach
        for (x, y) in ((o1 - 2 - d, o1 - 2 - d), (size - o1 + 1 + d, o1 - 2 - d),
                       (o1 - 2 - d, size - o1 + 1 + d), (size - o1 + 1 + d, size - o1 + 1 + d)):
            if 0 <= x < size and 0 <= y < size:
                f1[y][x] = "B" if d == 0 else "b"
    f2 = [["."] * size for _ in range(size)]
    ring(f2, 0, "a", dither=True, gap=4)
    for (x, y) in ((1, 1), (size - 2, 1), (1, size - 2), (size - 2, size - 2)):
        f2[y][x] = "a"
    suffix = "" if kind == "normal" else f"_{kind}"
    anim(f"install_flash{suffix}", [f0, f1, f2], FPS_FLASH, False, f"Błysk instalacji · {kind}",
         f"Kadr {size}×{size} = kadr GearNode {kind} (płytka {p}×{p} w ({o}, {o})). Kl. 0 (hit, `upgrade_installed`): "
         "ramka `bone`/`bone-shade` na krawędzi płytki + promienie ze środków krawędzi; kl. 1 ramka rozchodzi się "
         "`bone-shade` + iskry na skosach; kl. 2 ślad ditherem `ash-light` na brzegu kadru. Tiki 1·2·2 (0,42 s). "
         "Środek pusty – płytka i ikona widoczne. Ogranicz ruch = bez błysku.",
         hit=0, durations=[1, 2, 2], scale=8)


if __name__ == "__main__":
    gears()
    hub()
    for k in ("normal", "notable", "keystone"):
        flash(k)
    for p in OUT:
        print(p.relative_to(ROOT))
