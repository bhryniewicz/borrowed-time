"""python3 podglad.py <zrzut 1920×1080> <katalog> – podglad.png i podglad.gif; napisy tylko w podglądzie."""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
ROOT = Path(__file__).resolve().parents[5]
A = ROOT / "assets/sprites/v3/roj"
F = str(next((ROOT / "assets/fonts").rglob("*Silkscreen*PL*.ttf"), None) or next((ROOT / "assets/fonts").rglob("Silkscreen*.ttf")))
BONE, RED = "#f3d8d8", "#6e1719"
# pola tekstu (x, y, w, h) w px obrazu spoczynku; próbka, krój, barwa
T = {"start": [((38, 42, 68, 68), "3", 40, BONE), ((146, 44, 336, 64), "WAVE BEGINS", 32, BONE)],
     "cleared": [((126, 38, 210, 50), "REPELLED", 32, RED), ((126, 94, 210, 24), "WAVE 3 / 6", 16, RED)],
     "miniboss": [((180, 72, 364, 48), "SEMI-BOSS", 32, BONE), ((178, 133, 196, 18), "WAVE 3 / 6", 16, BONE)],
     "boss": [((130, 100, 460, 66), "FLOOR BOSS", 48, BONE), ((274, 186, 172, 24), "WAVE 6 / 6", 16, BONE)],
     "prep": [((102, 42, 286, 36), "PREPARE - NO LIMIT", 16, BONE)]}
N = {"start": 6, "cleared": 6, "miniboss": 8, "boss": 8}
def text(im, k, off=(0, 0)):
    d = ImageDraw.Draw(im); d.fontmode = "1"
    for (x, y, w, h), s, q, c in T[k]:
        d.text((off[0] + x + w / 2, off[1] + y + h / 2), s, font=ImageFont.truetype(F, q), fill=c, anchor="mm")
def load(k, t=True):
    im = Image.open(A / f"wave_calls_{k}.png").convert("RGBA")
    if t: text(im, k)
    return im
if __name__ == "__main__":
    shot, R = Image.open(sys.argv[1]).convert("RGB"), Path(sys.argv[2])
    fl = shot.crop((140, 600, 1400, 940))
    sh = Image.new("RGB", (1920, 760 + 1080 + 390), (27, 26, 29))
    for x in (0, 1260):
        for y in (0, 340, 680): sh.paste(fl.transpose(Image.FLIP_LEFT_RIGHT) if x else fl, (x, y))
    sh.paste((27, 26, 29), (0, 760, 1920, 2400))
    for t, y0 in ((False, 0), (True, 380)):
        for k, p in (("start", (10, 20)), ("cleared", (560, 14)), ("prep", (980, 30)), ("miniboss", (10, 185)), ("boss", (640, 145))):
            im = load(k, t); sh.paste(im, (p[0], p[1] + y0), im)
    def mock(k, prep=False):
        m = shot.copy(); im = load(k); m.paste(im, (700 - im.width // 2, 540 - im.height // 2), im); return m
    sh.paste(mock("boss"), (0, 760))
    for i, k in enumerate(("start", "cleared", "miniboss", "prep")):
        sh.paste(mock(k).crop((0, 0, 1400, 1080)).resize((476, 367), Image.LANCZOS), (i * 481, 1850))
    sh.save(R / "podglad.png", optimize=True)
    fr = []
    for i in range(16):
        c = shot.crop((0, 300, 1400, 1060)).copy()
        for k, p in (("start", (20, 20)), ("cleared", (740, 10)), ("miniboss", (10, 250)), ("boss", (540, 440))):
            st = Image.open(A / f"wave_calls_{k}_in.png"); w = st.width // N[k]; j = min(i, N[k] - 1)
            f = st.crop((j * w, 0, j * w + w, st.height)); c.paste(f, p, f)
        fr.append(c.resize((700, 380), Image.NEAREST))
    fr[0].save(R / "podglad.gif", save_all=True, append_images=fr[1:], duration=[60] * 15 + [900], loop=0)
