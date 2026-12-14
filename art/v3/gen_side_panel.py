#!/usr/bin/env python3
"""Rama prawego panelu Piwnicy (paczka autora 19.11.2026 `borrowed-time-panel-boczny`, poprawki autora 19.11).

Źródło: master `art/v3/src/side-panel-frame-master.png` (= `grafiki/side-panel-frame.png` z paczki, 413×1080, pusta,
nieprzezroczysta). Kolory i piksele 1:1 – tylko cięcie, kopiowanie i powtarzanie wierszy (bez skalowania, bez filtrów).

Co robi (wiersze y = px mastera):
1. Góra (łuk z klepsydrą, timer, Krew | Dusze, chipy) bez zmian, z wyciętymi dwoma pasami gładkiego kamienia –
   `CUTS` (środek pasa Krew | Dusze i pas pod chipami), żeby nad czaszką zmieścił się przycisk BACKROOM.
2. Karty: wszystkie 6 = kopia ramki karty SCHEMATICS (wysoki obrazek + jeden pasek nazwy; bez czarnego paska
   stanu), rzędy zagęszczone do kroku `CARD_PITCH`; lewa kolumna kart przesunięta o `LEFT_DX`. Tło między kartami
   i pod nimi – kafelek gładkiego pasa spomiędzy rzędów mastera (`GAP_ROWS`), boczne kolumny z mastera
   (z dosztukowanymi wierszami gładkiej kolumny `COL_DUP`).
3. Pod kartami miejsce na przycisk BACKROOM (slot `backroom`, tabliczka 64 + cień 6).
4. Dół (łańcuchy, czaszka, sztandary) – ostatnie `BOTTOM_H` wierszy mastera bez zmian.
5. Lewy brzeg (poprawka autora 19.11): od wysokości chipów w dół ciemne tło na lewo od kolumny z ozdobami
   jest przezroczyste (`_clear_left`) – widać tam tło Piwnicy (pole gry sięga pod panel, `cellar.gd`).
   Kolumna, ozdoby, łańcuchy i ich czarny obrys zostają; kolory bez zmian (alfa tylko 0 / 255).

Wynik (assets/ui/side_panel/):
- `side-panel-top.png` 413×(1080 − BOTTOM_H) – góra + karty + miejsce na przycisk,
- `side-panel-fill.png` 413×FILL_H – pas powtarzany w pionie między górą a dołem, gdy okno jest wyższe niż 1080
  (aspect expand): boczne kolumny (gładki odcinek) + kamień z wnętrza pasa Krew | Dusze (kafle z lustrem), bez ozdób,
- `side-panel-bottom.png` 413×BOTTOM_H – dół przypięty do dołu ekranu,
- `side-panel-frame.png` 413×1080 – złożenie góra + dół (podgląd / wpis `side_panel_frame`),
- `side-panel-slots.json` – sloty [x, y, w, h] względem lewego górnego rogu panelu (dla góry).

Użycie: python3 art/v3/gen_side_panel.py
"""
import json
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, "art/v3/src/side-panel-frame-master.png")
SRC_SLOTS = os.path.join(ROOT, "art/v3/src/side-panel-slots-master.json")
OUT = os.path.join(ROOT, "assets/ui/side_panel")

W, H = 413, 1080
BOTTOM_H = 82  # łańcuchy + czaszka + sztandary (master y 998…1080)
CUTS = [(330, 344), (412, 420)]  # [od, do) – gładki kamień: środek pasa Krew | Dusze, pas pod chipami
CARDS_Y = 436  # master: górny obrys pierwszego rzędu kart
CARD_BLOCK = (236, 436, 386, 612)  # master: ramka karty SCHEMATICS z obrysem i cieniem (x0, y0, x1, y1)
LEFT_DX = -162  # lewa kolumna kart względem prawej (ramka 77 vs 239)
CARD_PITCH = 171  # krok rzędów (master ~189/194) – 3 px kamienia między ramkami
GAP_ROWS = (618, 619)  # master: jeden wiersz gładkiego pasa między 1. a 2. rzędem kart – kafelek tła (bez prążków)
INNER = (64, 392)  # wnętrze między bocznymi kolumnami
COL_DUP = (660, 708)  # master: gładki odcinek bocznych kolumn (dosztukowanie i pas fill)
FILL_H = COL_DUP[1] - COL_DUP[0]
FILL_STONE = (80, 313, 345, 361)  # master: kamień z wnętrza pasa Krew | Dusze (x0, y0, x1, y1) – tło pasa fill
KEEP_LAST = 14  # ostatnie wiersze góry bez kafelka – początek łańcuchów (styk z dołem), zakrywa je przycisk
BUTTON_GAP = 2  # od dolnej krawędzi bloku ostatniej karty do tabliczki BACKROOM
BUTTON_H = 70
CLEAR_MAX_X = 40  # lewy brzeg: najdalej tyle px od lewej krawędzi panelu (kolumna zaczyna się ok. x 27)
CLEAR_LUM = 34  # piksel jaśniejszy = kolumna / ozdoba (tło ma ~0–28)
CLEAR_MEDIAN = 9  # okno mediany granicy (wiersze)
CLEAR_OUTLINE = 2  # tyle ciemnych px tuż przed kolumną zostaje jako jej obrys  # PlaqueButton: tabliczka 64 + cień 6
# sloty karty SCHEMATICS w masterze (rama z paczki): karta, obrazek, pasek nazwy
SCHEM = {"": (242, 441, 137, 163), "_img": (247, 445, 127, 129), "_label": (249, 576, 123, 26)}
CARDS = [["build", "schematics"], ["helpers", "demon"], ["envelopes", "machine"]]


