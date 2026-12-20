#!/usr/bin/env python3
"""Maszyna bonusowa (16.12.2026): wnosi do gry ramę B „Krwawy ołtarz” i statyczne symbole nagród.

* rama: art/anim_v3/reels_bonus_src/_wejscie/bonus_art/best/side-panel-{top,fill,bottom,lever,lever-knob}.png
  → assets/ui/side_panel/bonus/ (pocięta jak v6 – te same rozmiary i sloty); 17.12.2026: kwantyzacja do tokenów
  palety, przyciemnienie (bordo: scab-deep / scab-dark / scab / blood, alarm tylko drobny akcent – pal_quant.nearest),
* 3 bębny (życzenie autora 17.12.2026: „złączyć kamienie”): w górze ramy trzy wnęki kolumny (sloty reel_c,
  reel_3+c, reel_6+c z side-panel-slots.json v6) łączą się w jeden wysoki bęben – górna krawędź z górnej wnęki, dolna
  z dolnej, środek wypełniony pasem z wnętrza górnej wnęki (boki ramy + tło okna, odbijany co pas – bez szwów),
* symbole: klatka 0 pętli `idle_<id>` (assets/anim/reels_bonus/reels_bonus_idle.tres – region + margin) przycięta
  symetrycznie wokół środka pola (210, 210) → assets/ui/reels/bonus/sym_<id>.png (środek PNG = środek pola);
  barwy – rampa tokenów symbolu (RAMPS, pal_quant.ramp).
* retusz wg wzoru autora (19.12.2026, „poprawiona wersja panelu podczas bonusu”): art/v3/src/side_panel_bonus_retusz/
  wzor_autora.jpg (JPEG 704×1464 = zrzut panelu ×1,356 przemalowany przez autora) → 519×1080, do tokenów ramy (+ bone
  na krzyże) i wklejony tam, gdzie maska.png (bez łańcuchów po bokach, bez listwy z kroplami nad bębnami, jasne krzyże
  na proporcach, czyste kapitele i łuki); wnętrza okien bębnów zawsze z ramy (MERGE_FROM – czyste od obrzeża).
  Maska: --build-mask (różnica wzoru i przed_gra.png = zrzut gry przed retuszem, minus warstwy żywe: medalion,
  symbole, zasoby, ikony zakładek, wajcha, cyfry) – wynik zapisany w repo, generator czyta gotową maskę.
Uruchom z katalogu repo: python3 art/v3/gen_reel_bonus_assets.py   (--symbols-only: bez ramy)
"""
import re
from pathlib import Path

from PIL import Image

from pal_quant import nearest, ramp, solid_alpha
import json

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art/anim_v3/reels_bonus_src/_wejscie/bonus_art/best"
OUT_FRAME = ROOT / "assets/ui/side_panel/bonus"
OUT_SYM = ROOT / "assets/ui/reels/bonus"
TRES = ROOT / "assets/anim/reels_bonus/reels_bonus_idle.tres"
ANCHOR = (210, 210)
FRAME_TOKENS = ["void-deep", "iron-shadow", "void", "void-2", "scab-deep", "scab-dark", "scab", "blood", "alarm",
                "flesh-dark", "flesh", "bone-shade", "panel", "ash-light"]
FRAME_GAIN = 0.8
FRAME_BIAS = {"alarm": 12.0, "blood": 6.0}
SLOTS = ROOT / "assets/ui/side_panel/v6/side-panel-slots.json"
MERGE_PAD = 6  # px poza oknem wnęki (pół przerwy między kolumnami)
MERGE_FROM = 8  # od tylu px pod górą górnej wnęki zaczyna się wypełnienie (19.12.2026: 50 → 8 – tuż pod obrzeżem,
#                bez kropli krwi ze zdjętej listwy; dawniej wypełnienie zaczynało się pod kroplami)
MERGE_TO_BOTTOM = 16  # wypełnienie kończy się tyle px nad dołem okna dolnej wnęki
MERGE_BAND = (45, 90)  # pas wnętrza górnej wnęki [y0, y1) px od jej góry – wzór wypełnienia
RAMPS = {
    "big_blood": ["void-deep", "scab-deep", "scab", "blood", "alarm", "bone-shade"],
    "big_souls": ["void-deep", "panel", "grace-dark", "grace", "bone-shade", "bone"],
    "big_sand": ["void-deep", "scab-dark", "flesh-dark", "flesh", "bone-shade", "bone"],
    "schematic": ["void-deep", "void-2", "flesh-dark", "flesh", "bone-shade", "bone"],
    "jackpot": ["void-deep", "scab-deep", "scab", "blood", "alarm", "bone"],
    "scar": ["void-deep", "scab-deep", "scab-dark", "scab", "flesh-dark", "flesh"],
}


