"""Audytor generalny, wersja 4: python3 rysuj.py -> figura.png (najpierw node ../narzedzia/render.mjs .)"""
import os, sys; D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D+'/../narzedzia'); sys.dont_write_bytecode = True
import maluj as MA; from maluj import *
MAT = {1: ('#18141f', '#322b3d', '#564b61'), 2: ('#23222e', '#494552', '#7d7683'), 3: ('#0a080c', '#100c12', '#1a1118'), 4: ('#1a1a26', '#3a3a48', '#74727e'), 5: ('#2e0f17', '#6a1f25', '#a5463c'), 8: ('#2c0d14', '#651b20', '#9c3a30'), 9: ('#3a3032', '#7d6b60', '#b09a80'), 10: ('#1a0d17', '#371826', '#5a2a36'), 11: ('#2c0d14', '#5c1a20', '#90352e'), 12: ('#2b2529', '#51474b', '#64595c')}
AKC = ('#5e130f', '#dc4218', '#ffac42', '#fff0c4')
_w = MA.wczytaj
def wczytaj2(D):
    """pod ksiega: swiatlo pieczeci gasnie plynnie, a cien ksiegi na stuli jest miekki (bez przypadkowych plam)"""
    p, b, s = _w(D); H, W = p['h'], p['w']; Y, X = np.mgrid[0:H, 0:W].astype(np.float32); x, y = X+p['x0'], H-Y+p['y0']; k = st(180, 620, y)+(1-st(180, 620, y))*np.maximum(st(330, 520, x), .15); s[..., 1] *= k; s[..., 2] *= k
    q = np.isin(np.round(b[..., 0]), (11, 12)).astype(np.float32); s[..., 0] = s[..., 0]*(1-q)+q*maskblur(s[..., 0], q, 60); return p, b, s
MA.wczytaj = wczytaj2
if __name__ == '__main__':
    f = maluj(D, MAT, AKC, zrodla=[(-85, 945, 215), (278, 1425, 78)], poswiata=1.05, podswietl=.95, bez_linii=(3, 8), bruzdy=(1, 2)); f.save(D+'/figura.png'); print(f.size)
