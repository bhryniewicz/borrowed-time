"""Plansze porównawcze ze zrzutów gry (KATALOG/gra/{walka,kupno}_{obecny,1,2}.png). python3 -B plansze.py KATALOG"""
import os, sys
import numpy as np, cv2
from PIL import Image, ImageDraw, ImageFont
W = sys.argv[1]; F = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../../assets/fonts/SpecialElite-Regular.ttf")
X = 1401; T = lambda n: np.asarray(Image.open(f"{W}/gra/{n}.png").convert("RGB")).astype(np.float32)
def scena(k, s):  # ta sama chwila sali, podmieniony tylko panel; w próbach miękki cień panelu na posadzce
    a = T(f"{k}_obecny")
    if s != "obecny":
        d = np.arange(X)[::-1]; m = 1 - .55 * np.clip(1 - d / 46, 0, 1) ** 1.3; a[4:1076, 4:X] *= m[None, 4:, None]; a[:, X:] = T(f"{k}_{s}")[:, X:]
    return a
def zgas(a, rects, aktywne):  # ikony o stopień ciemniej; tło kamienia zostaje
    a = a.copy()
    for i, (x0, y0, x1, y1) in enumerate(rects):
        if i in aktywne: continue
        q = a[y0:y1, x0:x1]; t = np.median(q.reshape(-1, 3), 0); m = (np.abs(q - t).max(-1) > 34).astype(np.uint8); m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8)).astype(np.float32)[..., None]
        g = q.mean(-1, keepdims=True); a[y0:y1, x0:x1] = q * (1 - m) + ((g + (q - g) * .72) * .64) * m
    return a
I = lambda a: Image.fromarray(a.clip(0, 255).astype(np.uint8)); ft = ImageFont.truetype(F, 26)
def podpis(im, xs): d = ImageDraw.Draw(im); [d.text((x, 12), t, font=ft, fill=(232, 222, 214)) for x, t in xs]; return im
N = ["obecny", "1", "2"]; nz = {"obecny": "OBECNY", "1": "1  MINIMALNA", "2": "2  MOCNIEJSZA"}
S = {(k, s): scena(k, s) for k in ("walka", "kupno") for s in N}
for s in N: I(S["walka", s]).save(f"{W}/w_grze_{s}.png"); I(S["kupno", s]).save(f"{W}/w_grze_kupno_{s}.png")
for k, out, zb in (("walka", "porownanie", (0, 0, 519, 300)), ("kupno", "porownanie_przed_walka", (0, 0, 519, 300))):
    zb = [(0, 20, 519, 350), (0, 560, 519, 940)]; hh = sum((b - a) * 2 + 16 for _, a, _, b in zb); im = Image.new("RGB", (3 * 1038 + 32, 1080 + 48 + 64 + hh), (20, 18, 24))
    for i, s in enumerate(N):
        p = I(S[k, s][:, X:]); x = i * 1054; im.paste(p, (x + 260, 48)); y = 1080 + 48 + 64
        for b in zb: q = p.crop(b); im.paste(q.resize((q.width * 2, q.height * 2), Image.NEAREST), (x, y)); y += q.height * 2 + 16
        podpis(im, [(x + 260, nz[s])]); ImageDraw.Draw(im).text((x, 1144), nz[s] + "  ×2", font=ft, fill=(232, 222, 214))
    im.save(f"{W}/{out}.png")
c9 = [(X + x + 8, a + 8, X + x + 80, b - 8) for a, b in ((246, 347), (357, 455), (464, 564)) for x in (115, 214, 314)]
ti = [(1420 + 128 * (i % 4), 826 + 131 * (i // 4), 1516 + 128 * (i % 4), 908 + 131 * (i // 4)) for i in range(7)]; tb = [(1540 + 86 * i, 845, 1610 + 86 * i, 928) for i in range(3)]
w, k = S["walka", "1"], S["kupno", "1"]; w2 = zgas(w, c9 + ti, {0, 9}); k2 = zgas(k, c9 + tb, set())
im = Image.new("RGB", (4 * 519 + 48, 1128), (20, 18, 24))
for i, a in enumerate((w, w2, k, k2)): im.paste(I(a[:, X:]), (i * 535, 48))
podpis(im, [(8, "1, ikony obecne"), (543, "1, przygaszone (aktywna: piorun)"), (1078, "1, ikony obecne"), (1613, "1, przygaszone")]).save(f"{W}/ikony.png")
