"""Generator klatek animacji Spowiednika HD (confessor_hd).

Uruchom: python3 art/anim/confessor_hd/_gen.py, potem tools/art/anim.py build dla każdego JSON-a.

Źródło: art/src/char_confessor_hd.json (32×48). Warstwy wycinane z siatki bazowej:
  góra (kaptur z twarzą, szata do wiersza 31, rękawy), księga z dłońmi (x4–27 y19–31) i zakładką (x15–17 y32–36),
  dół szaty (wiersze 32–47, stoi). Pod księgą szata odtworzona z wiersza 18 (widać ją, gdy księga się unosi).
Kolory łaski GRACE/grace_dark (G/g, D-008) wyłącznie na świetle: ognik, rozświetlone strony, promień.
Stopy (dół szaty) zawsze w tym samym miejscu; nad kapturem zapas na promień.
"""
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
SRC = json.loads((ROOT / "art/src/char_confessor_hd.json").read_text(encoding="utf-8"))["frames"][0]
SW, SH = 32, 48
TOP = 16                       # zapas nad kapturem na promień łaski
W, H = SW, SH + TOP
OY = TOP


def g(x, y):
    return SRC[y][x] if 0 <= x < SW and 0 <= y < SH else "."


def in_book(x, y):
    return (6 <= x <= 25 and 19 <= y <= 31) or ((4 <= x <= 7 or 24 <= x <= 27) and 28 <= y <= 31)


BOOKMARK = {(16, 32): "r", (16, 33): "r", (16, 34): "r", (16, 35): "r", (17, 35): "V", (16, 36): "V"}
FLAME_BOX = [(x, y) for y in range(12, 18) for x in range(14, 18)]

# szata pod księgą: wzór wiersza 18 (x6–25)
ROBE_ROW = {x: g(x, 18) for x in range(6, 26)}
ROBE_ROW[6] = "V"; ROBE_ROW[25] = "V"

UPPER, BOOK, LOWER = {}, {}, {}
for y in range(SH):
    for x in range(SW):
        ch = g(x, y)
        if y <= 31:
            if in_book(x, y):
                if ch != ".":
                    BOOK[(x, y)] = ch
                if 6 <= x <= 25:
                    UPPER[(x, y)] = ROBE_ROW[x]
            elif ch != ".":
                UPPER[(x, y)] = ch
        else:
            if (x, y) in BOOKMARK:
                BOOK[(x, y)] = BOOKMARK[(x, y)]
                ch = "A" if (x, y) != (16, 36) else "V"
            if ch != ".":
                LOWER[(x, y)] = ch
# oczyszczony ognik (tło szaty) – kształt ognika rysowany osobno
for (x, y) in FLAME_BOX:
    if y >= 13 and UPPER.get((x, y)) in ("G", "g"):
        UPPER[(x, y)] = "A"
UPPER[(16, 12)] = "V"

# kształty ognika (x14–17, y12–17); wiersz 12 = brzeg kaptura
FLAMES = {
    "base": ["VVgV", "AGAA", "AGGA", "gGGg", "gGGg", "AggA"],
    "tall": ["VgVV", "AGgA", "GGGA", "gGGg", "AGGg", "AggA"],
    "low":  ["VVVV", "AAAA", "AgGA", "gGGg", "gGGg", "AggA"],
    "right": ["VVVg", "AAGA", "AGGA", "gGGg", "gGGA", "AggA"],
    "big":  ["VgGV", "gGGg", "GGGG", "GGGG", "gGGg", "AggA"],
}


def blank():
    return [["."] * W for _ in range(H)]


def put(c, x, y, ch):
    if 0 <= x < W and 0 <= y < H and ch != ".":
        c[y][x] = ch


def stamp(c, layer, dy=0):
    for (x, y), ch in layer.items():
        put(c, x, y + OY + dy, ch)


def flame(c, kind, dy=0):
    for j, r in enumerate(FLAMES[kind]):
        for i, ch in enumerate(r):
            put(c, 14 + i, 12 + j + OY + dy, ch)