def merge_reels(im):
    """Trzy wnęki każdej kolumny → jeden wysoki bęben (ramy górnej i dolnej wnęki, środek z pasa górnej)."""
    slots = json.loads(SLOTS.read_text())
    src = im.copy()
    for c in range(3):
        top, bot = slots[f"reel_{c}"], slots[f"reel_{6 + c}"]
        x0, x1 = top[0] - MERGE_PAD, top[0] + top[2] + MERGE_PAD
        y_from, y_to = top[1] + MERGE_FROM, bot[1] + bot[3] - MERGE_TO_BOTTOM
        b0, b1 = top[1] + MERGE_BAND[0], top[1] + MERGE_BAND[1]
        n = b1 - b0
        for y in range(y_from, y_to):
            p = (y - y_from + (y_from - b0)) % (2 * n)
            sy = b0 + (p if p < n else 2 * n - 1 - p)
            im.paste(src.crop((x0, sy, x1, sy + 1)), (x0, y))
    return im


RETUSZ = ROOT / "art/v3/src/side_panel_bonus_retusz"
RETUSZ_TOKENS = FRAME_TOKENS + ["bone"]  # krzyże na proporcach: kość z cieniem bone-shade / flesh
TOP_H = 956  # wysokość górnej części ramy (side-panel-slots.json _pieces.top_h); dół = 1080 − 124
# warstwy żywe nad ramą – maska ich nie obejmuje (x0, y0, x1, y1 px panelu)
RETUSZ_SKIP = [(0, 0, 519, 145),        # wieża, medalion, łańcuchy u góry – bez zmian (zostają)
               (118, 252, 401, 566),    # wnętrza okien bębnów (symbole)
               (196, 604, 324, 668),    # cyfry czasu
               (120, 700, 402, 800),    # ikony i liczby zasobów
               (118, 905, 402, 1000),   # ikony zakładek
               (440, 370, 519, 580),    # wajcha
               (200, 168, 320, 200)]    # gniazda ładunku pod medalionem (we wzorze jeszcze są)
RETUSZ_STRIP = (98, 200, 422, 252)      # listwa z kroplami nad bębnami → nadproże ze wzoru (całe pasmo)
# we wzorze lewy bęben ma jasną ramkę zaznaczenia (warstwa żywa) – obrzeże lewego okna = obrzeże środkowego ze wzoru
RIM_FROM_MID = ((208, 236, 306, 258), (109, 236))


def _ref519():
    return Image.open(RETUSZ / "wzor_autora.jpg").convert("RGB").resize((519, 1080), Image.LANCZOS)


def build_mask():
    """Maska retuszu: różnica wzoru autora i zrzutu gry sprzed retuszu (wygładzona, z marginesem) + pasmo listwy."""
    import numpy as np
    from scipy import ndimage
    ref = np.asarray(_ref519()).astype(float)
    before = np.asarray(Image.open(RETUSZ / "przed_gra.png").convert("RGB")).astype(float)
    d = ndimage.uniform_filter(np.abs(ref - before).sum(-1), 5)
    m = ndimage.binary_dilation(d > 60, iterations=3)
    for x0, y0, x1, y1 in (RETUSZ_STRIP, (140, 835, 160, 905), (346, 835, 366, 905)):  # + zacieki w łukach
        m[y0:y1, x0:x1] = True
    for x0, y0, x1, y1 in RETUSZ_SKIP:
        m[y0:y1, x0:x1] = False
    Image.fromarray((m * 255).astype(np.uint8), "L").save(RETUSZ / "maska.png")
    print("maska:", int(m.sum()), "px")


