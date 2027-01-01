"""Projektor sigili: iskra pełznąca po posadzce do sąsiadów, obręcz wstająca wokół nich i stała tarcza – klatka z trzech obręczy prądowych."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '../_kit'))
from three_mat import most      # noqa: E402

TASMY = {
    'iskra': dict(n=6, fps=14, kadr=(64, 44), anchor=(32, 32), still=0),
    'obrecz': dict(n=7, fps=14, kadr=(216, 190), anchor=(108, 140), still=3),
    'tarcza': dict(n=8, fps=7, kadr=(160, 160), anchor=(80, 80), still=0, luna=0),
}
klatka = most(__file__, TASMY)
