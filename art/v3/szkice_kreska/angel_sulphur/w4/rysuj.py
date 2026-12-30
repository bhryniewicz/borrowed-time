"""Aniol Siarki, wersja 4: python3 rysuj.py -> figura.png (najpierw node ../narzedzia/render.mjs .)"""
import os, sys; D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D+'/../narzedzia'); sys.dont_write_bytecode = True
import maluj as MA; from maluj import *
MAT = {1: ('#1c1720', '#3b323c', '#6f6067'), 2: ('#1e1820', '#443840', '#7c6a6c'), 3: ('#0a070c', '#120b11', '#1e1218'), 4: ('#1c1a24', '#423d46', '#7f7478'), 5: ('#2b0f19', '#5e1c2a', '#93363c'), 8: ('#211a1f', '#4a3937', '#82695a'), 11: ('#210d15', '#451722', '#74303a'), 10: ('#140d13', '#2c1d25', '#50343a')}
FALDY = (1, 3)
AKC = ('#5a0e14', '#dc3a20', '#ff9446', '#ffecc0')
_w = MA.wczytaj
def wczytaj2(D):
    """zar gasnie z odlegloscia (skrzydla i dol zostaja ciemne); w miechach przy osiach tli sie zar od srodka"""
    p, b, s = _w(D); H, W = p['h'], p['w']; Y, X = np.mgrid[0:H, 0:W].astype(np.float32); x, y = X+p['x0'], H-Y+p['y0']; i = np.round(b[..., 0]); r = np.hypot(x-190, (y-940)*.85)
    s[..., 1] *= 1-.6*st(300, 900, r); s[..., 2] *= 1-.7*st(260, 620, np.hypot(x-620, y-880))
    for hx_, hy, R, k in ((-700, 1690, 640, .95), (-640, 1400, 470, .75), (-560, 1120, 430, .7), (585, 1470, 470, .8)): s[..., 1] = np.where(i == 5, np.maximum(s[..., 1], k*(1-st(.25, 1, np.hypot(x-hx_, y-hy)/R))), s[..., 1])
    # podszewka: wybrane faldy spodnicy w karminie (granica dokladnie po dnie faldy, z glebi bryly)
    osx = -150+300*st(20, 1100, y)-70*(1-st(0, 420, y)); a = np.arctan2(b[..., 1]+40, x-osx)/np.pi; f = np.floor(a*4.7+.4*np.sin(a*7.3+.9)+(y-500)/1500+.2)
    b[..., 0] = np.where((i == 1) & (y < 590+np.clip(-60-x, 0, 260)*.62+14*np.sin(x/9)) & (b[..., 1] > 60) & np.isin(f, FALDY), 11, b[..., 0]); return p, b, s
def blask(f):
    """snopy zaru wychodzace miedzy pretami; dodaje swiatlo, nie zmienia rysunku"""
    p = json.load(open(D+'/_plotno.json')); a = np.asarray(f, np.float32)/255; H, W = p['h'], p['w']; Y, X = np.mgrid[0:H, 0:W].astype(np.float32); dx, dy = X+p['x0']-175, H-Y+p['y0']-900; q = np.zeros_like(X); A1, A2 = hx(AKC[1]), hx(AKC[2])
    for kat, dl, sz in ((8, 640, 26), (-24, 560, 20), (38, 520, 16), (172, 560, 22), (205, 600, 24), (146, 480, 16), (-62, 480, 18), (242, 480, 18)):
        c, s = math.cos(math.radians(kat)), math.sin(math.radians(kat)); u, v = dx*c+dy*s, np.abs(-dx*s+dy*c); q += st(150, 260, u)*(1-np.clip(u/dl, 0, 1))**1.3*np.exp(-(v/(sz*np.maximum(.6+u/420, .2)))**2)
    q = np.clip(q, 0, 1)*.42; kol = A1*(1-q[..., None])+A2*q[..., None]; al = a[..., 3]; na = 1-(1-al)*(1-q); rgb = 1-(1-a[..., :3])*(1-kol*q[..., None]); rgb = (rgb*al[..., None]+kol*(na-al)[..., None])/np.maximum(na, 1e-3)[..., None]; return Image.fromarray(np.uint8(np.clip(np.dstack([rgb, na]), 0, 1)*255+.5))
MA.wczytaj = wczytaj2
if __name__ == '__main__':
    f = maluj(D, MAT, AKC, zrodla=[(175, 900, 205)], poswiata=1.3, podswietl=.92, bruzdy=(1, 2, 5, 11)); f = blask(f); f.save(D+'/figura.png'); print(f.size)
