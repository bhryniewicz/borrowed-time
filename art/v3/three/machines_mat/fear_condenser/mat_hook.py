"""Kondensator Strachu, matowy malunek (../README.md): poziom strachu w kryształach i błękitny odblask wyładowania na bryle.
STRACH = `fear` ze starej taśmy (pack.py: IDLE, WORK) w kratkach od ostrza; kryształ ma 42 kratki."""
import cv2
import numpy as np

STRACH = {'idle': (12, 13, 15, 16, 15, 13), 'work': (12, 18, 26, 34, 44, 46, 24, 9)}
CIECZ = ('#2a5b9c', '#3f86d6', '#74b0ec')
PELNY = ('#3f86d6', '#6cabec', '#a9d2f4')                    # cios: kryształ świeci cały
ODBLASK = '#5b8fc9'


def farba(img, b, grupy, hx):
    K, (t, i) = b['K'], b['klatka']
    m = grupy['krysztal']
    xx = (np.arange(m.shape[1]) / K)[None]
    for lewy in (True, False):
        k = m & ((b['r'][..., 0] < 0) == lewy)
        if not k.any():
            continue
        y = (np.nonzero(k.any(1))[0].max() - np.arange(m.shape[0]))[:, None] / K      # px taśmy od ostrza
        top = STRACH[t][i] * 2 + 2.2 * np.sin(xx / 7 + 2 * np.pi * i / (8 if t == 'work' else 6) + (0 if lewy else 2))
        ton = np.abs(img[..., None, :] - np.stack([hx(c) for c in ('#26304a', '#3a4c70', '#587298')])).sum(-1).argmin(-1)
        s = k & (y < top)
        img[s] = np.stack([hx(c) for c in (PELNY if (t, i) == ('work', 5) else CIECZ)])[ton[s]]
        img[k & (y < top) & (y > top - 2.6)] = hx('#a9d2f4')                           # lustro cieczy
    p = grupy['prad']
    if p.any() and t == 'work':                                                        # odblask na żelazie: dwa płaskie pasma
        L = cv2.GaussianBlur(p.astype(np.float32), (0, 0), 9 * K)
        c = np.any([grupy[n] for n in ('zelazo', 'kamien', 'obrecze', 'stal', 'dym')], 0)
        for prog in (.10, .24):
            s = c & (L > prog)
            img[s] = img[s] * .78 + hx(ODBLASK) * .22
    return img
