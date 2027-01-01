"""Płaskie, matowe rysowanie energii, smug i odprysków (rysuj.py): kilka równych tonów, gruby ciemny kontur, łagodny brzeg – bez gradientów i połysku.
  from farba import *
  c, a = pusty(w, h); ksztalt(c, a, maska, ['#cień', '#środek', '#światło'], ton); return obraz(*kontur(c, a, 2.5))
Wszystko w rozdzielczości S× kadr; współrzędne i grubości podaje się w px kadru (= px ekranu przy scale 1). Ziarno losu zawsze stałe: klatka i taśma ma
wyjść tak samo przy każdym renderze."""
import cv2
import numpy as np
from PIL import Image

S = 4
INK = '#0d0b12'


def hx(c):
    return np.array([int(c[i:i + 2], 16) for i in (1, 3, 5)], np.float32) / 255


def siatka(w, h):
    """x, y środków próbek w px kadru."""
    y, x = np.mgrid[0:h * S, 0:w * S].astype(np.float32)
    return (x + .5) / S, (y + .5) / S


def pusty(w, h):
    return np.zeros((h * S, w * S, 3), np.float32), np.zeros((h * S, w * S), np.float32)


def linia(w, h, punkty, gruba):
    """Maska łamanej; `gruba` – grubość w px albo lista grubości odcinków."""
    m = np.zeros((h * S, w * S), np.uint8)
    p = np.round(np.float32(punkty) * S * 16).astype(int)
    g = gruba if np.iterable(gruba) else [gruba] * (len(p) - 1)
    for a, b, t in zip(p[:-1], p[1:], g):
        cv2.line(m, tuple(map(int, a)), tuple(map(int, b)), 255, max(1, round(t * S)), cv2.LINE_AA, 4)
    return m > 127


def wielokat(w, h, punkty):
    m = np.zeros((h * S, w * S), np.uint8)
    cv2.fillPoly(m, [np.round(np.float32(punkty) * S * 16).astype(int)], 255, cv2.LINE_AA, 4)
    return m > 127


def ksztalt(c, a, maska, tony, ton=None, progi=(.4, .74), krycie=1.):
    """Kładzie kształt; `ton` 0…1 (np. światło od lewej-góry) wybiera jeden z 1–3 równych tonów."""
    T = np.stack([hx(t) for t in tony])
    c[maska] = T[0] if ton is None or len(T) == 1 else T[np.digitize(ton[maska], progi[:len(T) - 1])]
    a[maska] = krycie
    return c, a


def jadro(maska, px):
    """Maska zwężona o px – jasny rdzeń łuku, smugi."""
    return cv2.distanceTransform(maska.astype(np.uint8), cv2.DIST_L2, 5) > px * S


def kontur(c, a, px=2.5, barwa=INK):
    """Ciemny obrys na zewnątrz kształtu; zostaw na niego miejsce w kadrze."""
    m = a > .5
    d = cv2.distanceTransform((~m).astype(np.uint8), cv2.DIST_L2, 5)
    k = ~m & (d <= px * S)
    c[k], a[k] = hx(barwa), 1
    return c, a


def luna(c, a, maska, barwa, px, sila=.35):
    """Płaska poświata jednym tonem pod gotowym rysunkiem (wołaj na końcu) – tylko przy jądrach światła."""
    d = cv2.distanceTransform((~maska).astype(np.uint8), cv2.DIST_L2, 5)
    k = (d <= px * S) & (a < .5)
    c[k], a[k] = hx(barwa), np.maximum(a[k], sila)
    return c, a


def obraz(c, a):
    return np.dstack([c, a])


def brzeg(o):
    """Barwa sąsiadów pod przezroczystymi px – filtr liniowy nie robi ciemnej obwódki."""
    o = o.copy()
    m = (o[..., 3] > 0).astype(np.float32)
    if m.any() and not m.all():
        s = cv2.GaussianBlur(o[..., :3].astype(np.float32) * m[..., None], (0, 0), 2) / np.maximum(cv2.GaussianBlur(m, (0, 0), 2), 1e-3)[..., None]
        o[..., :3] = np.where(m[..., None] > 0, o[..., :3], np.clip(s + .5, 0, 255).astype(np.uint8))
    return o


def maly(rgba):
    """RGBA 0…1 w S× → obraz w rozmiarze kadru."""
    h, w = rgba.shape[0] // S, rgba.shape[1] // S
    a = rgba[..., 3].astype(np.float32)
    c = cv2.resize(rgba[..., :3].astype(np.float32) * a[..., None], (w, h), interpolation=cv2.INTER_AREA)
    a = cv2.resize(a, (w, h), interpolation=cv2.INTER_AREA)
    o = np.dstack([c / np.maximum(a, 1e-3)[..., None] * (a > .004)[..., None], a])
    return Image.fromarray(brzeg(np.uint8(np.clip(o, 0, 1) * 255 + .5)))
