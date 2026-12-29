"""Zelazny palacz - przysadzisty zelazny piec na nogach. Nowe stopy (p61): tepe bloki bez pazurow; dlonie = kola zaworow. python3 rysuj.py -> figura.png"""
import os, sys; D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, '/tmp/claude-0/s/944135267093/scratchpad/p57_szkice')
from kreska import *
AK = 'zar'; GX, GY, GR = 1170, 1175, 325          # ruszt
Z = lambda *P: [(1235+(p[0]-1215)*.84, 735+(p[1]-650)*.84, *p[2:]) for p in P]     # glowa mala, zapadnieta miedzy barki

def noga(r, bx, kx, sx, z):
    "biodro, kolano na zewnatrz, stopa; z = strona (-1 lewa, 1 prawa)"
    r.czlon((bx, 1400), (kx, 1600), 330, 270); r.falda([(bx+z*40, 1450), (kx+z*30, 1540), (kx+z*50, 1640)], 34)
    r.ksztalt([(kx-150, 1575), (kx+z*20, 1500, 1), (kx+150, 1580), (sx+135, 1690, 1), (sx+150, 1800, 1), (sx-150, 1800, 1), (sx-130, 1690, 1)], 'metal', ang=80); r.falda([(kx-z*60, 1590), (sx-z*50, 1680), (sx-z*70, 1770)], 26, 1)
    im = r.im.copy()     # stara stopa tylko przesuwa losowanie, zeby reszta rysunku zostala co do piksela
    for d, k in ((-125, -78), (10, 22), (128, 92)): r.szpon((sx+d*.85, 1770), (sx+d+k*.75, 1800), (sx+d+k+14, 1908), 86)
    r.ksztalt([(sx-215, 1822, 1), (sx-150, 1735), (sx-20, 1700, 1), (sx+130, 1728), (sx+220, 1815, 1), (sx+90, 1800), (sx+62, 1848, 1), (sx-40, 1802), (sx-95, 1846, 1), (sx-120, 1805)], 'metal', ang=20)
    r.im[:] = im; g = r.rng; r.rng = np.random.default_rng(11+z); stopa_blok(r, sx, 1694, 1., 'metal', z); r.rng = g

def komin(r):
    "komin-czapka: krzywa rura odchylona do tylu, urwany brzeg"
    r.ksztalt([(960, 620, 1), (900, 420), (820, 235, 1), (1110, 150, 1), (1190, 330), (1300, 600, 1)], 'metal', ang=75); r.falda([(925, 250), (980, 380), (1040, 520)], 40, 1, 75); r.kreska([(1080, 230), (1062, 300), (1110, 350), (1100, 420)], 1.2)
    r.ksztalt([(775, 275, 1), (742, 120, 1), (838, 172), (862, 78, 1), (945, 128), (1040, 22, 1), (1075, 92), (1150, 58, 1), (1172, 185, 1), (970, 222)], 'metal', ang=-15); r.kreska([(792, 230), (960, 185), (1140, 138)], 1.1, .2)
    r.ksztalt([(860, 455, 1), (1010, 385), (1165, 350, 1), (1190, 425, 1), (1040, 465), (890, 530, 1)], 'metal', ang=-15)

def ramie_tyl(r):
    r.czlon((560, 800), (370, 1060), 310, 240); r.falda([(520, 880), (460, 980), (400, 1050)], 44)
    r.szpon((300, 1050), (170, 1000), (70, 850), 120, 'cialo')
    r.ksztalt([(235, 1070, 1), (360, 1000), (510, 1070, 1), (478, 1200), (470, 1340, 1), (205, 1340, 1), (225, 1200)], 'metal', ang=90); r.falda([(310, 1090), (290, 1200), (300, 1300)], 30, 1)
    r.ksztalt([(150, 1310, 1), (335, 1285), (520, 1315, 1), (500, 1425, 1), (335, 1450), (165, 1420, 1)], 'metal', ang=10)
    r.kolo_zaworu(330, 1595, 232, 5, -90, .30, .27)

def ramie_przod(r):
    r.czlon((1640, 790), (1830, 940), 290, 215, ang=30); r.falda([(1650, 780), (1740, 860), (1810, 920)], 36)
    r.ksztalt([(1720, 900, 1), (1835, 835), (1965, 890, 1), (1960, 990), (1975, 1080, 1), (1745, 1095, 1), (1740, 990)], 'metal', ang=85)
    r.ksztalt([(1690, 1062, 1), (1850, 1035), (2020, 1050, 1), (2008, 1145, 1), (1855, 1170), (1708, 1158, 1)], 'metal', ang=10)
    r.kolo_zaworu(1865, 1310, 196, 5, -52, .32, .27)

