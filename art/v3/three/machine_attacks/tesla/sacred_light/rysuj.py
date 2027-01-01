"""Generator światła sakralnego: równa wiązka lampy łukowej – prosty jasny rdzeń i skręcona nić plazmy – oraz żarząca się plamka na celu."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '../_kit'))
from three_mat import most      # noqa: E402

TASMY = {
    'wiazka': dict(n=8, fps=16, kadr=(96, 32), anchor=(0, 16), still=0, luna=3, scale=0.72),
    'plamka': dict(n=8, fps=16, kadr=(52, 52), anchor=(26, 26), still=0, scale=0.85),
}
klatka = most(__file__, TASMY)
