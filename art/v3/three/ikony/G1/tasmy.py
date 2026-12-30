#!/usr/bin/env python3
"""Taśmy spoczynku i wygranej z dokładnych symboli (27.12.2026): te same ruchy co dotąd (art/anim_v3/reels_symbole.py),
nowe rysunki z rysunki/, zegarek i jego wskazówki z watch.py (złapany demon ma własne: kapsula/tasmy.py). Potem: import Godota (flock).

Użycie (z katalogu repo): python3 -B art/v3/three/ikony/G1/tasmy.py [symbol,symbol…]"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[4]
sys.path[:0] = [str(ROOT / "art/anim_v3"), str(HERE)]
import reels_symbole as B  # noqa: E402
import watch as Z  # noqa: E402

PLAIN = Image.open(Z.PLAIN).convert("RGBA")


def dials():
    """Części pokazu zegarka: tarcza z rozkręconymi wskazówkami i pasy małych zegarków."""
    keep = B.gen_watches
    B.gen_watches = lambda: _Face  # write_watch_parts pyta o maskę tarczy starego rysunku – dajemy własną
    B.patch_watch_parts = lambda: None  # rozmiary, zaczepy i czasy bez zmian
    try:
        B_write()
    finally:
        B.gen_watches = keep


class _Face:
    SYM_R, SYM_NUDGE = 0, (0, 0)

    class Art:
        def __init__(self, *_a):
            pass

        def ell(self, *_a):
            return np.ones((28, 28), bool)


def watch(minute=0.0, hour=120.0, smear=0.0, second=None):
    return np.asarray(Z.compose(PLAIN, minute, hour, smear, second)).copy()


def B_write():
    yy, xx = np.mgrid[0:84, 0:84] + .5
    out = np.hypot(xx - Z.DIAL[0], yy - Z.DIAL[1]) >= Z.FACE
    full = B.watch

    def face(*a, **k):
        w = full(*a, **k)
        w[out] = 0
        return w
    B.watch = face
    try:
        WRITE()
    finally:
        B.watch = full


WRITE = B.write_watch_parts
B.write_watch_parts = dials
B.watch, B.mini, B.DIAL = watch, Z.mini, Z.DIAL
B.SRC_TXT = "ruch: art/anim_v3/reels_symbole.py przez G1/tasmy.py; rysunki %s (27.12.2026 – dokładne ikony)"

if __name__ == "__main__":
    only = sys.argv[1] if len(sys.argv) > 1 else ",".join(B.R.SYMS)
    sys.argv = [sys.argv[0], "--src=" + str(HERE / "rysunki"), "--only=" + only]
    B.main()
