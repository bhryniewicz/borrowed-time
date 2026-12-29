"""KRESKA BOSSOW - wspolna biblioteka (wzorzec: boiler_warden/rysuj.py). Rysownik opisuje tylko ksztalty, reszta wychodzi stad.
Plotno w px figury (postac ok. 1800 px). Punkt (x,y) = lekko zaokraglony, (x,y,1) = ostry kant. Kolejnosc wywolan = od tylu do przodu.
    r=Rysunek(); r.ksztalt([...],'metal'); r.zegar(...); im=r.gotowe(); zapisz('figura.png', sklej(im,...))"""
import math, os, numpy as np, cv2
from PIL import Image

# ---------------- PARAMETRY KRESKI (jedno miejsce; nie zmieniac per boss) ----------------
WYS = 1800                 # wysokosc postaci, do niej liczone sa grubosci
KONTUR = .0085             # kontur wewnetrzny ksztaltu / WYS  (ok. 15 px; 3 px w grze)
SYLWETA = .0085            # dodatkowy kontur calej sylwetki / WYS
KRESKA_W = .0045           # cienka kreska wewnetrzna (faldy, pekniecia)
DRGANIE = .16              # nierownosc brzegow tuszu (udzial grubosci)
NACISK = .30               # grubosc na koncach pociagniecia (udzial pelnej)
CIEZAR = .55               # o ile grubszy kontur od spodu i od strony cienia
KANT = 2                   # ile razy sciac naroza (1 = bardzo kanciasto, 3 = prawie gladko)
TONY = 3                   # liczba tonow poza baza: 1 cien, 2 + gleboki, 3 + swiatlo
FAKTURA = .30              # poszarpanie granicy tonu wlosiem
SMUGI = .55                # sila smug pedzla w plamie bazowej
PRZYCIEMNIENIE = 1.0       # mnoznik jasnosci wszystkich materialow poza swiatlem
SWIATLO = (-.55, -.83)     # skad pada swiatlo (lewa gora)
INK = '#0b0b11'
# (gleboki, cien, baza, swiatlo, blik)
MAT = dict(
    dym=('#0d0f16', '#141822', '#1e2430', '#33404f', '#4f6474'),
    plotno=('#0e1119', '#171c29', '#242c3b', '#3f5061', '#6b8390'),
    cialo=('#14171f', '#20252f', '#333c48', '#53616c', '#8a999c'),
    metal=('#111218', '#1c1f27', '#2f333c', '#525963', '#8d979c'),
    szpon=('#1b1d22', '#3a3f42', '#6d7571', '#a4ab9f', '#d6d8c6'),
    pustka=('#040407', '#050509', '#07070c', '#07070c', '#07070c'))
AKCENT = dict(ziel=('#0d211a', '#17402f', '#37855a', '#8de88c', '#e6ffca'))   # jedyne jasne miejsca w postaci
STOPNIE = (.82, .62, .44, .28, .15)     # dym wariant 2: stopnie krycia
CZERN_DYMU = '#08080c'
_K = os.path.join(os.path.dirname(os.path.abspath(__file__)), '_wlosie')

# ---------------- narzedzia ----------------
def hx(h): return np.array([int(h[i:i+2], 16) for i in (1, 3, 5)], np.float32)/255 if isinstance(h, str) else np.asarray(h, np.float32)
def gb(m, s): return cv2.GaussianBlur(m, (0, 0), s)
def dlug(p): return np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]
def gestosc(p, co=4.):
    L = dlug(p); n = max(3, int(L[-1]/co)); t = np.linspace(0, L[-1], n); return np.stack([np.interp(t, L, p[:, 0]), np.interp(t, L, p[:, 1])], 1)
def krzywa(pts, zam=True, kant=None):
    """Lamana ze scietymi narozami - stad 'lekko kanciaste' formy. Zwraca (punkty co 4 px, indeksy kantow)."""
    P = [(float(q[0]), float(q[1]), len(q) > 2 and bool(q[2])) for q in pts]
    for _ in range(KANT if kant is None else kant):
        o = []; n = len(P)
        for i, (x, y, s) in enumerate(P):
            if s or (not zam and i in (0, n-1)): o.append((x, y, True)); continue
            a, b = P[i-1], P[(i+1) % n]; f = .25
            o += [(x+(a[0]-x)*f, y+(a[1]-y)*f, False), (x+(b[0]-x)*f, y+(b[1]-y)*f, False)]
        P = o
    out = []; K = []; n = len(P)
    for i in range(n if zam else n-1):
        a, b = P[i], P[(i+1) % n]; m = max(1, int(math.hypot(b[0]-a[0], b[1]-a[1])/4))
        if a[2]: K.append(len(out))
        for t in np.arange(m)/m: out.append((a[0]+(b[0]-a[0])*t, a[1]+(b[1]-a[1])*t))
    if not zam: out.append(P[-1][:2])
    return np.array(out, float), K
def elipsa(cx, cy, rx, ry=None, rot=0, n=14):
    """Okrag recznie: nieregularny wielokat, nie kolo z cyrkla."""
    ry = ry or rx; rng = np.random.default_rng(int(cx*7+cy*13+rx)); a = np.linspace(0, 2*math.pi, n, endpoint=False)+rng.uniform(-.09, .09, n); r = 1+rng.uniform(-.03, .03, n); c, s = math.cos(math.radians(rot)), math.sin(math.radians(rot)); x, y = np.cos(a)*rx*r, np.sin(a)*ry*r
    return [(cx+u*c-v*s, cy+u*s+v*c) for u, v in zip(x, y)]
def norm(p):
    d = np.gradient(p, axis=0); d /= np.hypot(*d.T)[:, None]+1e-6; return np.stack([-d[:, 1], d[:, 0]], 1)
def wstega(pts, szer, kant=None):
    """Wielokat wokol osi; szer = lista szerokosci wzdluz osi (0 na koncu = ostry szpic)."""
    p, _ = krzywa(pts, False, kant); p = gestosc(p, 8); w = np.interp(np.linspace(0, 1, len(p)), np.linspace(0, 1, len(szer)), szer)/2; N = norm(p); return np.concatenate([p+N*w[:, None], (p-N*w[:, None])[::-1]])
_ST = {}
def wlosie(ang, drobne, dlugie, z, W, H):
    k = (int(round(ang/15)*15) % 180, drobne, dlugie, z)
    if k not in _ST:
        os.makedirs(_K, exist_ok=True); f = _K+'/%d_%g_%g_%d.npy' % k
        if not os.path.exists(f):
            D = 1500; n = np.random.default_rng(z*97+k[0]).normal(size=(D, D)).astype(np.float32); n = cv2.GaussianBlur(n, (0, 0), sigmaX=dlugie, sigmaY=drobne); M = cv2.getRotationMatrix2D((D/2, D/2), -k[0], 1.); M[:, 2] += 1100-D/2; n = cv2.warpAffine(n, M, (2200, 2200), borderMode=cv2.BORDER_REFLECT); np.save(f, n/n.std())
        _ST[k] = np.load(f, mmap_mode='r')
    return _ST[k][:H, :W]