def book_layer(glow=0, page_lift=0):
    """glow: 0 brak, 1 tekst przygasa (f→b), 2 tekst świeci (f→g, B bez zmian), 3 strony płoną łaską (f→G, b→g).
    page_lift: 0/1/2 – róg prawej kartki uniesiony."""
    b = dict(BOOK)
    for (x, y), ch in list(b.items()):
        page = (8 <= x <= 14 or 17 <= x <= 23) and 21 <= y <= 28
        if not page:
            continue
        if glow == 1 and ch == "f":
            b[(x, y)] = "b"
        elif glow == 2 and ch == "f":
            b[(x, y)] = "g"
        elif glow == 3:
            b[(x, y)] = {"f": "G", "b": "g", "r": "r"}.get(ch, ch)
    if page_lift == 1:
        for x, ch in zip(range(21, 24), "bBB"):
            b[(x, 20)] = ch
    elif page_lift == 2:
        for x, ch in zip(range(20, 25), "VVVV"):
            b[(x, 18)] = ch if x != 20 else "."
        for x, ch in zip(range(20, 25), "VbBBV"):
            b[(x, 19)] = ch
        for x, ch in zip(range(20, 24), "bBBB"):
            b[(x, 20)] = ch
        b[(21, 21)] = "b"
    return {k: v for k, v in b.items() if v != "."}


def beam(c, top_y, bottom_y, width=2, sparks=()):
    """Promień łaski: rdzeń GRACE (x15–16), brzegi grace_dark; iskry g."""
    for y in range(top_y, bottom_y + 1):
        for x in range(15, 17):
            put(c, x, y, "G")
        if width >= 2:
            put(c, 14, y, "g"); put(c, 17, y, "g")
        if width >= 3 and y % 2 == 0:
            put(c, 13, y, "g"); put(c, 18, y, "g")
    for (x, y) in sparks:
        put(c, x, y, "g")


def rays(c, y0, n):
    """Ukośne promienie z górnych rogów uniesionej księgi (w stronę od księgi)."""
    for k in range(n):
        if k % 2 == 0 or k < 2:
            put(c, 5 - k, y0 - 1 - k, "g")
            put(c, 26 + k, y0 - 1 - k, "g")


def fan(c, top, length, gaps=False):
    """Promienie łaski w przód: z grzbietu po skosie 45° w górę-lewo i w górę-prawo (obok twarzy)."""
    for k in range(length):
        if gaps and k % 3 == 2:
            continue
        ch = "G" if k < 3 else "g"
        put(c, 14 - k, top - 2 - k, ch)
        put(c, 17 + k, top - 2 - k, ch)


def aura(c, top):
    for x in range(6, 26, 2):
        put(c, x, top - 1, "g")


def frame(body_dy=0, lift=0, fl="base", glow=0, page_lift=0, beam_fx=None):
    c = blank()
    if beam_fx:
        beam_fx(c)                         # promień za postacią
    stamp(c, UPPER, body_dy)
    flame(c, fl, body_dy)
    stamp(c, LOWER)
    stamp(c, book_layer(glow, page_lift), body_dy - lift)
    return c


def idle():
    seq = [  # (dy, ognik, róg kartki, tiki)
        (0, "base", 0, 3),
        (0, "tall", 1, 2),
        (1, "right", 2, 3),
        (1, "low", 1, 2),
        (1, "tall", 0, 2),
        (0, "base", 0, 2),
    ]
    return [frame(dy, 0, f, 0, p) for dy, f, p, _ in seq], [d for *_, d in seq]


SPINE_TOP = 19 + OY   # górny brzeg księgi w bazie (kanwas)


