"""Komornik z dzwonami (bell_bailiff) wg wzorca Dozorcy. python3 rysuj.py [nazwa] -> figura.png"""
import os, sys; D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D+'/..')
from kreska import *
AK = 'jad'; S = 'fiolet'

class Uklad:
    "rysuje na r z przeksztalconymi punktami (np. zwezenie tulowia); grubosc kreski zostaje ta sama"
    def __init__(s, r, f): s.r, s.f = r, f
    def __getattr__(s, n):
        g = lambda a: [g(p) for p in a] if isinstance(a, list) else ((*s.f(a[0], a[1]), *a[2:]) if isinstance(a, tuple) else a); m = getattr(s.r, n); return lambda *a, **k: m(*[g(p) for p in a], **k)
def _przez(fn):
    def w(r, *a, **k):
        if not isinstance(r, Uklad): return fn(r, *a, **k)
        g = lambda p: [g(q) for q in p] if isinstance(p, list) else ((*r.f(p[0], p[1]), *p[2:]) if isinstance(p, tuple) else p); return fn(r.r, *[g(p) for p in a], **k)
    return w
plama, rog, oko = map(_przez, (plama, rog, oko))
def obrot(x0, y0, kat, k):
    c, z = math.cos(math.radians(kat))*k, math.sin(math.radians(kat))*k; return lambda x, y: (x0+(x-x0)*c-(y-y0)*z, y0+(x-x0)*z+(y-y0)*c)
WYDL = lambda y: y+max(0, y-1250)*.26                      # dol szaty wydluzony: postac wysoka i chuda
TULOW = lambda x, y: (1040+(x-1040)*.84, WYDL(y)); PAS = lambda x, y: (1045+(x-1045)*.92, WYDL(y) if y > 1400 else y); GLOWA = obrot(1047, 860, 7, .88)

def belka(r, a, b, w, konce=(1, 1), mat='metal'):
    "ciezka belka ramy, konce scinane ukosnie"
    a, b = np.array(a, float), np.array(b, float); d = b-a; L = np.hypot(*d); d /= L; n = np.array([-d[1], d[0]])*w/2; q = lambda p, t, s: (*(p+d*t+n*s), 1)
    r.ksztalt([q(a, -w*.30*konce[0], -1), q(b, w*.45*konce[1], -1), q(b, 0, 1), q(a, 0, 1)], mat, ang=math.degrees(math.atan2(d[1], d[0])), sila=1.1)

def dzwonnica(r):
    "przechylona rama na plecach: dwa slupy, poprzeczka z cierniami, wielki dzwon nad glowa"
    for a, b, c in (((1370, 640), (1475, 620), (1530, 520)),): r.szpon(a, b, c, 74, 'metal')
    r.szpon((1370, 420), (1480, 385), (1545, 265), 78, 'metal')
    belka(r, (575, 190), (640, 1010), 92, (0, 0)); belka(r, (1330, 120), (1370, 1010), 92, (0, 0))
    r.kreska([(590, 330), (625, 420), (600, 500), (628, 590)], 1.2); r.kreska([(1345, 300), (1368, 380), (1340, 450)], 1.2)
    for x, h, k in ((660, 112, -34), (890, 70, 8), (1235, 62, 34)):
        y = 168-(x-560)*.093; r.ksztalt([(x-44, y+10, 1), (x-20+k*.3, y-h*.5), (x+k, y-h, 1), (x+26+k*.3, y-h*.45), (x+44, y+4, 1)], 'metal', ang=90)
    belka(r, (500, 205), (1430, 118), 104); r.nit(604, 196, 14); r.nit(1346, 128, 14)
    r.kreska([(760, 140), (790, 185), (770, 218)], 1.2)
    dzwon(r, 1015, 200, 272, 240, 5, AK, serce=1.); r.kreska([(985, 265), (968, 312), (990, 345), (974, 385)], 1.2)

