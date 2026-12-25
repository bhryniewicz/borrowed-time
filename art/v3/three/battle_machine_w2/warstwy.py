"""Makieta w2 → warstwy skóry bojowej prawego panelu (BattleSkin, 24.12.2026): `assets/ui/side_panel/battle/*.png`
i wpisy `panel_battle_*` w data/assets.json. Piksele 1:1, siatka 2 px, barwy z sklad.py.

    python3 warstwy.py            # z raw/ (przebiegi three.js: node render.mjs panel --samples=16 --out=raw)

Podmiana grafiki: nowe PNG pod tymi samymi id, położenia (`points`, `origins`, `cell_size`) w manifeście.
"""
import json, re, sys
from pathlib import Path
HERE = Path(__file__).resolve().parent
sys.argv = [sys.argv[0], str(HERE / "raw")]
from sklad import *  # noqa: E402,F403

DST = ROOT / "assets/ui/side_panel/battle"
MAN = ROOT / "data/assets.json"
SRC = "art/v3/three/battle_machine_w2/warstwy.py (24.12.2026, przebiegi three.js makiety w2)"
CUT = 812        # wyżej rama z kręgiem, niżej ołtarz z wnękami (wjeżdża spod posadzki)
SEEN = [2, 3, 4, 5, 10, 14, 15, 16, 17, 18, 19, 20, 21, 22]  # runy niezasłonięte (kaptur, zegar, wajcha)
CARVED = [n for n in range(24) if n not in (11, 12, 13)]  # bez trzech pod zegarem
RUNE = 52        # pole jednej runy z żarem
NICHE = (128, 188)
NICHE_Y = 822
SPELL_Y = 900
BAR = (-26, 946, 52, 8)  # pasek ładowania komory: dx od środka wnęki, y, w, h
tup = lambda c: tuple(int(q) for q in np.asarray(c))
im_of = lambda a: Image.fromarray(np.clip(a, 0, 255).round().astype(np.uint8))


def rune_at(n):
    a = np.pi / 2 - n * np.pi * 2 / 24
    return 259 + 232.5 * np.cos(a), 405 - 232.5 * np.sin(a)


