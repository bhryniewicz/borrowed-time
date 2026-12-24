"""Wersja B przejść (24.12.2026, do wyboru autora): klatki malowane jak stempel wejścia, ale słabiej – kształty czytelne,
znikają ostre krawędzie, drobny detal i połysk renderu. Pędzle (Kuwahara, smuga wzdłuż krawędzi, plamy jasności) bierze
z transitions/paint.py – tylko czyta. Siła na tle stempla: ok. połowy (promień pędzla 4,5 → 4 bez dużego pędzla otoczenia, strzępienie 2,3 → 0,8,
plamy jasności w połowie). Kolory na końcu i tak ustawia kolory.py. Obraz i maska dostają tę samą falę brzegów, więc
ilustracje dalej pasują do przedmiotów. Używa pack.py --style=b."""
from pathlib import Path
from types import SimpleNamespace

import cv2
import numpy as np

SRC = Path(__file__).resolve().parents[1] / "transitions/paint.py"
_ns = {"__name__": "paint_lib", "__file__": str(SRC)}
exec(compile(SRC.read_text().rsplit("\nmain()", 1)[0], str(SRC), "exec"), _ns)  # bez uruchamiania main()
P = SimpleNamespace(**_ns)

RAG, BRUSH, SMEAR = 0.8, 4, 4   # strzępienie brzegów (px), promień pędzla, długość pociągnięcia
FLAT = 0.5                      # ile gładkiego cieniowania zamienia się w plamy jasności


def paint(rgb, mask):
    """RGB klatki (uint8) i maska (stara, nowa, 0) → to samo po malowaniu."""
    h, w = rgb.shape[:2]
    f = lambda cell, seed: P.noise(h, w, cell, seed)
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    ax = ((f(26, 1) * 0.6 + f(7, 2) * 0.4 + f(3, 3) * 0.3) * RAG).astype(np.float32)
    ay = ((f(26, 4) * 0.6 + f(7, 5) * 0.4 + f(3, 6) * 0.3) * RAG).astype(np.float32)
    wob = lambda a: cv2.remap(a.astype(np.float32), x + ax, y + ay, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
    art, mask = P.blur(wob(rgb), 1.0), P.blur(wob(mask), 1.3)
    art = P.kuwahara(art, BRUSH, 5.0)
    u, v = P.flow(P.blur(art.mean(2), 1.5), 5)
    art = P.smear(art, u, v, SMEAR, 1.0)
    lum = P.blur(art.mean(2), 0.8)
    jit = P.smear(f(70, 41) * 0.13 + f(22, 42) * 0.09, u, v, 7, 1.6)
    flat = P.blur(P.masses(lum, jit), 1.0)
    k = (lum * (1 - FLAT) + flat * FLAT + 0.5) / (lum + 0.5)
    art = art * np.clip(k, 0.5, 1.6)[..., None]
    return tuple(np.clip(a + 0.5, 0, 255).astype(np.uint8) for a in (art, mask))
