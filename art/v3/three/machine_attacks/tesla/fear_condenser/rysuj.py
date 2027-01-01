"""Kondensator strachu: łuk z cewki skaczący po celach (3 kształty), pierścienie wyładowania, trafienie z iskrami sypiącymi się na posadzkę."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '../_kit'))
from three_mat import most      # noqa: E402

LUK = dict(n=5, fps=16, kadr=(240, 72), anchor=(6, 36), still=1)
TASMY = {
    'luk_a': LUK, 'luk_b': LUK, 'luk_c': LUK,
    'pierscien': dict(n=6, fps=16, kadr=(136, 96), anchor=(68, 48), still=2),
    'trafienie': dict(n=9, fps=16, kadr=(120, 128), anchor=(60, 52), still=1),
}
klatka = most(__file__, TASMY)