class Rysunek:
    """Lita czesc postaci. Rysuj od tylu do przodu, na koncu gotowe()."""
    def __init__(s, W=2000, H=1960, ziarno=1):
        s.W, s.H = W, H; s.rng = np.random.default_rng(ziarno); s.im = np.zeros((H, W, 4), np.float32); s.m = None; s.q = None
    def okno(s, p, z=40):
        p = np.asarray(p, float)[:, :2]; a = np.maximum(p.min(0)-z, 0).astype(int); b = p.max(0)+z; return slice(a[1], int(min(s.H, b[1]))), slice(a[0], int(min(s.W, b[0])))
    def maska(s, *ps):
        m = np.zeros((s.H, s.W), np.float32); cv2.fillPoly(m, [np.round(np.asarray(p)*16).astype(np.int32) for p in ps], 1., cv2.LINE_AA, 4); return m
    def _wl(s, ang, a, b, z, q): return wlosie(ang, a, b, z, s.W, s.H)[q]
    def _klad(s, m, c, q, kryj=1., tylko_w=False):
        m = np.clip(m*kryj, 0, 1)[..., None]; v = s.im[q]
        if tylko_w: v[..., :3] += m*(hx(c)*v[..., 3:]-v[..., :3])
        else: v[..., :3] += m*(hx(c)-v[..., :3]); v[..., 3:] += m*(1-v[..., 3:])
    def _brzeg(s, m, ang, q, r=None, miek=9):
        """Granica plamy tonu: suchy pedzel, bez gradientu."""
        g = gb(m, miek); r = FAKTURA if r is None else r; return np.clip((g+np.clip(6*g*(1-g), 0, 1)*r*(.75*np.clip(s._wl(ang, 2.6, 60, 1, q), -2.2, 2.2)+.5*s._wl(ang, 7, 80, 5, q))-.5)*4+.5, 0, 1)
    # --- plama + tony + kontur ---
    def ksztalt(s, pts, mat='metal', ang=70, kontur=1., sila=1., tony=None, dziura=None, gotowa=False, kant=None):
        """Plama bazowa z TONY tonami i konturem. sila = szerokosc tonow; dziura = drugi obrys wycinany (np. kolo)."""
        p, K = (np.asarray(pts, float), []) if gotowa else krzywa(pts, True, kant); ps = [p]
        if dziura is not None: ps.append(krzywa(dziura)[0])
        m = s.maska(*ps); q = s.okno(p); s.q = q; s.m = m = m[q]; g, c, b, sw, bl = [np.clip(hx(k)*PRZYCIEMNIENIE, 0, 1) for k in MAT[mat]]; s.mat = (g, c, b, sw, bl)
        s._klad(m, b, q); w1 = s._wl(ang, 8, 95, 3, q); w2 = s._wl(ang, 2.6, 60, 9, q)
        s._klad(m*np.clip((w1-.5)*3, 0, 1), b+(sw-b)*.30, q, SMUGI); s._klad(m*np.clip((-w1-.5)*3, 0, 1), c, q, SMUGI*.8); s._klad(m*np.clip((w2-1.2)*3, 0, 1), b+(sw-b)*.45, q, SMUGI*.6)
        d = float(cv2.distanceTransform((m > .5).astype(np.uint8), cv2.DIST_L2, 3).max())*sila; T = TONY if tony is None else tony; lx, ly = SWIATLO
        if T and mat != 'pustka':
            s.kraw(c, d*.80, ang)
            if T > 1: s.kraw(g, d*.38, ang)
            if T > 2: s.kraw(sw, -d*.20, ang)
        if kontur: s.obwod(p, K, KONTUR*WYS*kontur)
        if dziura is not None and kontur: s.obwod(ps[1][::-1], [], KONTUR*WYS*kontur*.8)
        return p
    def kraw(s, kol, gr, ang=70, kryj=1.):
        """Pas tonu przy krawedzi. gr>0: od strony cienia, gr<0: od strony swiatla."""
        m = s.m; lx, ly = SWIATLO; sh = cv2.warpAffine(m, np.float32([[1, 0, lx*gr], [0, 1, ly*gr]]), (m.shape[1], m.shape[0])); s._klad(s._brzeg(np.clip(m-sh, 0, 1), ang, s.q, miek=min(9, max(2, abs(gr)*.25)))*m, kol, s.q, kryj)
    def ton(s, pts, t=1, ang=70, kryj=1.):
        """Reczna plama tonu na ostatnim ksztalcie; t: 0 gleboki, 1 cien, 3 swiatlo, 4 blik albo '#kolor'."""
        s._klad(s._brzeg(s.maska(krzywa(pts)[0])[s.q], ang, s.q)*s.m, t if isinstance(t, str) else s.mat[t], s.q, kryj)
    # --- tusz ---
    def _tusz(s, p, w, kolor=INK, t0=.15, t1=.25, bok=0, sucho=0., tylko_w=False):
        p = gestosc(np.asarray(p, float)); n = len(p)
        if n < 4: return
        S = lambda sc: np.interp(np.linspace(0, 1, n), np.linspace(0, 1, max(3, int(n/sc)+2)), s.rng.normal(size=max(3, int(n/sc)+2)))
        t = np.linspace(0, 1, n); e = np.minimum(np.clip(t/max(t0, 1e-3), 0, 1), np.clip((1-t)/max(t1, 1e-3), 0, 1)); N = norm(p); lw = w*(NACISK+(1-NACISK)*np.sin(e*math.pi/2))*np.clip(1+.22*S(30), .6, 1.5)
        if bok: lw = lw*(1+CIEZAR*((N*bok)@-np.array(SWIATLO)))
        wob = S(16)[:, None]*N*w*.09; a = p+wob+N*(lw/2*(1+DRGANIE*S(6)))[:, None]; b = p+wob-N*(lw/2*(1+DRGANIE*S(5)))[:, None]; m = np.zeros((s.H, s.W), np.float32)
        for i in range(0, n-1, 3): j = min(n-1, i+4); cv2.fillPoly(m, [np.round(np.concatenate([a[i:j+1], b[i:j+1][::-1]])*16).astype(np.int32)], 1., cv2.LINE_AA, 4)
        q = s.okno(p); m = m[q]
        if sucho: v = p[-1]-p[0]; m = np.clip((gb(m, 1.5)+sucho*s._wl(math.degrees(math.atan2(v[1], v[0])), 1.8, 40, 6, q)-.5)*4+.5, 0, 1)
        if tylko_w and s.m is not None:
            o = np.zeros((s.H, s.W), np.float32); o[s.q] = s.m; m = m*o[q]
        s._klad(m, kolor, q)
    def obwod(s, p, K, w):
        A = np.sum(p[:, 0]*np.roll(p[:, 1], -1)-np.roll(p[:, 0], -1)*p[:, 1]); bok = -1 if A > 0 else 1; n = len(p); K = list(K) or [int(s.rng.integers(n))]
        for i, a in enumerate(K):
            b = K[(i+1) % len(K)]; b += n if b <= a else 0; s._tusz(p[np.arange(a-1, b+2) % n], w, t0=.12, t1=.18, bok=bok)
    def kreska(s, pts, w=1., t1=.6): s._tusz(krzywa(pts, False)[0], KRESKA_W*WYS*w, t0=.12, t1=t1)
    def blik(s, pts, w=10, t=4): s._tusz(krzywa(pts, False)[0], w, kolor=t if isinstance(t, str) else s.mat[t], t0=.1, t1=.6, sucho=.22, tylko_w=True)
    def falda(s, pts, szer, t=0, ang=None, w=1.2):
        """Falda / szczelina: klin tonu + kreska tuszu."""
        p = krzywa(pts, False)[0]; v = p[-1]-p[0]; k = wstega(pts, [4, szer, szer*.7, 0]); s.ton([tuple(x) for x in k[::4]], t, math.degrees(math.atan2(v[1], v[0])) if ang is None else ang); s.kreska(pts, w)
    # --- dym, wariant 1 ---
    def klab(s, cx, cy, rx, ry, rot=0, ciag=.35, n=None, mat='dym', zawij=True, ostrze=.30):
        """Kleb dymu z konturem: nierowne wybrzuszenia zbiegajace sie w OSTRE wciecia, przechylone zgodnie z ruchem (ciag).
        rot = kierunek ruchu dymu (stopnie, 90 = w dol); w te strone kleb wyciaga sie w ostry jezor (ostrze = udzial promienia)."""
        g = s.rng; n = n or int(g.integers(6, 8)); w = g.uniform(.55, 1.5, n); a = np.r_[0, np.cumsum(w/w.sum())]*2*math.pi; a = a-(a[0]+a[1])/2; P = []
        c, z = math.cos(math.radians(rot)), math.sin(math.radians(rot)); f = lambda A, R: (cx+math.cos(A)*R*rx*c-math.sin(A)*R*ry*z, cy+math.cos(A)*R*rx*z+math.sin(A)*R*ry*c)
        for i in range(n):
            A, B = a[i], a[i+1]; d = B-A
            if i == 0 and ostrze: P += [(*f(A, .84), 1), f(A+d*.25, 1.04), f(A+d*.42, 1+ostrze*.55), (*f(A+d*.62, 1+ostrze), 1), f(A+d*.66, 1+ostrze*.35), f(A+d*.8, .98)]; continue
            h = 1+.12*d*g.uniform(.6, 1.3); P += [(*f(A, .84), 1), f(A+d*(.12+.1*ciag), h*.97), f(A+d*(.5+.3*ciag), h*1.06), f(A+d*.95, h*.98)]
        s.ksztalt(P, mat, ang=rot+100, kontur=.95, sila=1.0)
        if zawij:
            q = g.uniform(3.4, 4.4); s.kreska([f(q, .62), f(q+.9, .60), f(q+1.7, .42), f(q+2.5, .22)], 1.3)
    def jezyk(s, pts, szer, mat='dym', faldy=1, ang=None):
        """Pasmo dymu zakonczone ostrzem (ogony, strzepy)."""
        p = wstega(pts, szer); v = np.subtract(pts[-1][:2], pts[0][:2]); s.ksztalt(p, mat, ang=math.degrees(math.atan2(v[1], v[0])), gotowa=True, sila=.9)
        if faldy: s.kreska([(x+(szer[0]*.08), y) for x, y in [q[:2] for q in pts[:-1]]]+[pts[-1][:2]], 1.1)
    # --- cialo ---
    def czlon(s, a, b, wa, wb, mat='cialo', ang=None):
        """Kanciasty czlon konczyny/palca: zgrubiale stawy, wciecie w polowie."""
        a, b = np.array(a, float), np.array(b, float); d = b-a; L = np.hypot(*d); d /= L; N = np.array([-d[1], d[0]]); f = lambda t, w: tuple(a+d*L*t+N*w)
        s.ksztalt([f(-.06, wa*.30), f(.10, wa*.56), f(.5, (wa+wb)*.20), f(.90, wb*.56), f(1.06, wb*.30), f(1.06, -wb*.30), f(.90, -wb*.52), f(.45, -(wa+wb)*.23), f(.10, -wa*.52), f(-.06, -wa*.30)], mat, ang=math.degrees(math.atan2(d[1], d[0])) if ang is None else ang, kant=1)
    def szpon(s, a, b, c, w, mat='szpon'):
        """Szpon: a nasada, b wygiecie, c ostrze. Dlugi, haczykowaty, bez zaokraglenia na koncu."""
        s.ksztalt(wstega([a, b, c], [w, w*.8, w*.42, 0]), mat, ang=math.degrees(math.atan2(c[1]-a[1], c[0]-a[0])), gotowa=True, kontur=.85)
    def palec(s, st, w, mat='cialo'):
        """st: nasada, staw, staw, wygiecie szpona, ostrze."""
        s.szpon(st[-3], st[-2], st[-1], w*.80)
        for i in range(len(st)-4, -1, -1): s.czlon(st[i], st[i+1], w*(1-.1*i), w*(.92-.1*i), mat)
    # --- metal ---
    def rura(s, pts, w, mat='metal', kolnierze=()):
        v = np.subtract(pts[-1][:2], pts[0][:2]); s.ksztalt(wstega(pts, [w, w]), mat, ang=math.degrees(math.atan2(v[1], v[0])), gotowa=True)
        p = gestosc(krzywa(pts, False)[0]); N = norm(p)
        for t in kolnierze:
            i = int(t*(len(p)-1)); d = np.array([N[i][1], -N[i][0]])*w*.17; a = N[i]*w*.68; s.ksztalt([tuple(p[i]+a+d)+(1,), tuple(p[i]-a+d)+(1,), tuple(p[i]-a-d)+(1,), tuple(p[i]+a-d)+(1,)], mat, kontur=.85)
    def nit(s, x, y, r=9): s.ksztalt(elipsa(x, y, r, r, 0, 7), 'metal', kontur=.55, tony=0); s.blik([(x-r*.5, y-r*.2), (x-r*.1, y-r*.6), (x+r*.3, y-r*.5)], r*.6, 3)
    def kolo_zaworu(s, cx, cy, R, ramion=5, obrot=0, kolce=0., gr=.24, mat='metal'):
        """Kolo zaworu; kolce>0 = ostre uchwyty (udzial R)."""
        for k in range(ramion):
            a = math.radians(obrot+k*360/ramion); c, z = math.cos(a), math.sin(a); f = lambda r, w: (cx+c*r-z*w, cy+z*r+c*w, 1); s.ksztalt([f(R*.1, R*.085), f(R*.88, R*.055), f(R*.88, -R*.055), f(R*.1, -R*.085)], mat, ang=math.degrees(a))
        if kolce:
            for k in range(ramion):
                a = math.radians(obrot+k*360/ramion); c, z = math.cos(a), math.sin(a); f = lambda r, w: (cx+c*r-z*w, cy+z*r+c*w, 1); s.ksztalt([f(R*.93, R*.12), f(R*(1+kolce), 0), f(R*.93, -R*.12)], mat, ang=math.degrees(a))
        s.ksztalt(elipsa(cx, cy, R, R, 0, 20), mat, ang=40, dziura=elipsa(cx, cy, R*(1-gr), R*(1-gr), 0, 18), sila=.9)
        s.ksztalt(elipsa(cx, cy, R*.20, R*.20, 0, 8), mat, kant=1)
    def zegar(s, cx, cy, R, igla=-35, tarcza='#5d7568', pekniety=True):
        s.ksztalt(elipsa(cx, cy, R, R, 0, 14), 'metal', kant=1); t = elipsa(cx, cy, R*.70, R*.70, 0, 12); s.ksztalt(t, 'metal', kontur=.8, tony=0); s._klad(s.m, tarcza, s.q); s.kraw('#2b3b36', R*.42, 40); s.obwod(krzywa(t)[0], [], KONTUR*WYS*.8)
        for a in range(-210, 31, 48): c, z = math.cos(math.radians(a)), math.sin(math.radians(a)); s.kreska([(cx+c*R*.60, cy+z*R*.60), (cx+c*R*.42, cy+z*R*.42)], 1.1, .2)
        c, z = math.cos(math.radians(igla)), math.sin(math.radians(igla)); s._tusz(np.array([(cx-c*R*.18, cy-z*R*.18), (cx+c*R*.58, cy+z*R*.58)]), R*.17, t0=.05, t1=.9)
        if pekniety: s.kreska([(cx-R*.5, cy+R*.42), (cx-R*.2, cy+R*.22), (cx-R*.12, cy+R*.38), (cx+R*.2, cy+R*.12)], .7)
    # --- swiatlo ---
    def plomien(s, x, y, w, h, akc='ziel', przechyl=0.):
        """Plomien: 3 plaskie jezyki (poswiata, plomien, rdzen), ostre konce."""
        A = AKCENT[akc]
        for k, (kol, f) in enumerate(((A[2], 1.), (A[3], .68), (A[4], .36))):
            a, b = w*f/2, h*f; y0 = y-(1-f)*h*.10; p = krzywa([(x+przechyl*b, y0-b, 1), (x+a*.45, y0-b*.60), (x+a*1.0, y0-b*.66, 1), (x+a*.95, y0-b*.25), (x+a*.45, y0), (x-a*.45, y0), (x-a, y0-b*.28), (x-a*.8, y0-b*.80, 1), (x-a*.35, y0-b*.62)])[0]; s._klad(s.maska(p)[s.okno(p)], kol, s.okno(p))
    def szklo(s, pts, akc='ziel', ang=90):
        """Swiecaca szyba: ciemna zielen -> jasna w srodku, plaskimi plamami."""
        A = AKCENT[akc]; s.ksztalt(pts, 'metal', ang, tony=0); s._klad(s.m, A[1], s.q); P = np.array([p[:2] for p in pts]); c = P.mean(0); s.mat = tuple(map(hx, A)); s.ton([tuple(c+(p-c)*(.74, .84)) for p in P], 2, ang); s.obwod(krzywa(pts)[0], [], KONTUR*WYS*.9)
    def odblask(s, x, y, r, moc=.5, akc='ziel'):
        """Zielony odblask na juz narysowanych formach: 2 plaskie stopnie, tylko na jasniejszych tonach (nie zalewa czerni)."""
        q = s.okno([(x-r, y-r), (x+r, y+r)], 0); Y, X = np.mgrid[q]; d = np.hypot(X-x, (Y-y)*.9)/r+.10*s._wl(100, 7, 80, 5, q); v = s.im[q]; L = v[..., :3].max(-1); k = np.clip((L-.085)*9, 0, 1)*v[..., 3]
        for pr, si in ((1., .5), (.6, .6)): m = np.clip((pr-d)*9, 0, 1)*k*si*moc; v[..., :3] += m[..., None]*(hx(AKCENT[akc][2])*np.clip(L*2.6+.12, 0, 1)[..., None]-v[..., :3])
    # --- koniec ---
    def gotowe(s, sylweta=1.):
        im = s.im.copy(); a = im[..., 3]
        if sylweta:
            d = cv2.distanceTransform((a < .5).astype(np.uint8), cv2.DIST_L2, 5); S = gb(a, 5); gx, gy = cv2.Sobel(S, cv2.CV_32F, 1, 0), cv2.Sobel(S, cv2.CV_32F, 0, 1); o = (gx*SWIATLO[0]+gy*SWIATLO[1])/(np.hypot(gx, gy)+1e-4); r = SYLWETA*WYS*sylweta*(1+CIEZAR*gb(o, 4)+.25*wlosie(30, 14, 30, 21, s.W, s.H)); m = np.clip(r-d+.5, 0, 1); k = np.dstack([m[..., None]*hx(INK), m]); im = im+k*(1-a[..., None])
        im[..., :3] *= (1+.05*wlosie(15, 1.6, 2.4, 11, s.W, s.H)+.03*wlosie(105, 3, 20, 12, s.W, s.H))[..., None]; return np.clip(im, 0, 1)

