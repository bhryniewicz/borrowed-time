"""Aniol NIMB-u, wersja 4: python3 rysuj.py -> figura.png (najpierw node ../narzedzia/render.mjs .)"""
import os, sys; D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D+'/../narzedzia'); sys.dont_write_bytecode = True
import maluj as MA; from maluj import *
MAT = {1: ('#161d29', '#33424f', '#667b86'), 2: ('#181f2b', '#3b4856', '#74858e'), 3: ('#07080f', '#0b0e19', '#12182a'), 4: ('#1a1a26', '#3a3a48', '#74727e'), 5: ('#14182b', '#272f48', '#566a8a'), 8: ('#211a1f', '#4a3937', '#82695a')}
AKC = ('#12285f', '#2a66d8', '#7cc0ff', '#dcf2ff')
LG = (1226, 412)
_w = MA.wczytaj
def wczytaj2(D):
    """swiatlo krysztalu gasnie z odlegloscia: skrzydla i dol szaty zostaja ciemne, przy piersi mocny kolor"""
    p, b, s = _w(D); H, W = p['h'], p['w']; Y, X = np.mgrid[0:H, 0:W].astype(np.float32); x, y = X+p['x0'], H-Y+p['y0']; r = np.hypot(x-205, (y-935)*.85)
    k = 1-.72*st(230, 720, r); k = np.where(np.round(b[..., 0]) == 5, k*.75, k); s[..., 1] *= k; s[..., 2] *= 1-.8*st(200, 620, np.hypot(x-LG[0], y-LG[1])); return p, b, s
MA.wczytaj = wczytaj2
def blask(f):
    """NIMB (rozzarzony rant aureoli), promienie krysztalu i gasniecie blasku po okregu; dodaje swiatlo, nie zmienia rysunku"""
    p, b, _ = _w(D); a = np.asarray(f, np.float32)/255; H, W = p['h'], p['w']; Y, X = np.mgrid[0:H, 0:W].astype(np.float32); x, y = X+p['x0'], H-Y+p['y0']; A1, A2 = hx(AKC[1]), hx(AKC[2])
    og = (np.round(b[..., 0]) == 6).astype(np.float32); r = np.hypot(x-215, y-1520); ring = og*(r > 300)*(r < 380)*(y > 1180); g = 1.5*gb(ring, 16)+2.6*gb(ring, 60)
    pr = np.zeros_like(g); dx, dy = x-205, y-935
    for kat, dl, sz in ((93, 420, 15), (-85, 560, 15), (4, 430, 13), (184, 430, 13), (48, 300, 9), (137, 300, 9), (-42, 330, 9), (-132, 330, 9)):
        c, s = math.cos(math.radians(kat)), math.sin(math.radians(kat)); u, v = dx*c+dy*s, np.abs(-dx*s+dy*c); t = np.clip(u/dl, 0, 1); pr += (u > 0)*(1-t)**1.4*np.exp(-(v/(sz*(1-t)+3))**2)
    g = np.clip(g, 0, .85); pr = np.clip(pr, 0, 1)*.75*(1-og); q = 1-(1-g)*(1-pr); kol = A1*(1-q[..., None])+A2*q[..., None]; al = a[..., 3]; na = 1-(1-al)*(1-q*.9)
    rgb = 1-(1-a[..., :3])*(1-kol*q[..., None]); rgb = (rgb*al[..., None]+kol*(na-al)[..., None])/np.maximum(na, 1e-3)[..., None]; return Image.fromarray(np.uint8(np.clip(np.dstack([rgb, na]), 0, 1)*255+.5))
if __name__ == '__main__':
    f = maluj(D, MAT, AKC, zrodla=[(205, 935, 172), (LG[0], LG[1], 150)], poswiata=1.15, podswietl=1.1, bruzdy=(1, 2, 5)); f = blask(f); f.save(D+'/figura.png'); print(f.size)