def _rows(img: Image.Image, y0: int, y1: int, x0: int = 0, x1: int = W) -> Image.Image:
    return img.crop((x0, y0, x1, y1))


def _lum(p: tuple) -> float:
    return (p[0] * 3 + p[1] * 6 + p[2]) / 10


def _clear_left(img: Image.Image, y_from: int = 0) -> Image.Image:
    """RGBA: w każdym wierszu od `y_from` ciemne tło od lewej krawędzi do kolumny → alfa 0.

    Kolumna = pierwszy piksel jaśniejszy od CLEAR_LUM, po którym w 4 px są jeszcze 3 co najmniej w 60% tak jasne
    (ziarna tła nie zatrzymują). Granica wygładzona medianą w pionie (`CLEAR_MEDIAN` wierszy) – bez poziomych
    kresek tła; ozdoby kolumny są wyższe niż okno, więc zostają. `CLEAR_OUTLINE` px przed kolumną = obrys."""
    out = img.convert("RGBA")
    px = out.load()
    h = out.size[1]
    raw = []
    for y in range(h):
        stop = CLEAR_MAX_X
        for x in range(CLEAR_MAX_X):
            if _lum(px[x, y]) >= CLEAR_LUM and sum(
                    _lum(px[x + d, y]) >= CLEAR_LUM * 0.6 for d in (1, 2, 3, 4)) >= 3:
                stop = x
                break
        raw.append(stop)
    half = CLEAR_MEDIAN // 2
    for y in range(y_from, h):
        win = sorted(raw[max(0, y - half):min(h, y + half + 1)])
        stop = win[len(win) // 2]
        for x in range(max(0, stop - CLEAR_OUTLINE)):
            r, g, b, _a = px[x, y]
            px[x, y] = (r, g, b, 0)
    return out


def _new_y(y: int) -> int:
    """Wiersz mastera nad kartami → wiersz po wycięciach."""
    d = 0
    for a, b in CUTS:
        if y >= b:
            d += b - a
        elif y > a:
            raise ValueError(f"slot na wyciętym pasie: y {y}")
    return y - d


def main() -> None:
    src = Image.open(SRC).convert("RGB")
    assert src.size == (W, H), src.size
    top_h = H - BOTTOM_H
    top = Image.new("RGB", (W, top_h))
    # 1. góra z wycięciami
    y = 0
    prev = 0
    for a, b in CUTS + [(CARDS_Y, CARDS_Y)]:
        seg = _rows(src, prev, a)
        top.paste(seg, (0, y))
        y += seg.size[1]
        prev = b
    cards_top = y
    # 2. boczne kolumny w obszarze kart: master od CARDS_Y do dołu góry, z dosztukowanym gładkim odcinkiem
    need = top_h - cards_top
    have = (H - BOTTOM_H) - CARDS_Y
    dup = need - have
    assert dup >= 0, dup
    cols = Image.new("RGB", (W, need))
    split = COL_DUP[1]
    upper = _rows(src, CARDS_Y, split)
    cols.paste(upper, (0, 0))
    yy = upper.size[1]
    while dup > 0:
        piece = _rows(src, COL_DUP[0], COL_DUP[0] + min(dup, FILL_H))
        cols.paste(piece, (0, yy))
        yy += piece.size[1]
        dup -= piece.size[1]
    cols.paste(_rows(src, split, H - BOTTOM_H), (0, yy))
    top.paste(cols, (0, cards_top))
    # tło wnętrza: kafelek gładkiego pasa
    tile = _rows(src, GAP_ROWS[0], GAP_ROWS[1], INNER[0], INNER[1])
    for ty in range(cards_top, top_h - KEEP_LAST, tile.size[1]):
        top.paste(tile.crop((0, 0, tile.size[0], min(tile.size[1], top_h - KEEP_LAST - ty))), (INNER[0], ty))
    # 3. karty – kopie ramki SCHEMATICS
    block = src.crop(CARD_BLOCK)
    slots: dict = {}
    with open(SRC_SLOTS, encoding="utf-8") as f:
        master_slots = json.load(f)
    for k in ("hourglass", "timer", "blood_souls", "chip1", "chip2", "chip3", "chip4"):
        x0, y0, w0, h0 = master_slots[k]
        if k == "blood_souls":  # pas Krew | Dusze skrócony wycięciem w środku slotu
            a, b = CUTS[0]
            slots[k] = [x0, y0, w0, h0 - (b - a)]
        else:
            slots[k] = [x0, _new_y(y0), w0, h0]
    last_bottom = 0
    for r, row in enumerate(CARDS):
        by = cards_top + r * CARD_PITCH
        for c, cid in enumerate(row):
            dx = LEFT_DX if c == 0 else 0
            top.paste(block, (CARD_BLOCK[0] + dx, by))
            for suf, (sx, sy, sw, sh) in SCHEM.items():
                slots[cid + suf] = [sx + dx, sy - CARD_BLOCK[1] + by, sw, sh]
        last_bottom = by + (CARD_BLOCK[3] - CARD_BLOCK[1])
    # pasek Lat do Progu – między chipami a kartami, na szerokość rzędu chipów
    c1, c4 = slots["chip1"], slots["chip4"]
    sy = c1[1] + c1[3] + 4
    slots["years_strip"] = [c1[0], sy, c4[0] + c4[2] - c1[0], 14]
    # 4. przycisk BACKROOM pod kartami na szerokość siatki
    bx0 = slots["envelopes"][0]
    bx1 = slots["machine"][0] + slots["machine"][2]
    slots["backroom"] = [bx0, last_bottom + BUTTON_GAP, bx1 - bx0, BUTTON_H]
    assert last_bottom + BUTTON_GAP + BUTTON_H <= top_h + 6, "przycisk nie mieści się nad czaszką"
    bottom = _rows(src, H - BOTTOM_H, H)
    # pas fill: boczne kolumny z gładkiego odcinka + tło wnętrza
    fill = _rows(src, COL_DUP[0], COL_DUP[1])
    stone = src.crop(FILL_STONE)
    assert stone.size[1] == FILL_H
    flip = stone.transpose(Image.Transpose.FLIP_LEFT_RIGHT)  # lustro – bez szwu na styku kafli (piksele 1:1)
    x, k = INNER[0], 0
    while x < INNER[1]:
        piece = (stone if k % 2 == 0 else flip).crop((0, 0, min(stone.size[0], INNER[1] - x), FILL_H))
        fill.paste(piece, (x, 0))
        x += piece.size[0]
        k += 1
    top = _clear_left(top, slots["chip1"][1])
    fill = _clear_left(fill)
    bottom = _clear_left(bottom)
    os.makedirs(OUT, exist_ok=True)
    top.save(os.path.join(OUT, "side-panel-top.png"))
    fill.save(os.path.join(OUT, "side-panel-fill.png"))
    bottom.save(os.path.join(OUT, "side-panel-bottom.png"))
    frame = Image.new("RGBA", (W, H))
    frame.paste(top, (0, 0))
    frame.paste(bottom, (0, top_h))
    frame.save(os.path.join(OUT, "side-panel-frame.png"))
    slots["_note"] = "wygenerowane przez art/v3/gen_side_panel.py – [x, y, w, h] względem lewego górnego rogu panelu"
    slots["_pieces"] = {"top_h": top_h, "fill_h": FILL_H, "bottom_h": BOTTOM_H}
    with open(os.path.join(OUT, "side-panel-slots.json"), "w", encoding="utf-8") as f:
        json.dump(slots, f, ensure_ascii=False, indent=1)
    print("OK", {k: v for k, v in slots.items() if not k.startswith("_")})


if __name__ == "__main__":
    main()