# ---------------- dym, wariant 2 ----------------
def dymki(kola, W=2000, H=1960, kolor=CZERN_DYMU):
    """Proste koliste dymki: (x, y, promien, stopien 0..4 ze STOPNIE). Plaskie, bez konturu; nakladajace sie zageszczaja czern."""
    A = np.zeros((H, W), np.float32)
    for x, y, r, st in kola: m = np.zeros((H, W), np.uint8); cv2.circle(m, (int(x*8), int(y*8)), int(r*8), 255, -1, cv2.LINE_AA, 3); k = m.astype(np.float32)/255*STOPNIE[int(np.clip(st, 0, 4))]; A = A+k*(1-A)
    return np.dstack([A[..., None]*hx(kolor), A])
def slad(os_, r0, r1, n, rozrzut=.6, st=(0, 4), ziarno=3):
    """Kola wzdluz osi: od gestych i duzych (r0) do rzadkich, malych i jasnych (r1). Zwraca liste do dymki()."""
    g = np.random.default_rng(ziarno); p = gestosc(krzywa(os_, False)[0]); o = []
    for t in np.sort(g.uniform(0, 1, n)**1.35): x, y = p[int(t*(len(p)-1))]; r = (r0+(r1-r0)*t)*g.uniform(.65, 1.2); R = r0*rozrzut*(.55+.6*t); o.append((x+g.normal()*R*.6, y+g.normal()*R*.6, r, round(st[0]+(st[1]-st[0])*t+g.uniform(-.5, .5))))
    return o

# ---------------- skladanie, eksport, sala ----------------
def sklej(*w):
    im = np.zeros_like(w[0])
    for l in w: im = l+im*(1-l[..., 3:])
    return im
def zapisz(f, im, margines=20):
    """Zapis z przezroczystoscia, przyciety do postaci (+ margines)."""
    a = im[..., 3:]; o = np.uint8(np.clip(np.dstack([im[..., :3]/np.maximum(a, 1e-4), a]), 0, 1)*255+.5); y, x = np.where(a[..., 0] > .03); I = Image.fromarray(o).crop((max(0, x.min()-margines), max(0, y.min()-margines), x.max()+margines, y.max()+margines)); I.save(f); return I
def przytnij(im, prog=24): return im.crop(im.getchannel('A').point(lambda v: 255 if v > prog else 0).getbbox())
def skala(im, h):
    a = np.asarray(im.convert('RGBA'), np.float32)/255; a = a.copy(); a[..., :3] *= a[..., 3:]; a = cv2.resize(a, (round(im.width*h/im.height), round(h)), interpolation=cv2.INTER_AREA if h < im.height else cv2.INTER_CUBIC); a[..., :3] /= np.maximum(a[..., 3:], 1e-3); return np.clip(a, 0, 1)
def jak_w_grze(a, z=1.):
    """Nasladuje shader postaci: tony, ciemny kontur 2 px i jasna krawedz 1 px; dym polprzezroczysty bez konturu."""
    p = int(8*z)+2; a = np.pad(a, ((p, p), (p, p), (0, 0))); m = a[..., 3]; l = np.clip((m-.93)*20, 0, 1); c = np.clip(a[..., :3]**.92*1.05, 0, 1); K = lambda r: cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2*round(r)+1,)*2)
    l = cv2.morphologyEx(l, cv2.MORPH_OPEN, K(1.5*z)); t = cv2.dilate(l, K(2*z)); kr = cv2.dilate(l, K(3*z)); y = np.linspace(1, .4, m.shape[0])[:, None]; li = kr*.5*y*(1-t); ba = t+li; V, B = np.array([27, 26, 29])/255, np.array([242, 217, 208])/255; b = V*t[..., None]+B*li[..., None]; A = m+ba*(1-m); rgb = (c*m[..., None]+b*(1-m)[..., None])/np.maximum(A, 1e-3)[..., None]; return Image.fromarray(np.uint8(np.clip(np.dstack([rgb, A]), 0, 1)*255))
KADR = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'sala.png')     # kadr z gry bez bossa
def cien(k, x, y, rx=92, ry=24, moc=.8):
    """Cien na posadzce pod postacia (kadr RGB)."""
    w = np.zeros((k.height, k.width), np.float32); cv2.ellipse(w, (x, y), (rx, ry), 0, 0, 360, moc, -1); w = gb(w, 9)[..., None]; return Image.fromarray(np.uint8(np.asarray(k, np.float32)*(1-w)+10*w))
def w_sali(im, h, x=745, dol=752, kadr=None, odbij=True, okno=(395, 355, 1215, 875), powiek=1., rx=92, lite=.97):
    """Wkleja figure (PIL RGBA) w prawdziwy kadr sali; h = wysokosc postaci na ekranie, dol = y stop. Zwraca wycinek."""
    # wysokosc i srodek liczone z LITEJ czesci - slad z dymkow nie zmniejsza ani nie przesuwa postaci
    k = (Image.open(kadr or KADR) if not isinstance(kadr, Image.Image) else kadr).convert('RGB'); im = przytnij(im); im = im.transpose(Image.FLIP_LEFT_RIGHT) if odbij else im; A = np.asarray(im)[..., 3] > lite*255; Y, X = np.where(A); q = h/(Y.max()-Y.min()+1); f = jak_w_grze(skala(im, im.height*q)); k = cien(k, x, dol-14, rx); k.paste(f, (round(x-(X.min()+X.max())/2*q)-10, dol-round((Y.max()+1)*q)-10), f); k = k.crop(okno); return k if powiek == 1 else k.resize((round(k.width*powiek), round(k.height*powiek)), Image.LANCZOS)

# ================= DOPISANE przez kolejnych rysownikow (parametry i funkcje wyzej bez zmian) =================
# --- Pan Nadgodzina: zimny akcent, zebatki, zegar ze swiecacymi wskazowkami, wahadlo ---
AKCENT['zimny'] = ('#0c1526', '#152a4d', '#2f5fa8', '#7fb6f2', '#e2f2ff')
def plama(r, pts, kol, kryj=1., kant=None):
    """Plaska plama bez konturu i bez poszarpania (swiatlo)."""
    p = krzywa(pts, True, kant)[0]; q = r.okno(p); r._klad(r.maska(p)[q], kol, q, kryj)
def _bieg(cx, cy): return lambda R, a: (cx+math.cos(math.radians(a))*R, cy+math.sin(math.radians(a))*R)
def zebatka(r, cx, cy, R, zebow=9, obrot=0, ramion=4, gr=.27, mat='metal', brak=()):
    """Kolo zebate: kanciaste, zeby lekko nierowne; brak = numery wylamanych zebow."""
    g = np.random.default_rng(int(cx+cy)); f = _bieg(cx, cy); d = 360/zebow; P = []
    for k in range(ramion):
        a = obrot+20+k*360/ramion; u = lambda q, w: (cx+math.cos(math.radians(a))*q-math.sin(math.radians(a))*w, cy+math.sin(math.radians(a))*q+math.cos(math.radians(a))*w, 1); r.ksztalt([u(R*.08, R*.10), u(R*.75, R*.07), u(R*.75, -R*.07), u(R*.08, -R*.10)], mat, ang=a)
    for k in range(zebow):
        a = obrot+k*d; h = .92 if k in brak else 1.17+g.uniform(-.04, .04); P += [(*f(R*.93, a-d*.30), 1), (*f(R*h, a-d*.19), 1), (*f(R*h, a+d*.17), 1), (*f(R*.93, a+d*.29), 1)]
    r.ksztalt(P, mat, ang=40, dziura=elipsa(cx, cy, R*(.93-gr), R*(.93-gr), 0, 14), sila=.9); r.ksztalt(elipsa(cx, cy, R*.22, R*.22, 0, 8), mat, kant=1)
def sierp(r, cx, cy, R, a0, a1, szer, zebow=7, mat='metal'):
    """Peknieta obrecz zebata: sierp od nasady (a0, pelna szerokosc) do ostrza (a1). Zeby na zewnatrz."""
    f = _bieg(cx, cy); P = []; s = (a1-a0)/zebow; w = lambda t: szer*(1-t**1.8)
    for k in range(zebow):
        a = a0+s*k; t = k/zebow; h = szer*.42*(1-.45*t); P += [(*f(R, a), 1), (*f(R+h, a+s*.12), 1), (*f(R+h*.92, a+s*.42), 1), (*f(R, a+s*.55), 1)]
    P += [(*f(R-6, a1+s*.35), 1)]+[f(R-w(t), a0+(a1-a0)*t) for t in np.linspace(.92, 0, 9)]
    r.ksztalt(P, mat, ang=60, kant=1, sila=.9)
def tarcza_zegara(r, cx, cy, R, wsk=((-92, .62, 1.), (166, .56, 1.), (32, .72, .8)), akc='zimny', obrecz=.24):
    """Wielki zegar: czarna tarcza, metalowa obrecz, swiecace wskazowki (kat, dlugosc, grubosc) z plaska poswiata."""
    A = AKCENT[akc]; f = _bieg(cx, cy); r.ksztalt(elipsa(cx, cy, R*.84, R*.84, 0, 14), 'pustka', kontur=0); plama(r, elipsa(cx, cy, R*.70, R*.70, 0, 11), A[0]); plama(r, elipsa(cx+R*.02, cy+R*.03, R*.50, R*.48, 20, 9), A[1])
    for k in range(12):
        a = -90+30*k; d = 5.5 if k % 3 == 0 else 3; plama(r, [(*f(R*.73, a-d), 1), (*f(R*.73, a+d), 1), (*f(R*(.54 if k % 3 == 0 else .62), a), 1)], A[2] if k % 3 == 0 else A[1], kant=0)
    igla = lambda a, L, w, k0: [(*f(R*L, a), 1), (*f(R*L*.62, a+w*k0*math.degrees(.115/(L*.62))), 1), (*f(R*.10, a+70), 0), (*f(R*.17, a+180), 1), (*f(R*.10, a-70), 0), (*f(R*L*.62, a-w*k0*math.degrees(.115/(L*.62))), 1)]
    for kol, k0, dl in ((A[2], 1.75, 1.10), (A[3], 1., 1.), (A[4], .38, .84)):
        for a, L, w in wsk: plama(r, igla(a, L*dl, w, k0), kol, kant=1)
    plama(r, elipsa(cx, cy, R*.15, R*.15, 0, 8), A[3], kant=1); plama(r, elipsa(cx, cy, R*.075, R*.075, 0, 7), A[4], kant=1)
    r.ksztalt(elipsa(cx, cy, R, R, 0, 20), 'metal', ang=40, dziura=elipsa(cx, cy, R*(1-obrecz), R*(1-obrecz), 0, 16), sila=.9)
def soczewka(r, cx, cy, R, akc='zimny', kolec=1.):
    """Soczewka wahadla: metal, swiecacy sierp u dolu, czarny srodek, kolec w dol."""
    A = AKCENT[akc]
    if kolec: r.ksztalt([(cx-R*.42, cy+R*.75, 1), (cx+R*.42, cy+R*.75, 1), (cx+R*.13, cy+R*1.25), (cx-R*.02, cy+R*(1+kolec), 1), (cx-R*.15, cy+R*1.25)], 'metal', ang=90)
    r.ksztalt(elipsa(cx, cy, R, R, 0, 14), 'metal', ang=30); plama(r, elipsa(cx, cy, R*.80, R*.80, 0, 13), A[2]); plama(r, elipsa(cx, cy+R*.05, R*.71, R*.70, 0, 12), A[3]); plama(r, elipsa(cx+R*.03, cy+R*.12, R*.58, R*.565, 0, 11), A[4]); r.ksztalt(elipsa(cx-R*.02, cy-R*.06, R*.55, R*.54, 0, 11), 'pustka', kontur=.7); r.obwod(krzywa(elipsa(cx, cy, R*.80, R*.80, 0, 13))[0], [], KONTUR*WYS*.8)

# --- Zelazny palacz: zar, ruszt w brzuchu, rogi, komin ---
AKCENT['zar'] = ('#260c0a', '#591a12', '#b5411d', '#f79a3e', '#ffe7ae')
def rog(r, pts, w, mat='szpon', pierscieni=2):
    """Gruby haczykowaty rog: nasada -> ostrze; pierscieni = ile poprzecznych nacięc przy nasadzie."""
    p = wstega(pts, [w, w*.86, w*.6, w*.3, 0]); r.ksztalt(p, mat, ang=math.degrees(math.atan2(pts[-1][1]-pts[0][1], pts[-1][0]-pts[0][0])), gotowa=True, sila=1.5)
    o = gestosc(krzywa(pts, False)[0]); N = norm(o)
    for k in range(pierscieni): i = int((.16+.15*k)*len(o)); h = w*(.40-.07*k); a = o[i]+N[i]*h; b = o[i]-N[i]*h; r.kreska([tuple(a), tuple((a+b)/2+(o[i]-o[max(0, i-12)])*.4), tuple(b)], 1.2, .2)
