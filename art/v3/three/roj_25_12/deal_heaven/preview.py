#!/usr/bin/env python3
"""Makieta ekranu (tło + przedstawiciel + 3 umowy + pieczęcie). python3 preview.py <katalog z PNG> <katalog podglądu>. Teksty tylko poglądowe."""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
A, O = Path(sys.argv[1]), Path(sys.argv[2]); F = Path(__file__).resolve().parents[5] / 'assets/fonts'
I = lambda n: Image.open(A / f'deal_heaven_{n}.png').convert('RGBA')
booth, reps, seal, paper = I('booth'), I('rep'), I('seal'), I('paper')
tw, tb = ImageFont.truetype(str(F / 'SpecialElite-Regular.ttf'), 19), ImageFont.truetype(str(F / 'SpecialElite-Regular.ttf'), 25)
T = [('Gwarancja serwisowa', 'naprawa wszystkich\nMaszyn', '100 Monet'), ('Rabat pracowniczy', 'ceny niższe o 15%\ndo końca zlecenia', '50 Dusz'), ('Świetlista procedura', 'obrażenia dla szefów\n+15%', '8 Zaworów')]
def screen(m, frames):
    s = Image.new('RGBA', (1920, 1080), (13, 12, 15, 255)); s.alpha_composite(booth); s.alpha_composite(reps.crop((m * 520, 0, m * 520 + 520, 640)), (50, 272))
    for i, x in enumerate((620, 1052, 1484)):
        sh = Image.new('RGBA', paper.size, (13, 12, 15, 0)); sh.putalpha(paper.getchannel('A').point(lambda v: int(v * .55))); s.alpha_composite(sh, (x + 8, 200)); s.alpha_composite(paper, (x, 190)); d = ImageDraw.Draw(s)
        n, g, p = T[i]; ink = (36, 35, 42); d.text((x + 92, 190 + 56), n, ink, tb); d.text((x + 34, 190 + 112), 'DOSTAJESZ', (39, 82, 144), tw); d.multiline_text((x + 34, 190 + 142), g, ink, tb, spacing=8)
        d.text((x + 34, 190 + 252), 'PŁACISZ', (39, 82, 144), tw); d.text((x + 34, 190 + 284), p, ink, tb); d.multiline_text((x + 34, 190 + 368), '+15% szansy kontroli\n(na zakręcenie 1,2% na 1,4%)', ink, tw, spacing=8)
        f = frames[i]
        if f is not None: s.alpha_composite(seal.crop((f * 240, 0, f * 240 + 240, 240)).resize((150, 150), Image.LANCZOS), (x + 326 - 75, 190 + 481 - 74))
    return s
a = screen(0, (0, 1, 2)); a.convert('RGB').save(O / 'podglad.png'); screen(1, (None,) * 3).convert('RGB').save(O / 'podglad_urazony.png')
