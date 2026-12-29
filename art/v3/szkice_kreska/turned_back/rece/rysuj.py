"""Odwrocony (turned_back) wg wzorca Dozorcy. python3 rysuj.py [nazwa] -> figura.png. Stoi TYLEM: twarzy nie widac nigdy."""
import os, sys; D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, '/tmp/claude-0/s/944135267093/scratchpad/p57_szkice')
from kreska import *
AK, S, L = 'obrecz', 'zaloba', 'lachman'
CIEMNA = ('#171b24', '#29313c')     # (cien, baza) rak: jedna plama, jeden ton cienia

def strzepy(r, W, mat=S):
    for p, w in W: r.jezyk(p, [w*.4, w, w*.62, 0], mat)

def obrecz(r):
    "czerwona obrecz za glowa, peknieta w dwoch miejscach"
    luk(r, 1010, 500, 395, 62, -132, 62, AK, ((-66, 74), (-24, 74), (12, 60))); luk(r, 992, 512, 392, 62, 128, 218, AK, ((172, 78), (204, 54)))

def ramie_tyl(r):
    "krotsze ramie, dlon odstawiona od szaty"
    strzepy(r, [([(620, 980), (560, 1150), (590, 1290), (540, 1430)], 150)])
    dlon_rekaw(r, 366, 1258, 98, 1.0, CIEMNA, od=[(570, 1000, 150), (470, 1130, 112)], wn=84)     # przedramie i dlon = jedna plama
    rekaw(r, 446, 1160, 122, 150, 170, S, ziarno=5)
    r.ksztalt([(800, 740), (640, 790), (520, 920), (400, 1120, 1), (490, 1090), (455, 1270, 1), (560, 1150), (590, 1330, 1), (680, 1130), (800, 1080)], S, ang=62); r.falda([(660, 840), (560, 960), (490, 1080)], 42, 0)

def ramie_przod(r):
    "dlugie ramie - dlon przy posadzce"
    r.szpon((1640, 1180), (1740, 1160), (1810, 1060), 74, 'cialo')
    dlon_rekaw(r, 1662, 1455, 95, 1.06, CIEMNA, lustro=-1, od=[(1490, 940, 165), (1640, 1200, 124)], wn=86)     # jw.
    rekaw(r, 1652, 1290, 88, 168, 100, S, ziarno=8, lustro=-1)

def szata(r):
    "garb i ciezkie barki, zwezenie, dol porwany w dlugie nierowne ostrza ciagniete w lewo"
    strzepy(r, [([(760, 1260), (640, 1480), (500, 1680), (200, 1890)], 270), ([(1330, 1260), (1400, 1480), (1440, 1660), (1400, 1840)], 200)])
    r.ksztalt([(1080, 580), (880, 580), (690, 650), (550, 800), (500, 1010), (610, 1190), (730, 1350), (680, 1540), (560, 1720), (420, 1880, 1), (620, 1800), (740, 1690), (690, 1945, 1), (840, 1790), (900, 1650), (910, 1860, 1), (990, 1780), (1050, 1640), (1130, 1960, 1), (1210, 1780), (1240, 1640), (1330, 1870, 1), (1350, 1680), (1310, 1520), (1330, 1350), (1430, 1180), (1530, 1000), (1510, 800), (1400, 670), (1250, 600)], S, ang=82, sila=.5)
    r.ton([(640, 1950, 1), (720, 1560), (790, 1300, 1), (830, 1530), (900, 1420, 1), (960, 1600), (1030, 1380, 1), (1100, 1580), (1190, 1330, 1), (1230, 1560), (1310, 1440, 1), (1360, 1950, 1)], 0, 84, .72)
    for p, w in (([(690, 860), (720, 1060), (770, 1240)], 50), ([(800, 1180), (780, 1450), (600, 1780)], 74), ([(1220, 1230), (1200, 1500), (1290, 1780)], 60)): r.falda(p, w, 0)

def lachmany(r):
    "podarta narzuta na barkach: dlugi pas w lewo i ciezki plat na prawym ramieniu"
    strzepy(r, [([(900, 760), (830, 1000), (760, 1240), (720, 1480)], 190), ([(1230, 880), (1260, 1080), (1210, 1260), (1240, 1450)], 160)], L)
    r.ksztalt([(1120, 640), (1290, 640), (1440, 720), (1550, 860), (1610, 1040), (1670, 1230, 1), (1560, 1160), (1545, 1340, 1), (1460, 1170), (1390, 1290, 1), (1360, 1110), (1290, 1010), (1220, 1130, 1), (1180, 960), (1120, 880), (1080, 740)], L, ang=58, sila=.8)
    r.falda([(1330, 720), (1440, 880), (1530, 1110)], 46, 0); r.falda([(1230, 740), (1330, 900), (1400, 1140)], 40, 0)

def rana(r):
    "rozdarcie wzdluz kregoslupa sciagniete zelaznymi klamrami"
    X = lambda *P: [(*p[:2], *p[2:]) for p in P]
    r.ksztalt(X((965, 640, 1), (1050, 760), (1100, 900, 1), (1075, 1050), (1085, 1180), (1020, 1400, 1), (985, 1200), (950, 1060), (925, 900, 1), (930, 760)), 'pustka', kontur=1.3)
    warstwy(r, X((985, 720, 1), (1030, 800), (1058, 900, 1), (1038, 1040), (1044, 1160), (1018, 1310, 1), (1008, 1170), (985, 1050), (968, 910, 1), (975, 800)), AK, (0, 14, 33))
    for x, y, s, k in ((1008, 850, 1., 8), (1012, 985, .95, -10), (1022, 1115, .8, 7)):
        f = obrot(x, y, k, s); r.ksztalt([f(-128, 34, 1), f(-118, -26, 1), f(0, -24), f(118, -26, 1), f(128, 36, 1), f(92, 14), f(0, 14), f(-92, 14)], 'metal', ang=k, kontur=.85, sila=1.1) if y != 985 else [r.szpon(f(-140*z, 10)[:2], f(-70*z, -14)[:2], f(-14*z, 40)[:2], 58, 'metal') for z in (1, -1)]      # srodkowa klamra pekla