def ruszt(r, cx, cy, R, pret=(-.62, -.31, 0, .31, .62), zlamane=(1, 3), akc='zar', obrecz=.27, boki=14):
    """Palenisko: czarna jama, bryly zaru, plomienie, pionowe prety; zlamane = numery pretow urwanych w ostre kly."""
    A = AKCENT[akc]; q = R*(1-obrecz); r.ksztalt(elipsa(cx, cy, R*.86, R*.86, 0, 14), 'pustka', kontur=0); plama(r, elipsa(cx, cy+q*.12, q*.98, q*.9, 0, 12), A[0]); g = np.random.default_rng(int(cx+cy))
    J = lambda f, y0, kol: plama(r, [(cx-q*f, cy+q*.55, 1), (cx-q*f*.86, cy+q*(y0+.30)), (cx-q*f*.66, cy+q*(y0-.05), 1), (cx-q*f*.42, cy+q*(y0+.32)), (cx-q*f*.10, cy+q*(y0-.42), 1), (cx+q*f*.14, cy+q*(y0+.20)), (cx+q*f*.46, cy+q*(y0-.18), 1), (cx+q*f*.62, cy+q*(y0+.34)), (cx+q*f*.88, cy+q*(y0+.12), 1), (cx+q*f, cy+q*.55, 1), (cx+q*f*.55, cy+q*.86), (cx-q*f*.55, cy+q*.86)], kol)
    J(.92, -.30, A[1]); J(.80, -.08, A[2]); J(.60, .20, A[3]); J(.34, .42, A[4])
    for i, x in enumerate(pret):
        h = math.sqrt(max(.05, 1.06-x*x))*q; X = cx+x*q; w = R*.062; dx = g.uniform(-.03, .03)*R
        if i in zlamane:
            r.ksztalt([(X-w, cy-h, 1), (X+w, cy-h, 1), (X+w*.8+dx, cy-h*.35), (X+dx*2.2, cy+h*.10, 1), (X-w*.9+dx, cy-h*.30)], 'metal', ang=90, kontur=.8, tony=1); r.ksztalt([(X-w, cy+h, 1), (X+w, cy+h, 1), (X+w*.7, cy+h*.66), (X-dx*1.5, cy+h*.36, 1), (X-w*.8, cy+h*.62)], 'metal', ang=90, kontur=.8, tony=1)
        else: r.ksztalt([(X-w, cy-h, 1), (X+w, cy-h, 1), (X+w+dx, cy), (X+w, cy+h, 1), (X-w, cy+h, 1), (X-w+dx, cy)], 'metal', ang=90, kontur=.8, tony=1)
    r.ksztalt(elipsa(cx, cy, R, R, 0, boki), 'metal', ang=40, dziura=elipsa(cx, cy, q, q, 0, 13), sila=.9, kant=1 if boki < 13 else None)
def oko(r, a, b, w, akc='zar'):
    """Waska skosna szczelina (bez zrenicy): a zewnetrzny koniec, b wewnetrzny."""
    a, b = np.array(a, float), np.array(b, float); d = b-a; n = np.array([-d[1], d[0]])/np.hypot(*d)*w
    if n[1] < 0: n = -n
    for f, kol in ((1., 2), (.72, 3), (.34, 4)): c = (a+b)/2+n*.15; T = lambda p: tuple(c+(p-c)*f); plama(r, [(*T(a), 1), (*T(a+d*.55-n*.12), 0), (*T(b), 1), (*T(a+d*.6+n*.8), 0)], AKCENT[akc][kol], kant=1)

# --- Komornik z dzwonami: fioletowa szata, spiz, kosc, akcent jadowity, dzwon, ogniwo ---
MAT['fiolet'] = ('#0d0a13', '#16111f', '#251d35', '#413652', '#6c5e7e')
MAT['spiz'] = ('#120e0e', '#221a19', '#3a2d2a', '#66513f', '#95795c')
MAT['kosc'] = ('#17161a', '#2b2a2e', '#4c4a4b', '#807b73', '#b5af9f')
MAT['krew'] = ('#0f060a', '#1b0b11', '#32131c', '#4d202a', '#6d343b')
AKCENT['jad'] = ('#121c0c', '#264014', '#4f8526', '#a2e444', '#efffb8')
def dzwon(r, cx, y, w, h, rot=0, akc=None, mat='spiz', serce=1.):
    """Dzwon widziany lekko od dolu: y = zaczep, w = szerokosc wargi, h = wysokosc; akc = swiatlo w gardzieli; serce = dlugosc serca (0 = brak)."""
    c, z = math.cos(math.radians(rot)), math.sin(math.radians(rot)); f = lambda u, v, s=0: (cx+u*w/2*c-v*h*z, y+u*w/2*z+v*h*c, s)
    r.ksztalt([f(-.20, .16, 1), f(-.17, .02), f(0, -.04), f(.17, .02), f(.20, .16, 1)], mat, ang=rot, kontur=.8, tony=1)
    r.ksztalt([f(-.34, .12, 1), f(.34, .12, 1), f(.55, .24), f(.60, .52), f(.74, .76), f(1.02, .90, 1), f(.98, 1, 1), f(-.98, 1, 1), f(-1.02, .90, 1), f(-.74, .76), f(-.60, .52), f(-.55, .24)], mat, ang=rot+85, sila=1.1)
    r.kreska([f(-.70, .78), f(0, .73), f(.70, .78)], 1.3, .2)
    e = lambda k, dv=0: [f(math.cos(a)*k, 1.0+dv+math.sin(a)*.105*k) for a in np.linspace(0, 2*math.pi, 13)[:-1]]
    r.ksztalt(e(.98), mat, ang=rot, kontur=.9, tony=0); r.ksztalt(e(.80, .008), 'pustka', kontur=.5)
    if akc:
        A = AKCENT[akc]; plama(r, e(.72, .010), A[1]); plama(r, e(.50, .012), A[2])
    if serce:
        L = .24*serce; P = lambda k: [f(-.07*k, .99, 1), f(.07*k, .99, 1), f(.17*k, 1+L*.55), f(.11*k, 1+L*.8), f(0, 1+L*(.9+.35*k), 1), f(-.11*k, 1+L*.8), f(-.17*k, 1+L*.55)]
        r.ksztalt(P(1.), 'metal', ang=90, kontur=.8, tony=1)
        if akc: plama(r, P(.80), A[2]); plama(r, P(.55), A[3]); plama(r, P(.28), A[4])
def ogniwo(r, x, y, w, h, rot=0, mat='metal'):
    """Duze kanciaste ogniwo lancucha."""
    c, z = math.cos(math.radians(rot)), math.sin(math.radians(rot)); f = lambda k: [(x+u*w*k[0]*c-v*h*k[1]*z, y+u*w*k[0]*z+v*h*k[1]*c) for u, v in ((-.5, -.28), (-.25, -.5), (.25, -.5), (.5, -.28), (.5, .28), (.25, .5), (-.25, .5), (-.5, .28))]
    r.ksztalt(f((1, 1)), mat, ang=rot+80, dziura=f((.40, .62)), kontur=.75, tony=1, kant=1)

# --- Zator: szlam, burzowy akcent, pysk w kapturze szlamu, okno-zegar z piorunem ---
MAT['szlam'] = ('#0d0910', '#17101b', '#291d2a', '#47343f', '#73575f')
MAT['zaciek'] = ('#150d12', '#251820', '#402c35', '#6b4d53', '#967572')
AKCENT['burza'] = ('#10122c', '#1f2a62', '#4059b4', '#8fa9f6', '#e8eeff')
def piorun(r, pts, w, akc='burza'):
    """Lamany piorun: 3 plaskie warstwy, ostre zalamania, oba konce schodza do zera."""
    A = AKCENT[akc]; P = [np.array(p, float) for p in pts]; n = len(P)
    for k, kol in ((1., 2), (.60, 3), (.26, 4)):
        L, R = [], []
        for i, p in enumerate(P):
            d = P[min(n-1, i+1)]-P[max(0, i-1)]; N = np.array([-d[1], d[0]])/(np.hypot(*d)+1e-6); h = 0 if i in (0, n-1) else w*k*(1-.45*i/n)/2; L.append((*(p+N*h), 1)); R.append((*(p-N*h), 1))
        plama(r, L+R[1:-1][::-1], A[kol], kant=0)
def pysk(r, cx, cy, s, rot=0, kly=((-.30, .50), (.24, .85)), zaciek=2., akc=None, mat='szlam', kaptur=True, h=1.15, pasma=(-.02,), ogon=1., lustro=1):
    """Wyjaca geba: zgarbiony plat szlamu splywajacy w ostre ogony, waska czarna dziura, broda zaciekow, nieliczne dlugie kly, pasma szlamu w poprzek.
    s = pol szerokosci; kly = (polozenie, dlugosc); h = rozwarcie; ogon = dlugosc platow; lustro=-1 odbija; akc = swiatlo w gardzieli."""
    c, z = math.cos(math.radians(rot)), math.sin(math.radians(rot)); f = lambda u, v, o=0: (cx+(u*lustro*c-v*z)*s, cy+(u*lustro*z+v*c)*s, o); g = lambda v: .9+(v-.9)*ogon
    if kaptur:
        r.ksztalt([f(-.48, -1.62, 1), f(-.10, -1.40), f(.50, -1.22), f(.94, -.62), f(.90, .10), f(1.06, .60, 1), f(.90, .95), f(.98, g(1.6)), f(.78, g(2.5), 1), f(.56, g(1.6)), f(.30, g(1.45)), f(.12, g(2.0), 1), f(-.22, g(1.45)), f(-.58, g(1.8)), f(-.80, g(2.9), 1), f(-.94, g(1.7)), f(-.88, .9), f(-1.12, .25, 1), f(-.96, -.50), f(-.74, -1.10)], mat, ang=rot+80, sila=.9)
        r.falda([f(-.42, -1.36), f(-.68, -.70), f(-.80, .15), f(-.74, 1.2)], s*.22, 0); r.kreska([f(.30, -1.10), f(.68, -.58), f(.70, .05)], 1.2); r.falda([f(.74, .5), f(.72, 1.2), f(.78, g(1.9))], s*.16, 0)
    r.ksztalt([f(-.14, -.92*h, 1), f(.26, -.66*h), f(.54, -.14*h, 1), f(.50, .40*h), f(.10, .98*h, 1), f(-.38, .52*h), f(-.56, -.02*h, 1), f(-.42, -.56*h)], 'pustka', kontur=1.25)
    if akc:
        A = AKCENT[akc]; q = lambda k, dy: [f(p[0]*k, dy+p[1]*k*h, *p[2:]) for p in ((-.08, -.74, 1), (.14, -.18), (.40, -.36, 1), (.42, .36), (.08, .88, 1), (-.34, .42), (-.44, -.22, 1), (-.20, -.06))]; plama(r, q(1.02, .02), A[1]); plama(r, q(.74, .12), A[2]); plama(r, q(.44, .22), A[3]); plama(r, q(.20, .30), A[4])
    for u in pasma: r.ksztalt([f(u-.09, (-.93+abs(u+.17)*.9)*h, 1), f(u+.06, (-.93+abs(u+.02)*.9)*h, 1), f(u+.03, -.1), f(u+.12, .74*h, 1), f(u-.14, .72*h, 1), f(u-.05, -.1)], mat, ang=90, kontur=.7, tony=1)
    for u, d in kly: w = .10; y = (-.90+abs(u+.10)*1.0)*h; r.ksztalt([f(u-w*.9, y+(.07 if u < -.1 else -.09), 1), f(u+w*.9, y+(.09 if u > -.1 else -.09), 1), f(u+w*.55-u*.1, y+d*.5), f(u-u*.45, y+d, 1), f(u-w*.75-u*.1, y+d*.5)], 'szpon', ang=90, kontur=.6, tony=1)
    if zaciek:
        k = zaciek; r.ksztalt([f(-.66, .18*h, 1), f(-.40, .52*h), f(.02, .82*h), f(.42, .48*h), f(.62, .10*h, 1), f(.60, .75*h), f(.48, .9+k*.34, 1), f(.36, 1.02*h), f(.22, .95+k*.18), f(.10, .9+k*.95, 1), f(-.06, 1.0+k*.20), f(-.22, 1.06*h), f(-.36, .9+k*.52, 1), f(-.50, .85*h)], 'zaciek', ang=rot+88, sila=1.1); r.kreska([f(.02, 1.0*h), f(.05, 1.0+k*.3), f(.08, .9+k*.6)], 1.)
