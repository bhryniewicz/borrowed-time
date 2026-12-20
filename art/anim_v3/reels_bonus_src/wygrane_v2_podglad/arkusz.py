"""c) wygrane_v2_arkusz.png – kulminacje z obu filmów (klatki wycięte z mp4)."""
import os, subprocess, sys, numpy as np
from PIL import Image, ImageDraw, ImageFont
from lib import P
from fx import SCRATCH

FONT = '/usr/share/fonts/opentype/inter/Inter-SemiBold.otf'
LIN = os.path.join(SCRATCH, 'wygrana_linia_v2.mp4'); WS = os.path.join(SCRATCH, 'wielki_strzal_v3.mp4')
ROW1 = [(LIN, 0.60, 'zwykła: cięcie linii'), (LIN, 1.25, 'zwykła: CIACH! + kwota'), (LIN, 2.10, 'zwykła: okrzyk rozcięty'),
        (LIN, 3.42, 'mocna: cięcie + krew'), (LIN, 3.95, 'mocna: RZEŹ! + pęknięcia'), (LIN, 5.50, 'mocna: rozpad w popiół')]
ROW2 = [(WS, 0.85, 'zwolnienie + winieta'), (WS, 1.05, 'klatka uderzeniowa 1'), (WS, 1.07, 'klatka uderzeniowa 2'),
        (WS, 1.30, 'wbicie napisu, pęknięcia'), (WS, 2.60, 'łańcuchy + nabijanie'), (WS, 3.84, 'finał sumy'),
        (WS, 4.60, 'trwanie (dym, popiół)'), (WS, 5.55, 'rozpad napisu'), (WS, 6.00, 'wyjście')]


def grab(path, t):
    out = os.path.join(SCRATCH, f'_ark_{os.path.basename(path)}_{t:.2f}.png')
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-ss', f'{t:.3f}', '-i', path, '-frames:v', '1', out], check=True)
    return Image.open(out).convert('RGB')


def hexc(n): return tuple(int(v * 255 + 0.5) for v in P[n])


if __name__ == '__main__':
    f = ImageFont.truetype(FONT, 22); fh = ImageFont.truetype(FONT, 30)
    cw, chh = 450, 467                       # kafel panelu (crop 540×560 ×0,833)
    ww, wh = 900, 506
    Wd = 6 * cw; Hd = 60 + chh + 36 + 3 * (wh + 36) + 20
    sh = Image.new('RGB', (Wd, Hd), hexc('void-deep')); d = ImageDraw.Draw(sh)
    d.text((16, 14), 'WYGRANE v2 – linia (panel automatu, poziom 1 i 2)', fill=hexc('bone'), font=fh)
    y = 60
    for i, (p, t, lab) in enumerate(ROW1):
        im = grab(p, t).crop((1380, 60, 1920, 620)).resize((cw, chh), Image.LANCZOS)
        sh.paste(im, (i * cw, y)); d.text((i * cw + 10, y + chh + 6), f'{t:.2f} s – {lab}', fill=hexc('bone-shade'), font=f)
    y += chh + 36
    for i, (p, t, lab) in enumerate(ROW2):
        im = grab(p, t).resize((ww, wh), Image.LANCZOS)
        x = (i % 3) * ww; yy = y + (i // 3) * (wh + 36)
        sh.paste(im, (x, yy)); d.text((x + 10, yy + wh + 6), f'Wielki Strzał {t:.2f} s – {lab}', fill=hexc('bone-shade'), font=f)
    out = os.path.join(SCRATCH, 'wygrane_v2_arkusz.png'); sh.save(out); print(out)
