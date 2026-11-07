"""M9 faza A (Grafik): siatki pikseli Lat, Kajdan, Niepokoju, Kręgu i demona do Sceny / końca gry.

Generuje art/src/<id>.json (format grid_to_png.py) – PNG robi potem:
  python3 tools/art/grid_to_png.py art/src/<id>.json --preview 8

Zasady (00_styl_i_zasady §5): obrys 1 px `void` dodawany automatycznie wokół każdego kształtu (`outline`),
światło z lewej-góry, tylko tokeny, bez alfy poza 0/255. Wszystko robocze (placeholder).

- icon_shackle_<id> 16×16 (×2 = 32 px w HUD i na karcie ×4): symbol stylu + żelazna obręcz z nitami u dołu
  (wspólny znak „Kajdany”). Ramkę tagu (`blood`) rysuje scena, nie PNG.
- icon_final_<id> 24×24 (×2 = 48 px): Ostatnie Kajdany – większy symbol, gruba obręcz z kłódką; ramkę `alarm`
  rysuje scena.
- icon_unrest_0..4 16×16: oko demona – Spokój, Czujność, Niepokój, Gniew, Furia (etykiety ze SLOWNIK).
- icon_circle 24×24: Krąg – lej schodkami w dół (numer Kręgu pisze UI fontem).
- shackle_card_frame 120×172 (×2 = 240×344): karta Kajdan we wzorze Karty Losu, ramka `blood`, okno ilustracji
  108×72 (6, 6), ogniwa łańcucha w górnych rogach.
- demon_counter_angry 74×80 (×4 w Scenie / końcu gry): z demon_counter_centre – brwi w dół, oczy `alarm`
  (zagrożenie), zaciśnięte zęby; demon_portrait_angry 20×20 (awatar dolnego paska).
"""
from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art/src"

LEGEND = {".": None, "V": "void", "v": "void-2", "A": "panel", "a": "ash-light", "B": "bone", "b": "bone-shade",
          "F": "flesh", "f": "flesh-dark", "R": "alarm", "r": "blood", "D": "scab", "G": "grace", "g": "grace-dark"}


