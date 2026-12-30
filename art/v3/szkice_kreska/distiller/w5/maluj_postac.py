import os, sys; D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D+'/../narzedzia'); sys.dont_write_bytecode = True
from maluj import *
ZIEL = ['#12331f', '#2f8f4c', '#7df08a', '#e4ffd8']                                      # ta sama zielen co u Dozorcy (kolba z ilustracji autora)
SW = [(118, 800, 560, 620, .85), (118, 1330, 480, 400, .75), (95, 600, 520, 440, .55)]
PL = {8: ['#10291a']*4, 9: ['#46ad5b']*4}                                                # plyn i tafla: podklad, tony kladzie korekta
FX, FY, FZ, RX, RY, RZ, PO = 95, 850, 170, 292, 338, 235, 955                                # jak F w bryly.js
def korekta(o, X, Y, ID, Z, S):
    i = np.round(ID); T = [hx(c) for c in ('#0d2417', '#17462a', '#27743f', '#46ad5b', '#7df08a')]; nz = szum(X+4000, Y+4000, 26, 95, 31)
    ys = Y-np.where(ID > 0, Z, 0)*.1; u = (X-FX)/RX; pus = np.isin(i, (0, 4, 5, 6))
    # wnetrze kaptura jednolicie czarne
    o[i == 5] = CZERN
    linie = np.abs(o-CZERN).sum(2) < .02
    # plyn: twarde tony, najjasniej przy dnie strugi; brzeg szkla ciemny
    p = i == 808; rr = np.hypot(u, (Y-FY)/RY); w = 1.02-np.hypot((X-118)/330, (Y-640)/330)-.35*sm(.72, 1.0, rr)+.10*nz; c = np.zeros_like(o)+T[0]
    for a, b in zip((.12, .40, .69, .93), T[1:]): e = sm(a-.012, a+.012, w)[..., None]; c = c*(1-e)+b*e
    o = np.where((p&~linie)[..., None], c, o); o = np.where((i == 909)[..., None], T[3], o)
    # puste szklo nad plynem: ciemny ton, jasniejszy przy tafli; blik z lewej-gory liczony z normalnej kuli
    g = i == 507; e = sm(-.012, .012, (PO+70-Y)/200+.05*nz)[..., None]*.8; o = np.where((g&~linie)[..., None], (T[0]*.8)*(1-e)+T[1]*e, o)
    nx, ny = u, (Y-FZ*.1-FY)/RY; kat = np.arctan2(ny, nx); pr = np.hypot(nx, ny); bl = sm(.0, .02, .055*np.clip(1-((kat-2.28)/.40)**2, 0, 1)-np.abs(pr-.80))
    o = np.where(np.isin(i, (507, 808, 909))[..., None], o*(1-bl[..., None]*.9)+hx('#cfeccb')*bl[..., None]*.9, o); return o
I = maluj(D, sys.argv[1] if len(sys.argv) > 1 else D+'/figura.png', swiatla=SW, akcent=ZIEL, rampy=PL, korekta=korekta); print(I.size)
