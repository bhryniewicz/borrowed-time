#!/usr/bin/env python3
"""Grafiki ekranu AKTA PRACOWNIKA (dawne Drzewo Blizn; decyzja autora 21.12.2026, scripts/ui/scar_tree_screen.gd).

ROBOCZE (`placeholder`) – proceduralnie, do podmiany w ComfyUI. Bez tekstów: napisy, tabelę i zakładki rysuje gra.
  desk-bg.png     960×540   biurko w ciemności, dwie poświaty świec
  file-folder.png 1377×898  okładka w barwie sztandaru ekranu, z wyraźnym brzegiem, pod kartkami
  file-sheet.png  1298×836  kartka akt (druk UNDEVIL INC.: pasek, 6 linijek wierszy)
  file-tabs.png   1152×288  zakładki z postrzępionym końcem, 8 kształtów × (tkanina, najechana, papier kartki)
  file-corner.png 80×88     zagięty prawy dolny róg kartki
  file-eyelet.png 26×26     okute oczko segregatora
  file-account.png 406×150  kwit konta udziałów, file-reset.png 620×430 druk okna resetu
  file-photo.png  480×592   zdjęcie służbowe (kadr z char_screen_condemned)

  tab_*.png, shares_arrow.png  ikony działów i waluty – pixel art ×2, tokeny palety (assets/ui/staff_file/)
  back_{circle,square}{,_hover,_press}.png  mały przycisk „wróć” (BackButton) – pixel art ×2 (assets/ui/back/)

Uruchom: python3 art/v3/gen_staff_file.py [desk folder forms eyelet icons back photo]
Wynik: assets/sprites/v3/scar_tree/, assets/ui/staff_file/
"""
import os
import sys

import cv2
import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(REPO, "assets", "sprites", "v3", "scar_tree")
FOLDER = (1377, 898)
PAD = 24  # margines okładki na cień
PAGE = (1298, 836)  # StaffFilePage.SIZE
PAGE_IN = (39, 30)  # położenie kartki na okładce (ScarTreeScreen: PAGE_AT - FOLDER)
STRIP = (1278, 126)  # pas papieru aktywnej zakładki: od x kartki, szerokość (StaffFileTab.STRIP_X)
JOIN = 16  # wtopienie zakładki w kartkę
TAB = (112, 84)  # ScarTreeScreen.TAB
TAB_Y = (20, 95)  # pierwsza zakładka od góry kartki (ScarTreeScreen: TABS.x + PAPER - PAGE_AT), odstęp
CELL, CELL_AT = (144, 96), (16, 6)  # pole atlasu zakładek i zakładka w nim (StaffFileTab)
CORNER, CORNER_BOX = 50, (80, 88)  # zagięcie i jego obrazek (StaffFilePage.CORNER_BOX)


def noise(h, w, cell, seed, octaves=4):
    """Szum wartości fbm 0..1."""
    out = np.zeros((h, w), np.float32)
    a, tot = 1.0, 0.0
    for k in range(octaves):
        c = max(1.0, cell / 2 ** k)
        r = np.random.default_rng(seed + k * 17)
        g = r.random((int(h / c) + 3, int(w / c) + 3)).astype(np.float32)
        big = cv2.resize(g, None, fx=c, fy=c, interpolation=cv2.INTER_CUBIC)
        out += big[:h, :w] * a
        tot += a
        a *= 0.55
    return np.clip(out / tot, 0, 1)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def kuwahara(img, r):
    """Malarskie plamy: w każdym pikselu średnia z najspokojniejszej z 4 ćwiartek okna."""
    img = np.ascontiguousarray(img, np.float32)
    k = r + 1
    lum = img.mean(-1)
    mean = cv2.blur(img, (k, k), anchor=(0, 0), borderType=cv2.BORDER_REFLECT)
    m1 = cv2.blur(lum, (k, k), anchor=(0, 0), borderType=cv2.BORDER_REFLECT)
    var = cv2.blur(lum * lum, (k, k), anchor=(0, 0), borderType=cv2.BORDER_REFLECT) - m1 * m1
    best, out = None, None
    for dy in (0, -r):
        for dx in (0, -r):
            m = np.float32([[1, 0, -dx], [0, 1, -dy]])
            sz = (img.shape[1], img.shape[0])
            v = cv2.warpAffine(var, m, sz, borderMode=cv2.BORDER_REFLECT)
            c = cv2.warpAffine(mean, m, sz, borderMode=cv2.BORDER_REFLECT)
            if best is None:
                best, out = v, c.copy()
            else:
                sel = v < best
                out[sel] = c[sel]
                best = np.minimum(best, v)
    return out