def okno_zegar(r, cx, cy, R, akc='burza', szprych=6, obrot=12, zlamana=2):
    """Okno-zegar w brzuchu: burza za szyba, szprychy kola zaworu jako wskazowki, godziny = zeby na wewnetrznej krawedzi."""
    A = AKCENT[akc]; q = R*.80; f = _bieg(cx, cy); r.ksztalt(elipsa(cx, cy, R*.86, R*.86, 0, 14), 'pustka', kontur=0); plama(r, elipsa(cx, cy, q, q, 0, 13), A[0])
    U = lambda *P: [(cx+p[0]*q, cy+p[1]*q, *p[2:]) for p in P]
    plama(r, U((-1, .06, 1), (-.62, -.16), (-.40, .10, 1), (-.10, -.22), (.16, -.62, 1), (.34, -.20), (.70, -.42, 1), (1.0, .0, 1), (.90, .50), (.45, .92), (-.30, .96), (-.86, .56)), A[1])
    plama(r, U((-.86, .46, 1), (-.52, .22), (-.22, .42, 1), (.06, .08), (.26, .30, 1), (.60, .02), (.92, .22, 1), (.76, .62), (.30, .95), (-.35, .93)), A[2])
    plama(r, U((-.52, .72, 1), (-.20, .56), (.06, .66, 1), (.24, .40), (.42, .60, 1), (.72, .44, 1), (.50, .78), (.10, .97), (-.28, .93)), A[3])
    piorun(r, U((-.30, -.88), (-.10, -.50), (-.30, -.34), (.10, .06), (-.06, .22), (.20, .92)), R*.20, akc); piorun(r, U((.06, .02), (.42, -.12), (.40, -.34), (.80, -.52)), R*.12, akc)
    for k in range(12): a = k*30-90; w = 7 if k % 3 == 0 else 4; r.ksztalt([(*f(R*.80, a-w), 1), (*f(R*.80, a+w), 1), (*f(R*(.56 if k % 3 == 0 else .66), a), 1)], 'metal', ang=a, kontur=.6, tony=0, kant=0)
    for k in range(szprych):
        a = obrot+k*360/szprych; L = .44 if k == zlamana else .80; c, z = math.cos(math.radians(a)), math.sin(math.radians(a)); u = lambda l, w: (cx+c*R*l-z*R*w, cy+z*R*l+c*R*w, 1); r.ksztalt([u(.06, .055), u(L*.5, .07), u(L, .045 if L > .5 else .0), u(L, -.045 if L > .5 else -.0), u(L*.5, -.055), u(.06, -.055)], 'metal', ang=a, kontur=.85, tony=1)
    r.ksztalt(elipsa(cx, cy, R, R, 0, 18), 'metal', ang=40, dziura=elipsa(cx, cy, q, q, 0, 15), sila=.9)
    r.ksztalt(elipsa(cx, cy, R*.15, R*.15, 0, 8), 'metal', kant=1)

# --- Glowny destylator: neonowy akcent, kolba-alembik z wrzaca ciecza, struga ---
AKCENT['neon'] = ('#0a1a11', '#0f3a1e', '#1f8a3e', '#4fe868', '#e2ffd2')
def struga(r, pts, szer, akc='neon'):
    """Cienka struga cieczy: 3 plaskie warstwy wzdluz osi (szer = lista szerokosci)."""
    for f, k in ((1., 2), (.66, 3), (.28, 4)): p = wstega(pts, [w*f for w in szer]); q = r.okno(p); r._klad(r.maska(p)[q], AKCENT[akc][k], q)
def kolba(r, cx, cy, rx, ry, rot=12, akc='neon', poziom=-.30):
    """Szklana kolba przechylona o rot: ciemne szklo, lustro cieczy poziomo (poziom = udzial ry), wrzenie od dna, struga w srodku, pekniecie, metalowa szyjka."""
    A = AKCENT[akc]; c, z = math.cos(math.radians(rot)), math.sin(math.radians(rot)); f = lambda u, v, o=0: (cx+u*rx*c-v*ry*z, cy+u*rx*z+v*ry*c, o); g = lambda u, v, o=0: (cx+u*rx, cy+v*ry, o)
    S = [f(u, v) for u, v in ((-.30, -1.02), (.30, -1.02), (.74, -.76), (.99, -.24), (.97, .30), (.72, .76), (.26, 1.0), (-.28, .99), (-.74, .72), (-.98, .24), (-.97, -.30), (-.72, -.78))]
    p, _ = krzywa(S); G = r.maska(p); q = r.okno(p)
    def w(P, kol, kryj=1., kant=None): r._klad(r.maska(krzywa(P, True, kant)[0])[q]*G[q], kol, q, kryj)
    r.ksztalt(S, 'pustka', kontur=0); r._klad(G[q], A[0], q); y = poziom
    w([g(-1.2, y, 1), g(-.5, y+.05), g(.5, y+.05), g(1.2, y, 1), g(1.2, 1.3, 1), g(-1.2, 1.3, 1)], A[1]); w([g(-1.1, y, 1), g(-.4, y-.075), g(.4, y-.075), g(1.1, y, 1), g(.4, y+.075), g(-.4, y+.075)], A[2])
    w([g(-1.1, .50, 1), g(-.78, .30), g(-.62, .02, 1), g(-.46, .34), g(-.26, .16), g(-.16, -.12, 1), g(.02, .20), g(.24, .10), g(.38, -.06, 1), g(.50, .32), g(.74, .14, 1), g(.84, .42), g(1.1, .36, 1), g(1.1, 1.2, 1), g(-1.1, 1.2, 1)], A[2])
    w([g(-.80, .80, 1), g(-.56, .56), g(-.44, .36, 1), g(-.28, .58), g(-.06, .26, 1), g(.12, .52), g(.34, .30, 1), g(.46, .60), g(.72, .50, 1), g(.62, .84), g(.2, .98), g(-.4, .98)], A[3])
    w([g(-.34, .82, 1), g(-.16, .66), g(-.03, .48, 1), g(.10, .66), g(.28, .60, 1), g(.30, .80), g(.05, .92)], A[4])
    for k, b in ((2, 1.), (3, .62), (4, .26)): w([g(.02-.10*b, y-.02, 1), g(.02+.10*b, y-.02, 1), g(.02+.045*b, y+.20), g(.02+.05*b, .60, 1), g(.02-.05*b, .60, 1), g(.02-.035*b, y+.24)], A[k], kant=1)
    for u, v, s in ((-.60, -.06, .070), (.58, .00, .085), (.74, -.13, .050)): w(elipsa(*g(u, v)[:2], rx*s, rx*s, 0, 7), A[2], kant=1); w(elipsa(*g(u, v)[:2], rx*s*.45, rx*s*.45, 0, 6), A[3], kant=1)
    r.m = G[q]; r.q = q; r.kraw(A[0], rx*.20, 60, .85); r.kraw(INK, rx*.08, 60, .9)
    w([f(-.80, -.30, 1), f(-.70, -.56), f(-.42, -.80, 1), f(-.56, -.56), f(-.66, -.34)], '#86a892'); w([f(-.82, -.16, 1), f(-.72, -.20, 1), f(-.74, .04, 1), f(-.82, .10, 1)], '#4d6b58')
    r.kreska([f(.98, -.46), f(.66, -.40), f(.60, -.16), f(.34, -.10)], 1.5); r.kreska([f(.66, -.40), f(.52, -.62)], 1.1)
    r.obwod(p, [], KONTUR*WYS*1.1)
    r.ksztalt([f(-.30, -.94, 1), f(-.25, -1.30, 1), f(.25, -1.30, 1), f(.30, -.94, 1)], 'metal', ang=rot+90, sila=1.1); r.ksztalt([f(-.42, -.98, 1), f(-.36, -1.09, 1), f(.36, -1.09, 1), f(.42, -.98, 1), f(.20, -.90), f(-.20, -.90)], 'metal', ang=rot, kontur=.85)
    e = lambda k: [f(math.cos(a)*.42*k, -1.33+math.sin(a)*.105*k) for a in np.linspace(0, 2*math.pi, 13)[:-1]]; r.ksztalt(e(1.), 'metal', ang=rot, sila=.8); r.ksztalt(e(.70), 'pustka', kontur=.6); plama(r, e(.56), A[1]); plama(r, e(.36), A[2])

# --- Pan 777: plaszcz hazardzisty, miedz automatu, czerwona kula, siodemki wypalone w bebnach ---
MAT['plaszcz'] = ('#0d0b11', '#18151e', '#29242f', '#463c49', '#6c5e68')
MAT['miedz'] = ('#130c0f', '#22161a', '#38262a', '#644545', '#957069')
MAT['kula'] = ('#1a060a', '#350b12', '#64131d', '#a02a2c', '#e07a62')
AKCENT['siedem'] = ('#1c070c', '#430d16', '#a01a2a', '#f4473f', '#ffcbaa')
def warstwy(r, pts, akc, progi=(0, 9, 20), kant=1):
    """Swiecacy ksztalt o rownej obwodce: poswiata, plomien, rdzen (progi = odsuniecie od brzegu w px)."""
    p = krzywa(pts, True, kant)[0]; q = r.okno(p); m = r.maska(p)[q]; d = cv2.distanceTransform((m > .5).astype(np.uint8), cv2.DIST_L2, 5)
    for k, t in zip((2, 3, 4), progi): r._klad(m if not t else np.clip(d-t+.5, 0, 1)*m, AKCENT[akc][k], q)
def siodemka(r, f, x, y, w, h, akc='siedem'):
    """Siodemka jak ostrze: haczyk z lewej, noga schodzi w szpic. f = przeksztalcenie lokalne (x, y, ostry) -> punkt."""
    g = lambda u, v, s=1: f(x+u*w, y+v*h, s); warstwy(r, [g(-.52, -.52), g(-.36, -.42), g(.10, -.47), g(.54, -.52), g(.50, -.26), g(.24, .02, 0), (g(.10, .24, 0)), g(.06, .60), g(-.16, .30), g(-.10, .04, 0), g(.12, -.20), g(-.24, -.20), g(-.46, .02)], akc, (0, w*.055, w*.125), 1)
def obrot(cx, cy, rot, k=1.):
    c, z = math.cos(math.radians(rot))*k, math.sin(math.radians(rot))*k; return lambda x, y, s=0: (cx+x*c-y*z, cy+x*z+y*c, s)

# --- Odwrocony: szata zalobna, kolce w plecach, peknieta czerwona obrecz, rana ---
MAT['zaloba'] = ('#0c0a10', '#161219', '#262029', '#443745', '#6d5866')
MAT['lachman'] = ('#130c12', '#21161d', '#38262f', '#5d424d', '#87646c')
AKCENT['obrecz'] = ('#1e0710', '#4a0d1e', '#8c152e', '#d92f43', '#ff9a8a')
def luk(r, cx, cy, R, szer, a0, a1, akc='obrecz', ciernie=(), mat='metal'):
    """Peknieta obrecz: zelazny luk z cierniami na zewnatrz i swiecacym pasem; oba konce schodza w ostrza. ciernie = (kat, dlugosc)."""
    g = np.random.default_rng(int(R+a0)); f = _bieg(cx, cy); n = max(5, int(abs(a1-a0)/17)); T = np.linspace(0, 1, n); q = 1+g.uniform(-.012, .012, n); K = a0+(a1-a0)*T
    def pas(w, d): e = np.clip(np.minimum(T, 1-T)*9, 0, 1)**.7*w/2; A = [f(R*q[i]+e[i], K[i]+(0 if 0 < i < n-1 else d*(1 if i else -1))) for i in range(n)]; B = [f(R*q[i]-e[i], K[i]) for i in range(1, n-1)]; return [(*A[0], 1)]+A[1:-1]+[(*A[-1], 1)]+B[::-1]
    for a, h in ciernie: r.ksztalt([(*f(R+szer*.2, a-5), 1), (*f(R+szer*.6+h, a+2.5), 1), (*f(R+szer*.2, a+5), 1)], mat, ang=a, kontur=.85, tony=1)
    r.ksztalt(pas(szer, 3), mat, ang=40, sila=.9); warstwy(r, pas(szer*.44, 0), akc, (0, szer*.09, szer*.175))
def kolec(r, a, b, w, mat='metal', kryzy=(.20, .50)):
    """Zelazny kolec wbity w cialo: a = nasada, b = ostrze; trzon, kanciaste kryzy, dlugie ostrze z zadziorem."""
    a, b = np.array(a, float), np.array(b, float); d = b-a; L = np.hypot(*d); d /= L; N = np.array([-d[1], d[0]]); f = lambda t, u, s=1: (*(a+d*L*t+N*w*u), s); k = math.degrees(math.atan2(d[1], d[0])); z = kryzy[1]
    r.ksztalt([f(z, -.36), f(z+.06, -.42, 0), f(z+.17, -.27, 0), f(z+.32, -.17, 0), f(1, 0), f(z+.30, .15, 0), f(z+.16, .24, 0), f(z+.05, .66), f(z, .36)], mat, ang=k, sila=1.2); r.kreska([f(z+.05, .02, 0), f(z+.17, -.03, 0), f(z+.28, 0, 0)], 1.2)
    r.ksztalt([f(0, -.40), f(z*.5, -.32, 0), f(z, -.36), f(z, .36), f(z*.55, .30, 0), f(0, .40)], mat, ang=k, sila=1.1); r.kreska([f(z*.42, -.1, 0), f(z*.55, .06, 0), f(z*.78, -.02, 0)], 1.)
    for t, m in ((kryzy[0], .74), (z, .62)): h = w*.17/L; r.ksztalt([f(t-h, -m*.86), f(t+h*.7, -m), f(t+h, -m*.7), f(t+h, m*.7), f(t+h*.6, m), f(t-h, m*.86)], mat, ang=k+90, kontur=.9, sila=1.2)