def retouch(top, bottom):
    """Wkleja wzór autora (w tokenach ramy) w obszar maski: górna część ramy y < TOP_H, cokół y ≥ TOP_H."""
    ref = nearest(_ref519(), RETUSZ_TOKENS)
    mask = Image.open(RETUSZ / "maska.png").convert("L")
    top.paste(ref.crop((0, 0, 519, TOP_H)), (0, 0), mask.crop((0, 0, 519, TOP_H)))
    box, dst = RIM_FROM_MID
    top.paste(ref.crop(box), dst)
    bottom.paste(ref.crop((0, TOP_H, 519, 1080)), (0, 0), mask.crop((0, TOP_H, 519, 1080)))


def frames():
    OUT_FRAME.mkdir(parents=True, exist_ok=True)
    out = {}
    for n in ["top", "fill", "bottom", "lever", "lever-knob"]:
        im = nearest(Image.open(SRC / f"side-panel-{n}.png"), FRAME_TOKENS, FRAME_GAIN, FRAME_BIAS)
        if n == "top":
            im = merge_reels(im.convert("RGBA"))
        out[n] = im.convert("RGBA")
    retouch(out["top"], out["bottom"])
    for n, im in out.items():
        im.save(OUT_FRAME / f"side-panel-{n}.png")


MANIFEST_HALF = {e["id"][len("reel_sym_"):]: int(e["size"][0]) // 2
                 for e in json.loads((ROOT / "data/assets.json").read_text())["assets"]
                 if e.get("id", "").startswith("reel_sym_")}


def symbols():
    OUT_SYM.mkdir(parents=True, exist_ok=True)
    txt = TRES.read_text()
    ext = dict(re.findall(r'\[ext_resource type="Texture2D" path="res://([^"]+)" id="(\w+)"\]', txt)[i][::-1]
               for i in range(len(re.findall(r"\[ext_resource", txt))))
    subs = {}
    for m in re.finditer(r'\[sub_resource type="AtlasTexture" id="(\w+)"\]\natlas = ExtResource\("(\w+)"\)\n'
                         r'region = Rect2\(([^)]*)\)\nmargin = Rect2\(([^)]*)\)', txt):
        subs[m.group(1)] = (m.group(2), [float(v) for v in m.group(3).split(",")],
                            [float(v) for v in m.group(4).split(",")])
    body = txt[txt.index("[resource]"):]
    for m in re.finditer(r'"frames": \[\{\n"duration": [\d.]+,\n"texture": SubResource\("(\w+)"\)\n.*?"name": &"idle_(\w+)"',
                         body, re.S):
        sub, sym = m.group(1), m.group(2)
        # dopasowanie nazwy: pierwsza klatka pierwszej listy przed nazwą – regex nie-zachłanny bierze najbliższą
        aid, reg, mar = subs[sub]
        atlas = Image.open(ROOT / ext[aid]).convert("RGBA")
        x, y, w, h = [int(v) for v in reg]
        crop = atlas.crop((x, y, x + w, y + h))
        canvas = Image.new("RGBA", (int(w + mar[2]), int(h + mar[3])))
        canvas.paste(crop, (int(mar[0]), int(mar[1])))
        bb = canvas.getbbox()
        r = max(ANCHOR[0] - bb[0], bb[2] - ANCHOR[0], ANCHOR[1] - bb[1], bb[3] - ANCHOR[1])
        r = max(r, MANIFEST_HALF.get(sym, 0))      # rozmiar z data/assets.json bez zmian (pusty margines)
        out = canvas.crop((ANCHOR[0] - r, ANCHOR[1] - r, ANCHOR[0] + r, ANCHOR[1] + r))
        # 18.12.2026 (styl ikon zakładek, reels_src/restyle.py): klatka 0 taśmy jest już w tokenach i alfie 0/255 –
        # bez rampy (rampa jednego koloru zjadała materiały), piksel w piksel jak taśma
        out = solid_alpha(out)
        out.save(OUT_SYM / f"sym_{sym}.png")
        print(sym, out.size)


if __name__ == "__main__":
    import sys
    if "--build-mask" in sys.argv:      # 19.12.2026: maska retuszu wg wzoru autora (raz; wynik w repo)
        build_mask()
        sys.exit(0)
    if "--symbols-only" in sys.argv:    # 18.12.2026: same symbole – rama assets/ui/side_panel/bonus bez zmian
        symbols()
        sys.exit(0)
    frames()
    if "--frames-only" not in sys.argv:
        symbols()