def save(name, arr):
    os.makedirs(OUT, exist_ok=True)
    im = Image.fromarray((np.clip(arr, 0, 1) * 255 + 0.5).astype(np.uint8))
    im.save(os.path.join(OUT, name), optimize=True)
    print(name, im.size, im.mode)


def mix(a, b, t):
    if np.ndim(t) == 2:
        t = t[..., None]
    return np.asarray(a, np.float32) * (1 - t) + np.asarray(b, np.float32) * t


def mist(h, w, seed, stretch=2.0):
    n = noise(h, int(w / stretch) + 2, 90, seed, 5)
    return cv2.resize(n, (w, h), interpolation=cv2.INTER_CUBIC)


def desk():
    W, H = 960, 540
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    grain = cv2.resize(noise(H, 30, 12, 4), (W, H), interpolation=cv2.INTER_CUBIC)
    plank = (yy % 108) / 108
    base = mix((0.055, 0.045, 0.07), (0.15, 0.115, 0.175), grain * 0.8 + 0.2 * noise(H, W, 60, 8))
    base *= (1 - 0.7 * smooth(0.035, 0.0, np.minimum(plank, 1 - plank)))[..., None]
    for fx, fy, s in ((36, 470, 1.0), (936, 60, 0.9)):
        d = np.hypot(xx - fx, yy - fy)
        base += (np.exp(-(d / (190 * s)) ** 2) * 0.55)[..., None] * np.float32((0.42, 0.06, 0.09))
    m = mist(H, W, 12)
    base = mix(base, (0.16, 0.125, 0.21), smooth(0.45, 0.9, m) * 0.5)
    vig = 1 - 0.5 * smooth(0.6, 1.2, np.hypot((xx - 480) / 560, (yy - 270) / 330))
    save("desk-bg.png", kuwahara(base.astype(np.float32), 3) * vig[..., None])


