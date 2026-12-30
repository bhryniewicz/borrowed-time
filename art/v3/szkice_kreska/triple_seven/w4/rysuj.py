"""Pan 777, wersja 4: python3 rysuj.py -> figura.png (najpierw node ../narzedzia/render.mjs .). Nie odbijac!"""
import os, sys; D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D+'/../narzedzia'); sys.dont_write_bytecode = True
from maluj import *
MAT = {1: ('#1b1520', '#3b2c40', '#675064'), 2: ('#1c1b26', '#403c4e', '#746d80'), 3: ('#0a080c', '#100c12', '#1a1118'), 4: ('#1a1a26', '#3a3a48', '#74727e'), 5: ('#1e1016', '#50292b', '#a06a54'), 8: ('#3d0a12',)*3, 9: ('#0e0d14', '#191722', '#2b2734'), 10: ('#3e0a14', '#8a1a22', '#c83c34'), 12: ('#17161f', '#353241', '#656071'), 13: ('#35c060',)*3, 14: ('#32191a', '#8a5a34', '#cf9a5a')}
AKC = ('#4e0a14', '#cf1f28', '#ff6a48', '#ffe0c0')
def oczy(f, g=('#155a34', '#2fbf62', '#a8ffb0', '#f0ffe6'), P=(160, 1440, 385), zasieg=205.):
    """drugi, maly akcent: zielen oczu maluje spod ronda i kolnierz (2 tony jak w maluj), do tego waska poswiata"""
    p, b, _ = wczytaj(D); a = np.asarray(f, np.float32)/255; H, W = p['h'], p['w']; Y, X = np.mgrid[0:H, 0:W].astype(np.float32); x, y = X+p['x0'], H-Y+p['y0']; G = [hx(q) for q in g]; rg = np.random.default_rng(7)
    lab = np.round(b[..., 0]); m = (lab > 0).astype(np.float32); nx, ny = b[..., 2], b[..., 3]; nz = np.sqrt(np.clip(1-nx*nx-ny*ny, 0, 1)); d = np.dstack([P[0]-x, P[1]-y, P[2]-b[..., 1]]); r = np.linalg.norm(d, axis=-1)+1; e = np.clip((d[..., 0]*nx+d[..., 1]*ny+d[..., 2]*nz)/r, 0, 1)*zasieg/r*m*np.isin(lab, (1, 12, 3))
    e = maskblur(e, m, 6); n = gb(rg.normal(size=(H, W)).astype(np.float32), 9); n = cv2.GaussianBlur(n, (0, 0), 3, sigmaY=14); n /= n.std(); e += .05*n; c = a[..., :3]; jas = np.clip(c.max(-1)/.22, .35, 1.25); jas = np.where(lab == 3, .5, jas); oko = lab == 13
    for pr, k, si in ((.42, G[0]*.4+G[1]*.6, .62), (.80, G[1]*.6+G[2]*.4, .60)): t = st(pr-.10, pr+.10, e)*si*np.where(lab == 3, .35, 1)*(~oko); c = c*(1-t[..., None])+k*(t*jas)[..., None]
    o = np.uint8(oko); dt = cv2.distanceTransform(o, cv2.DIST_L2, 5); k = G[1]+(G[2]-G[1])*st(2, 6, dt)[..., None]+(G[3]-G[2])*st(8, 14, dt)[..., None]; s = gb(o.astype(np.float32), 1.)[..., None]; c = c*(1-s)+k*s
    h = np.clip(1.5*gb(o.astype(np.float32), 16)+2.2*gb(o.astype(np.float32), 48), 0, .55)*(a[..., 3] > .5)*(1-o); c = 1-(1-c)*(1-G[1]*h[..., None]); return Image.fromarray(np.uint8(np.clip(np.dstack([c, a[..., 3]]), 0, 1)*255+.5))
if __name__ == '__main__':
    f = oczy(maluj(D, MAT, AKC, zrodla=[(115, 800, 205), (80, 385, 120)], poswiata=1.0, podswietl=.86, bez_linii=(3, 8, 13), bruzdy=(1, 2))); f.save(D+'/figura.png'); print(f.size)