def ramie_tyl(r):
    "ramie uniesione: szponiasta dlon w gorze, rekaw w strzepach"
    r.jezyk([(560, 900), (520, 1120), (560, 1300), (500, 1500)], [180, 140, 80, 0], S); r.jezyk([(690, 900), (650, 1150), (690, 1330), (640, 1580)], [220, 170, 100, 0], S)
    r.czlon((450, 930), (375, 600), 150, 112); r.falda([(420, 880), (390, 760), (372, 680)], 26)
    r.palec([(292, 530), (228, 430), (222, 320), (270, 235), (350, 250)], 56)
    r.palec([(316, 490), (285, 360), (312, 245), (385, 170), (462, 222)], 64)
    r.palec([(352, 480), (358, 350), (408, 250), (490, 215), (530, 300)], 66)
    r.palec([(392, 485), (425, 385), (478, 312), (548, 318), (556, 410)], 60)
    r.palec([(400, 570), (478, 575), (538, 535), (566, 480), (530, 425)], 54)
    r.ksztalt([(290, 520, 1), (320, 455), (395, 450), (440, 510), (425, 600, 1), (360, 630), (305, 590)], 'cialo', kant=1)
    r.ksztalt([(800, 760), (640, 790), (500, 850), (425, 800, 1), (375, 900), (395, 1040), (380, 1230, 1), (450, 1090), (475, 1330, 1), (545, 1090), (600, 1200, 1), (660, 1060), (800, 1000)], S, ang=70)
    r.falda([(700, 800), (580, 880), (480, 1000), (470, 1180)], 44, 0); r.falda([(760, 860), (650, 950), (600, 1090)], 34, 0)

def ramie_przod(r):
    "dlugie, opuszczone ramie: szpony tuz nad posadzka"
    r.jezyk([(1400, 950), (1440, 1150), (1390, 1320), (1430, 1520)], [220, 160, 90, 0], S)
    r.palec([(1520, 1440), (1450, 1520), (1420, 1600), (1430, 1690), (1360, 1790)], 60)
    r.czlon((1480, 1090), (1570, 1370), 150, 112); r.falda([(1490, 1150), (1530, 1250), (1550, 1330)], 26)
    r.palec([(1565, 1460), (1555, 1570), (1565, 1670), (1555, 1770), (1480, 1880)], 68)
    r.palec([(1605, 1450), (1640, 1550), (1665, 1640), (1690, 1740), (1650, 1860)], 68)
    r.palec([(1630, 1410), (1690, 1480), (1720, 1560), (1750, 1640), (1735, 1750)], 56)
    r.ksztalt([(1500, 1385, 1), (1560, 1335), (1640, 1355), (1665, 1440), (1605, 1500), (1530, 1480)], 'cialo', kant=1)
    r.ksztalt([(1200, 730), (1340, 720), (1460, 800), (1540, 940), (1640, 1150, 1), (1560, 1110), (1575, 1290, 1), (1490, 1150), (1450, 1260, 1), (1400, 1110), (1320, 1020), (1210, 960)], S, ang=60)
    r.falda([(1340, 780), (1420, 900), (1490, 1080)], 44, 0); r.falda([(1260, 830), (1340, 940), (1430, 1130)], 34, 0)

def szata(r):
    "waska, wysoka: ciezkie barki, talia, dol w dlugich ostrych strzepach ciagnietych w lewo"
    r.jezyk([(900, 1180), (850, 1400), (740, 1600), (640, 1760), (470, 1850)], [120, 250, 230, 140, 0], S); r.jezyk([(1160, 1180), (1210, 1430), (1290, 1620), (1330, 1740), (1420, 1870)], [120, 230, 200, 110, 0], S)
    r.ksztalt([(760, 760), (1000, 700), (1290, 750), (1330, 920), (1240, 1120), (1215, 1290), (1260, 1500), (1310, 1700), (1290, 1890, 1), (1215, 1770), (1170, 1900, 1), (1090, 1780), (1030, 1915, 1), (950, 1770), (850, 1905, 1), (820, 1770), (690, 1880, 1), (740, 1680), (830, 1460), (860, 1270), (830, 1110), (730, 940)], S, ang=82, sila=.8)
    for p, w, t in ((((840, 960), (905, 1180), (880, 1440), (780, 1800)), 60, 0), (((900, 1280), (930, 1480), (900, 1800)), 40, 0), (((1225, 980), (1165, 1200), (1200, 1480), (1240, 1800)), 56, 0)): r.falda(list(p), w, t)
    r.blik([(845, 1300), (820, 1470), (745, 1690)], 14, 3)

