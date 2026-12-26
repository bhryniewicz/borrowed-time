#!/usr/bin/env python3
"""Zdjęcia na drukach poziomów – 27 ilustracji autora (Grafik, 22.12.2026).

Wejście: art/v3/src/level_art/arkusz_{1,2,3}.png – trzy arkusze 3×3 rozdzielone cienkimi jasnymi liniami.
Wyjście: art/v3/src/level_art/kadry/a<arkusz>_<nr>.png – kadry bez linii podziału (nr 1–9 wierszami),
         assets/sprites/v3/level_photos/level_photo_<Krąg>_<poziom>.png – 490×416 (= LevelOrderForm.PHOTO), sam kadr
         i powiększenie Lanczos, kolory oryginału. Obszarpany brzeg (level_photo_edge_N) i malowanie dokłada gra.
Zamiana obrazków między poziomami = zmiana PRZYDZIAL i ponowne uruchomienie. Wpisy manifestu już są.
Użycie: python3 art/v3/gen_level_photos.py [<arkusz podglądowy>.png]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art/v3/src/level_art"
OUT = ROOT / "assets/sprites/v3/level_photos"
PX = (490, 416)
CUT = 4  # px odcinane po obu stronach linii podziału

# (Krąg, poziom): (arkusz, nr kadru, lewa krawędź kadru w px kadru źródłowego, co widać)
PRZYDZIAL = {
    (1, 1): (3, 2, 80, "zielony loch, łańcuchy i klatka"),
    (1, 2): (3, 8, 65, "zielona jaskinia, zarysy postaci"),
    (1, 3): (2, 9, 90, "bagno, konar i klatka"),
    (2, 1): (3, 4, 40, "archiwum z zieloną kulą"),
    (2, 2): (1, 2, 75, "ruina kaplicy, czerwone okno"),
    (2, 3): (2, 6, 95, "krzyż i anioł w witrażach"),
    (3, 1): (2, 4, 45, "sala z klatką i stołem"),
    (3, 2): (2, 3, 65, "kuźnia – kocioł jak w kuchni"),
    (3, 3): (1, 5, 75, "żebra olbrzyma"),
    (4, 1): (2, 2, 60, "biblioteka, otwarta księga"),
    (4, 2): (3, 7, 55, "wielkie koło"),
    (4, 3): (2, 8, 50, "skarbiec"),
    (5, 1): (3, 9, 85, "wiadukt, dwa znicze"),
    (5, 2): (1, 3, 60, "klatka nad czerwoną czeluścią"),
    (5, 3): (1, 7, 45, "most i zamek nad czerwienią"),
    (6, 1): (1, 8, 60, "ołtarz, krzyż, zielony płomień"),
    (6, 2): (2, 7, 60, "krypta z czaszką"),
    (6, 3): (3, 1, 45, "ołtarz pod witrażem"),
    (7, 1): (3, 6, 50, "szubienica i klatka"),
    (7, 2): (1, 6, 75, "olbrzym z włócznią"),
    (7, 3): (3, 3, 75, "rogata twierdza"),
    (8, 1): (2, 5, 55, "zegar"),
    (8, 2): (1, 4, 52, "brama z rogatą czaszką"),
    (8, 3): (3, 5, 52, "rogaty tron"),
    (9, 1): (2, 1, 60, "tron w czerwonym świetle"),
    (9, 2): (1, 9, 95, "czaszka olbrzyma"),
    (9, 3): (1, 1, 55, "demon"),
}


def spans(img, axis):
    """Zakresy trzech kadrów wzdłuż osi: między jasnymi liniami, z odcięciem CUT px."""
    lum = np.percentile(np.asarray(img.convert("RGB"), np.float32).mean(2), 10, axis=1 - axis)
    n = len(lum)
    out, start = [], 0
    for k in (1, 2):  # linia leży blisko n·k/3
        lo = n * k // 3 - 15
        zone = lum[lo:lo + 30]
        on = np.flatnonzero(zone > zone.max() * 0.4) + lo
        out.append((start, int(on[0]) - CUT))
        start = int(on[-1]) + 1 + CUT
    return out + [(start, n)]


def cut():
    (SRC / "kadry").mkdir(exist_ok=True)
    out = {}
    for s in (1, 2, 3):
        img = Image.open(SRC / f"arkusz_{s}.png").convert("RGB")
        cols, rows = spans(img, 1), spans(img, 0)
        for r, (y0, y1) in enumerate(rows):
            for c, (x0, x1) in enumerate(cols):
                n = r * 3 + c + 1
                out[s, n] = img.crop((x0, y0, x1, y1))
                out[s, n].save(SRC / f"kadry/a{s}_{n}.png", optimize=True)
        print(s, "kolumny", cols, "wiersze", rows)
    return out


def main():
    frames = cut()
    assert sorted(v[:2] for v in PRZYDZIAL.values()) == sorted(frames), "każdy kadr dokładnie raz"
    OUT.mkdir(parents=True, exist_ok=True)
    done = {}
    for (circle, level), (s, n, x, _) in PRZYDZIAL.items():
        f = frames[s, n]
        w = round(f.height * PX[0] / PX[1])
        x -= (w - round(f.height * PX[0] / 404)) // 2  # krawędzie w PRZYDZIAL dobrane dla pola 490×404; środek zostaje
        x = min(max(0, x), f.width - w)
        done[circle, level] = f.crop((x, 0, x + w, f.height)).resize(PX, Image.LANCZOS)
        done[circle, level].save(OUT / f"level_photo_{circle}_{level}.png", optimize=True)
    if len(sys.argv) > 1:
        preview(done, sys.argv[1])


def preview(done, path):
    """Arkusz 9 Kręgów (kolumny) × 3 poziomy (wiersze), podpisane nazwami z locale/strings.csv."""
    import csv
    from PIL import ImageDraw, ImageFont
    with open(ROOT / "locale/strings.csv", encoding="utf-8") as fh:
        pl = {r["key"]: r["pl"] for r in csv.DictReader(fh)}
    big, small = (ImageFont.truetype(str(next(ROOT.glob("assets/fonts/SpecialElite-Regular.ttf"))), z) for z in (24, 19))
    w, h = 340, 280
    img = Image.new("RGB", (9 * (w + 12) + 12, 50 + 3 * (h + 66) + 6), (27, 26, 29))
    d = ImageDraw.Draw(img)
    for (c, lv), p in done.items():
        x, y = 12 + (c - 1) * (w + 12), 50 + (lv - 1) * (h + 66)
        if lv == 1:
            d.text((x, 12), pl[f"UI_CIRCLE_TITLE_{c}"], font=big, fill=(226, 211, 190))
        img.paste(p.resize((w, h), Image.LANCZOS), (x, y))
        s, n = PRZYDZIAL[c, lv][:2]
        d.text((x, y + h + 4), f"{c}-{lv}  {pl.get(f'UI_LEVEL_{c}_{lv}_NAME', '')}", font=big, fill=(226, 211, 190))
        d.text((x, y + h + 32), f"arkusz {s}, kadr {n}", font=small, fill=(150, 130, 130))
    img.save(path)


if __name__ == "__main__":
    main()