def spare():
    fr, dur = [], []
    fr.append(frame()); dur.append(2)                                   # 0 poza bazowa
    fr.append(frame(1, 0, "low", 0)); dur.append(3)                     # 1 przygotowanie: pochyla się, ognik przygasa
    fr.append(frame(0, 3, "big", 1)); dur.append(2)                     # 2 unosi księgę, ognik rośnie
    lift = 6
    top = SPINE_TOP - lift
    c = frame(0, lift, "big", 2)
    put(c, 15, top - 1, "G"); put(c, 16, top - 1, "G"); put(c, 15, top - 2, "g"); put(c, 16, top - 2, "g")
    fr.append(c); dur.append(2)                                           # 3 strony się rozświetlają, iskra na grzbiecie

    def hit_fx(c):
        beam(c, 0, top, 3, sparks=[(11, 4), (20, 2), (12, 9), (19, 8), (10, 13), (21, 12)])
    def hit_front(c):
        aura(c, top)
        fan(c, top, 9)
        for x in (14, 15, 16, 17):
            put(c, x, top - 1, "G")
    c = frame(0, lift, "big", 3, beam_fx=hit_fx); hit_front(c)
    fr.append(c); dur.append(3)                                           # 4 UDERZENIE ŁASKI: pełny promień

    def hold_fx(c):
        beam(c, 0, top, 2, sparks=[(12, 1), (19, 0), (11, 7), (20, 5), (13, 11)])
    c = frame(0, lift, "big", 3, beam_fx=hold_fx); fan(c, top, 7, gaps=True)
    put(c, 15, top - 1, "G"); put(c, 16, top - 1, "G")
    fr.append(c); dur.append(4)                                           # 5 przytrzymanie
    c = frame(0, lift, "tall", 2, beam_fx=lambda c: [put(c, 15 + (y % 2), y, "g") for y in range(2, top + 1, 2)])
    fr.append(c); dur.append(2)                                           # 6 promień gaśnie
    fr.append(frame(0, 3, "right", 1, 1)); dur.append(2)                  # 7 księga opada, kartka dogania
    fr.append(frame(1, 1, "tall", 0, 2)); dur.append(2)                   # 8 dociąża (kartka jeszcze w górze)
    fr.append(frame()); dur.append(3)                                     # 9 poza bazowa
    return fr, dur


def grid(c):
    return ["".join(r) for r in c]


ANIMS = {
    "confessor_hd_idle": dict(name="idle", loop=True, fps=6, title="Idle HD",
                              note="Oddech 1 px (dół szaty stoi), ognik łaski zmienia kształt w każdej klatce, róg prawej kartki unosi się i opada z opóźnieniem."),
    "confessor_hd_spare": dict(name="spare", loop=False, fps=12, hit=4, title="Spare HD",
                               note="Pochylenie, ognik przygasa (2), uniesienie księgi (3), strony się rozświetlają (4), ocalenie: promień łaski z grzbietu, promienie i iskry (5), przytrzymanie (6), promień gaśnie i powrót z kartką doganiającą ruch (7–10)."),
}
BUILT = {"confessor_hd_idle": idle(), "confessor_hd_spare": spare()}

if __name__ == "__main__":
    f0 = grid(BUILT["confessor_hd_idle"][0][0])
    assert f0[OY:OY + SH] == SRC, "klatka 1 != poza bazowa"
    xs, ys = [], []
    for frames, _ in BUILT.values():
        for c in frames:
            for y, r in enumerate(c):
                for x, ch in enumerate(r):
                    if ch != ".":
                        xs.append(x); ys.append(y)
    x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys)
    for key, (frames, dur) in BUILT.items():
        m = ANIMS[key]
        data = {"id": key, "character": "confessor_hd", "animation": m["name"],
                "out": f"assets/anim/confessor_hd/{key}.png", "fps": m["fps"], "loop": m["loop"],
                "durations": dur}
        if m.get("hit") is not None:
            data["hit_frame"] = m["hit"]
        data["title"] = m["title"]
        data["note"] = m["note"]
        data["frames"] = [[r[x0:x1 + 1] for r in grid(c)[y0:y1 + 1]] for c in frames]
        (HERE / f"{key}.json").write_text(json.dumps(data, indent=1, ensure_ascii=False), encoding="utf-8")
    print("kadr", x1 - x0 + 1, "x", y1 - y0 + 1, "| siatka bazowa w kadrze: x", -x0, "y", OY - y0)