def przod(r, r0):
    "rozciecie szaty, pas ciemnej czerwieni, lancuch z dwoma dzwonami"
    r.ksztalt([(950, 850, 1), (1140, 850, 1), (1130, 1100), (1105, 1360), (1120, 1620, 1), (1060, 1700), (1000, 1600, 1), (985, 1350), (950, 1100)], 'pustka', kontur=.8)
    r.ksztalt([(985, 1330, 1), (1110, 1330, 1), (1118, 1520), (1105, 1660, 1), (1070, 1610), (1035, 1770, 1), (1010, 1620), (975, 1680, 1), (990, 1500)], 'krew', ang=88); r.falda([(1060, 1370), (1050, 1480), (1062, 1590)], 24, 0)
    ogniwo(r0, 1045, 905, 62, 100); dzwon(r0, 1045, 935, 226, 205, -4, serce=.8); ogniwo(r0, 1058, 1185, 56, 80); dzwon(r0, 1062, 1210, 190, 172, 5, serce=.9)

def barki(r):
    "peleryna w ostrych klapach"
    r.ksztalt([(1000, 640), (1180, 650), (1330, 690), (1450, 800, 1), (1345, 800), (1365, 960, 1), (1240, 860), (1190, 990, 1), (1130, 880), (1040, 960, 1), (960, 870), (880, 1010, 1), (840, 870), (720, 980, 1), (725, 860), (600, 900, 1), (700, 740), (850, 660)], S, ang=35)
    r.falda([(880, 730), (790, 790), (738, 920)], 40, 0); r.falda([(930, 780), (890, 860), (882, 970)], 30, 0); r.falda([(1170, 740), (1270, 790), (1345, 920)], 42, 0)

def glowa(r):
    "rogata czaszka, nisko miedzy barkami; twarz rozswietla pekniecie"
    rog(r, [(950, 640), (810, 660), (745, 560), (800, 430), (770, 330)], 108); rog(r, [(1130, 635), (1275, 640), (1310, 520), (1210, 400), (1215, 265)], 116)
    r.ksztalt([(925, 590, 1), (985, 545), (1090, 540), (1155, 580, 1), (1172, 680), (1130, 770, 1), (1112, 860), (1085, 965, 1), (1048, 940), (1005, 960, 1), (985, 860), (940, 770, 1), (905, 690)], 'kosc', ang=75, sila=1.1)
    r.ksztalt([(925, 668, 1), (985, 690), (1030, 750, 1), (985, 775), (945, 745, 1)], 'pustka', kontur=.7, kant=1); r.ksztalt([(1160, 655, 1), (1110, 680), (1062, 745, 1), (1105, 768), (1140, 735, 1)], 'pustka', kontur=.7, kant=1)

def twarz(r):
    A = AKCENT[AK]; X = 1047
    for k, c in ((1., 2), (.62, 3), (.28, 4)): plama(r, [(X-38*k-4, 760-205*k, 1), (X-6, 760-118*k), (X+44*k, 760-170*k, 1), (X+20*k, 760-70*k), (X+34*k, 765, 1), (X+13*k, 800), (X+30*k, 850+10*k, 1), (X+10, 840+95*k, 1), (X-3, 850+30*k), (X-20*k, 838+82*k, 1), (X-32*k, 845, 1), (X-10*k, 790), (X-24*k, 745, 1), (X-14*k, 760-60*k)], A[c], kant=1)
    oko(r, (932, 685), (1022, 750), 17, AK); oko(r, (1154, 672), (1070, 744), 17, AK)

def figura():
    r = Rysunek(2000, 2180, ziarno=5); U = lambda f: Uklad(r, f); dzwonnica(r); r.odblask(985, 480, 300, .16, AK); ramie_tyl(U(lambda x, y: (x+40, y))); ramie_przod(U(lambda x, y: (x-85, y+60)))
    szata(U(TULOW)); przod(U(PAS), r); barki(U(lambda x, y: (1040+(x-1040)*.86, y))); r.odblask(1040, 860, 260, .24, AK); g = U(GLOWA); glowa(g); r.odblask(1047, 780, 170, .22, AK); twarz(g); return r.gotowe()

if __name__ == '__main__':
    f = D+'/'+(sys.argv[1] if len(sys.argv) > 1 else 'figura')+'.png'; im = zapisz(f, figura())      # plotno 2180 px, zapis w 1800 px: w sali (398 px) kontur ma wtedy 2,9 px - tyle co u Dozorcy
    Image.fromarray(np.uint8(skala(im, 1800)*255+.5)).save(f)
