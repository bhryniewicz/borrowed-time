"""python3 podglad.py <zrzut 1920×1080> <katalog> – podglad.png i podglad.gif; napisy tylko w podglądzie."""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
ROOT = Path(__file__).resolve().parents[5]
A = ROOT / "assets/sprites/v3/roj"
F = {k: str(ROOT / "assets/fonts" / v) for k, v in {"s": "BTSilkscreenPL.ttf", "t": "SpecialElite-Regular.ttf"}.items()}
BONE, RED = "#f3d8d8", "#6e1719"
# pola tekstu (x, y, w, h) w px obrazu spoczynku; próbka EN, PL, rozmiar, barwa, krój
T = {"start": [((16, 9, 44, 44), "3", "12", 24, BONE, "s"), ((78, 14, 324, 34), "WAVE BEGINS", "FALA NADCHODZI", 24, BONE, "s")],
     "miniboss": [((86, 16, 244, 32), "MINI-BOSS", "MINI-BOSS", 24, BONE, "s"), ((344, 16, 116, 32), "WAVE 3/6", "FALA 12/12", 16, BONE, "s")],
     "boss": [((172, 16, 248, 32), "FLOOR BOSS", "BOSS PIĘTRA", 24, BONE, "s"), ((434, 16, 116, 32), "WAVE 6/6", "FALA 12/12", 16, BONE, "s")],
     "start_strip": [((188, 17, 44, 44), "3", "12", 24, BONE, "s"), ((252, 22, 396, 34), "WAVE BEGINS", "FALA NADCHODZI", 24, BONE, "s")],
     "miniboss_strip": [((252, 22, 396, 34), "MINI-BOSS", "MINI-BOSS", 24, BONE, "s"), ((676, 22, 124, 34), "WAVE 3/6", "FALA 12/12", 16, BONE, "s")],
     "boss_strip": [((116, 22, 260, 34), "FLOOR BOSS", "BOSS PIĘTRA", 24, BONE, "s"), ((524, 22, 260, 34), "WAVE 6/6", "FALA 12/12", 24, BONE, "s")],
     "prep": [((112, 20, 292, 32), "PREPARE - NO LIMIT", "PRZYGOTOWANIA", 24, BONE, "s")],
     "cleared": [((152, 24, 292, 30), "REPELLED", "FALA ODPARTA", 24, RED, "s"), ((152, 55, 292, 20), "WAVE 3 / 6", "FALA 3 / 6", 16, RED, "t")],
     "cleared_strip": [((124, 24, 530, 34), "REPELLED", "FALA ODPARTA", 24, RED, "s"), ((664, 24, 216, 34), "WAVE 3 / 6", "FALA 3 / 6", 24, RED, "t")]}
N = {k: 8 if "boss" in k else 6 for k in T}
def load(k, lang=0):
    im = Image.open(A / f"wave_calls_v2_{k}.png").convert("RGBA")
    d = ImageDraw.Draw(im); d.fontmode = "1"
    for (x, y, w, h), *s, q, c, f in T[k] if lang else ():
        d.fontmode = "1" if f == "s" else "L"
        b = d.textbbox((0, 0), s[lang - 1], font=(ft := ImageFont.truetype(F[f], q)))
        if b[2] - b[0] > w or b[3] - b[1] > h: print("NIE MIEŚCI SIĘ", k, s[lang - 1], b, (w, h))
        d.text((x + w / 2, y + h / 2), s[lang - 1], font=ft, fill=c, anchor="mm")
    return im
CENTER, TOP = 590, 124      # środek tablicy między rzędami pułapek; górna krawędź pasa pod sztandarem
def mock(shot, k, lang=1):
    m = shot.copy(); im = load(k, lang); y = TOP if k == "prep" or "strip" in k else CENTER - im.height // 2
    m.paste(im, (700 - im.width // 2, y), im); return m
if __name__ == "__main__":
    shot, R = Image.open(sys.argv[1]).convert("RGB"), Path(sys.argv[2])
    sh = Image.new("RGB", (1900, 700 + 1080 + 1000), (27, 26, 29))
    fl = shot.crop((200, 925, 1150, 1075))
    for y in range(0, 700, 150): sh.paste(fl, (950, y))
    sh.paste((27, 26, 29), (0, 700, 1900, 2800))
    y = 10
    for row in (("start", "cleared"), ("miniboss",), ("boss",), ("prep",), ("start_strip",), ("miniboss_strip",), ("boss_strip",), ("cleared_strip",)):
        for c in (0, 1):
            x, h = 20 + c * 950, 0
            for k in row:
                im = load(k, c); sh.paste(im, (x, y), im); x += im.width + 20; h = max(h, im.height)
        y += h + 14
    a = mock(shot, "boss"); im = load("miniboss_strip", 2); a.paste(im, (250, TOP), im)
    sh.paste(a.crop((0, 0, 1900, 1080)), (0, 700))
    for i, k in enumerate(("start", "miniboss", "cleared", "prep", "boss_strip", "cleared_strip")):
        sh.paste(mock(shot, k, 2).crop((0, 0, 1400, 1080)).resize((628, 484), Image.LANCZOS), (i % 3 * 635, 1790 + i // 3 * 495))
    sh.save(R / "podglad.png", optimize=True)
    fr = []
    base = shot.crop((200, 300, 1200, 1000)).point(lambda v: v)
    lay = [("start", (0, 0)), ("miniboss", (420, 0)), ("boss", (0, 110)), ("prep", (560, 140)), ("start_strip", (20, 230)), ("miniboss_strip", (20, 350)), ("boss_strip", (20, 470)), ("cleared", (400, 540))]
    base = Image.new("RGB", (960, 760), (27, 26, 29)); 
    for yy in range(0, 760, 150): base.paste(fl, (0, yy))
    for i in range(16):
        c = base.copy()
        for k, p in lay:
            st = Image.open(A / f"wave_calls_v2_{k}_in.png"); w = st.width // N[k]; j = min(i, N[k] - 1)
            f = st.crop((j * w, 0, j * w + w, st.height)); c.paste(f, p, f)
        fr.append(c.quantize(96, dither=0))
    fr[0].save(R / "podglad.gif", save_all=True, append_images=fr[1:], duration=[60] * 15 + [900], loop=0)
