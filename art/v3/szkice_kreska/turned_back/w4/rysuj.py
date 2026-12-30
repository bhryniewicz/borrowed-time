"""Odwrocony, wersja 4: python3 rysuj.py -> figura.png (najpierw node ../narzedzia/render.mjs .)"""
import os, sys; D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D+'/../narzedzia'); sys.dont_write_bytecode = True
from maluj import *
MAT = {1: ('#1a141f', '#392d3d', '#665163'), 2: ('#23222f', '#484455', '#7a7384'), 3: ('#0a080c', '#100c12', '#1a1118'), 4: ('#1a1a26', '#3a3a48', '#74727e'), 12: ('#17161f', '#353241', '#656071')}
AKC = ('#4e0a18', '#cf1f30', '#ff6a50', '#ffe0c8')
def zgas(f, src=((150, 1450, 560, 960), (-40, 760, 420, 800))):
    """blask gasnie po okregu od zrodel - bez prostokatnego konca na brzegu plotna"""
    p, b, _ = wczytaj(D); a = np.asarray(f, np.float32).copy(); H, W = p['h'], p['w']; Y, X = np.mgrid[0:H, 0:W].astype(np.float32); x, y = X+p['x0'], H-Y+p['y0']
    k = np.max([1-st(r0, r1, np.hypot(x-cx, y-cy)) for cx, cy, r0, r1 in src], 0); cialo = cv2.dilate(np.uint8(b[..., 0] > 0), cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (33, 33))) > 0
    a[..., 3] *= np.where(cialo, 1, k); return Image.fromarray(np.uint8(a+.5))
if __name__ == '__main__':
    f = maluj(D, MAT, AKC, zrodla=[(150, 1450, 335), (-40, 760, 145)], poswiata=.95, podswietl=1.0); f = zgas(f); f.save(D+'/figura.png'); print(f.size)
