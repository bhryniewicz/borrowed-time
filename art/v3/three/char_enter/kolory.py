"""Gradacja klatek do palety gry: barwa każdego piksela zjeżdża na najbliższą rampę z tokenów, a jasność – pod poziom
ilustracji postaci (char_screen_*: 99 % pikseli < 0,35). Używa pack.py i podgląd (podglad.py)."""
import json
from pathlib import Path

import numpy as np

TOK = {t["name"]: t["value"] for t in json.loads((Path(__file__).resolve().parents[4] / "assets/palette/tokens.json")
       .read_text())["color"]["tokens"]}
LUM = np.array([0.299, 0.587, 0.114], np.float32)
# rampy od cienia do światła; fiolety i ciemne czerwienie zmierzone na ilustracjach postaci
RAMPS = {
    "stone": ["ink", "void-deep", "void", "void-2", "panel", "ash-light", "flesh-dark", "bone-shade"],
    "violet": ["ink", "#18141d", "#2b2332", "#41354a", "#564760", "flesh-dark", "bone-shade"],
    "blood": ["ink", "#340a0f", "#5f1019", "#861420", "blood", "alarm", "bone-shade"],
    "flesh": ["ink", "scab-deep", "#3a2a2a", "#7a5556", "flesh-dark", "flesh", "bone-shade", "bone"],
    "grace": ["ink", "#28331f", "grace-dark", "grace", "bone"],
}
PULL = 0.92          # ile barwy bierze z rampy (reszta – z renderu)
KNEE, TOP = 0.16, 0.42  # od KNEE jasność mięknie i nie przekracza TOP (iskry ledwie nad tłem)


def _rgb(name):
    h = TOK.get(name, name).lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)], np.float32)


def _table(names):
    """Rampa → kolor dla jasności 0…1 (256 kroków)."""
    c = np.array([_rgb(n) for n in names])
    lum = c @ LUM
    order = np.argsort(lum)
    x = np.linspace(0, 1, 256)
    return np.stack([np.interp(x, lum[order], c[order, k]) for k in range(3)], 1).astype(np.float32)


BIAS = [0.12 if k == "stone" else 0.0 for k in RAMPS]  # szarości chętniej w fiolet tła niż w chłodny kamień
TABLES = [_table(v) for v in RAMPS.values()]


def grade(img, gain=1.0):
    """uint8 RGB → uint8 RGB w palecie."""
    a = img.astype(np.float32) / 255
    lum = a @ LUM
    y = lum * gain
    y = np.where(y > KNEE, KNEE + (TOP - KNEE) * (1 - np.exp(-(y - KNEE) / (TOP - KNEE))), y)
    chroma = (a - lum[..., None]) / (lum[..., None] + 0.03)
    at = np.clip(lum * 255, 0, 255).astype(np.uint8)
    to = np.clip(y * 255, 0, 255)
    lo = to.astype(np.uint8)
    hi, u = np.minimum(lo + 1, 255), (to - lo)[..., None]
    dist = []
    for t, bias in zip(TABLES, BIAS):
        c = t[at]
        l = (c @ LUM)[..., None]
        dist.append((((c - l) / (l + 0.03) - chroma) ** 2).sum(-1) + bias)
    near = np.min(dist, axis=0)
    num, den = 0.0, 0.0
    for t, d in zip(TABLES, dist):   # bliskie rampy mieszają się płynnie – bez plam na granicy barw
        w = np.exp((near - d) / (0.04 + 0.15 * near))[..., None]
        num, den = num + w * (t[lo] * (1 - u) + t[hi] * u), den + w
    own = a * (y / np.maximum(lum, 1e-4))[..., None]
    return np.clip((num / den * PULL + own * (1 - PULL)) * 255 + 0.5, 0, 255).astype(np.uint8)
