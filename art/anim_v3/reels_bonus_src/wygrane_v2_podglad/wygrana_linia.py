"""a) wygrana_linia_v2.mp4 – zwykła (CIACH!, +6 KRWI) i mocna (RZEŹ!, +18 KRWI) wygrana linii na prawdziwej klatce gry.
Użycie: python3 wygrana_linia.py [wyjście.mp4] [--frames t1,t2,...  → same PNG klatek]"""
import sys, os, math, numpy as np
from PIL import Image
from lib import P, W, H, FPS, Video, caption, blend, ease_io, seg, to_u8
from fx import LineShow, game_frame, with_cells, PANEL, SCRATCH

bg0 = game_frame()
bgB = with_cells(bg0, {(1, 2): (0, 2), (1, 1): (0, 1)})     # dolny rząd: krew ×3 (jedna linia)
T_SWITCH = 2.95
DUR = 6.5


def build():
    return [LineShow(0.5, [(0, 2), (1, 1), (2, 0)], 1, 'CIACH!', 6, seed=3),
            LineShow(3.35, [(0, 2), (1, 2), (2, 2)], 2, 'RZEŹ!', 18, seed=9)]


def frame(shows, t, dt):
    bg = bg0 if t < T_SWITCH else bgB
    c = bg.copy()
    for s in shows: s.draw(c, bg, t, dt)
    # przejście między przykładami: krótkie przyciemnienie panelu (jak nowe pociągnięcie)
    d = 1 - abs(t - T_SWITCH) / 0.18
    if d > 0: blend(c, P['void-deep'], np.full((H, PANEL[2] - PANEL[0]), min(1, d) * 0.85, np.float32), PANEL[0], 0)
    caption(c, 'POZIOM 1 – ZWYKŁA WYGRANA LINII' if t < T_SWITCH else 'POZIOM 2 – MOCNA WYGRANA LINII', 24, 1040)
    return c


if __name__ == '__main__':
    args = sys.argv[1:]
    out = args[0] if args and not args[0].startswith('--') else os.path.join(SCRATCH, 'wygrana_linia_v2.mp4')
    shows = build()
    n = int(DUR * FPS)
    if '--frames' in args:
        want = [float(x) for x in args[args.index('--frames') + 1].split(',')]
        wi = {int(round(x * FPS)) for x in want}
        for i in range(n):
            t = i / FPS; c = frame(shows, t, 1 / FPS)
            if i in wi: Image.fromarray(to_u8(c)).save(os.path.join(SCRATCH, f'_lin_{t:.2f}.png'))
            if i >= max(wi): break
        sys.exit()
    v = Video(out)
    for i in range(n):
        v.write(frame(shows, i / FPS, 1 / FPS))
    v.close()
    print(out)
