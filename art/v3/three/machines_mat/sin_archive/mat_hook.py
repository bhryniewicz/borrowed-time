"""Światło Archiwum Grzechów: znak na pieczęci rozpala się przy uderzeniu i stygnie (pole `seal` z frames.json, jak w dawnym pack.py)."""
import json
import os

KL = json.load(open(os.path.dirname(os.path.abspath(__file__)) + '/../../roj_25_12/trap_v3_sin_archive/frames.json'))


def farba(img, b, grupy, hx):
    t, i = b['klatka']
    s = KL[t][i].get('seal', 0)
    img[grupy['znak']] = hx('#f6c39a' if s > .7 else '#ee7446' if s > .5 else '#d9432e' if s > .22 else '#bf2823')
    img[grupy['iskra']] = hx('#ee7446')
    return img