# --- Audytor generalny: skrzydla nietoperza, ksiega z plonaca pieczecia ---
MAT['toga'] = ('#0b0a10', '#141219', '#23212b', '#3f3b49', '#645f6d')
MAT['blona'] = ('#10060a', '#1e0a10', '#381118', '#5a1f25', '#7c3835')
MAT['kosc_cz'] = ('#1a080c', '#320d13', '#5c181d', '#8c302d', '#b25a4c')
MAT['stula'] = ('#141116', '#231f25', '#3b353a', '#655a5c', '#8f827e')
AKCENT['pieczec'] = ('#240a08', '#5c140f', '#bb2f18', '#ff7a2e', '#ffe0a0')
def skrzydlo(r, bark, lokiec, reka, konce, przy, w=62, wciecie=.24, mat='blona', kosc='kosc_cz', dziury=(), pazur=(-60, -90, 30, -150)):
    """Skrzydlo nietoperza: bark -> lokiec -> reka, z reki palce do konce = [(wygiecie, ostrze), ...] od zewnetrznego; przy = punkt blony przy ciele.
    Brzeg blony porwany miedzy palcami (wciecie = glebokosc luku), dziury = wielokaty rozdarc, pazur = haczyk na rece (dx, dy wygiecia i ostrza)."""
    A = lambda *p: tuple(np.array(p, float)); R = np.array(reka, float); g = np.random.default_rng(int(reka[0]+reka[1])); ost = [np.array(k[1], float) for k in konce]+[np.array(przy, float)]
    P = [(*bark, 1), (*lokiec, 0), (*reka, 1), (*konce[0][0], 0)]
    for i, a in enumerate(ost):
        P.append((*a, 1))
        if i+1 < len(ost):
            b = ost[i+1]; q = lambda t, k: a+(b-a)*t+(R-(a+b)/2)*k; k = wciecie
            P += [(*q(.16, k*.62), 0), (*q(.34, k*1.02), 0), (*q(.42, k*.66), 1), (*q(.52, k*1.12), 0), (*q(.80, k*.86), 0)]
    r.ksztalt(P, mat, ang=math.degrees(math.atan2(*(ost[1]-R)[::-1])), sila=.55)
    for i, (z, o) in enumerate(konce):          # cien blony pod kazdym palcem: klin od reki do brzegu
        z, o = np.array(z, float), np.array(o, float); n = ost[i+1]; c = R+(o-R)*.80; r.ton([(*R, 1), (*z, 0), (*c, 1), (*(c+(n-c)*.30+(R-c)*.10), 0), (*(R+(n-R)*.45), 0)], 0, math.degrees(math.atan2(*(o-R)[::-1])), .62)
        if i: m = R+(ost[i-1]-R)*.52; r.ton([(*(R+(z-R)*.35), 1), (*(z+(m-z)*.42), 0), (*(z+(o-z)*.45+(m-z)*.22), 1), (*(z+(o-z)*.3), 0)], 3, math.degrees(math.atan2(*(o-R)[::-1])), .55)
    for d in dziury: r.ksztalt(d, 'pustka', kontur=.7)
    for z, o in konce[::-1]: r.ksztalt(wstega([reka, z, o], [w*.66, w*.56, w*.44, w*.26, 0]), kosc, ang=math.degrees(math.atan2(o[1]-reka[1], o[0]-reka[0])), gotowa=True, kontur=.8, sila=1.1)
    L = lambda a, b, t, u: (lambda a, b: tuple(a+(b-a)*t+np.array([-(b-a)[1], (b-a)[0]])/np.hypot(*(b-a))*w*u))(np.array(a, float), np.array(b, float))
    for a, b, k in ((bark, lokiec, 1.9), (lokiec, reka, 1.6)):
        r.czlon(a, b, w*k, w*k*.80, kosc); r.falda([L(a, b, .14, .30), L(a, b, .42, .02), L(a, b, .80, .16)], w*.42, 0); r.kreska([L(a, b, .30, -.40), L(a, b, .52, -.10), L(a, b, .74, -.16)], 1.1)
    v = np.array(reka, float)-np.array(lokiec, float); v /= np.hypot(*v); e = np.array(lokiec, float); n = np.array(lokiec, float)-(np.array(bark, float)+R)/2; n /= np.hypot(*n); r.szpon(A(*(e-n*w*.1)), A(*(e+n*w*.9)), A(*(e+n*w*1.5+v*w*.8)), w*.8, kosc)
    r.szpon(reka, A(R[0]+pazur[0], R[1]+pazur[1]), A(R[0]+pazur[2], R[1]+pazur[3]), w*.95, 'szpon')
def pieczec(r, f, R, akc='pieczec'):
    """Lakowa pieczec rozzarzona od srodka, z zaciekami; wypalony znak: gruba litera T jak waga z opadajacymi ramionami. f = przeksztalcenie lokalne."""
    P = [(-.98, -.30), (-.70, -.86, 1), (-.20, -.96), (.30, -1.08), (.86, -.66, 1), (1.04, -.10), (.94, .46), (.62, .84), (.52, 1.22, 1), (.32, .96), (.02, 1.02), (-.14, 1.36, 1), (-.32, .98), (-.80, .72, 1), (-1.06, .20)]
    r.ksztalt([f(p[0]*R, p[1]*R, *p[2:]) for p in P], 'kosc_cz', ang=40, tony=1); warstwy(r, [f(p[0]*R*.80, min(p[1], 1.2)*R*.80, *p[2:]) for p in P], akc, (0, R*.12, 999))
    for P in ([(-.17, -.50, 1), (.17, -.50, 1), (.13, .30), (.24, .60, 1), (0, .78, 1), (-.24, .60, 1), (-.13, .30)], [(-.66, .22, 1), (-.62, -.30, 1), (-.20, -.58), (.20, -.58), (.62, -.30, 1), (.66, .22, 1), (.40, -.10), (.10, -.22), (-.10, -.22), (-.40, -.10)]): plama(r, [f(p[0]*R, p[1]*R, *p[2:]) for p in P], '#12060a', kant=1)
def ksiega(r, x, y, w, h, rot, akc='pieczec', R=.33):
    """Gruba ksiega-akta: blok poszarpanych kart z boku i z dolu, czerwona oprawa z zelaznymi naroznikami-kolcami, pieczec."""
    f = obrot(x, y, rot); a, b = w/2, h/2
    r.ksztalt([f(a-20, -b+6, 1), f(a+58, -b+44, 1), f(a+70, -b*.3), f(a+50, b*.1, 1), f(a+74, b*.4), f(a+60, b+50, 1), f(a*.3, b+64), f(-a*.2, b+44, 1), f(-a+30, b+60, 1), f(-a+10, b-10, 1)], 'kosc', ang=rot+88); r.kreska([f(a+34, -b+66), f(a+36, 0), f(a+30, b)], 1.1); r.kreska([f(-a+40, b+30), f(0, b+28), f(a, b+30)], 1.1)
    r.ksztalt([f(-a, -b, 1), f(a, -b, 1), f(a+4, 0, 0), f(a, b, 1), f(-a, b, 1), f(-a-6, 0, 0)], 'kosc_cz', ang=rot+70, sila=.7); r.falda([f(-a+44, -b+8), f(-a+38, 0), f(-a+46, b-8)], 26, 0)
    for u, v in ((1, -1), (1, 1), (-1, -1)): q = lambda i, j, s=1: f(u*(a-i), v*(b-j), s); r.ksztalt([q(92, -6), q(-22, -24), q(-8, 92), q(34, 40)], 'metal', ang=rot+45*u*v, kontur=.85, tony=1)
    pieczec(r, obrot(*f(6, -h*.13)[:2], rot), w*R, akc)

# --- Mlodszy audytor: naga skora osilka, miesnie, stopa z pazurami ---
MAT['skora'] = ('#0f0c14', '#1a1621', '#2d2634', '#4f4354', '#776774')
def konczyna(r, a, b, wa, wm, wb, mat='skora', strona=1, gdzie=.36):
    """Umiesniony czlon: nasada wa, brzusiec wm (mocniej wypchniety po stronie 'strona', w miejscu 'gdzie'), koniec wb."""
    a, b = np.array(a, float), np.array(b, float); d = b-a; L = np.hypot(*d); d /= L; N = np.array([-d[1], d[0]])*strona; f = lambda t, u, s=0: (*(a+d*L*t+N*u), s); g = gdzie
    r.ksztalt([f(-.08, wa*.25), f(.04, wa*.52), f(g, wm*.62, 1), f(g+.22, wm*.54), f(.84, wb*.46), f(1.0, wb*.52), f(1.07, wb*.2), f(1.07, -wb*.2), f(.98, -wb*.5, 1), f(.80, -wb*.44), f(g+.14, -wm*.44), f(g-.10, -wm*.46), f(.03, -wa*.5), f(-.08, -wa*.25)], mat, ang=math.degrees(math.atan2(d[1], d[0])), sila=.95)

# --- Aniol NIMB-u: skrzydla z pior-ostrzy na zelaznym ramieniu, krysztal ---
MAT['pioro'] = ('#090c17', '#111829', '#1c2740', '#354a6b', '#5d7a98')
MAT['calun'] = ('#0b0f16', '#141b25', '#212c38', '#3c4e5b', '#6a8088')
AKCENT['nimb'] = ('#0b1230', '#16296a', '#2b5ccc', '#6caeff', '#e4f3ff')
def pioro(r, a, b, w, ugiecie=.12, mat='pioro', zadry=2, kontur=.85):
    """Pioro jak ostrze: a = nasada, b = szpic; ugiecie = wygiecie osi (udzial dlugosci, + w lewo od kierunku); zadry = wyrwane kliny na spodniej krawedzi."""
    a, b = np.array(a, float)[:2], np.array(b, float)[:2]; d = b-a; L = np.hypot(*d); N = np.array([d[1], -d[0]])/L; m = (a+b)/2+N*L*ugiecie*2
    def f(t, u, s=0): p = a*(1-t)**2+m*2*t*(1-t)+b*t*t; v = (m-a)*(1-t)+(b-m)*t; v = v/(np.hypot(*v)+1e-6); return (*(p+np.array([v[1], -v[0]])*u*w), s)
    P = [f(0, .26), f(.16, .42), f(.50, .48), f(.80, .36), f(1, 0, 1), f(.88, -.20)]
    for t in (.74, .46)[:zadry]: P += [f(t+.05, -.46, 1), f(t+.075, -.10, 1), f(t-.03, -.46)]
    r.ksztalt(P+[f(.18, -.42), f(0, -.26)], mat, ang=math.degrees(math.atan2(d[1], d[0])), kontur=kontur, sila=1.1); r.kreska([f(.12, .02), f(.45, .05), f(.86, .02)], 1.1)
def skrzydlo_pior(r, bark, lokiec, reka, lotki, w=120, strona=1, brak=(), kosc='metal', rzedy=((.56, .84, 1), (.30, .74, 0))):
    """Skrzydlo upadlego aniola: lotki = ostrza pior od zewnetrznego do najblizszego ciala; strona = znak ugiecia (1 lewe, -1 prawe); brak = numery wyrwanych lotek.
    rzedy = krotsze pokrywy (udzial dlugosci, szerokosci, zadry). Ramie i zebatki rysuj po wywolaniu albo zostaw domyslne czlony."""
    B, E, R = [np.array(p, float) for p in (bark, lokiec, reka)]; n = len(lotki); g = np.random.default_rng(int(R.sum()))
    def os_(t): return R+(E-R)*t/.55 if t < .55 else E+(B-E)*(t-.55)/.45
    K = [os_(.02+.90*(i/(n-1))**1.05) for i in range(n)]; T = [np.array(t, float) for t in lotki]
    r.ksztalt([(*R, 1), (*E, 0), (*B, 1)]+[(*(k+(t-k)*.52), 0) for k, t in zip(K, T)][::-1], 'pustka', kontur=0)
    for i in range(n-1, -1, -1):
        if i in brak: pioro(r, K[i], K[i]+(T[i]-K[i])*.42, w*.42, .03*strona, zadry=1); continue
        pioro(r, K[i], T[i], w, .10*strona, zadry=1+int(g.integers(0, 2))); d = T[i]-K[i]; N = np.array([d[1], -d[0]])*strona; r.blik([tuple(K[i]+d*t+N*u) for t, u in ((.58, .125), (.76, .095), (.95, .022))], w*.13, 4)
    for dl, sz, za in rzedy:
        for i in range(n-2, -1, -1):
            a, b = (K[i]+K[i+1])/2, (T[i]+T[i+1])/2; pioro(r, a, a+(b-a)*(dl+g.uniform(-.05, .05)), w*sz, .10*strona, zadry=za, kontur=.75)
    for a, b, k in ((B, E, 1.), (E, R, .82)): r.czlon(a, b, w*k, w*k*.82, kosc); r.kreska([a+(b-a)*.2, a+(b-a)*.5, a+(b-a)*.78], 1.2)
