"""Mlodszy audytor (mini) wg wzorca Dozorcy. python3 rysuj.py [nazwa] -> figura.png. Krepy osilek: kosciana maska z rogami, czerwona przepaska z pieczecia, male skrzydla."""
import os, sys; D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, '/tmp/claude-0/s/944135267093/scratchpad/p57_szkice')
from kreska import *
AK, S, B, K = 'pieczec', 'skora', 'kosc_cz', 'kosc'
KADR = (9, 25, 2204, 2033)

def tyl(r):
    "ogon-bicz i dwa male skrzydla: lewe zlozone w dol, prawe ledwie wystaje zza barku; haczyki w kolorze kosci skrzydla"
    jasny = MAT['szpon']; MAT['szpon'] = MAT[B]
    r.jezyk([(860, 1330), (640, 1500), (560, 1700), (330, 1790), (130, 1700)], [120, 90, 62, 44, 26], B, 0)
    r.ksztalt([(185, 1742, 1), (110, 1722), (85, 1610, 1), (52, 1700), (50, 1795, 1), (115, 1790)], B, ang=60)
    skrzydlo(r, (1440, 660), (1590, 520), (1700, 370), [((1840, 490), (1930, 800)), ((1760, 560), (1775, 760))], (1560, 800), 48, pazur=(24, -44, 78, -76))
    skrzydlo(r, (770, 660), (600, 460), (505, 190), [((250, 480), (110, 1130)), ((350, 560), (315, 1080)), ((470, 580), (520, 940))], (700, 900), 62, pazur=(-10, -70, 60, -130))
    MAT['szpon'] = jasny

def ramie_przod(r):
    "krotsze ramie, zgiete i wyciagniete do przodu; przedramie i dlon = jedna plama"
    konczyna(r, (1510, 770), (1665, 1080), 250, 280, 190, S, -1); r.falda([(1530, 870), (1590, 960), (1630, 1060)], 40, 0)
    r.szpon((1640, 1110), (1610, 1210), (1660, 1310), 84, S)
    dlon_rekaw(r, 1880, 1235, 62, 1.16, S, lustro=1, od=[(1665, 1070, 215), (1755, 1128, 262)], wn=118)

def stopa(r, x, y, k, z):
    "jedna plama: trzy kliny i pieta, bez pazurow"
    stopa_lapa(r, x, y-100*k, k, S, z)

def noga(r, bx, kx, sx, z, sy=1840, sk=1.1):
    "krotka, gruba noga: udo, kolano, lydka, stopa z trzema pazurami"
    konczyna(r, (bx, 1290), (kx, 1560), 300, 350, 230, S, -z); r.falda([(bx-z*30, 1360), (kx-z*70, 1460), (kx-z*60, 1550)], 40, 0)
    konczyna(r, (kx, 1550), (sx, sy-90), 220, 250, 150, S, -z, .32)
    r.ksztalt([(kx-105, 1560), (kx-10, 1490, 1), (kx+100, 1545), (kx+70, 1625, 1), (kx-60, 1635, 1)], S, ang=30, kontur=.85)
    stopa(r, sx+z*10, sy, sk, z)

def tors(r):
    "garb i kark wyzej niz glowa, klatka jak kowadlo, waski pas"
    r.ksztalt([(640, 560), (820, 430), (1050, 390), (1330, 450), (1540, 580), (1620, 760, 1), (1530, 900), (1420, 1080), (1370, 1250), (1330, 1380, 1), (870, 1380, 1), (830, 1220), (720, 1040), (600, 880), (560, 720)], S, ang=75, sila=.75)
    r.ksztalt([(690, 720, 1), (880, 640), (1090, 720), (1110, 880), (1050, 1000, 1), (900, 1010), (770, 930)], S, ang=20, kontur=.75, sila=1.2)
    r.ksztalt([(1120, 740), (1330, 660), (1500, 730, 1), (1450, 900), (1330, 990), (1180, 1000, 1), (1110, 890)], S, ang=-20, kontur=.75, sila=1.2)
    r.falda([(1095, 980), (1105, 1100), (1100, 1260)], 44, 0)
    for P in ([(880, 1075), (985, 1050), (1060, 1105)], [(905, 1185), (990, 1160), (1065, 1205)], [(1360, 1040), (1250, 1040), (1150, 1105)], [(1330, 1150), (1240, 1145), (1150, 1205)]): r.falda(P, 38, 0)
    r.falda([(800, 1010), (850, 1100), (870, 1230)], 40, 0)

def przepaska(r):
    "gruby pas i dwa podarte plachty; na pasie rozzarzona pieczec"
    r.jezyk([(1290, 1300), (1330, 1440), (1290, 1560), (1310, 1660)], [120, 150, 90, 0], B)
    r.ksztalt([(840, 1290, 1), (1040, 1300, 1), (1030, 1420), (985, 1540), (960, 1660, 1), (920, 1580), (850, 1620, 1), (860, 1450)], B, ang=80); r.falda([(930, 1340), (925, 1430), (905, 1560)], 34, 0)
    r.ksztalt([(1000, 1290, 1), (1290, 1290, 1), (1260, 1440), (1255, 1600), (1235, 1700, 1), (1190, 1640), (1130, 1860, 1), (1085, 1690), (1030, 1740, 1), (1030, 1560), (1020, 1420)], B, ang=86, sila=.8); r.falda([(1100, 1390), (1080, 1520), (1090, 1660)], 44, 0); r.falda([(1210, 1380), (1195, 1500), (1160, 1720)], 38, 0)
    r.ksztalt([(800, 1225, 1), (960, 1260), (1140, 1275), (1370, 1215, 1), (1385, 1330, 1), (1150, 1385), (960, 1375), (805, 1335, 1)], 'metal', ang=0); r.odblask(1130, 1330, 330, .4, AK)
    pieczec(r, obrot(1130, 1330, -6), 108, AK)