def kolnierz(r):
    "postrzepiony kolnierz wokol karku"
    r.ksztalt([(1010, 560, 1), (1080, 600), (1180, 610), (1290, 640), (1370, 700, 1), (1330, 790, 1), (1240, 740), (1190, 860, 1), (1110, 740), (1040, 800, 1), (980, 690), (900, 720, 1), (930, 620)], S, ang=30); r.falda([(1050, 630), (1100, 670), (1185, 800)], 30, 0)

def glowa(r):
    "kark i glowa od tylu, wygiete do przodu; zelazny dysk wyszczerbiony jak pila, z krawedzi zwisa podarta zaslona"
    f = obrot(1262, 458, 38, .95)
    r.jezyk([f(150, 20)[:2], (1420, 660), (1400, 760), (1450, 880)], [70, 90, 56, 0], S); r.jezyk([f(80, 20)[:2], (1330, 640), (1350, 720), (1320, 820)], [70, 84, 50, 0], S)
    r.ksztalt([(1000, 690, 1), (1050, 580), (1120, 480), (1150, 370), (1330, 520), (1350, 610), (1320, 730, 1), (1240, 690), (1180, 790, 1), (1110, 710)], S, ang=125, sila=1.1); r.falda([(1180, 440), (1130, 550), (1085, 680)], 44, 0); r.falda([(1260, 500), (1220, 600), (1190, 740)], 40, 0)
    r.ksztalt([f(-262, 2, 1), f(-190, -34), f(-110, -46), f(-84, -8, 1), f(-46, -54, 1), f(60, -50), f(150, -40, 1), f(166, -8, 1), f(196, -30, 1), f(270, 14, 1), f(200, 40), f(80, 58), f(-60, 54), f(-190, 32)], 'metal', ang=38, sila=1.2)
    r.kreska([f(-225, 12), f(-70, 32), f(90, 36), f(235, 20)], 1.3, .2); r.blik([f(-215, -10), f(-160, -26), f(-120, -32)], 11, 3)
    r.szpon(f(-150, -28)[:2], f(-168, -80)[:2], f(-132, -134)[:2], 44, 'metal')

def otwor(r, x, y, k, s=1.):
    "czarna rana z waskim czerwonym brzegiem"
    f = obrot(x, y, k, s); P = [f(-128, 6, 1), f(-60, -46), f(10, -58, 1), f(66, -40), f(132, -4, 1), f(60, 44), f(6, 74, 1), f(-64, 44)]
    r.ksztalt(P, 'pustka', kontur=1.1); c = np.array([x, y]); warstwy(r, [(*(c+(np.array(p[:2])-c)*.84), *p[2:]) for p in P], AK, (0, 7, 90)); plama(r, [(*(c+(np.array(p[:2])-c)*(.62 if len(p) > 2 else .70)), *p[2:]) for p in P], '#07070c', kant=1)
def glebia(r, x, y, k, s=1.):
    "nasada kolca ginie w czerni rany; k = kierunek kolca - 90"
    f = obrot(x, y, k, s); plama(r, [f(-62, -6, 1), f(-40, -34, 1), f(-20, -8), f(2, -44, 1), f(22, -10), f(44, -30, 1), f(64, -2, 1), f(44, 30), f(4, 50, 1), f(-42, 30)], '#07070c', kant=1)

def figura():
    r = Rysunek(2000, 1990, ziarno=11); obrecz(r); kolec(r, (1330, 800), (1690, 560), 104); ramie_tyl(r); ramie_przod(r); szata(r); lachmany(r); kolnierz(r)
    r.odblask(1010, 790, 420, .34, AK); rana(r); glowa(r); r.odblask(1190, 560, 190, .28, AK)
    for (x, y), b, w, s in (((715, 950), (300, 690), 112, 1.), ((825, 755), (440, 300), 128, 1.05), ((960, 655), (872, 14), 140, 1.12)):
        k = math.degrees(math.atan2(b[1]-y, b[0]-x))+90; otwor(r, x, y, k, s); d = np.array([b[0]-x, b[1]-y])/math.hypot(b[0]-x, b[1]-y); kolec(r, (x-d[0]*10, y-d[1]*10), b, w); glebia(r, x, y, k, s)
    r.im = np.pad(r.im, ((40, 20), (20, 20), (0, 0))); r.H, r.W = r.im.shape[:2]; return r.gotowe()      # margines na kontur ostrza

XL = 93     # lewy brzeg pierwotnej postaci na plotnie (kadr)
if __name__ == '__main__':
    f = D+'/'+(sys.argv[1] if len(sys.argv) > 1 else 'figura')+'.png'; r = figura(); a = r[..., 3]; y = np.where(a.max(1) > .03)[0]; x0, H = XL-20, y.max()-y.min()+40
    n = Image.fromarray(np.uint8(np.clip(np.dstack([r[..., :3]/np.maximum(r[..., 3:], 1e-4), a]), 0, 1)*255+.5)); im = n.crop((x0, y.min()-20, x0+round(H*1661/1800), y.max()+20)); x = np.where(a.max(0) > .03)[0]; print('postac', x.min(), x.max(), 'kadr', x0, x0+im.width, H)
    Image.fromarray(np.uint8(skala(im, 1800)*255+.5)).resize((1661, 1800)).save(f)     # kadr identyczny jak p57_szkice/turned_back/figura.png