class Canvas:
    def __init__(self, w: int, h: int):
        self.w, self.h = w, h
        self.px = [["."] * w for _ in range(h)]

    def put(self, x: int, y: int, c: str) -> None:
        if 0 <= x < self.w and 0 <= y < self.h and c != ".":
            self.px[y][x] = c

    def stamp(self, rows: list[str], x: int, y: int) -> None:
        for j, row in enumerate(rows):
            for i, c in enumerate(row):
                self.put(x + i, y + j, c)

    def stamp_center(self, rows: list[str], y: int) -> None:
        w = max(len(r) for r in rows)
        self.stamp(rows, (self.w - w) // 2, y)

    def outline(self) -> None:
        add = []
        for y in range(self.h):
            for x in range(self.w):
                if self.px[y][x] != ".":
                    continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    xx, yy = x + dx, y + dy
                    if 0 <= xx < self.w and 0 <= yy < self.h and self.px[yy][xx] not in (".", "V"):
                        add.append((x, y))
                        break
        for x, y in add:
            self.px[y][x] = "V"

    def rows(self) -> list[str]:
        return ["".join(r) for r in self.px]


def write(id_: str, out: str, rows: list[str] | list[list[str]], note: str) -> None:
    frames = rows if rows and isinstance(rows[0], list) else [rows]
    used = {c for fr in frames for r in fr for c in r}
    legend = {k: v for k, v in LEGEND.items() if k in used or k == "."}
    data = {"id": id_, "out": out, "note": note, "legend": legend, "frames": frames}
    (SRC / f"{id_}.json").write_text(json.dumps(data, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")


# --- Kajdany 16×16 -------------------------------------------------------------------------------------------
# Symbole bez obrysu (obrys dodaje outline), szer. ≤ 12, wys. ≤ 9 (wiersze 1–9); obręcz w wierszach 11–13.
BAND_16 = [
    "aaaaaaaaaaaa",
    "AfAAAAAAAAfA",
    "vvvvvvvvvvvv",
]

SYM_16 = {
    # time – Ciężki Piasek: klepsydra z pełnym, ciężkim dołem
    "heavy_sand": [
        "FFFFFFFFFF",
        "ffffffffff",
        ".bFFFFFFb.",
        "..bFFFFb..",
        "...bFFb...",
        "..bFFFFb..",
        ".bFFFFFFb.",
        "FFFFFFFFFF",
        "ffffffffff",
    ],
    # time – Krótszy Lont: ogarek świecy z krótkim knotem i iskrą
    "short_fuse": [
        "....B.....",
        "...BFB....",
        "....F.....",
        "....f.....",
        "..BBBbb...",
        "..BBbbb...",
        "..Bbbbf...",
        ".fFFFFff..",
        ".ffffffD..",
    ],
    # economy – Lichwa: stos monet przechylony, moneta spada
    "usury": [
        "......bB..",
        ".....bBBb.",
        "......bb..",
        "..bBBBBb..",
        "..ffffff..",
        ".bBBBBBBb.",
        ".ffffffff.",
        "bBBBBBBBBb",
        "ffffffffff",
    ],
    # economy – Złodziej Lat: szpon chwyta ikonę Lat (piasek `alarm` = lata)
    "year_thief": [
        "..ff.ff...",
        ".fFffFff..",
        ".fF.ffF...",
        "..ffFff...",
        "...fbbf...",
        "...bRRb...",
        "....bb....",
        "...bBBb...",
        "..AAAAAA..",
    ],
    # kill – Wyschnięte Żyły: pęknięta, pusta kropla
    "dry_veins": [
        "....DD....",
        "....DD....",
        "...DvvD...",
        "...DvDD...",
        "..DvvvDD..",
        "..DvDvvD..",
        "..DvvDvD..",
        "...DvvD...",
        "....DD....",
    ],
    # kill – Tępe Ostrza: tasak z wyszczerbionym ostrzem
    "dull_blades": [
        "aaaaaaa...",
        "aAAAAAAa..",
        "aAAAAAAA..",
        "a.AA.AAA..",
        "...a..AA..",
        "......ff..",
        "......Ff..",
        "......Ff..",
        "......ff..",
    ],
    # spare – Zimny Chór: pęknięty dzwon
    "cold_choir": [
        "....ff....",
        "...bBBb...",
        "..bBBbbb..",
        "..bBvbbb..",
        "..bBbvbb..",
        ".bBBbbvbb.",
        "bBBbbbbbbf",
        "ffffffffff",
        "....bb....",
    ],
    # gamble – Fałszywe Koperty: koperta z lakiem krwi
    "forged_envelopes": [
        "..........",
        "bBBBBBBBBb",
        "bbBBBBBBbf",
        "bfbBBBBbff",
        "bffbrrbfff",
        "bffrrrrfff",
        "bfffrrffff",
        "ffffffffff",
        "..........",
    ],
    # gamble – Krzywa Kość: przechylona kostka
    "crooked_die": [
        "...BB.....",
        "..BBBBB...",
        ".BBvBBBBb.",
        "BBBBBBvBbb",
        ".BBBvBBbbb",
        "..bBBBbbvb",
        "...bbbbbbf",
        "....bbbff.",
        ".....bf...",
    ],
    # automation – Zardzewiałe Tryby: zębatka w rdzy
    "rusted_gears": [
        "...f..f...",
        "..fFFFFf..",
        ".fFFffFFf.",
        "..Ff..fF..",
        "fFF....fFf",
        "..Ff..fF..",
        ".fFFffFff.",
        "..fFFFff..",
        "...f..f...",
    ],
    # automation – Głuchy Kat: kaptur Kata, oczy `alarm` (kanon: oczy Kata)
    "deaf_executioner": [
        "...DDDD...",
        "..DrrrrD..",
        ".DrrrrrrD.",
        ".DrVrrVrD.",
        ".DrRrrRrD.",
        ".DrrrrrrD.",
        ".DDrrrrDD.",
        "DDDDDDDDDD",
        "..........",
    ],
    # automation – Ślepy Spowiednik: zamknięta księga, zgaszony ognik łaski
    "blind_confessor": [
        "....g.....",
        "...gg.....",
        "....g.....",
        ".fFFFFFFf.",
        ".FbBBBBbF.",
        ".FbBBBBbF.",
        ".FbbbbbbF.",
        ".fFFFFFFf.",
        "..........",
    ],
}

SHACKLE_TAG = {
    "heavy_sand": "time", "short_fuse": "time", "usury": "economy", "year_thief": "economy",
    "dry_veins": "kill", "dull_blades": "kill", "cold_choir": "spare", "forged_envelopes": "gamble",
    "crooked_die": "gamble", "rusted_gears": "automation", "deaf_executioner": "automation",
    "blind_confessor": "automation",
}


def shackle_16(sym: list[str]) -> list[str]:
    c = Canvas(16, 16)
    c.stamp_center(sym, 1)
    c.stamp(BAND_16, 2, 11)
    c.outline()
    return c.rows()


# --- Ostatnie Kajdany 24×24 ----------------------------------------------------------------------------------
BAND_24 = [
    "aaaaaaaaaaaaaaaaaa",
    "AfAAAAAAAAAAAAAAfA",
    "AAAAAAAAAAAAAAAAAA",
    "vvvvvvvvvvvvvvvvvv",
]
LOCK_24 = [
    "..aaaa..",
    ".a....a.",
    ".a....a.",
    "FFFFFFFF",
    "FfffffDf",
    "FffVVfDf",
    "FfffVfDf",
    "ffffffDD",
]

SYM_24 = {
    # Pęknięta Klepsydra – szkło pęknięte, piasek ucieka
    "cracked_glass": [
        "FFFFFFFFFFFFFF",
        "ffffffffffffff",
        ".bFFFFFFFFFFb.",
        "..bFFFFFFFFb..",
        "...bFFFFvFb...",
        "....bFFvFb....",
        ".....bvFb.....",
        "....bv..vb....",
        "...bv.F...b...",
        "..b...F....b..",
        ".bFF..F..FFFb.",
        "ffffffffffffff",
    ],
    # Zamknięta Rzeźnia – skrzyżowane tasaki
    "slaughterhouse_shut": [
        "aaaa........aaaa",
        "aAAAa......aAAAa",
        ".aAAAa....aAAAa.",
        "..aAAAa..aAAAa..",
        "...aAAAaaAAAa...",
        "....aAAAAAAa....",
        ".....aAAAAa.....",
        "....ffAAAAff....",
        "...Fff.aa.ffF...",
        "..Fff......ffF..",
        ".Fff........ffF.",
        "ff............ff",
    ],
    # Głusi Grzesznicy – maska ofiary z zaszytymi uszami
    "deaf_sinners": [
        "....bBBBBBb....",
        "...bBBBBBBBb...",
        "..bBBBBBBBBBb..",
        "DbBBvvBBBvvBbD.",
        "DbBBvvBBBvvBbD.",
        "DbBBBBBBBBBBbD.",
        "..bBBBBBBBBBb..",
        "..bBBBDDDBBbb..",
        "...bBBBBBBbb...",
        "....bbbbbbb....",
        "...............",
        "...............",
    ],
    # Demon nie gra – koperta przewiązana łańcuchem
    "house_closed": [
        "................",
        "bBBBBBBBBBBBBBBb",
        "bbBBBBBBBBBBBBbf",
        "bfbBBBBBBBBBBbff",
        "aaaaaaaaaaaaaaaa",
        "AfAAAAAAAAAAAAfA",
        "bffffbBrrBbffff.",
        "bfffffrrrrfffff.",
        "bffffffrrffffff.",
        "ffffffffffffffff",
        "................",
        "................",
    ],
    # Bunt – kaptur pomocnika i odrzucony tasak
    "mutiny": [
        "....DDDDD.......",
        "...DrrrrrD......",
        "..DrrrrrrrD.....",
        "..DrVrrrVrD.....",
        "..DrrrrrrrD.....",
        "..DDrrrrrDD.....",
        ".DDDDDDDDDDD....",
        "..........aaaa..",
        ".........aAAAA..",
        "........aAAAA...",
        "......ffaAA.....",
        ".....ff.........",
    ],
    # Wyschnięte Źródło – klepsydra Naznaczonego bez piasku, pęknięta
    "dry_spring": [
        "FFFFFFFFFFFF",
        "ffffffffffff",
        ".bvvvvvvvvb.",
        "..bvvvvvvb..",
        "...bvvvvb...",
        "....bvvb....",
        "....bvvb....",
        "...bvvbvb...",
        "..bvvvvbvb..",
        ".bvvvvvvvvb.",
        "FFFFFFFFFFFF",
        "ffffffffffff",
    ],
}

FINAL_TAG = {"cracked_glass": "default", "slaughterhouse_shut": "kill", "deaf_sinners": "spare",
             "house_closed": "gamble", "mutiny": "automation", "dry_spring": "time"}


def final_24(sym: list[str]) -> list[str]:
    c = Canvas(24, 24)
    c.stamp_center(sym, 1)
    c.stamp(BAND_24, 3, 14)
    c.stamp(LOCK_24, 8, 15)
    c.outline()
    return c.rows()


# --- Niepokój Demona 16×16: oko ---------------------------------------------------------------------------
UNREST = {
    0: ["..............", "..............", "..............", "..ffffffffff..", ".fFFFFFFFFFFf.",
        "..DDDDDDDDDD..", "..............", ".............."],  # Spokój – zamknięte
    1: ["..............", "..............", "...ffffffff...", ".fFFbbbbbbFFf.", "fFbbbvvvbbbFf.",
        ".DDDDDDDDDDDD.", "..............", ".............."],  # Czujność – przymknięte
    2: ["..............", "...ffffffff...", ".ffbbbbbbbbff.", "fbbbbvvvvbbbbf", "fbbbbvBBvbbbbf",
        ".fbbbbvvbbbbf.", "...DDDDDDDD...", ".............."],  # Niepokój – otwarte
    3: ["..DD......DD..", "...DDffffDD...", ".ffbbbbbbbbff.", "fbbbbrrrrbbbbf", "fbbbbrVVrbbbbf",
        ".fbbbbrrbbbbf.", "...DDDDDDDD...", ".............."],  # Gniew – brwi, tęczówka krwi
    4: [".DDD......DDD.", "...DDDffDDD...", ".fbbrbbbbrbbf.", "fbbbbRRRRbbbbf", "frbbbRVVRbbbrf",
        ".fbbrbRRbrbbf.", "...DDDDDDDD...", ".............."],  # Furia – wytrzeszcz, żyłki, `alarm`
}


def unrest_16(rows: list[str]) -> list[str]:
    c = Canvas(16, 16)
    c.stamp_center(rows, 4)
    c.outline()
    return c.rows()


# --- Krąg 24×24: lej schodkami ------------------------------------------------------------------------------
def circle_24() -> list[str]:
    c = Canvas(24, 24)
    rings = [(11, "a"), (9, "A"), (7, "v"), (5, "D"), (3, "r"), (1, "V")]
    cx, cy = 11.5, 11.5
    for r, col in rings:
        for y in range(24):
            for x in range(24):
                dx, dy = abs(x - cx), abs(y - cy)
                # „schodkowy” okrąg: metryka mieszana (ośmiokąt) – bez AA
                d = max(dx, dy, (dx + dy) * 0.72)
                if d <= r + 0.5:
                    c.px[y][x] = col
    # blik lewej-góry na zewnętrznym pierścieniu
    for y in range(24):
        for x in range(24):
            if c.px[y][x] == "a" and (x + y) > 23:
                c.px[y][x] = "f"
    c.outline()
    return c.rows()


# --- Karta Kajdan 120×172 ----------------------------------------------------------------------------------
def card_frame() -> list[str]:
    W, H = 120, 172
    c = Canvas(W, H)
    for y in range(H):
        for x in range(W):
            if x == 0 or y == 0 or x == W - 1 or y == H - 1:
                ch = "V"
            elif x <= 2 or y <= 2 or x >= W - 3 or y >= H - 3:
                ch = "r"
            elif x == 3 or y == 3 or x == W - 4 or y == H - 4:
                ch = "D"
            else:
                ch = "v"
            c.px[y][x] = ch
    # blik `alarm`? nie – blik ramki krwi z lewej-góry: `blood` → jaśniejszy wiersz `bone-shade` nie pasuje; zostaje
    # twarda ramka jak ramki rzadkości; okno ilustracji 108×72 w (6, 6): void + krawędź scab
    for y in range(6, 78):
        for x in range(6, 114):
            edge = x == 6 or y == 6 or x == 113 or y == 77
            c.px[y][x] = "D" if edge else "V"
    # ogniwa łańcucha w górnych rogach okna (żelazo)
    link = [".aaa.", "a...a", "a...a", ".AAA."]
    for x0 in (8, 107):
        c.stamp(link, x0, 8)
        c.stamp(link, x0, 11)
    return c.rows()


# --- Demon zdenerwowany ------------------------------------------------------------------------------------
def demon_angry() -> list[str]:
    src = json.loads((SRC / "demon_counter_centre.json").read_text(encoding="utf-8"))
    rows = [list(r) for r in src["frames"][0]]
    # brwi: wewnętrzne końce opadają do nosa (scab nachodzi na górę oczodołów), zewnętrzne w górę
    for x, y in ((31, 23), (32, 23), (33, 23), (32, 24), (33, 24), (33, 25), (27, 21), (28, 21),
                 (40, 23), (41, 23), (42, 23), (40, 24), (41, 24), (40, 25), (45, 21), (46, 21)):
        rows[y][x] = "D"
    # oczy: źrenice `alarm` (zagrożenie) 1×2
    for x in (30, 43):
        rows[27][x] = "R"
        rows[28][x] = "R"
    # usta: wyszczerzone zęby – na linii ust (wiersz 48) i pod nią
    for x in range(31, 43):
        rows[48][x] = "V"
        rows[49][x] = "B" if x % 2 else "V"
    return ["".join(r) for r in rows]


def portrait_angry() -> list[str]:
    src = json.loads((SRC / "demon_portrait.json").read_text(encoding="utf-8"))
    rows = [list(r) for r in src["frames"][0]]
    # oczy (wiersz 9): źrenice `alarm`; brwi w dół (wiersz 8 – scab przy nosie)
    rows[9][5] = "R"
    rows[9][14] = "R"
    rows[8][8] = "D"
    rows[8][11] = "D"
    rows[7][6] = "D"
    rows[7][13] = "D"
    return ["".join(r) for r in rows]


def main() -> None:
    for sid, sym in SYM_16.items():
        write(f"icon_shackle_{sid}", f"assets/sprites/ui/shackles/icon_shackle_{sid}.png", shackle_16(sym),
              f"Kajdany {sid} (tag {SHACKLE_TAG[sid]}) 16×16 ×2 – symbol + obręcz; ramkę `blood` rysuje scena (M9, placeholder)")
    for sid, sym in SYM_24.items():
        write(f"icon_final_{sid}", f"assets/sprites/ui/shackles/icon_final_{sid}.png", final_24(sym),
              f"Ostatnie Kajdany {sid} (top tag {FINAL_TAG[sid]}) 24×24 ×2 – obręcz z kłódką; ramkę `alarm` rysuje scena (M9)")
    names = ["calm", "watchful", "uneasy", "wrathful", "furious"]
    for i, rows in UNREST.items():
        write(f"icon_unrest_{i}", f"assets/sprites/ui/shackles/icon_unrest_{i}.png", unrest_16(rows),
              f"Niepokój Demona etap {i} ({names[i]}) – oko demona 16×16 ×2 (M9)")
    write("icon_circle", "assets/sprites/ui/shackles/icon_circle.png", circle_24(),
          "Krąg – lej schodkami 24×24 (×4 na ekranie NEW CIRCLE UNLOCKED); numer Kręgu pisze UI (M9)")
    write("shackle_card_frame", "assets/sprites/cards/shackle_card_frame.png", card_frame(),
          "Karta Kajdan 120×172 ×2 = 240×344 (wzór Karty Losu): ramka `blood`, okno ilustracji 108×72 w (6,6) (M9)")
    write("demon_counter_angry", "assets/sprites/characters/demon_counter_angry.png", demon_angry(),
          "Demon zdenerwowany (D11) z demon_counter_centre: brwi w dół, oczy `alarm`, zaciśnięte zęby; 74×80 ×4 (M9)")
    write("demon_portrait_angry", "assets/sprites/characters/demon_portrait_angry.png", portrait_angry(),
          "Awatar demona zdenerwowanego 20×20 (dolny pasek, koniec gry) (M9)")


if __name__ == "__main__":
    main()