def ramie_tyl(r):
    "dlugie, ciezkie ramie: dlon przy posadzce; przedramie i dlon = jedna plama"
    konczyna(r, (600, 730), (440, 1070), 290, 330, 215, S, 1); r.falda([(560, 850), (500, 960), (450, 1060)], 46, 0)
    r.szpon((370, 1080), (260, 1070), (180, 970), 92, S)
    dlon_rekaw(r, 372, 1430, 99, 1.16, S, lustro=1, od=[(432, 1070, 240), (402, 1185, 318), (380, 1330, 200)], wn=126)

def barki(r):
    "naramienne miesnie i czworoboczny - kark wchodzi na glowe"
    r.ksztalt([(500, 700), (580, 560), (740, 510, 1), (850, 610), (830, 760), (700, 900, 1), (560, 920), (450, 850, 1)], S, ang=60, sila=1.2); r.falda([(690, 590), (660, 710), (600, 850)], 44, 0)
    r.ksztalt([(1380, 620, 1), (1500, 560), (1620, 640), (1690, 780, 1), (1660, 880), (1540, 890, 1), (1430, 780)], S, ang=45, sila=1.2); r.falda([(1500, 630), (1570, 720), (1600, 830)], 40, 0)
    r.falda([(1000, 440), (900, 520), (850, 640)], 44, 0)

def glowa(r):
    "kosciana maska: ciezkie czolo, czarna szczelina oczu, wyszczerzona zuchwa; rogi nierowne"
    o = obrot(1262, 660, 7, .90); f = lambda x, y, k=0: o(x-1230, y-640, k); Z = lambda *P: [f(*p) for p in P]
    r.ksztalt(Z((960, 520, 1), (1230, 420), (1480, 540, 1), (1450, 720), (1300, 960, 1), (1160, 940), (1000, 740)), 'pustka', kontur=0)
    rog(r, [p[:2] for p in Z((1130, 520), (960, 530), (850, 420), (880, 250), (800, 70))], 176, K, 3); rog(r, [p[:2] for p in Z((1330, 520), (1480, 510), (1570, 400), (1560, 290), (1500, 170))], 158, K, 3)
    r.ksztalt(Z((1062, 850, 1), (1070, 690), (1160, 740), (1240, 700, 1), (1320, 745), (1405, 690), (1412, 840, 1), (1360, 900), (1345, 1030, 1), (1240, 1075, 1), (1140, 1030, 1), (1110, 910)), K, ang=80, sila=1.1)
    r.ksztalt(Z((1205, 790, 1), (1232, 752, 1), (1262, 790, 1), (1234, 818, 1)), 'pustka', kontur=.5)
    r.ksztalt(Z((1115, 960, 1), (1150, 875), (1235, 838, 1), (1325, 870), (1362, 950, 1), (1318, 965), (1240, 1000, 1), (1160, 975)), 'pustka', kontur=.8)
    for a, b, c, w in (((1165, 862), (1162, 910), (1176, 968), 44), ((1235, 840), (1232, 875), (1238, 915), 36), ((1312, 860), (1316, 910), (1300, 968), 44), ((1204, 1000), (1200, 955), (1208, 900), 44), ((1276, 1000), (1280, 955), (1270, 900), 44)): r.szpon(f(*a)[:2], f(*b)[:2], f(*c)[:2], w)
    r.ksztalt(Z((1030, 650, 1), (1110, 660), (1240, 750, 1), (1350, 655), (1440, 630, 1), (1420, 730), (1320, 760), (1245, 790, 1), (1150, 765), (1060, 740)), 'pustka', kontur=.8)
    r.ksztalt(Z((1000, 640, 1), (1020, 520), (1120, 450), (1210, 480, 1), (1330, 440), (1440, 510), (1470, 615, 1), (1350, 660), (1240, 760, 1), (1120, 665)), K, ang=60, sila=1.2)
    r.kreska(Z((1210, 480), (1195, 560), (1225, 610), (1215, 690)), 1.6); r.falda(Z((1050, 560), (1110, 590), (1190, 670)), 26, 1)
    for a, b in (((1050, 668), (1190, 748)), ((1425, 655), (1295, 745))): oko(r, f(*a)[:2], f(*b)[:2], 30, AK)

def figura():
    r = Rysunek(2200, 2050, ziarno=7); tyl(r); ramie_przod(r); noga(r, 1280, 1420, 1450, 1, 1800, 1.0); noga(r, 960, 850, 800, -1); tors(r); przepaska(r); barki(r); ramie_tyl(r)
    r.odblask(1230, 800, 330, .4, AK); glowa(r); return r.gotowe()

if __name__ == '__main__':
    f = D+'/'+(sys.argv[1] if len(sys.argv) > 1 else 'figura')+'.png'; im = figura(); L, G, P, B_ = KADR      # kadr i skala identyczne jak p57_szkice/mini/figura.png
    a = im[..., 3:]; o = Image.fromarray(np.uint8(np.clip(np.dstack([im[..., :3]/np.maximum(a, 1e-4), a]), 0, 1)*255+.5)).crop((L, G, P, B_)); y, x = np.where(np.asarray(o)[..., 3] > 8); print('zapas od krawedzi', x.min(), y.min(), o.width-1-x.max(), o.height-1-y.max()); Image.fromarray(np.uint8(skala(o, 1800)*255+.5)).save(f); print(o.size, Image.open(f).size)