def cloth(h, w, seed):
    """Oprawa w barwie sztandaru ekranu (ScreenBanner): średnia i rozrzut z jego tkaniny."""
    flag = np.asarray(Image.open(os.path.join(REPO, "assets/ui/banner/flag-mid.png")).convert("RGBA"), np.float32) / 255
    px = flag[flag[..., 3] > 0.8][:, :3]
    lo, hi = np.percentile(px, 4, axis=0), np.percentile(px, 96, axis=0) * 1.1
    n = 0.75 * noise(h, w, 60, seed, 5) + 0.25 * cv2.resize(noise(h, w // 14 + 2, 3, seed + 9), (w, h))
    return mix(lo, hi, n)


def folder():
    """Okładka pod kartkami: równy brzeg z obrysem `void`, światło z lewej-góry, cień kartki w środku."""
    W, H = FOLDER
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    left, top = np.minimum(xx - PAD, 9e3), yy - PAD
    right, bot = W - PAD - 1 - xx, H - PAD - 1 - yy
    d = np.minimum(np.minimum(left, right), np.minimum(top, bot))
    f = (d >= 0).astype(np.float32)
    sh = cv2.GaussianBlur(np.roll(f, (10, 8), (0, 1)), (0, 0), 8) * 0.7
    col = cloth(H, W, 5)
    lit = np.minimum(left, top) < np.minimum(right, bot)
    rim = (d >= 2) & (d < 5)
    col = np.where((rim & lit)[..., None], col * 1.7 + 0.04, col)
    col = np.where((rim & ~lit)[..., None], col * 0.5, col)
    col = np.where(((d >= 0) & (d < 2))[..., None], np.float32((27, 26, 29)) / 255, col)
    page = np.zeros((H, W), np.float32)
    x, y = PAGE_IN
    page[y + 12:y + PAGE[1] - 10, x + 3:x + PAGE[0] - 3] = 1
    col = col * (1 - 0.62 * cv2.GaussianBlur(np.roll(page, (5, 4), (0, 1)), (0, 0), 5))[..., None]
    out = np.zeros((H, W, 4), np.float32)
    a = f + sh * (1 - f)
    out[..., :3] = col * (f / np.maximum(a, 1e-4))[..., None]
    out[..., 3] = a
    save("file-folder.png", out)


def forms():
    """Druki UNDEVIL INC. tego ekranu (papier i pasek z gen_work_form.Form): kartka akt, kwit konta, okno resetu.
    Kartka wycięta z szerszego arkusza – jego dalszy ciąg w prawo to papier aktywnej zakładki."""
    import gen_work_form as wf
    raw = wf.pw.paper_rgb
    wide = {}

    def paper(w, h, seed, title, pitch, foot):
        f = wf.Form(w, seed, title)
        f.FIELD = (0, 0)  # bez pola pieczątki
        f.HM, f.HT, f.HB = pitch, (104 if title else 62), foot
        return f.paper(h)

    def from_wide(h, w, hp, seed, *args, **kw):
        kw.update(stain_k=0.3, blot=(60.0, 60.0))  # spokojniejsze plamy – pod tabelą
        wide["rgb"] = raw(h, STRIP[0] + STRIP[1], hp, seed, *args, **kw)
        return wide["rgb"][:, :w]

    wf.pw.paper_rgb = from_wide
    page = paper(PAGE[0], PAGE[1], 151, True, 116, 42)
    wf.pw.paper_rgb = raw
    page.save(os.path.join(OUT, "file-sheet.png"), optimize=True)
    tabs(wide["rgb"][:, STRIP[0]:] / 255)
    corner(np.asarray(page.convert("RGBA"), np.float32) / 255, wide["rgb"][:, STRIP[0]:] / 255)
    paper(406, 150, 163, False, 400, 0).save(os.path.join(OUT, "file-account.png"), optimize=True)
    paper(620, 430, 171, True, 600, 116).save(os.path.join(OUT, "file-reset.png"), optimize=True)


def token(name):
    import gen_char_begin as cb
    return np.float32(cb.rgb(name)[:3]) / 255


def torn(seed, frayed):
    """Kształt zakładki (maska w px, schodki 2 px): prawy koniec wydarty nierówno, góra i dół lekko faliste;
    `frayed` – tkanina: głębsze wyrwy i pojedyncze nitki, inaczej naddarty papier."""
    r = np.random.default_rng(seed)
    w, h = CELL[0] // 2, TAB[1] // 2
    end = TAB[0] / 2 - 3
    lvl = np.interp(np.arange(h), np.linspace(0, h - 1, 9), r.uniform(-3.4, 3.0, 9) if frayed else r.uniform(-1.3, 1.6, 9))
    jag = np.repeat(r.integers(-1, 2, h), r.integers(2, 5, h))[:h]
    x = end + lvl + jag * (1.0 if frayed else 0.5)
    k = np.arange(h)
    x -= np.maximum(0, 3 - k) * r.uniform(0.6, 1.8) + np.maximum(0, k - h + 4) * r.uniform(0.6, 1.8)  # rogi
    if frayed:
        c = int(r.integers(9, h - 9))  # rozdarcie wzdłuż wątku
        x -= np.maximum(0, 5 - 2.4 * np.abs(k - c))
    m = np.arange(w)[None] < np.round(x)[:, None]
    if frayed:
        for y in r.choice(np.arange(4, h - 4, 3), 3, replace=False):
            n = int(round(x[y]))
            m[y, n:n + int(r.integers(2, 5))] = True
    for row in (0, h - 1):  # krótkie wygryzienia brzegu, gęściej przy końcu
        for _ in range(4):
            a = int(w * 0.35 + r.beta(2, 1.2) * w * 0.4)
            m[row, a:a + int(r.integers(2, 7))] = False
    return np.kron(m, np.ones((2, 2), bool))


def tabs(strip):
    """Atlas zakładek z cieniem, obrysem i rantem: wiersz 0 – tkanina sztandaru, 1 – najechana, 2 – otwarta,
    z dalszego ciągu arkusza kartki (`strip`), z miękkim wtopieniem w kartkę po lewej."""
    from scipy import ndimage
    n, (cw, ch), (ox, oy) = 8, CELL, CELL_AT
    out = np.zeros((ch * 3, cw * n, 4), np.float32)
    fab = cloth(ch, cw * n, 21) * 1.12
    lum = fab.mean(-1, keepdims=True)
    red = token("blood") * (0.78 + 0.34 * (lum - lum.min()) / np.ptp(lum))
    void, ink = token("void"), token("ink")
    lines = 1 + 0.16 * np.where(np.arange(ch) // 2 % 2, 1, -1)[:, None]
    for i in range(n):
        for row in range(3):
            paper = row == 2
            m = np.zeros((ch, cw), bool)
            m[oy:oy + TAB[1], ox:] = torn(300 + i + 40 * paper, not paper)[:, :cw - ox]
            if paper:
                y0 = TAB_Y[0] + i * TAB_Y[1] - oy
                col = np.zeros((ch, cw, 3), np.float32)
                col[:, ox - 14:ox - 14 + STRIP[1]] = strip[y0:y0 + ch]
                m[:, ox - 14:ox] = m[:, ox:ox + 1]
            else:
                col = (fab if row == 0 else red)[:, i * cw:(i + 1) * cw].copy()
            depth = np.where(m, m[:, ::-1].cumsum(1)[:, ::-1], 0)  # px do końca zakładki
            edge = m & ~ndimage.binary_erosion(m)
            up = m & ~np.roll(m, 2, 0) & ~edge
            low = m & ~(np.roll(m, -3, 0) & np.roll(m, -3, 1)) & ~edge
            if paper:  # rozwłókniony, jaśniejszy skraj papieru i cień tuż za nim
                col = np.where(((depth > 5) & (depth <= 7))[..., None], col * 0.93, col)
                col = np.where((depth <= 5)[..., None], mix(col, (1.0, 0.97, 0.95), 0.6), col)
                col = np.where((low & (depth > 5) & (np.arange(cw) > ox + 4))[..., None], mix(col, token("flesh"), 0.7), col)
            else:
                fray = smooth(16, 2, depth.astype(np.float32))[..., None]
                col = col * (1 + (lines[..., None] - 1) * fray) * (1 + 0.22 * fray)
                col = np.where(up[..., None], mix(col, token("bone"), 0.22), col)
                col = np.where(low[..., None], mix(col, ink, 0.4), col)
            open_from = ox + 3 if paper else 0
            xs = np.arange(cw)[None]
            rim = edge & (xs >= open_from)
            col = np.where(rim[..., None], void, col)
            sh = np.roll(m, (4, 4), (0, 1)) & (xs >= open_from) & ~m
            c = out[row * ch:(row + 1) * ch, i * cw:(i + 1) * cw]
            c[..., :3] = np.where(m[..., None], col, ink)
            c[..., 3] = m | sh
            if paper:
                c[:, ox - 14:ox - 14 + JOIN, 3] *= np.linspace(0, 1, JOIN)
    save("file-tabs.png", out)


def corner(page, strip):
    """Zagięty prawy dolny róg: odwinięty trójkąt to odbicie prawdziwego brzegu kartki (z jej ząbkami) względem
    zagięcia, spód papieru w cieniu; za zagięciem – następna kartka."""
    (w, h), n = CORNER_BOX, CORNER
    x0, y0 = 1294 + 4 - w, PAGE[1] - h
    img = page[y0:, x0:].copy()
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    u, v = xx - (1294 - n - x0), yy - (824 - n - y0)
    d = (u + v - n) / np.sqrt(2)  # > 0 za zagięciem
    a = np.clip(d + 0.5, 0, 1) * img[..., 3]
    clean = strip[400:400 + h, 20:20 + w]
    shade = mix(token("bone-shade"), (1, 1, 1), 0.3)
    under = mix(clean * shade * 0.98, token("scab-dark") * 0.8, 0.72 * smooth(20, 0, d) + 0.1)
    ru, rv = n - v, n - u  # odbicie
    src = cv2.remap(page[..., 3], ru + (1294 - n), rv + (824 - n), cv2.INTER_LINEAR, borderValue=0)
    flap = src * np.clip(0.5 - d, 0, 1)
    back = clean[::-1] * shade * (1.02 - 0.24 * smooth(-22, -3, d))[..., None]
    back = np.where(((d > -3) & (d < 0.5))[..., None], back * 1.22, back)
    inner = cv2.erode(flap, np.ones((3, 3)))
    back = mix(back, token("flesh-dark"), np.clip(flap - inner, 0, 1) * (d < -1.5) * 0.85)
    sh = cv2.GaussianBlur(np.roll(flap, (-3, -3), (0, 1)), (0, 0), 3.0) * 0.5 * (d < 0) * img[..., 3]
    out = np.zeros((h, w, 4), np.float32)
    out[..., :3] = token("scab-dark")
    out[..., 3] = sh
    for col, al in ((under, a), (back, flap)):
        tot = al + out[..., 3] * (1 - al)
        out[..., :3] = (col * al[..., None] + out[..., :3] * (out[..., 3] * (1 - al))[..., None]) / np.maximum(tot, 1e-4)[..., None]
        out[..., 3] = tot
    save("file-corner.png", out)


def eyelet():
    """Okute oczko: stalowa obrączka na papierze i dziurka."""
    k, n = 4, 26
    im = Image.new("RGBA", (n * k, n * k), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for off, r, col in (((1, 2), 11, (40, 16, 20, 90)), ((0, 0), 11, (30, 26, 32, 255)), ((0, 0), 10, (122, 116, 128, 255)),
                        ((0, 0), 6.5, (30, 26, 32, 255)), ((0, 0), 5.5, (24, 12, 16, 255))):
        x, y = 13 + off[0], 13 + off[1]
        d.ellipse([(x - r) * k, (y - r) * k, (x + r) * k, (y + r) * k], fill=col)
    d.arc([4.5 * k, 4.5 * k, 21.5 * k, 21.5 * k], 175, 290, fill=(214, 208, 218, 255), width=2 * k)
    im.resize((n, n), Image.LANCZOS).save(os.path.join(OUT, "file-eyelet.png"), optimize=True)


# ---------------------------------------------------------------- ikony UI (pixel art ×2, tokeny)

def _icon(w, h, draw):
    """Rysunek 24-bitowy bez AA + obrys 1 px `void`."""
    import gen_char_begin as cb
    from scipy import ndimage
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw(ImageDraw.Draw(im), lambda t: (*cb.rgb(t), 255))
    p = cb.Px(w, h)
    p.a = np.array(im)
    m = p.a[..., 3] > 0
    p.mask(ndimage.binary_dilation(m, np.ones((3, 3))) & ~m, "void")
    return p


def _hourglass(d, c):
    d.polygon([(6, 5), (17, 5), (17, 7), (12, 12), (17, 17), (17, 19), (6, 19), (6, 17), (11, 12), (6, 7)], fill=c("bone"))
    d.polygon([(8, 7), (15, 7), (12, 10), (11, 10)], fill=c("blood"))
    d.polygon([(8, 18), (15, 18), (12, 14), (11, 14)], fill=c("blood"))
    d.line([(11, 10), (11, 15)], fill=c("blood"))
    for y in (3, 19):
        d.rectangle([4, y, 19, y + 2], fill=c("flesh-dark"))
        d.line([(4, y), (19, y)], fill=c("bone-shade"))


def _machines(d, c):
    for box in ((10, 2, 13, 21), (2, 10, 21, 13)):
        d.rectangle(box, fill=c("bone-shade"))
    for x, y in ((4, 4), (16, 4), (4, 16), (16, 16)):
        d.rectangle([x, y, x + 3, y + 3], fill=c("bone-shade"))
    d.ellipse([5, 5, 18, 18], fill=c("bone-shade"))
    d.arc([5, 5, 18, 18], 20, 110, fill=c("flesh"))
    d.ellipse([8, 8, 15, 15], fill=c("void"))
    d.ellipse([10, 10, 13, 13], fill=c("blood"))


def _draftsman(d, c):
    d.rectangle([10, 2, 13, 5], fill=c("flesh"))
    d.line([(11, 5), (5, 18)], fill=c("bone-shade"), width=2)
    d.line([(12, 5), (18, 18)], fill=c("bone"), width=2)
    d.line([(5, 18), (4, 21)], fill=c("flesh"))
    d.line([(18, 18), (20, 21)], fill=c("blood"), width=2)
    d.arc([3, 6, 20, 17], 25, 155, fill=c("flesh-dark"), width=1)
    d.point((11, 4), fill=c("void"))


def _victims(d, c):
    d.ellipse([4, 2, 19, 16], fill=c("bone"))
    d.rectangle([7, 14, 16, 20], fill=c("bone-shade"))
    for x in (6, 13):
        d.rectangle([x, 8, x + 4, 12], fill=c("void"))
        d.point((x + 2, 10), fill=c("alarm"))
    d.rectangle([11, 13, 12, 14], fill=c("void"))
    for x in (9, 12, 14):
        d.line([(x, 17), (x, 20)], fill=c("void"))


def _helpers(d, c):
    d.polygon([(11, 1), (13, 1), (19, 12), (19, 16), (4, 16), (4, 12)], fill=c("scab"))
    d.polygon([(11, 1), (12, 1), (8, 12), (8, 16), (4, 16), (4, 12)], fill=c("blood"))
    d.rectangle([7, 10, 16, 12], fill=c("void"))
    d.rectangle([8, 11, 9, 11], fill=c("bone"))
    d.rectangle([14, 11, 15, 11], fill=c("bone"))
    d.polygon([(4, 16), (19, 16), (21, 21), (2, 21)], fill=c("bone-shade"))
    d.line([(11, 17), (11, 21)], fill=c("flesh-dark"))


def _gamble(d, c):
    d.rectangle([2, 5, 21, 19], fill=c("bone"))
    d.rectangle([2, 17, 21, 19], fill=c("bone-shade"))
    d.line([(2, 5), (11, 13)], fill=c("flesh-dark"))
    d.line([(21, 5), (12, 13)], fill=c("flesh-dark"))
    d.ellipse([8, 9, 15, 16], fill=c("blood"))
    d.rectangle([11, 11, 12, 14], fill=c("bone"))


def _junction(d, c):
    d.rectangle([4, 2, 16, 18], fill=c("flesh"))
    d.rectangle([7, 5, 19, 21], fill=c("bone"))
    for y in (13, 15, 17):
        d.line([(10, y), (16 - (y == 17) * 3, y)], fill=c("flesh-dark"))
    d.line([(10, 2), (10, 9)], fill=c("blood"))
    d.line([(10, 9), (13, 9)], fill=c("blood"))
    d.line([(13, 9), (13, 3)], fill=c("blood"))
    d.line([(12, 3), (12, 7)], fill=c("blood"))


def _pact(d, c):
    d.rectangle([3, 11, 17, 21], fill=c("bone"))
    d.line([(5, 18), (8, 16), (10, 18), (13, 17)], fill=c("blood"))
    d.line([(5, 14), (9, 14)], fill=c("flesh-dark"))
    d.polygon([(21, 1), (21, 6), (15, 13), (12, 15), (14, 9)], fill=c("blood"))
    d.line([(20, 3), (12, 15)], fill=c("bone-shade"))


CATEGORY = {"hourglass": _hourglass, "machines": _machines, "draftsman": _draftsman, "victims": _victims,
            "helpers": _helpers, "gamble": _gamble, "junction": _junction, "pact": _pact}


def _shares_arrow(d, c):
    """Plik odcinków akcji i strzałka kursu w górę."""
    for k, t in ((0, "flesh-dark"), (3, "flesh"), (6, "bone-shade")):
        d.polygon([(2, 24 - k), (16, 20 - k), (29, 24 - k), (15, 29 - k)], fill=c(t))
    d.line([(9, 18), (15, 20), (22, 17)], fill=c("scab"))
    d.line([(3, 14), (9, 9), (14, 12), (23, 4)], fill=c("blood"), width=3)
    d.polygon([(18, 2), (27, 1), (26, 10)], fill=c("alarm"))


def icons():
    import gen_char_begin as cb
    cb.OUT = os.path.join(REPO, "assets/ui/staff_file")
    os.makedirs(cb.OUT, exist_ok=True)
    for name, fn in CATEGORY.items():
        _icon(24, 24, fn).save(f"tab_{name}.png")
    _icon(33, 33, _shares_arrow).save("shares_arrow.png")


def back():
    """Mały firmowy przycisk „wróć”: sama strzałka na emaliowanej tabliczce – kółko i zaokrąglony kwadrat."""
    import gen_char_begin as cb
    from scipy import ndimage
    cb.OUT = os.path.join(REPO, "assets/ui/back")
    os.makedirs(cb.OUT, exist_ok=True)
    n, a = 40, 36  # klatka i lico (px grafiki); reszta – twardy cień
    yy, xx = np.mgrid[0:n, 0:n]
    c = (a - 1) / 2
    q = np.maximum(np.abs(np.stack([xx, yy]) - c) - (c - 7), 0)
    shapes = {"circle": np.hypot(xx - c, yy - c) <= c + 0.3, "square": np.hypot(q[0], q[1]) <= 7.3}
    arrow = np.zeros((n, n), bool)
    for i in range(8):  # grot
        arrow[17 - i:19 + i, 8 + i] = True
    arrow[15:21, 16:28] = True
    looks = {"": ("bone-shade", "bone", "flesh", "scab", "void"), "_hover": ("scab", "blood", "scab-dark", "flesh", "bone"),
             "_press": ("scab-dark", "scab-deep", "scab", "flesh-dark", "bone-shade")}
    er = ndimage.binary_erosion
    for shape, m in shapes.items():
        for state, (face, hi, lo, ring, ink) in looks.items():
            p, o = cb.Px(n, n), 2 if state == "_press" else 0
            p.mask(np.roll(m, (4, 4), (0, 1)), "ink")
            f, ar = np.roll(m, (o, o), (0, 1)), np.roll(arrow, (o, o), (0, 1))
            e1, e2, e4, e5 = (er(f, iterations=i) for i in (1, 2, 4, 5))
            p.mask(f, "void")
            p.mask(e1, face)
            up = np.roll(e1, (1, 1), (0, 1))  # rant: światło z lewej-góry, cień z prawej-dołu
            p.mask(e1 & ~up, hi)
            p.mask(e1 & ~np.roll(e1, (-1, -1), (0, 1)), lo)
            p.mask(e4 & ~e5, ring)
            p.mask(ar, ink)
            p.save(f"back_{shape}{state}.png")


def photo():
    src = Image.open(os.path.join(REPO, "assets/sprites/characters/screen/char_screen_condemned.png")).convert("RGB")
    im = src.crop((900, 190, 1420, 790)).resize((416, 480), Image.LANCZOS)
    a = np.asarray(im, np.float32) / 255
    a = np.clip(a * 1.9 + 0.02, 0, 1)
    a = mix(a, a.mean(-1, keepdims=True) * np.float32((1.0, 0.86, 0.9)), 0.55)
    W, H = 480, 592
    out = np.zeros((H, W, 4), np.float32)
    out[..., :3] = (0.94, 0.87, 0.86)
    out[..., :3] *= (0.94 + 0.08 * noise(H, W, 80, 2))[..., None]
    out[..., 3] = 1
    out[32:512, 32:448, :3] = a
    save("file-photo.png", out)


if __name__ == "__main__":
    PARTS = {"desk": desk, "folder": folder, "forms": forms, "eyelet": eyelet,
             "icons": icons, "back": back, "photo": photo}
    for part in sys.argv[1:] or PARTS:
        PARTS[part]()
