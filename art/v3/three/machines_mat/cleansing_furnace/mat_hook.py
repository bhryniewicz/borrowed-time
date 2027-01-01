"""Piec Oczyszczenia, matowy malunek (../README.md): płomień w trzech warstwach równoległych do brzegu – czerwień, pomarańcz, blady rdzeń.
Rdzeń siedzi nisko w ogniu i rośnie tylko przy buchnięciu (work 2–5), żeby cios miał jedną najjaśniejszą plamę."""
import cv2
import numpy as np

# grubość czerwieni i pomarańczu (px taśmy); duża druga liczba = bez rdzenia
WARSTWY = {('work', 2): (3.5, 8), ('work', 3): (4, 11), ('work', 4): (4, 10), ('work', 5): (3.5, 8)}
TONY = ('#c42c26', '#e8683f', '#f2b184')


def farba(img, b, grupy, hx):
    K, m = b['K'], grupy['ogien']
    if not m.any():
        return img
    c, p = WARSTWY.get(tuple(b['klatka']), (4.5, 99))
    d = cv2.distanceTransform(np.pad(m, 1).astype(np.uint8), cv2.DIST_L2, 5)[1:-1, 1:-1] / K
    d = cv2.GaussianBlur(d, (0, 0), 1.2 * K)
    y = np.nonzero(m.any(1))[0]
    w = (np.arange(m.shape[0]) - y[0])[:, None] / max(y[-1] - y[0], 1)       # 0 czubek … 1 próg
    img[m] = hx(TONY[0])
    img[m & (d > c + 1.5 * (1 - w))] = hx(TONY[1])
    img[m & (d > p + 6 * (1 - w))] = hx(TONY[2])
    return img
