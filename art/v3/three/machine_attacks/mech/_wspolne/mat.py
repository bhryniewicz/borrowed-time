#!/usr/bin/env python3
"""Kadr najmniej 48 px – cień w mat_look.py nie liczy się na mniejszym. Wspólne barwy klasy „mech” → mat.json każdego efektu. python3 -B mech/_wspolne/mat.py (z katalogu machine_attacks)
Żelazo, brąz, róg, sól, kamień; nic nie świeci. `p` = [obrys, linia] w px taśmy – drobne bryły mają cieńszy kontur."""
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
G = {
    'zelazo': {'mat': [1], 'tony': ['#2b2835', '#4b4657', '#716a7b']},
    'stal': {'mat': [2], 'tony': ['#4a4555', '#7b7482', '#a89fa6']},
    'bordo': {'mat': [3], 'tony': ['#421c25', '#6f2c35', '#93464a']},
    'rog': {'mat': [4], 'tony': ['#7d6460', '#b8998b', '#dcc4b0'], 'drobne': True},
    'sol': {'mat': [5], 'tony': ['#8c7b78', '#c3b1a5', '#e6d9ca'], 'drobne': True},
    'braz': {'mat': [6], 'tony': ['#553524', '#8b5d3a', '#bd8e5a'], 'drobne': True},
    'kamien': {'mat': [7], 'tony': ['#35313f', '#5c5667', '#837b87'], 'drobne': True},
    'pyl': {'mat': [8], 'razem': True, 'tony': ['#a08f89', '#c3b1a5', '#d9cabc']},
}
T = lambda n, fps, anchor, still=0, **k: {'n': n, 'fps': fps, 'anchor': anchor, 'still': still, **k}
E = {
    'jaw': ([112, 112, 56, 56], [2.4, 1.6], {'snap': T(5, 20, [56, 56], 3)}),
    'chain': ([48, 48, 24, 24], [1.6, 1.1], {'link': T(2, 1, [24, 24])}),
    'horn_chips': ([128, 128, 64, 64], [2.0, 1.3], {'burst': T(8, 16, [64, 64], 2)}),
    'salt_lump': ([64, 64, 32, 32], [2.4, 1.5], {'big': T(6, 24, [32, 32]), 'small': T(4, 24, [32, 32])}),
    'salt_burst': ([160, 136, 80, 60], [2.0, 1.3], {'hit': T(8, 16, [80, 60], 2)}),
    'salt_pile': ([80, 56, 40, 42], [2.0, 1.2], {'heap': T(12, 8, [40, 42], 4)}),
    'bell_clapper': ([112, 84, 56, 16], [2.2, 1.5], {'swing': T(10, 14, [56, 16], 2)}),
    'bell_ring': ([760, 400, 380, 200], [2.6, 1.6], {'hoop': T(10, 15, [380, 200], 5, cols=5)}),
    'pebbles': ([96, 56, 48, 46], [1.8, 1.2], {'hop': T(8, 16, [48, 46], 2)}),
    'mill_blade': ([56, 56, 28, 28], [2.0, 1.3], {'spin': T(8, 20, [28, 28]), 'sliver': T(4, 16, [28, 28])}),
    'sharpen': ([120, 104, 60, 48], [2.0, 1.4], {'cross': T(10, 14, [60, 48], 4)}),
    'weak': ([48, 48, 24, 24], [1.8, 1.2], {'mark': T(1, 1, [24, 38])}),
}
SKLEJ = {'bell_ring': [[*range(1, 13)]], 'salt_lump': [[1, 2, 3]]}
for ef, (kadr, (o, li), tasmy) in E.items():
    pre = {'obrys_px': o, 'linia_px': li, 'styk_px': max(.8, li * .7), 'krawedz_px': min(1.7, o * .6), 'gladko_px': 1.4, 'pedzel': .06, 'malarsko_px': 1.0}
    d = {'id': ef, 'kadr': kadr, 'tasmy': tasmy, 'bryla': {}, 'grupy': G, 'preset': pre, 'skrawek_px': 4, 'okruch_px': 4}
    if ef in SKLEJ:
        d['sklej'] = SKLEJ[ef]
    json.dump(d, open(f'{HERE}/../{ef}/mat.json', 'w'), ensure_ascii=False, indent=1)
