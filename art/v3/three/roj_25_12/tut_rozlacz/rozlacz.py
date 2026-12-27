# Czerwony przycisk konca rozmowy (samouczek, 27.12.2026): ta sama farba, oprawa i kosc co zielona sluchawka
# (../tut_okno/okno.py, answer), sluchawka lezy poziomo – odlozona. 3 klatki: zwykly, najechany, wcisniety.
# Uzycie: python3 rozlacz.py <katalog wyjsciowy>
import os, sys, numpy as np, cv2
OUT = sys.argv[1]
sys.argv = ['okno.py', OUT, '-']  # same narzedzia, bez rysowania
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'tut_okno', 'okno.py')).read())
W, H, CX, CY, K = 200, 204, 100, 98, .6  # malowane wieksze, w grze 120x122


def hang_up():
    F = []
    for st in range(3):
        p = P(W, H, 70); y = CY + (4 if st == 2 else 0); k = (1., 1.36, .6)[st]
        m = p.circ(CX, y, 76); p.shadow(m, 6, 3, 7 if st < 2 else 3, .75)
        p.paint(m, SLATE * .85, 4); p.paint(p.circ(CX, y, 65), rgb('#7f1620') * k, 9, .13, 2, amp=.8)
        p.c += (blur(p.circ(CX - 16, y - 24, 24), 14) * p.circ(CX, y, 62) * .18 * k)[..., None] * BONE
        q = 4; a = np.zeros((H * q, W * q), np.uint8); cx, cy = CX * q, (y + 12) * q
        cv2.ellipse(a, (cx, cy), (37 * q, 21 * q), 0, 184, 356, 255, 15 * q, cv2.LINE_AA)
        for s in (-1, 1):  # muszle: grube, sciete ku dolowi
            cv2.ellipse(a, (cx + s * 36 * q, cy + 6 * q), (14 * q, 12 * q), s * 12, 0, 360, 255, -1, cv2.LINE_AA)
        h = cv2.resize(a, (W, H), interpolation=cv2.INTER_AREA) / np.float32(255)
        p.put(np.roll(blur(h, 2), (4, 3), (0, 1)), INK, .6); p.paint(h, BONE * min(1, .92 * k), 3, .07, 1.4, amp=.5)
        if st == 1: p.glow(m, rgb('#d0303a'), .2, 8)
        im = np.dstack([p.c[..., ::-1] * p.a[..., None], p.a])  # premultiplikacja – czyste krawedzie po zmniejszeniu
        im = cv2.resize(im, (round(W * K), round(H * K)), interpolation=cv2.INTER_AREA)
        im[..., :3] /= np.maximum(im[..., 3:], 1e-4)
        F.append(im)
    cv2.imwrite(f'{OUT}/tut_btn_hang_up.png', (np.clip(np.hstack(F), 0, 1) * 255 + .5).astype(np.uint8))


hang_up()
