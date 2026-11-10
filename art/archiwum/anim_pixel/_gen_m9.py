"""Generator animacji M9 (Lata, Kajdany, Scena Demona, koniec gry) – Q-171.

Uruchom: python3 art/anim/_gen_m9.py, potem python3 tools/art/anim.py build <wypisane json>.
Poprawka ruchu = zmiana liczby tutaj i ponowne uruchomienie (źródłem prawdy są potem pliki JSON).

Źródła klatek = sprite'y statyczne Grafika z fazy A (art/src/*.json, D56):
- `shackle_lock_<x>` ×18 – zatrzask Kajdan: z `icon_shackle_<x>` (16×16) i `icon_final_<x>` (24×24). Kadr = ikona
  + 2 px z każdej strony (20×20 / 28×28), ikona w (2, 2). Kl. 0 = obręcz rozwarta (połówki ±2 px, symbol 2 px
  wyżej, kłódka Ostatnich 2 px niżej); kl. 1 = zatrzask (hit) z blikiem `bone` na złączu i iskrami po bokach;
  kl. 2 = ikona 1:1 (stan końcowy = „Ogranicz ruch”).
- `years_tick` – świeca Lat `icon_years` (8×12) w kadrze 16×24 (ikona w (4, 12)); `+1` (`bone`, obrys `void`)
  wyskakuje nad płomień i gaśnie ditherem. Kl. 0 = ostatnia = sama ikona.
- `years_bloody_hour` – godło toastu Krwawej Godziny: klepsydra z krwią 14×18; kropla przechodzi przez szyjkę,
  błysk `alarm` szkła = hit (+1 YEAR). Kl. 0 = góra pełna, ostatnia = dół napełniony (stan końcowy).
- `years_sand_to_demon` – „kometa” ziaren `flesh` 32×16 lecąca w lewo (głowa po lewej, smuga w prawo-górę,
  nachylenie toru HUD → paszcza ≈ 0,15). Scena przesuwa węzeł `SandFx` SKOKAMI: w klatce i pozycja =
  lerp(licznik Lat, paszcza demona, i / 7), zaokrąglona do siatki skali (bez tweena); hit = kl. 7 (ziarna
  w paszczy → licznik skokowo 100 → 90).
- `unrest_to_<n>` ×4 – oko Niepokoju przechodzi z etapu n−1 do n (`icon_unrest_*`): mrugnięcie i otwarcie;
  ostatnia klatka = `icon_unrest_<n>`.
- `demon_counter_talk` (= `demon_scene_talk` z kamienia) i `demon_counter_angry_talk` (koniec gry) – usta 2 kl.
  na `demon_counter_centre` / `demon_counter_angry`, kadr 74×81 jak reszta `demon_counter` (stopka 1 px na
  kołysanie idle). `demon_avatar_angry_talk` – awatar 20×20 zdenerwowany (dolny pasek, koniec gry).
Krwi brak (godło Krwawej Godziny = kolor waluty Krew, jak `icon_blood`) → bez `_reduced`.
"""
from __future__ import annotations

import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
SRC = ROOT / "art/src"

SHACKLES = ["heavy_sand", "short_fuse", "usury", "year_thief", "dry_veins", "dull_blades", "cold_choir",
            "forged_envelopes", "crooked_die", "rusted_gears", "deaf_executioner", "blind_confessor"]
FINALS = ["cracked_glass", "slaughterhouse_shut", "deaf_sinners", "house_closed", "mutiny", "dry_spring"]


def grid(name: str) -> list:
    return [list(r) for r in json.loads((SRC / f"{name}.json").read_text(encoding="utf-8"))["frames"][0]]


def blank(w: int, h: int) -> list:
    return [["."] * w for _ in range(h)]


def put(g: list, x: int, y: int, c: str) -> None:
    if 0 <= y < len(g) and 0 <= x < len(g[0]) and c != ".":
        g[y][x] = c


