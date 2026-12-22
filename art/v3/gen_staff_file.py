#!/usr/bin/env python3
"""Grafiki ekranu AKTA PRACOWNIKA (dawne Drzewo Blizn; decyzja autora 21.12.2026, scripts/ui/scar_tree_screen.gd).

ROBOCZE (`placeholder`) – proceduralnie, do podmiany w ComfyUI. Bez tekstów: napisy, tabelę i zakładki rysuje gra.
  desk-bg.png     960×540   biurko w ciemności, dwie poświaty świec
  file-folder.png 1384×960  skórzana teczka pod kartkami
  file-sheet.png  1298×892  kartka akt (druk UNDEVIL INC.: pasek, 6 linijek wierszy, dziurki segregatora)
  file-account.png 400×262  kwit konta udziałów, file-reset.png 620×430 druk okna resetu, file-ring.png kółko
  file-photo.png  480×592   zdjęcie służbowe (kadr z char_screen_condemned)

  tab_*.png, shares_*.png   ikony działów i waluty – pixel art ×2, tokeny palety (assets/ui/staff_file/)

Uruchom: python3 art/v3/gen_staff_file.py [desk folder forms ring icons photo]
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
FOLDER = (1384, 960)
PAGE = (1298, 892)  # StaffFilePage.SIZE
RING_Y = (190, 446, 702)  # środki dziurek (px kartki) – StaffFileSheet.RING_Y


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


def folder():
    """Skórzana teczka pod kartkami (kartka i jej treść to osobne węzły – wertowanie)."""
    W, H = FOLDER
    P = 24  # margines na cień
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    n = (noise(H, W, 26, 3, 4) - 0.5) * 5
    d = np.minimum(np.minimum(xx - P, W - P - xx), np.minimum(yy - P, H - P - yy)) + n
    f = smooth(-0.8, 0.8, d)
    sh = cv2.GaussianBlur(np.roll(f, (12, 8), (0, 1)), (0, 0), 9) * 0.7
    leather = mix((0.15, 0.055, 0.075), (0.30, 0.10, 0.13), noise(H, W, 70, 5, 6))
    leather *= (0.75 + 0.35 * smooth(0, 14, d))[..., None]
    out = np.zeros((H, W, 4), np.float32)
    a = f + sh * (1 - f)
    out[..., :3] = leather * (f / np.maximum(a, 1e-4))[..., None]
    out[..., 3] = a
    save("file-folder.png", out)


def forms():
    """Druki UNDEVIL INC. tego ekranu (papier i pasek z gen_work_form.Form): kartka akt, kwit konta, okno resetu."""
    import gen_work_form as wf

    def paper(w, h, seed, title, pitch, foot):
        f = wf.Form(w, seed, title)
        f.FIELD = (0, 0)  # bez pola pieczątki
        f.HM, f.HT, f.HB = pitch, (104 if title else 62), foot
        return f.paper(h)

    page = paper(PAGE[0], PAGE[1], 151, True, 116, 88)
    d = ImageDraw.Draw(page)
    for y in RING_Y:  # dziurki na kółka segregatora
        d.ellipse([12, y - 8, 28, y + 8], fill=(34, 16, 20, 255), outline=(150, 118, 108, 255))
    page.save(os.path.join(OUT, "file-sheet.png"), optimize=True)
    paper(400, 262, 163, False, 400, 40).save(os.path.join(OUT, "file-account.png"), optimize=True)
    paper(620, 430, 171, True, 600, 116).save(os.path.join(OUT, "file-reset.png"), optimize=True)


def ring():
    """Stalowe kółko segregatora: od grzbietu teczki do dziurki w kartce."""
    k, W, H = 4, 48, 30
    im = Image.new("RGBA", (W * k, H * k), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for off, wd, col in ((0, 9, (16, 12, 16, 255)), (0, 6, (104, 100, 114, 255)), (-1, 2, (208, 204, 214, 255))):
        d.arc([4 * k, (5 + off) * k, 43 * k, (37 + off) * k], 182, 358, fill=col, width=wd * k)
    im.resize((W, H), Image.LANCZOS).save(os.path.join(OUT, "file-ring.png"), optimize=True)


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


def _shares_candles(d, c):
    """Wykres giełdowy ze świec: woskowe słupki z knotami, czerwona strzałka hossy."""
    for x, y0, y1, wax in ((4, 17, 26, "flesh"), (12, 12, 23, "bone-shade"), (20, 9, 19, "bone")):
        d.rectangle([x, y0, x + 5, y1], fill=c(wax))
        d.line([(x + 5, y0), (x + 5, y1)], fill=c("flesh-dark"))
        d.line([(x + 1, y0 + 1), (x + 1, y0 + 4)], fill=c("bone"))
        d.line([(x + 2, y1), (x + 2, y1 + 3)], fill=c("flesh-dark"))  # dolny knot
        d.line([(x + 2, y0 - 2), (x + 2, y0 - 1)], fill=c("flesh-dark"))
        d.rectangle([x + 2, y0 - 5, x + 3, y0 - 3], fill=c("alarm"))
        d.point((x + 2, y0 - 6), fill=c("alarm"))
        d.point((x + 2, y0 - 3), fill=c("bone"))
    d.line([(1, 1), (1, 30), (30, 30)], fill=c("blood"), width=1)


def _shares_paper(d, c):
    """Świadectwo udziałowe: papier z ramką, linijki i lakowa pieczęć z ogonkami."""
    d.rectangle([2, 4, 29, 25], fill=c("bone-shade"))
    d.rectangle([2, 4, 29, 5], fill=c("bone"))
    d.rectangle([4, 7, 27, 23], outline=c("scab"))
    d.rectangle([8, 9, 23, 11], fill=c("scab"))
    for y, x1 in ((14, 24), (17, 17), (20, 15)):
        d.line([(7, y), (x1, y)], fill=c("flesh-dark"))
    d.polygon([(20, 24), (19, 30), (22, 28), (23, 24)], fill=c("scab"))
    d.polygon([(24, 24), (25, 28), (28, 30), (27, 24)], fill=c("scab"))
    d.ellipse([18, 15, 29, 26], fill=c("blood"))
    d.arc([18, 15, 29, 26], 170, 290, fill=c("alarm"))
    d.line([(22, 19), (22, 22)], fill=c("bone"))
    d.line([(25, 19), (25, 22)], fill=c("bone"))
    d.line([(23, 23), (24, 23)], fill=c("bone"))


def _shares_arrow(d, c):
    """Plik odcinków akcji i strzałka kursu w górę."""
    for k, t in ((0, "flesh-dark"), (3, "flesh"), (6, "bone-shade")):
        d.polygon([(2, 24 - k), (16, 20 - k), (29, 24 - k), (15, 29 - k)], fill=c(t))
    d.line([(9, 18), (15, 20), (22, 17)], fill=c("scab"))
    d.line([(3, 14), (9, 9), (14, 12), (23, 4)], fill=c("blood"), width=3)
    d.polygon([(18, 2), (27, 1), (26, 10)], fill=c("alarm"))


SHARES = {"candles": _shares_candles, "paper": _shares_paper, "arrow": _shares_arrow}


def icons():
    import gen_char_begin as cb
    cb.OUT = os.path.join(REPO, "assets/ui/staff_file")
    os.makedirs(cb.OUT, exist_ok=True)
    for name, fn in CATEGORY.items():
        _icon(24, 24, fn).save(f"tab_{name}.png")
    for name, fn in SHARES.items():
        _icon(33, 33, fn).save(f"shares_{name}.png")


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
    PARTS = {"desk": desk, "folder": folder, "forms": forms, "ring": ring, "icons": icons, "photo": photo}
    for part in sys.argv[1:] or PARTS:
        PARTS[part]()
