"""Zegar pokuty: pierścień pola magnetycznego z kreskami tarczy zegara rozchodzący się po posadzce (coraz wolniej, skokami wskazówki),
ogniwa prądu zamykające się na kostkach stworów (połowa za nogami, połowa przed) i znak spowolnienia."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '../_kit'))
from three_mat import most      # noqa: E402

OGN = dict(n=10, fps=10, kadr=(80, 46), anchor=(40, 24), still=4)
TASMY = {
    'pole': dict(n=14, fps=10, kadr=(380, 150), anchor=(190, 75), still=6),
    'ogniwa_tyl': OGN, 'ogniwa_przod': OGN,
    'znak': dict(n=1, fps=1, kadr=(28, 28), anchor=(14, 28), still=0, luna=0),
}
klatka = most(__file__, TASMY)