def paste(g: list, src: list, ox: int, oy: int, rows=None, cols=None) -> None:
    for y in (rows if rows is not None else range(len(src))):
        for x in (cols if cols is not None else range(len(src[0]))):
            put(g, ox + x, oy + y, src[y][x])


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


def anim(character, animation, frames, fps, loop, title, note, hit=None, durations=None, scale=6):
    src = {"id": f"{character}_{animation}", "character": character, "animation": animation,
           "out": f"assets/anim/{character}/{character}_{animation}.png", "fps": fps, "loop": loop,
           "durations": durations or [1] * len(frames), "hit_frame": hit, "gore": "none", "preview_scale": scale,
           "title": title, "note": note, "frames": [rows(f) if isinstance(f[0], list) else f for f in frames]}
    OUT.append(write(src))


# ---------------------------------------------------------------- zatrzask Kajdan

def shackle_lock(icon: str, final: bool):
    ic = grid(icon)
    n = len(ic)                                  # 16 albo 24
    sym_end, band_end = (13, 18) if final else (10, 15)
    W = H = n + 4
    half = n // 2
    # kl. 0: rozwarte
    f0 = blank(W, H)
    paste(f0, ic, 2, 0, rows=range(0, sym_end))                               # symbol 2 px wyżej
    def lock(x: int, y: int) -> bool:  # kłódka Ostatnich: wiersze 18–23, kolumny 7–16 (bez narożników obrysu obręczy)
        return final and y >= band_end and 7 <= x <= 16 and not (y == band_end and x in (7, 16))

    band_rows = range(sym_end, band_end + (1 if final else 0))               # Ostatnie: dolny obrys obręczy w w. 18
    for y in band_rows:
        for x in range(n):
            if not lock(x, y):
                put(f0, x + (0 if x < half else 4), 2 + y, ic[y][x])           # połówki obręczy ±2
    for y in band_rows:                                                       # obrys na cięciu
        if ic[y][half - 1] != "." and not lock(half - 1, y):
            f0[2 + y][half - 1] = "V"
        if ic[y][half] != "." and not lock(half, y):
            f0[2 + y][half + 4] = "V"
    for y in range(band_end, n):
        for x in range(n):
            if lock(x, y):
                put(f0, 2 + x, 4 + y, ic[y][x])                               # kłódka opadła 2 px
    # kl. 1: zatrzask (hit) – ikona na miejscu + blik i iskry
    f1 = blank(W, H)
    paste(f1, ic, 2, 2)
    for y in range(sym_end + 1, band_end - 1):
        for x in (half - 1, half):
            if ic[y][x] not in (".", "V"):
                f1[2 + y][2 + x] = "B"
    mid = 2 + (sym_end + band_end) // 2
    for (x, y) in ((0, mid), (1, mid - 1), (1, mid + 1), (W - 1, mid), (W - 2, mid - 1), (W - 2, mid + 1)):
        put(f1, x, y, "B")
    if final:  # blik na kabłąku kłódki
        for x in range(2 + half - 2, 2 + half + 2):
            if f1[2 + band_end][x] == "F":
                f1[2 + band_end][x] = "B"
    # kl. 2: ikona 1:1
    f2 = blank(W, H)
    paste(f2, ic, 2, 2)
    key = icon.replace("icon_shackle_", "").replace("icon_", "")
    kind = "Ostatnie Kajdany" if final else "Kajdany"
    anim("shackle_lock", key, [f0, f1, f2], 12, False, f"Zatrzask · {key}",
         f"{kind}: kl. 0 obręcz rozwarta (połówki ±2 px, symbol 2 px wyżej{', kłódka 2 px niżej' if final else ''}), "
         f"kl. 1 zatrzask (hit) z blikiem bone, kl. 2 = {icon} w (2, 2). Ogranicz ruch = kl. 2.",
         hit=1, durations=[3, 1, 4], scale=8)


# ---------------------------------------------------------------- years_tick (+1)

GLYPH = ["....B..", ".B.BB..", "BBB.B..", ".B..B..", "...BBB."]  # „+1” 7×5


