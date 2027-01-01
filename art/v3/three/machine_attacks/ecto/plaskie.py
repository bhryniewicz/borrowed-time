"""Wspólne dla płaskich taśm klasy ecto: galareta (równy środek, światło od lewej-góry, cień od prawej-dołu) i smużka-przecinek."""
from farba import *


def galareta(c, a, m, tony, px=2.2):
    """tony: [cień, środek, światło]; px – szerokość światła i cienia."""
    def s(dx, dy):
        return cv2.warpAffine(m.astype(np.uint8), np.float32([[1, 0, dx * S], [0, 1, dy * S]]), m.shape[::-1]) > 0
    t = np.full(m.shape, .55, np.float32)
    t[~s(-px * .7, -px)] = 0
    t[~s(px * .7, px)] = 1
    return ksztalt(c, a, m, tony, t)


def smuga(w, h, punkty, gruba):
    """Przecinek: od szpica do główki, łuk z punktów."""
    n = len(punkty) - 1
    g = [max(.8, gruba * ((k + 1) / n) ** .8) for k in range(n)]
    m = linia(w, h, punkty, g)
    return m