def kadlub(r):
    r.ksztalt([(600, 740), (740, 580), (980, 490), (1300, 490), (1530, 590), (1620, 780, 1), (1600, 1040), (1530, 1290), (1430, 1460, 1), (1150, 1555), (830, 1480, 1), (660, 1290), (570, 1040), (550, 860, 1)], 'metal', ang=75, sila=1.)
    r.falda([(740, 700), (690, 950), (740, 1200), (850, 1420)], 60, 0); r.kreska([(800, 900), (822, 1000), (786, 1080), (815, 1170)], 1.3); r.falda([(1545, 900), (1530, 1100), (1450, 1330)], 40, 0)
    r.ksztalt([(585, 1040, 1), (745, 1085), (770, 1185), (625, 1180, 1)], 'metal', ang=10, kontur=.85); r.nit(680, 1130, 14)
    r.ksztalt([(770, 1395, 1), (1140, 1490), (1500, 1370, 1), (1450, 1490, 1), (1300, 1525), (1240, 1600, 1), (1150, 1560), (1020, 1545), (940, 1610, 1), (900, 1525), (815, 1500, 1)], 'metal', ang=5)
    for x, y in ((860, 1466), (1405, 1452)): r.nit(x, y, 15)

def barki(r):
    r.ksztalt([(320, 930, 1), (400, 700), (500, 580), (440, 400, 1), (640, 520), (720, 440, 1), (820, 560), (950, 640, 1), (840, 790), (800, 1010, 1), (690, 880), (590, 1010, 1), (500, 860)], 'metal', ang=50, sila=1.1); r.falda([(590, 600), (540, 720), (470, 890)], 46, 0); r.falda([(780, 620), (740, 760), (780, 900)], 34, 1)
    r.ksztalt([(1470, 690, 1), (1520, 580), (1650, 540), (1800, 420, 1), (1800, 600), (1900, 800, 1), (1740, 780), (1690, 920, 1), (1600, 820), (1510, 890, 1)], 'metal', ang=35, sila=1.1); r.falda([(1660, 590), (1720, 680), (1790, 760)], 36, 0)

def glowa(r):
    "maska z czarna dziura, dwie szczeliny zaru; trzy rogi z ilustracji: ulamany, czolowy, dlugi"
    rog(r, Z((1370, 560), (1530, 530), (1620, 380), (1540, 130)), 150)
    r.ksztalt([tuple(p) for p in Z((1060, 520, 1), (930, 470), (850, 340, 1), (880, 350), (905, 290, 1), (945, 330), (985, 345, 1), (1040, 400), (1110, 450, 1))], 'szpon', ang=50, sila=1.5)
    r.ksztalt(Z((925, 490, 1), (1080, 420), (1250, 410, 1), (1440, 470, 1), (1455, 600), (1375, 770, 1), (1300, 790), (1225, 950, 1), (1120, 810), (985, 760, 1), (915, 620)), 'metal', ang=60, sila=1.2)
    r.ksztalt(Z((1000, 590, 1), (1130, 620), (1220, 700, 1), (1300, 612), (1412, 560, 1), (1375, 720), (1300, 740), (1222, 885, 1), (1130, 755), (1040, 715)), 'pustka', kontur=1.3)
    rog(r, Z((1215, 640), (1195, 500), (1190, 380), (1235, 190)), 96, pierscieni=1)

def oczy(r):
    for a, b, w in (((1030, 632), (1182, 730), 25), ((1392, 606), (1262, 720), 24)): oko(r, *Z(a, b), w, AK)
def zuzel(r):
    "gardziel pod rusztem i jedna struga zaru"
    A = AKCENT[AK]; x, y = GX, GY+GR
    for k, c in ((1., 2), (.6, 3), (.28, 4)): plama(r, [(x-30*k, y-10, 1), (x+30*k, y-10, 1), (x+24*k, y+60*k), (x+4, y+150*k, 1), (x-20*k, y+66*k)], A[c])
    r.ksztalt([(x-78, y-62, 1), (x+78, y-62, 1), (x+52, y+22, 1), (x, y+2), (x-52, y+22, 1)], 'metal', ang=10)

def figura():
    r = Rysunek(2190, 1960, ziarno=5); komin(r); noga(r, 860, 700, 690, -1); noga(r, 1390, 1510, 1530, 1); ramie_tyl(r); ramie_przod(r); kadlub(r); barki(r)
    r.odblask(GX, GY, 440, .30, AK); r.odblask(GX, 1640, 330, .22, AK); ruszt(r, GX, GY, GR, boki=11); zuzel(r); glowa(r); oczy(r); im = r.gotowe()
    U, L = 300, 330; P = lambda a: np.pad(a, ((U, 0), (L, 0), (0, 0))); K = [(960, 55, 125, 0), (890, -30, 140, 0), (780, -95, 140, 1)]+slad([(960, 40), (780, -95), (500, -110), (160, -10), (-240, 60)], 150, 32, 36, .55, (1, 4), 4)
    dy = lambda k: dymki([(x+L, y+U, q, s) for x, y, q, s in k], 2190+L, 1960+U)
    return sklej(dy(K), P(im), dy([(930, 105, 70, 1), (860, 60, 88, 1), (1035, 75, 55, 2)]))

if __name__ == '__main__':
    im = figura(); al = im[..., 3:]; I = Image.fromarray(np.uint8(np.clip(np.dstack([im[..., :3]/np.maximum(al, 1e-4), al]), 0, 1)*255+.5)); y, x = np.where(al[..., 0] > .03)
    x0, y0 = max(0, x.min()-20), max(0, y.min()-20); I.crop((x0, y0, x0+2413, y0+2244)).save(D+'/figura.png'); print(x.min(), x.max(), y.min(), y.max(), im.shape)     # kadr jak w p57