def glyph_at(g: list, ox: int, oy: int, dither: int = -1) -> None:
    pts = [(x, y) for y, r in enumerate(GLYPH) for x, c in enumerate(r) if c == "B"]
    if dither < 0:
        for (x, y) in pts:
            for a in (-1, 0, 1):
                for b in (-1, 0, 1):
                    put(g, ox + x + a, oy + y + b, "V")
    for (x, y) in pts:
        if dither < 0 or (x + y) % 2 == dither:
            put(g, ox + x, oy + y, "B" if dither < 0 else "b")


def years_tick():
    ic = grid("icon_years")
    W, H = 16, 24
    fr = []
    for k in range(6):
        g = blank(W, H)
        paste(g, ic, 4, 12)
        if k == 1:  # płomień buchnie o 1 px w górę
            put(g, 6, 11, "V"); put(g, 7, 11, "V"); put(g, 5, 12, "V"); put(g, 8, 12, "V")
            put(g, 6, 12, "R"); put(g, 7, 12, "B")
        if k in (1, 2, 3):
            glyph_at(g, 5, {1: 5, 2: 3, 3: 1}[k])
        if k == 4:
            glyph_at(g, 5, 0, dither=0)
        fr.append(g)
    anim("years", "tick", fr, 12, False, "Lata · +1",
         "Świeca Lat icon_years (8×12) w (4, 12) kadru 16×24 (×2 przy YEARS w YearsBar). kl. 1 = hit (płomień buchnie, "
         "+1 wyskakuje), +1 wznosi się co 2 tiki i gaśnie ditherem; ostatnia = kl. 0 = sama ikona. Ogranicz ruch = kl. 0.",
         hit=1, durations=[1, 2, 2, 2, 2, 1], scale=8)


# ---------------------------------------------------------------- toast Krwawej Godziny

GLASS = [
    "VVVVVVVVVVVVVV",
    "VaaaaaaaaaaaaV",
    "VVVVVVVVVVVVVV",
    ".VB........bV.",
    ".VB........bV.",
    "..VB......bV..",
    "...VB....bV...",
    "....VB..bV....",
    ".....VBbV.....",
    ".....VbBV.....",
    "....Vb..BV....",
    "...Vb....BV...",
    "..Vb......BV..",
    ".Vb........BV.",
    ".Vb........BV.",
    "VVVVVVVVVVVVVV",
    "VAAAAAAAAAAAAV",
    "VVVVVVVVVVVVVV",
]


def inside(y: int) -> range:
    r = GLASS[y]
    if "." not in r[1:-1]:
        return range(0)
    a = max(i for i, c in enumerate(r) if c in "Bb" and i < 7) + 1
    b = min(i for i, c in enumerate(r) if c in "Bb" and i >= 7)
    return range(a, b)


def fill(g: list, ys) -> None:
    for y in ys:
        xs = list(inside(y))
        for i, x in enumerate(xs):
            g[y][x] = "R" if (i == 0 and y < 8) or (y == ys[0] and i % 3 == 1) else "r"


def bloody_hour():
    fr = []
    spec = [  # (góra – wiersze krwi, kropla/strumień – wiersze, dół – wiersze, błysk)
        ((4, 5, 6, 7), (), (14,), False),
        ((5, 6, 7), (8,), (14,), False),
        ((5, 6, 7), (9, 10, 11), (14,), False),
        ((6, 7), (10, 11, 12), (13, 14), True),
        ((6, 7), (11,), (12, 13, 14), True),
        ((6, 7), (), (12, 13, 14), False),
    ]
    for top, drop, bot, flash in spec:
        g = [list(r) for r in GLASS]
        fill(g, top)
        fill(g, bot)
        for y in drop:
            g[y][6 if y != 9 else 7] = "R" if y == drop[0] else "r"
        if flash:
            for y in range(3, 15):
                for x in range(14):
                    if g[y][x] == "B":
                        g[y][x] = "R"
            for x in range(1, 13):
                g[1][x] = "B" if g[1][x] == "a" else g[1][x]
        fr.append(g)
    anim("years", "bloody_hour", fr, 12, False, "Krwawa Godzina · toast",
         "Godło toastu +1 YEAR: klepsydra 14×18 z krwią (kolor waluty, nie gore). kl. 0 góra pełna; kropla przez szyjkę; "
         "kl. 3 = hit (szkło błyska alarm, +1 YEAR); ostatnia = dół napełniony (stan końcowy). Ogranicz ruch = ostatnia.",
         hit=3, durations=[3, 1, 1, 2, 2, 4], scale=8)