def krysztal(r, cx, cy, w, h, rot=0, akc='nimb', pekniety=True):
    """Krysztal-ostrze: plaskie fasety w tonach akcentu, dlugi dolny szpic, pekniecie."""
    A = AKCENT[akc]; f = obrot(cx, cy, rot); a, b = w/2, h/2; O = [f(0, -b, 1), f(a*.95, -b*.30, 1), f(a*.62, b*.22, 1), f(a*.05, b*1.15, 1), f(-a*.70, b*.16, 1), f(-a, -b*.34, 1)]; S = f(-a*.08, -b*.12, 1)
    plama(r, O, A[2], kant=0)
    for i, j, k in ((5, 0, 3), (0, 1, 2), (1, 2, 1), (2, 3, 1), (3, 4, 2), (4, 5, 3)): plama(r, [O[i], O[j], S], A[k], kant=0)
    plama(r, [f(-a*.46, -b*.28, 1), f(-a*.05, -b*.66, 1), f(a*.04, -b*.14, 1), f(-a*.04, b*.50, 1), f(-a*.24, b*.02, 1)], A[4], kant=0); r.obwod(krzywa(O, True, 0)[0], [], KONTUR*WYS*.8)
    if pekniety: r.kreska([f(a*.80, -b*.24)[:2], f(a*.30, -b*.10)[:2], f(a*.36, b*.12)[:2], f(-a*.10, b*.30)[:2]], .9)
def odblask_pelny(r, x, y, R, moc=.5, akc='nimb'):
    """Jak odblask, ale okno z zapasem - bez prostej krawedzi przy duzym promieniu na jasnym ubraniu."""
    q = r.okno([(x-R, y-R), (x+R, y+R)], int(R*.35)); Y, X = np.mgrid[q]; d = np.hypot(X-x, (Y-y)*.9)/R+.10*r._wl(100, 7, 80, 5, q); v = r.im[q]; L = v[..., :3].max(-1); k = np.clip((L-.085)*9, 0, 1)*v[..., 3]
    for pr, si in ((1., .5), (.6, .6)): m = np.clip((pr-d)*9, 0, 1)*k*si*moc; v[..., :3] += m[..., None]*(hx(AKCENT[akc][2])*np.clip(L*2.6+.12, 0, 1)[..., None]-v[..., :3])

# --- Aniol Siarki: wachlarze-miechy, palenisko w klatce, dlon otwarta ku gorze ---
MAT['zbroja'] = ('#110e11', '#1d191d', '#322c31', '#574c4e', '#948379')
MAT['miech'] = ('#12060a', '#220a10', '#401119', '#641c22', '#8a3532')
AKCENT['siarka'] = ('#240810', '#5e1019', '#c4281d', '#ff7436', '#ffe28c')
def wachlarz(r, px, py, kat, L, w0, w1, zeber=5, mat='zbroja', blona='miech', zar=.8, rozdarcia=(1,), dl=()):
    """Mechaniczny wachlarz-miech: (px,py) os, kat = kierunek, L = dlugosc, w0/w1 = szerokosc przy osi / na koncu. Zebra zelazne koncza sie ostrzami,
    miedzy nimi skora miecha z porwanym brzegiem; rozdarcia = numery pol wydartych glebiej; dl = mnozniki dlugosci zeber."""
    f = obrot(px, py, kat); g = np.random.default_rng(int(px+py)); V = np.linspace(-1, 1, zeber); D = list(dl) or [1+g.uniform(-.05, .05) for _ in V]; K = lambda t: (w0+(w1-w0)*t)/2
    P = [f(L*.06, -K(.06), 1)]
    for i in range(zeber):
        P.append(f(L*D[i]*.93, V[i]*K(.93), 1))
        if i < zeber-1:
            c = .20 if i in rozdarcia else .07; v = (V[i]+V[i+1])/2; h = (V[1]-V[0])/2; P += [f(L*(.92-c*.6), (v-h*.45)*K(.9), 0), f(L*(.92-c), (v+h*.1)*K(.88), 1), f(L*(.93-c*.4), (v+h*.55)*K(.9), 0)]
    r.ksztalt(P+[f(L*.06, K(.06), 1)], blona, ang=kat, sila=.5)
    for i in range(zeber-1):       # kazde pole miecha: gleboka falda u gory, przygaszony zar u dolu pola
        a, b = V[i], V[i+1]; r.ton([f(L*.10, a*K(.1), 1), f(L*.92, a*K(.92), 1), f(L*.80, (a+(b-a)*.42)*K(.8)), f(L*.40, (a+(b-a)*.5)*K(.4))], 0, kat, .95)
        if zar: r.ton([f(L*.16, (a+(b-a)*.62)*K(.16), 1), f(L*.66, (a+(b-a)*.60)*K(.66), 1), f(L*.50, (a+(b-a)*.90)*K(.5)), f(L*.16, (a+(b-a)*.95)*K(.16), 1)], 3, kat, zar)
    for i in range(zeber):
        brz = i in (0, zeber-1); w = (48 if brz else 21); q = lambda t, u, s=1: f(L*t*D[i], V[i]*K(t)+u*w/2, s); r.ksztalt([q(.02, -.8), q(.50, -1, 0), q(.93, -1.1), q(1.09, .1), q(.95, 1.1), q(.50, .9, 0), q(.02, .8)], mat, ang=kat, kontur=.8, sila=1.1)
    y = K(.74); r.ksztalt([f(L*.72, -y-24, 1), f(L*.80, -K(.80)-40, 1), f(L*.83, 0, 0), f(L*.80, K(.80)+40, 1), f(L*.72, y+24, 1), f(L*.75, 0, 0)], mat, ang=kat+90, kontur=.85)
def klatka_zaru(r, f, a, b, pretow=5, zlamane=(3,), akc='siarka'):
    """Palenisko w klatce piersiowej: beczka z pretami (a, b = pol szerokosci i wysokosci), plomienie w srodku, dwie lukowe obrecze z kolcami. f = przeksztalcenie lokalne."""
    A = AKCENT[akc]; g = lambda u, v, s=0: f(u*a, v*b, s)
    r.ksztalt([g(-.98, -1, 1), g(0, -1.08), g(.98, -1, 1), g(1.02, 0), g(.86, 1, 1), g(0, 1.12), g(-.86, 1, 1), g(-1.02, 0)], 'pustka', kontur=0)
    J = lambda k, h, kol: plama(r, [g(-.92*k, .98, 1), g(-.90*k, .98-h*.55), g(-.72*k, .98-h*.92, 1), g(-.52*k, .98-h*.50), g(-.24*k, .98-h*1.18, 1), g(0, .98-h*.62), g(.22*k, .98-h*1.0, 1), g(.44*k, .98-h*.48), g(.70*k, .98-h*.80, 1), g(.88*k, .98-h*.40), g(.90*k, .98, 1), g(0, 1.10)], kol)
    J(1.0, 1.58, A[0]); J(1.0, 1.32, A[1]); J(.92, 1.08, A[2]); J(.76, .74, A[3]); J(.52, .42, A[4])
    for i, u in enumerate(np.linspace(-.80, .80, pretow)):
        w = .058; P = lambda y0, y1, s0=1., s1=1.: [g(u*.97-w*s0, y0, 1), g(u*.97+w*s0, y0, 1), g(u*1.04+w*(s0+s1)/2, (y0+y1)/2), g(u*(.9 if y1 > .5 else 1)+w*s1, y1, 1), g(u*(.9 if y1 > .5 else 1)-w*s1, y1, 1), g(u*1.04-w*(s0+s1)/2, (y0+y1)/2)]
        if i in zlamane: r.ksztalt(P(-1.02, -.18, 1.1, .05), 'zbroja', ang=90, kontur=.8, tony=1); r.ksztalt(P(.40, 1.04, .05, 1.2), 'zbroja', ang=90, kontur=.8, tony=1)
        else: r.ksztalt(P(-1.02, 1.04), 'zbroja', ang=90, kontur=.8, tony=1)
    for v, k, h, d in ((-1.0, 1.10, .17, -.10), (1.0, .98, .17, .12)):
        r.ksztalt([g(-k-.16, v-h*.3, 1), g(-k, v-h), g(0, v+d-h), g(k, v-h), g(k+.16, v-h*.3, 1), g(k, v+h), g(0, v+d+h), g(-k, v+h)], 'zbroja', ang=8, sila=1.1)
def dlon_gora(r, x, y, k=1., mat='cialo', lustro=1):
    """Dlon otwarta ku gorze, palce-szpony zagiete do srodka; (x, y) = nadgarstek, dlon w prawo (lustro=-1 w lewo)."""
    f = lambda u, v, s=None: (x+u*k*lustro, y+v*k) if s is None else (x+u*k*lustro, y+v*k, s); w = 62*k
    for P in ([(200, -30), (300, -80), (345, -190), (325, -290), (235, -385)], [(150, -45), (225, -120), (250, -230), (222, -325), (135, -410)]): r.palec([f(*p) for p in P], w, mat)
    r.ksztalt([f(-20, -48, 1), f(90, -62, 0), f(190, -70, 0), f(262, -30, 1), f(236, 46, 0), f(130, 78, 1), f(10, 62, 0), f(-34, 40, 0)], mat, ang=10, kant=1)
    r.palec([f(*p) for p in ((90, -40), (105, -150), (100, -250), (70, -335), (0, -400))], w, mat); r.palec([f(*p) for p in ((40, -20), (-40, -75), (-85, -150), (-88, -225), (-30, -305))], w*1.05, mat)

# ================= RECE (po uwagach autora) - bryly z three.js (../p61_rece/three/: pozy.js, render.mjs -> _rece/<poza>.f32) =================
# Reka = JEDNA plama w jednym kolorze + najwyzej jeden ton cienia + kontur. Bez czlonow, stawow i jasnych pazurow.
_RE = os.path.join(os.path.dirname(os.path.abspath(__file__)), '_rece'); _RB = {}
def _bryla(poza):
    if poza not in _RB: _RB[poza] = np.fromfile(_RE+'/%s.f32' % poza, np.float32).reshape(384, 384, 4)
    return _RB[poza]