def cells_px(light):
    """Kamień, wosk, lak i papier w kratce 2 px (jak sklad.panel), bez płomieni."""
    px = ramp(VAL, STONE, .75)
    px[IRON & (VAL > .62) & (((xx * 7 + yy * 13) % 11) < 3)] = T("flesh-dark")
    px[VOID] = T("void-deep")
    k = DARK & ~IRON
    px[k] = ramp(np.clip(VAL * .5 + .1, 0, .5), STONE)[k]
    g = np.zeros((h, w))
    for x, b, hh in CANDLES:
        k = (abs(xx * 2 - x) < 12) & (yy * 2 < b + 1) & (yy * 2 > b - hh - 4)
        g[k] = 1 - (yy[k] * 2 - (b - hh)) / 90
    root = np.sqrt(np.clip(L, 0, 1))
    wl = root / root[WAX].max()
    wv = np.clip(wl * .62 + (g * .42 - .02) * light - .12 * (1 - light), 0, 1) ** 1.35
    px[WAX] = ramp(wv, [T("void-2"), mix("panel", "flesh-dark", .6), T("flesh-dark"), T("flesh"), T("bone-shade"),
                        T("bone")], .5)[WAX]
    q = (root - root[SEAL].min()) / np.ptp(root[SEAL])
    px[SEAL] = ramp(np.clip(q * 1.05 - .12, 0, 1), [T("scab-dark"), T("scab"), T("scab"), T("blood"), T("blood"),
                                                    T("alarm")], .3)[SEAL]
    q = root / root[PAPER].max()
    px[PAPER] = ramp(np.clip(q * 1.25 - .45, 0, 1), [T("wall-seam"), mix("panel", "flesh-dark", .7), T("flesh-dark"),
                                                     T("flesh"), T("flesh"), mix("flesh", "bone-shade", .6)], .35)[PAPER]
    for m in (WAX, SEAL, PAPER):
        px[nd.binary_dilation(m, np.ones((3, 3))) & ~m & ~WAX & ~SEAL & ~PAPER] = T("void-deep")
    for cx in (22, 236):  # pismo na plombach, znak na laku
        for j, yl in enumerate(range(372, 396, 4)):
            for i in range(-5, 5 - (j * 3) % 4):
                if PAPER[yl, cx + i] and (i + j * 2) % 5 != 3:
                    px[yl, cx + i] = T("panel")
        for j, r in enumerate(["1...1", "1...1", "1...1", "1...1", ".111."]):
            for i, c in enumerate(r):
                if c == "1":
                    px[356 + j, cx - 1 + i] = T("scab-dark")
    if light <= 0:
        for x, b, hh in CANDLES:
            px[(b - hh) // 2 - 2:(b - hh) // 2 + 1, x // 2] = T("void-deep")
        return px
    st = ~(WAX | SEAL | PAPER | VOID)
    s = np.clip(CV * 1.35 - .40, 0, 1) * light * (.35 + .9 * VAL)
    lv = np.clip(np.round(s * 7.5 + BAY * .9), 0, 7).astype(int)
    lit = np.array([T("void")] + LIT)[lv]
    k = st & (lv > 0) & (lit @ LUM > px @ LUM - 6)
    px[k] = (lit * .72 + px * .28)[k]
    hl = np.zeros((h, w))
    for x, b, hh in CANDLES:
        hl = np.maximum(hl, np.clip(1 - np.hypot(xx * 2 - x, yy * 2 - (b - hh - 12)) / 58, 0, 1))
    a = np.clip(np.round(hl ** 1.6 * 4 + BAY * .8), 0, 4) / 4 * .42 * light
    a[WAX] *= .15
    return dim(px, a, mix("grace", "bone", .3))


def draw_runes(im, which, fill, shade, top=None):
    d = ImageDraw.Draw(im)
    for n in which:
        X0, Y0 = rune_at(n)
        for ps in (0, 1):
            for j, r in enumerate(RUNES[(n * 5) % 12].split()):
                for i, c in enumerate(r):
                    if c != "1":
                        continue
                    x, y = int(X0) - 7 + i * 3, int(Y0) - 10 + j * 3
                    if ps == 0:
                        d.rectangle((x + 2, y + 2, x + 4, y + 4), fill=tup(shade))
                    else:
                        d.rectangle((x, y, x + 2, y + 2), fill=tup(top if top is not None and not j else fill))


def housing(im):
    """Obudowa wajchy z dzisiejszej ramy (drążek i gałka to osobne węzły ReelLever)."""
    wall = Image.open(ROOT / "assets/ui/side_panel/v6/side-panel-top-wall.png").convert("RGB")
    mk = Image.new("L", (W, H), 0)
    P = [(422, 496), (449, 493), (453, 500), (480, 503), (480, 530), (489, 524), (497, 526), (500, 531), (500, 550),
         (496, 555), (480, 553), (479, 577), (453, 582), (446, 594), (422, 588)]
    ImageDraw.Draw(mk).polygon(P, fill=255)
    big = Image.new("RGB", (W, H)); big.paste(wall)
    sh = np.roll((np.clip(blur(np.array(mk) / 255., 6), 0, .7) * 255).astype(np.uint8), 5, 0)
    im.paste((0, 0, 0), (0, 0, W, H), Image.fromarray(sh))
    im.paste(big, (0, 0), mk)


def guides(im):
    """Prowadnice między kamieniami pól."""
    d = ImageDraw.Draw(im); t = lambda n: tup(T(n))
    for yg in (351, 460):
        d.rectangle((112, yg - 4, 405, yg + 4), fill=t("panel")); d.rectangle((112, yg - 4, 405, yg - 2), fill=t("ash-light"))
        d.rectangle((112, yg + 2, 405, yg + 4), fill=t("wall-seam"))
    for xg in (209, 309):
        d.rectangle((xg - 3, 243, xg + 2, 566), fill=t("panel")); d.rectangle((xg - 3, 243, xg - 1, 566), fill=t("ash-light"))


def stones(im):
    """Kamienie pól 1:1 z dzisiejszej ramy – ReelGrid, maski podświetleń i pokazy pasują bez zmian."""
    wall = Image.open(ROOT / "assets/ui/side_panel/v6/side-panel-top-wall.png").convert("RGB")
    e = entry("reel_cells"); cw, ch = e["cell_size"]
    sheet = np.array(Image.open(ROOT / e["file"]).convert("RGBA"))[..., 3]
    for i, (x, y) in enumerate(e["origins"]):
        m = sheet[:ch, i * cw:(i + 1) * cw] > 127
        rim = nd.binary_dilation(m, np.ones((3, 3)), iterations=2)
        im.paste(tup(T("void-deep")), (x, y), Image.fromarray(rim))
        im.paste(wall.crop((x, y, x + cw, y + ch)), (x, y), Image.fromarray(nd.binary_dilation(m, iterations=1)))


def lamp_plate(im):
    """Mostek pod zegarem: tu BattleReelView rysuje lampki ładunków i odliczanie."""
    d = ImageDraw.Draw(im); t = lambda n: tup(T(n))
    P = [(196, 672), (322, 672), (330, 680), (330, 690), (322, 698), (196, 698), (188, 690), (188, 680)]
    d.polygon([(x + (4 if x > 259 else -4), y + (2 if y > 685 else -2)) for x, y in P], fill=t("ink"))
    d.polygon(P, fill=t("ash-light"))
    d.polygon([(x + (-2 if x > 259 else 2), y + (-2 if y > 685 else 2)) for x, y in P], fill=t("panel"))
    d.polygon([(x + (-6 if x > 259 else 6), y + (-4 if y > 685 else 4)) for x, y in P], fill=t("iron-shadow"))


def niches(arr):
    """Wnęki zgaszone: ciemne z cieniem u góry; paski puste."""
    vm = up(VOID)[:H, :W]; Y_, X_ = np.mgrid[0:H, 0:W]
    by = up(np.tile(B4, (H // 8 + 1, W // 8 + 1)))[:H, :W]
    for i in range(6):
        nm = vm & (abs(X_ - NX[i]) < 34) & (Y_ > 850) & (Y_ < 970)
        lv = np.clip(np.round((Y_ - 850) / 120 * 2 + by * .8), 0, 2).astype(int)
        arr[nm] = np.array([T("void-deep"), T("iron-shadow"), T("void")])[lv][nm]
        x0, bw = int(NX[i]) + BAR[0], BAR[2]
        arr[BAR[1] - 2:BAR[1] + BAR[3] + 2, x0 - 2:x0 + bw + 2] = T("ink")
        arr[BAR[1]:BAR[1] + BAR[3], x0:x0 + bw] = T("void-2")
    return arr


def niche_lit():
    """Zapalona wnęka: środek kryjący, rozlana poświata z przezroczystością."""
    vm = up(VOID)[:H, :W]; Y_, X_ = np.mgrid[0:H, 0:W]; xc = NX[0]
    by = up(np.tile(B4, (H // 8 + 1, W // 8 + 1)))[:H, :W]
    nm = vm & (abs(X_ - xc) < 34) & (Y_ > 850) & (Y_ < 970)
    out = np.zeros((H, W, 4))
    hl = np.clip(1 - np.hypot((X_ // 2 * 2 - xc) / 62, (Y_ // 2 * 2 - 905) / 92), 0, 1)
    a = np.clip(np.round(hl * 4 + by), 0, 3) / 3 * .5
    out[..., :3] = mix("grace-dark", "grace", .4); out[..., 3] = a * 255
    dd = np.clip(1.15 - np.hypot((X_ // 2 * 2 - xc) / 44, (Y_ // 2 * 2 - 908) / 66), 0, 1)
    lv = np.clip(np.round(dd * 5 + by * .9), 0, 5).astype(int)
    cols = np.array([mix("void", "grace-dark", .3), mix("void", "grace-dark", .5), T("grace-dark"),
                     mix("grace-dark", "grace", .5), T("grace"), mix("grace", "bone", .45)])
    out[nm] = np.dstack([cols[lv], np.full((H, W), 255.)])[nm]
    x0 = int(xc) + BAR[0]
    out[BAR[1] - 2:BAR[1] + BAR[3] + 2, x0 - 2:x0 + BAR[2] + 2] = 0  # pasek ładowania rysuje gra
    X, Y = int(xc) - NICHE[0] // 2, NICHE_Y
    pad = np.zeros((H, W + 80, 4)); pad[:, 40:40 + W] = out
    return im_of(pad[Y:Y + NICHE[1], X + 40:X + 40 + NICHE[0]])


def diff(a, b):
    """Tylko zmienione piksele `b` względem `a`."""
    k = np.abs(a - b).max(-1) > .5
    return np.dstack([b, k * 255.])


def flames():
    """4 klatki płomienia + zapłon + dymek, 8×14 kratek po 2 px; dół środkiem na knocie."""
    F = [FLAMES[0], FLAMES[1], "...1.... ...11... ...21... ..1221.. ..12321. .1233321 .1233321 .12332.. ..121...",
         "..1..... ..11.... ...21... ..1221.. .12321.. 123332.. .123331. .12321.. ..121..."]
    F += ["........ ........ ........ ........ ........ ...1.... ..121... ..131... ..121..."]
    smoke = ["...1.... ........ ..1..... ........ ....1... ...1.... ...1.... ..1..... ...1....",
             "..1..... ...1.... ........ ....1... ........ ...1.... ........ ....1... ........"]
    n = len(F) + len(smoke); s = np.zeros((9, 8 * n, 4))
    for f, src in enumerate(F + smoke):
        for j, r in enumerate(src.split()):
            for i, c in enumerate(r[:8]):
                if c != ".":
                    s[j, f * 8 + i] = [*(T("ash-light") if f >= len(F) else FC[c]), 255]
    return im_of(up(s)), n


def entry(i):
    return next(e for e in json.loads(MAN.read_text())["assets"] if e["id"] == i)


def register(items):
    """Punktowo: podmienia albo dopisuje na końcu wpisy panel_battle_* (reszta pliku bajt w bajt)."""
    t = MAN.read_text()
    for e in items:
        body = "\n".join("    " + l for l in json.dumps(e, ensure_ascii=False, indent=2).split("\n"))
        m = re.search(r'    \{\n      "id": "%s",.*?\n    \}' % re.escape(e["id"]), t, re.S)
        if m:
            t = t[:m.start()] + body + t[m.end():]
        else:
            i = t.rindex("\n    }\n  ]")
            t = t[:i + 6] + ",\n" + body + t[i + 6:]
    json.loads(t); MAN.write_text(t)


NX = [259 + (i - 2.5) * 76 for i in range(6)]

if __name__ == "__main__":
    DST.mkdir(parents=True, exist_ok=True)
    out, items = {}, []

    def add(name, im, note, **kw):
        out[name] = im; im.save(DST / f"{name.replace('_', '-')}.png", optimize=True)
        items.append({"id": f"panel_battle_{name}", "file": f"assets/ui/side_panel/battle/{name.replace('_', '-')}.png",
                      "size": list(im.size), "scale": 1, "frames": kw.pop("frames", 1), "category": "Ekrany",
                      "status": "placeholder", "source": SRC, "display_scale": 1, "filter": "linear", **kw, "note": note})

    def full(light):
        im = im_of(up(cells_px(light))[:H, :W])
        draw_runes(im, CARVED, T("void-deep"), T("ash-light"))
        guides(im); stones(im); housing(im); lamp_plate(im)
        return niches(np.array(im).astype(float))

    base, lit = full(0.0), full(1.0)
    add("frame", im_of(base[:CUT]), "góra ołtarza: krąg run (wykute, zgaszone), świece zgaszone, kamienie pól 1:1 z ramy v6; "
        "`bridge` – środek mostka pod zegarem (lampki albo koszt)", bridge=[259, 685])
    add("altar", im_of(base[CUT:]), "ołtarz z 6 wnękami zaklęć – zasłania zakładki; `niches` – środki wnęk, `bar` – "
        "pasek ładowania [dx, y, w, h] (px grafiki)", niches=[[round(x), SPELL_Y - CUT] for x in NX], bar=[BAR[0], BAR[1] - CUT, *BAR[2:]],
        plaque=[108, 978 - CUT, 302, 62], cut=CUT)
    add("fill", im_of(base[1032:1080]), "mur pod ołtarzem, gdy okno wyższe niż 1080 (powtarzany w pionie)")
    add("light", im_of(diff(base, lit)[:CUT]), "światło świec na kamieniu i wosku – nakładka na frame")
    dl = im_of(diff(base, lit)[CUT:])
    print("światło na ołtarzu:", dl.getbbox())
    fl, nf = flames()
    add("flame", fl, "płomień świecy: 4 klatki pętli, zapłon, 2 klatki dymku; `points` – knoty (px panelu, środek dołu)",
        frames=nf, cell_size=[16, 18], loop=4, spark=4, smoke=[5, 6], points=[[x // 2 * 2 + 1, (b - hh) // 2 * 2 + 2] for x, b, hh in CANDLES])
    # runy: wiersz 0 czerwone, wiersz 1 zielone
    sheet = Image.new("RGBA", (RUNE * len(SEEN), RUNE * 2)); org = []
    for row, (glow, fill, top) in enumerate([(mix("scab-dark", "scab", .55), T("alarm"), None),
                                             (T("grace-dark"), T("grace"), mix("grace", "bone", .6))]):
        lay = np.zeros((h, w, 4)); lay[..., :3] = glow
        for n in SEEN:
            X0, Y0 = rune_at(n)
            b = np.clip(1.25 - np.hypot(xx * 2 - X0, yy * 2 - Y0) / 15, 0, 1)
            lay[..., 3] = np.maximum(lay[..., 3], np.clip(np.round(b * 3 + BAY * .9), 0, 3) / 3 * .6 * 255)
        im = im_of(up(lay)[:H, :W]); d = Image.new("RGBA", im.size); d.paste(im)
        rgb = Image.new("RGB", im.size); mk = Image.new("RGB", im.size)
        draw_runes(rgb, SEEN, fill, T("void-deep"), top); draw_runes(mk, SEEN, (255, 255, 255), (255, 255, 255))
        d.paste(rgb, (0, 0), mk.convert("L"))
        for k, n in enumerate(SEEN):
            X0, Y0 = (int(q) // 2 * 2 for q in rune_at(n)); at = (X0 - RUNE // 2, Y0 - RUNE // 2)
            sheet.paste(d.crop((*at, at[0] + RUNE, at[1] + RUNE)), (k * RUNE, row * RUNE))
            if not row:
                org.append(list(at))
    add("runes", sheet, "runy kręgu zgodnie z zegarem; wiersz 0 czerwone (zostało), 1 zielone (odczynione); `origins` – "
        "lewy górny róg w px panelu", cell_size=[RUNE, RUNE], origins=org)
    r = np.hypot(xx * 2 - 259, yy * 2 - 405); ir = IRON & (r < 218) & (yy < 300)
    win = np.zeros((h, w, 4))
    b = np.clip(np.round(blur(ir.astype(float), 2.2) * 5 + BAY * .7), 0, 3) / 3 * .5
    b[~(DARK | (r > 208) & (r < 256))] = 0
    win[..., :3] = T("grace-dark"); win[..., 3] = b * 255
    win[ir, :3] = ramp(np.clip(VAL * 1.15 + .1, 0, 1), [T("grace-dark"), T("grace"), mix("grace", "bone", .5), T("bone")], .5)[ir]
    win[ir, 3] = 255
    we = up(win)[:H, :W]
    # nic na kamieniach pól, prowadnicach i obudowie wajchy
    blank = im_of(up(cells_px(0.0))[:H, :W]); a0 = np.array(blank).astype(int); draw_runes(blank, CARVED, T("void-deep"), T("ash-light"))
    ref = np.array(blank).astype(int); we[np.abs(ref - base).max(-1) > .5] = 0; we[486:604, 418:] = 0
    add("win", im_of(we[:CUT]), "obręcz i gwiazda kręgu zapalone przy trafionej linii – nakładka na frame")
    add("niche", niche_lit(), "wnęka zaklęcia zapalona; środek grafiki = środek wnęki w poziomie, `dy` – góra względem ołtarza",
        dy=NICHE_Y - CUT)
    register(items)