# ---------------------------------------------------------------- piasek do demona

def h01(x: int, y: int, s: int = 0) -> float:
    """Deterministyczny szum 0..1 (grafika, nie logika – bez Rng)."""
    n = (x * 374761393 + y * 668265263 + s * 2147483647) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFF) / 65535.0


def grain(g: list, x: int, y: int, big: bool, lit: bool) -> None:
    put(g, x, y, "B" if lit else "F")
    if big:
        put(g, x, y + 1, "f")
        put(g, x + 1, y, "F")
        put(g, x + 1, y + 1, "f")


def sand_to_demon():
    W, H = 32, 16
    hx, hy = 3, 9             # głowa (kierunek lotu: w lewo, lekko w dół)
    trail = [3, 8, 14, 20, 26, 28, 20, 8]      # długość smugi w kolejnych klatkach
    HEAD = ["..FFf.", ".FBFFf", "FFFfFf", ".fFFf.", "..ff.."]  # zbity kłąb 6×5
    fr = []
    for k in range(8):
        g = blank(W, H)
        # smuga: ziarna wzdłuż prostej rosnącej w prawo (nachylenie ≈ 0,15), gęstsze przy głowie, drżą co klatkę
        L = trail[k]
        for i in range(L):
            d = 5 + int((h01(i, k, 3) ** 1.6) * L)
            if d >= W - 2:
                continue
            x = hx + d
            y = hy + 1 - int(d * 0.15) + int(h01(i, k, 7) * 3) - 1
            if k >= 6:
                y += 2 * (k - 5)
            grain(g, x, max(0, min(H - 2, y)), h01(i, k, 5) > 0.7, h01(i, k, 11) > 0.88)
        if k <= 5:
            # głowa: kłąb z obrysem void od czoła i dołu; ziarna w kłębie „toczą się” (blik wędruje)
            for y, r in enumerate(HEAD):
                for x, c in enumerate(r):
                    if c != ".":
                        put(g, hx + x, hy + y - 1, c)
            for y, r in enumerate(HEAD):
                x0 = r.index(next(ch for ch in r if ch != "."))
                put(g, hx + x0 - 1, hy + y - 1, "V")
            for x in range(2, 5):
                put(g, hx + x, hy + 4, "V")
            put(g, hx + 1 + k % 4, hy + (k // 2) % 3, "B")
        else:
            # kłąb rozpada się i opada w paszczę
            for i in range(10 if k == 6 else 5):
                x = hx + int(h01(i, k, 9) * (6 if k == 6 else 3)) - (k - 6)
                y = hy + int(h01(i, k, 19) * 3) + (k - 5) * 2
                grain(g, max(0, x), min(y, H - 2), i % 3 == 0, i == 0)
        fr.append(g)
    anim("years", "sand_to_demon", fr, 12, False, "Lata · piasek do demona",
         "Kometa ziaren flesh 32×16 (×4 jak demon), głowa po lewej w (3, 9). Scena przesuwa SandFx skokami: klatka i = "
         "lerp(licznik Lat w HUD, paszcza demona, i/7), zaokrąglona do siatki ×4 – bez tweena. kl. 0 = zbity kłąb, "
         "1–5 smuga rośnie, 6–7 kłąb opada w paszczę; kl. 7 = hit (licznik skokowo 100 → 90). Ogranicz ruch: SandFx ukryty.",
         hit=7, durations=[1] * 8, scale=6)


# ---------------------------------------------------------------- oko Niepokoju

def unrest():
    eyes = [grid(f"icon_unrest_{i}") for i in range(5)]
    for n in range(1, 5):
        if n == 1:
            fr, dur, hit = [eyes[0], eyes[1], eyes[0], eyes[1]], [3, 1, 1, 4], 3
        else:
            fr, dur, hit = [eyes[n - 1], eyes[0], eyes[n]], [3, 1, 5], 2
        anim("unrest", f"to_{n}", fr, 8, False, f"Niepokój · etap {n}",
             f"Oko Niepokoju z icon_unrest_{n - 1} do icon_unrest_{n}: "
             + ("drgnięcie powieki (0/1/0/1)" if n == 1 else "mrugnięcie (icon_unrest_0) i otwarcie")
             + f"; hit = kl. {hit} (nowy etap). Ostatnia = icon_unrest_{n}. Ogranicz ruch = ostatnia.",
             hit=hit, durations=dur, scale=8)


# ---------------------------------------------------------------- demon mówi

def counter_frame(g: list) -> list:
    return [list(r) for r in g] + [["."] * len(g[0])]   # kadr 74×81 jak demon_counter idle (stopka kołysania)


def demon_counter_talk():
    base = grid("demon_counter_centre")
    op = counter_frame(base)
    for x in range(31, 43):                      # paszcza rozwarta: wiersz 49 pusty, kły górne zwisają
        op[49][x] = "B" if x in (33, 40) else "V"
        op[50][x] = "b" if x in (34, 39) else "V"     # dolne kły, paszcza 2 px
    for x in (30, 43):                           # piasek z oczodołów 1 px niżej
        if op[28][x] == "b":
            op[28][x] = "V"
            op[29][x] = "b"
    anim("demon_counter", "talk", [counter_frame(base), op], 4, True, "Demon za Ladą · mówi (Scena)",
         "demon_scene_talk z kamienia M9: kl. 0 = demon_counter_centre; kl. 1 = paszcza rozwarta 2 px (wiersze 49–50, "
         "górne kły zwisają, dolne sterczą), piasek z oczodołów 1 px niżej. Gra tylko, gdy dymek pisze. Ogranicz ruch = kl. 0.", scale=3)


def demon_counter_angry_talk():
    base = grid("demon_counter_angry")
    op = counter_frame(base)
    for x in range(31, 43):                      # krzyk: górne zęby zostają, pod nimi czerń, dolne zęby na brodzie
        op[50][x] = "V"
    for x in range(31, 42):
        op[51][x] = "B" if x % 2 == 1 else "V"
    anim("demon_counter", "angry_talk", [counter_frame(base), op], 4, True, "Demon za Ladą · zdenerwowany mówi",
         "Koniec gry (D11): kl. 0 = demon_counter_angry; kl. 1 = paszcza rozwarta (górne zęby w wierszu 49, czerń w 50, "
         "dolne zęby w 51). Gra, gdy dymek pisze. Ogranicz ruch = kl. 0.", scale=3)


def demon_avatar_angry_talk():
    base = grid("demon_portrait_angry")
    op = [list(r) for r in base]
    op[13] = list(".....VfVVVVVVDV.....")
    op[14] = list("......VfBVVBDV......")
    anim("demon_avatar", "angry_talk", [base, op], 4, True, "Demon · zdenerwowany mówi (awatar)",
         "Awatar 20×20 dolnego paska przy końcu gry: kl. 0 = demon_portrait_angry; kl. 1 = szczęka 1 px w dół (jak talk). "
         "Ogranicz ruch = kl. 0.", scale=8)


def main() -> None:
    for s in SHACKLES:
        shackle_lock(f"icon_shackle_{s}", False)
    for s in FINALS:
        shackle_lock(f"icon_final_{s}", True)
    years_tick()
    bloody_hour()
    sand_to_demon()
    unrest()
    demon_counter_talk()
    demon_counter_angry_talk()
    demon_avatar_angry_talk()
    print(" ".join(str(p.relative_to(ROOT)) for p in OUT))


if __name__ == "__main__":
    main()