def reka(r, poza, x, y, kat=90, skala=1., mat='cialo', lustro=1, od=None, wn=76, cien=.30, naciecia=1., kontur=1., ukryj=None, kanty=5.5):
    """(x, y) = nadgarstek; kat = kierunek dloni (0 prawo, 90 dol); lustro=-1 = kciuk po drugiej stronie; skala 1 = dlon ok. 350 px.
    od = [(x, y, szer), ...] przedramie od lokcia do nadgarstka (bez nadgarstka), zlane z dlonia w jedna plame; wn = szerokosc nadgarstka przy skali 1.
    mat = nazwa z MAT albo (cien, baza). Cien liczony z bryly wzgledem SWIATLO, wiec po obrocie i odbiciu nadal pada poprawnie."""
    B = _bryla(poza); c, z = math.cos(math.radians(kat)), math.sin(math.radians(kat)); R = np.array([[c, -z*lustro], [z, c*lustro]]); px = 500/384
    M = np.zeros((2, 3)); M[:, :2] = R*skala*px; M[:, 2] = np.array([x, y])+R@np.array([-90+px/2, -250+px/2])*skala; tak = (B[..., 3] > -.5).astype(np.float32)
    W = lambda a: cv2.warpAffine(a.astype(np.float32), M, (r.W, r.H), flags=cv2.INTER_LINEAR)
    m = W(gb(tak, .8)); L = np.array([*SWIATLO, .62]); L = L/np.linalg.norm(L); nz = np.sqrt(np.clip(1-B[..., 0]**2-B[..., 1]**2, 0, 1)); n = np.stack([B[..., 0], B[..., 1]], -1)@R.T
    lam = W((n[..., 0]*L[0]+n[..., 1]*L[1]+nz*L[2])*tak)/np.maximum(W(tak), .05)
    # nacięcia: skok glebokosci miedzy palcami (piesc, kciuk przed dlonia)
    g = np.where(tak > 0, B[..., 2], np.nan); sk = np.zeros_like(tak)
    for d, o in ((1, 0), (1, 1), (3, 0), (3, 1)): v = np.roll(g, d, o)-g; w = np.roll(g, -d, o)-g; sk = np.maximum(sk, np.nan_to_num(np.maximum(v, w))/d)
    # rowek miedzy sasiednimi palcami: granica numerow palcow, gdzie obie strony leza glebiej niz grzbiety
    idp = B[..., 3]; gr = np.zeros_like(tak)
    for o in (0, 1): u = np.roll(idp, 1, o); gr = np.maximum(gr, ((idp > .5) & (u > .5) & (np.abs(idp-u) > .5)).astype(np.float32))
    row = W(np.clip(gb(np.maximum(gr*2.2, np.clip(sk-2.2, 0, 3)*(np.arange(384)[None, :]*px-90 > 45)), 1.5)*1.7, 0, 1))*naciecia
    if od is not None:
        O = [tuple(p) for p in od]+[(x+c*26*skala, y+z*26*skala, wn*skala)]; p, _ = krzywa([q[:2] for q in O], False); p = gestosc(p, 8); D = dlug(np.array([q[:2] for q in O], float)); w = np.interp(np.linspace(0, 1, len(p)), D/D[-1], [q[2] for q in O])/2; N = norm(p); P = np.concatenate([p+N*w[:, None], (p-N*w[:, None])[::-1]]); mp = r.maska(P); cv2.circle(mp, (int(O[0][0]*8), int(O[0][1]*8)), int(O[0][2]*3.9), 1., -1, cv2.LINE_AA, 3)     # zaokraglony lokiec
        q = r.okno(P, 90); Y, X = np.mgrid[q]; dd = np.stack([(X-a)**2+(Y-b)**2 for a, b in p]); i = dd.argmin(0); u = np.clip(((X-p[i, 0])*N[i, 0]+(Y-p[i, 1])*N[i, 1])/w[i], -1, 1); lp = np.zeros_like(m); lp[q] = N[i, 0]*u*L[0]+N[i, 1]*u*L[1]+np.sqrt(1-u*u)*L[2]
        k = W(gb(tak*np.clip((np.arange(384)*px-90+10)/70, 0, 1)[None, :], 2)); lam = np.where((m > .5) & (mp > .5), lam*k+lp*(1-k), np.where(mp > .5, lp, lam)); m = np.maximum(m, mp)
    if ukryj is not None: m = m*(1-r.maska(krzywa(ukryj)[0]))
    m = np.clip((gb(m, 5*min(1, skala))-.5)*3+.5, 0, 1); ks = cv2.findContours((m > .5).astype(np.uint8), cv2.RETR_CCOMP, cv2.CHAIN_APPROX_NONE)
    ob = []
    for k, h in zip(ks[0], ks[1][0]):
        if cv2.contourArea(k) < 160: continue
        a = cv2.approxPolyDP(k, kanty*min(1.1, max(.7, skala)), True)[:, 0].astype(float); n_ = len(a); P = []      # lekko kanciasta kreska jak w krzywa()
        for i in range(n_): u, v = a[i-1]-a[i], a[(i+1) % n_]-a[i]; ka = math.degrees(math.acos(np.clip(u@v/(np.hypot(*u)*np.hypot(*v)+1e-6), -1, 1))); P.append((*a[i], 1) if ka < 95 else tuple(a[i]))
        ob.append((*krzywa(P, True, 1 if kanty < 9 else 0), h[3] >= 0))
    if not ob: return
    m = r.maska(*[o[0] for o in ob if not o[2]]); dz = [o[0] for o in ob if o[2]]
    if dz: m = m*(1-r.maska(*dz))
    a = np.concatenate([o[0] for o in ob]); q = r.okno(a); r.q = q; r.m = mm = m[q]; T = MAT[mat] if isinstance(mat, str) else (mat[0], mat[0], mat[1], mat[1], mat[1]); T = tuple(np.clip(hx(k)*PRZYCIEMNIENIE, 0, 1) for k in T); r.mat = T
    r._klad(mm, T[2], q); w1 = r._wl(kat, 8, 95, 3, q); r._klad(mm*np.clip((w1-.6)*3, 0, 1), T[2]+(T[3]-T[2])*.16, q, SMUGI); r._klad(mm*np.clip((-w1-.6)*3, 0, 1), T[2]+(T[1]-T[2])*.5, q, SMUGI*.6)
    ci = np.clip((cien-lam[q])*2.2+.5, 0, 1); r._klad(r._brzeg(np.maximum(ci, 0)*mm, kat, q, r=FAKTURA*.6, miek=5)*mm, T[1], q)          # jedyny ton cienia
    if naciecia: r._klad(np.clip((row[q]-.35)*3, 0, 1)*mm, INK, q, .92)
    if kontur:
        for p, K, d in ob: r.obwod(p if not d else p, K, KONTUR*WYS*kontur)

def rekaw(r, x, y, kat, w, dl=150, mat='plotno', strzepy=5, ziarno=3, lustro=1):
    """Postrzepiony mankiet: (x, y) = srodek wylotu, kat = kierunek reki, w = szerokosc wylotu, dl = ile rekawa w strone lokcia. Rysuj PO dloni."""
    g = np.random.default_rng(ziarno); c, z = math.cos(math.radians(kat)), math.sin(math.radians(kat)); f = lambda u, v, s=0: (x+u*c-v*z*lustro, y+u*z+v*c*lustro, s); P = [f(-dl, -w*.30, 1), f(-dl*.5, -w*.44)]
    for i in range(strzepy): v = -w*.62+w*1.24*(i+.5)/strzepy; P += [f(g.uniform(22, 62)*(1.5 if i in (1, strzepy-1) else 1), v-w*.03, 1), f(g.uniform(-34, -14), v+w*.62/strzepy, 1 if i < strzepy-1 else 0)]
    r.ksztalt(P+[f(-dl*.5, w*.44), f(-dl, w*.32, 1)], mat, ang=kat, sila=.9); r.falda([f(-dl*.7, -w*.05), f(-dl*.3, w*.04), f(8, w*.10)], w*.13)
# ---- SLOWNIK: 6 typow ----
def dlon_rekaw(r, x, y, kat=90, skala=1., mat='cialo', lustro=1, poza='zwisa', od=None, rekaw_mat=None, **k):
    """a) zwarta dlon: trzy kliny + kciuk tej samej barwy co reka. poza: 'zwisa' | 'siega' | 'wznosi' (kat -90 = w gore). rekaw_mat='plotno' dorysuje mankiet na nadgarstku."""
    reka(r, poza, x, y, kat, skala, mat, lustro, od, **k)
    if rekaw_mat: rekaw(r, x-math.cos(math.radians(kat))*14*skala, y-math.sin(math.radians(kat))*14*skala, kat, 150*skala, 150*skala, rekaw_mat, lustro=lustro)
def piesc(r, x, y, kat=0, skala=1., mat='cialo', lustro=1, od=None, **k):
    """b) chwyt: jedna bryla z trzema nacieciami. Trzymany drazek narysuj PRZED piescia, przez punkt uchwyt_piesci(...), prostopadle do kat."""
    reka(r, 'piesc', x, y, kat, skala, mat, lustro, od, **k)
def uchwyt_piesci(x, y, kat=0, skala=1., lustro=1): c, z = math.cos(math.radians(kat)), math.sin(math.radians(kat)); return (x+c*118*skala, y+z*118*skala)
def rekawica(r, x, y, kat=90, skala=1., mat='metal', lustro=1, zacisk=False, od=None, mankiet=True, **k):
    """c) ciezka rekawica: dwa tepe palce-bloki i kciuk, szeroki kanciasty mankiet z jednym kolcem. zacisk=True = piesc na wajsze / kole."""
    reka(r, 'piesc_metal' if zacisk else 'lapa_metal', x, y, kat, skala, mat, lustro, od, wn=130, kanty=14, **k)
    if not zacisk: c, z = math.cos(math.radians(kat)), math.sin(math.radians(kat)); r.ksztalt([(x+(u*c-v*z*lustro)*skala, y+(u*z+v*c*lustro)*skala, 1) for u, v in ((0, -72), (96, -92), (158, -40), (150, 44), (84, 88), (0, 72))], mat, ang=kat+90, tony=1, kontur=.8)     # plyta na grzbiecie
    if mankiet:
        c, z = math.cos(math.radians(kat)), math.sin(math.radians(kat)); f = lambda u, v, s=0: (x+(u*c-v*z*lustro)*skala, y+(u*z+v*c*lustro)*skala, s)
        r.ksztalt([f(-150, -74, 1), f(-30, -112, 1), f(22, -106, 1), f(34, 0), f(22, 104, 1), f(-34, 112, 1), f(-70, 100), f(-104, 176, 1), f(-122, 90), f(-150, 74, 1)], mat, ang=kat+90, tony=1)
def dlon_dym(r, x, y, kat=90, skala=1., mat='dym', lustro=1, poza='siega', ogon=(), ziarno=4, gestosc_=1.):
    """d) dlon z dymu: lite sa tylko palce, od nadgarstka reka rozpada sie w koliste dymki. ZWRACA liste kol do dymki([...]) - poloz je POD ta warstwa.
    ogon = [(x, y), ...] punkty, przez ktore ciagnie sie dym od nadgarstka do ciala."""
    c, z = math.cos(math.radians(kat)), math.sin(math.radians(kat)); f = lambda u, v: (x+(u*c-v*z*lustro)*skala, y+(u*z+v*c*lustro)*skala); w = np.zeros((r.H, r.W), np.float32); s = Rysunek(r.W, r.H, ziarno); reka(s, poza, x, y, kat, skala, mat, lustro)
    for u, v, R, a in ((36, 6, 66, .35), (52, -52, 30, .35), (56, 52, 30, .35), (20, 0, 62, .65), (-60, 0, 84, 1.), (-4, -34, 42, 1.), (0, 32, 46, 1.)): cv2.circle(w, tuple(int(t*8) for t in f(u, v)), int(R*skala*8), a, -1, cv2.LINE_AA, 3)     # reka znika stopniami, kolami
    L = s.im*(1-w[..., None]); r.im[:] = L+r.im*(1-L[..., 3:]); K = [(*f(34, 0), 62*skala, 1), (*f(10, -34), 58*skala, 1), (*f(6, 36), 60*skala, 1), (*f(-40, 0), 66*skala, 1), (*f(44, 74), 24*skala, 3), (*f(24, -88), 28*skala, 3)]
    return K+slad([f(-20, 0)]+list(ogon or [f(-180, 0), f(-330, 20)]), 76*skala, 40*skala, int(16*gestosc_), .45, (1, 3), ziarno)
def wypustka(r, x, y, kat=90, skala=1., mat='szlam', lustro=1, poza='macka', od=None, **k):
    """e) wypustka szlamu, bez palcow. poza: 'macka' (zwinieta, ze sciekami) | 'macka_w_gore' (hak, kat -90) | 'rozwidlona' (dwa tepe, zawiniete konce)."""
    reka(r, poza, x, y, kat, skala, mat, lustro, od, wn=90, naciecia=0, **k)
def lapa(r, x, y, kat=90, skala=1., mat='cialo', lustro=1, od=None, **k):
    """f) stopa / lapa: trzy szerokie kliny, tylko sylwetka."""
    reka(r, 'lapa', x, y, kat, skala, mat, lustro, od, wn=106, **k)
def stopa_blok(r, x, y, skala=1., mat='metal', lustro=1):
    """g) zelazna stopa: jedna plama, trzy tepe bloki zamiast palcow, jeden ton cienia, bez pazurow. (x, y) = gora stopy (kostka), podeszwa ok. y+212*skala; lustro=-1 odwraca skos."""
    f = lambda u, v, s=0: (x+u*skala*lustro, y+v*skala, s)
    r.ksztalt([f(-30, 0, 1), f(-146, 40, 1), f(-208, 112, 1), f(-262, 178, 1), f(-236, 206, 1), f(-140, 202, 1), f(-104, 104, 1), f(-74, 168, 1), f(-70, 210, 1), f(48, 212, 1), f(66, 170, 1), f(92, 100, 1), f(146, 200, 1), f(238, 200, 1), f(258, 172, 1), f(196, 100, 1), f(134, 34, 1)], mat, ang=80, tony=1, kant=1)
    for u, a in ((-104, 26), (92, -24)): r.kreska([f(u, 108), f(u+a*.5, 82), f(u+a, 46)], 1.1)
def stopa_lapa(r, x, y, skala=1., mat='skora', lustro=1):
    """h) cielista stopa: jedna plama, trzy zwezajace sie kliny w barwie ciala i ostra pieta, jeden ton cienia, bez pazurow. (x, y) = kostka, podeszwa ok. y+225*skala; lustro=1 palce w prawo."""
    f = lambda u, v, s=0: (x+u*skala*lustro, y+v*skala, s)
    r.ksztalt([f(-88, -20, 1), f(-20, -66), f(70, -42, 1), f(150, 34), f(232, 96), f(292, 206, 1), f(196, 172), f(122, 122, 1), f(138, 178), f(116, 240, 1), f(52, 190), f(16, 126, 1), f(-22, 176), f(-98, 222, 1), f(-104, 150), f(-92, 98, 1), f(-140, 104), f(-196, 142, 1), f(-160, 56)], mat, ang=80, tony=1, kant=1)
    for a, b in (((122, 122), (84, 58)), ((16, 126), (2, 62))): r.kreska([f(*a), f((a[0]+b[0])/2+6, (a[1]+b[1])/2), f(*b)], 1.1)
