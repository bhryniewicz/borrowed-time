"""Aniol Siarki (angel_sulphur) wg wzorca Dozorcy. python3 rysuj.py [nazwa] -> figura.png"""
import os, sys; D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, '/tmp/claude-0/s/944135267093/scratchpad/p57_szkice')
import kreska; from kreska import *
_w = kreska.wlosie; _P = {}
def _szer(ang, a, b, z, W, H):
    "faktura ma 2200 px; szersze plotno (skrzydla) dostaje jej lustrzane przedluzenie - kreska bez zmian"
    k = (int(round(ang/15)*15) % 180, a, b, z)
    if k not in _P: _P[k] = np.pad(np.asarray(_w(ang, a, b, z, 2200, 2200)), ((0, 300), (0, 900)), 'reflect')
    return _P[k][:H, :W]
kreska.wlosie = _szer
AK, S, Z = 'siarka', 'zaloba', 'zbroja'; PX, PY = 1235, 1000; OX, OY = 330, 180          # srodek paleniska; margines plotna na skrzydla i aureole

def belka(r, a, b, w):
    r.czlon(a, b, w, w*.8, Z); a, b = np.array(a, float), np.array(b, float); r.kreska([a+(b-a)*t for t in (.2, .5, .8)], 1.2)

def skrzydla(r):
    "trzy wachlarze z lewej (gorny najwiekszy), jeden z prawej - jak na ilustracji"
    q = lambda x, y: (x+OX, y+OY)
    def skrz(a, o, kat, L, w0, w1, n, roz, dl, R, zeb, brak=()): belka(r, q(*a), q(*o), 130); wachlarz(r, *q(*o), kat, L, w0, w1, n, rozdarcia=roz, dl=dl); zebatka(r, *q(*o), R, zeb, 5, 5 if R > 110 else 4, .25, 'spiz', brak=brak)
    skrz((1420, 700), (1840, 400), 15, 620, 150, 430, 5, (2,), (1.04, .97, 1.03, .93, .99), 124, 10)
    skrz((1000, 900), (515, 1000), 121, 600, 130, 360, 4, (0,), (.97, 1.04, .98, 1.02), 98, 9)
    skrz((1000, 780), (490, 660), 154, 640, 140, 390, 5, (3,), (1.03, .96, 1.02, .94, 1.0), 112, 9)
    skrz((980, 740), (640, 300), 188, 720, 170, 480, 5, (1,), (1.0, 1.03, .95, .98, 1.04), 146, 11, (3,))

def aureola(r):
    "ciezkie kolo zebate za glowa: sama obrecz, zeby jak ciernie"
    x, y = 1290+OX, 340+OY; f = lambda R, a: (x+math.cos(math.radians(a))*R, y+math.sin(math.radians(a))*R)
    for a, h in ((-90, 130), (-54, 74), (-20, 84), (14, 66), (-126, 78), (-162, 40), (166, 74)): r.ksztalt([(*f(285, a-7), 1), (*f(305+h*.55, a-4), 1), (*f(305+h, a+.5), 1), (*f(305+h*.5, a+4), 1), (*f(285, a+7), 1)], 'spiz', ang=a, kontur=.85, tony=1)
    r.ksztalt(elipsa(x, y, 312, 312, 0, 18), 'spiz', ang=40, dziura=elipsa(x, y, 246, 246, 0, 16), sila=.9)

def cicho(r, ziarno=None):
    "bez ziarna: atrapa z losem r - stare rece tylko przewijaja los, wiec reszta postaci jest identyczna jak w p57; z ziarnem: wlasny los nowych rak"
    d = Rysunek(r.W, r.H)
    if ziarno is None: d.rng = r.rng
    else: d.im = r.im; d.rng = np.random.default_rng(ziarno)
    return d
def stary_kciuk(r):
    r.palec([(800, 1500), (860, 1590), (880, 1680), (850, 1770), (765, 1850)], 70, Z)
def stara_dlon(r):
    r.palec([(760, 1510), (775, 1630), (755, 1730), (720, 1830), (655, 1940)], 78, Z)
    r.palec([(715, 1500), (680, 1610), (645, 1700), (590, 1790), (535, 1890)], 76, Z)
    r.palec([(680, 1460), (600, 1530), (550, 1610), (480, 1680), (440, 1790)], 68, Z)
    r.ksztalt([(645, 1420, 1), (745, 1375), (835, 1430), (825, 1530), (745, 1570), (665, 1525)], Z, kant=1)

def ramie_tyl(r):
    "lewe ramie: dlugie, opuszczone, ciezka rekawica ponizej pasa"
    stary_kciuk(cicho(r))
    r.czlon((830, 790), (740, 1130), 235, 175, Z); r.falda([(800, 860), (760, 980), (735, 1080)], 34)
    r.ksztalt([(625, 1090, 1), (560, 1010, 1), (690, 1030), (850, 1080, 1), (862, 1220), (838, 1400, 1), (640, 1400, 1), (640, 1240)], Z, ang=92); r.falda([(700, 1090), (690, 1220), (705, 1360)], 30, 1)
    stara_dlon(cicho(r)); rekawica(cicho(r, 31), 724, 1462, 106, 1.12, Z, mankiet=False)      # zelazna rekawica: tepe bloki, mankiet nizej bez zmian
    r.ksztalt([(608, 1375, 1), (745, 1350), (875, 1378, 1), (862, 1450, 1), (745, 1475), (628, 1450, 1)], Z, ang=10)

def ramie_przod(r):
    "prawe ramie wyciagniete w przod, dlon otwarta ku gorze"
    r.czlon((1620, 790), (1715, 1110), 225, 170, 'zbroja'); r.falda([(1640, 860), (1690, 960), (1712, 1060)], 34)
    r.jezyk([(1730, 1140), (1760, 1300), (1720, 1420), (1760, 1540)], [180, 150, 90, 0], S); r.jezyk([(1830, 1130), (1880, 1240), (1865, 1330), (1900, 1420)], [130, 110, 60, 0], S)
    dlon_gora(cicho(r), 1985, 1040, 1., Z); dlon_rekaw(cicho(r, 32), 1960, 1050, -48, 1.08, Z, poza='wznosi', lustro=-1, wn=96)      # jedna plama w barwie zbroi
    r.ksztalt([(1625, 1075), (1690, 1000, 1), (1840, 1000), (1985, 950, 1), (2035, 1030), (2010, 1125, 1), (1860, 1150), (1760, 1215, 1), (1655, 1180)], Z, ang=170); r.falda([(1700, 1080), (1820, 1060), (1960, 1000)], 32, 1); r.szpon((1650, 1160), (1600, 1220), (1590, 1310), 70, Z)

def szata(r):
    "czarna szata: czerwona podszewka w rozcieciach, porwany dol"
    r.ksztalt([(1000, 1230, 1), (1480, 1230, 1), (1620, 1600), (1700, 1980, 1), (1540, 1900), (1400, 2050, 1), (1240, 1920), (1100, 2050, 1), (960, 1910), (820, 1990, 1), (900, 1600)], 'blona', ang=88, sila=.7)
    r.ksztalt([(1130, 1220, 1), (1370, 1220, 1), (1400, 1500), (1440, 1800), (1420, 2090, 1), (1330, 1960), (1260, 2120, 1), (1180, 1960), (1080, 2100, 1), (1080, 1800), (1110, 1500)], S, ang=88, sila=.8); r.falda([(1200, 1300), (1185, 1600), (1130, 1980)], 50); r.falda([(1300, 1300), (1330, 1600), (1350, 1920)], 50)
    r.ksztalt([(960, 1200, 1), (1110, 1230, 1), (1080, 1480), (1000, 1760), (960, 2060, 1), (870, 1950), (760, 2100, 1), (730, 1960), (600, 2060, 1), (690, 1840), (820, 1560)], S, ang=108, sila=.8); r.falda([(1010, 1330), (930, 1560), (800, 1940)], 58); r.falda([(1060, 1360), (1010, 1580), (930, 1840)], 40)
    r.ksztalt([(1390, 1230, 1), (1520, 1200, 1), (1660, 1540), (1770, 1800), (1890, 2040, 1), (1750, 1970), (1700, 2100, 1), (1610, 1960), (1520, 2070, 1), (1490, 1780), (1430, 1500)], S, ang=70, sila=.8); r.falda([(1480, 1330), (1570, 1580), (1690, 1930)], 58); r.falda([(1430, 1360), (1480, 1580), (1550, 1880)], 38)

def tulow(r):
    "pancerz-piec: beczka klatki piersiowej, zwezenie w pasie"
    r.ksztalt([(820, 700), (1000, 610), (1240, 590), (1480, 610), (1640, 710), (1620, 900, 1), (1560, 1090), (1490, 1270, 1), (1240, 1330), (985, 1270, 1), (920, 1090), (850, 900, 1)], Z, ang=78, sila=1.); r.falda([(905, 830), (940, 1010), (1010, 1210)], 50); r.falda([(1570, 830), (1540, 1010), (1470, 1200)], 40)
def pas(r):
    r.ksztalt([(930, 1235, 1), (1110, 1300), (1240, 1312), (1400, 1295), (1560, 1225, 1), (1535, 1350, 1), (1400, 1405), (1240, 1425), (1090, 1410), (960, 1360, 1)], Z, ang=5, sila=1.1)
    zebatka(r, 1090, 1375, 128, 9, 8, 4, .27, 'spiz', brak=(5,))
def barki(r):
    "naramienniki z dwoch zelaznych plyt, gorna z kolcem; lewy wiekszy"
    r.ksztalt([(620, 800, 1), (780, 770), (990, 760, 1), (985, 890), (950, 1000, 1), (790, 985), (640, 1050, 1), (645, 920)], Z, ang=60)
    r.ksztalt([(590, 905, 1), (605, 740), (560, 560), (470, 430, 1), (660, 530), (820, 490, 1), (980, 560), (1085, 680, 1), (1020, 800), (960, 890, 1), (780, 860)], Z, ang=45, sila=1.15); r.falda([(690, 560), (660, 700), (650, 850)], 40, 1); r.kreska([(830, 520), (870, 600), (850, 660), (890, 740)], 1.2)
    r.ksztalt([(1500, 780, 1), (1640, 770), (1790, 800, 1), (1800, 900), (1770, 1000, 1), (1640, 930), (1530, 960, 1)], Z, ang=35)
    r.ksztalt([(1430, 670, 1), (1530, 570), (1680, 520, 1), (1780, 550), (1920, 470, 1), (1840, 640), (1850, 860, 1), (1680, 830), (1500, 850, 1), (1480, 760)], Z, ang=35, sila=1.15); r.falda([(1700, 560), (1760, 660), (1780, 790)], 34, 1); r.kreska([(1560, 590), (1580, 670), (1560, 740)], 1.1)

def glowa(r):
    "maly ciezki kaptur w strzepach, czern, dwie szczeliny zaru, zelazna krata zamiast ust"
    G = lambda *P: [(1285+(p[0]-1290)*.80, 615+(p[1]-600)*.80, *p[2:]) for p in P]
    r.ksztalt([(1060, 590), (1240, 545), (1450, 580), (1560, 680, 1), (1440, 690), (1400, 765, 1), (1290, 705), (1180, 770, 1), (1120, 700), (1000, 760, 1), (990, 670)], S, ang=30, sila=1.1); r.falda([(1100, 610), (1080, 670), (1020, 745)], 32); r.falda([(1420, 600), (1450, 640), (1530, 675)], 28)
    r.ksztalt(G((1130, 200), (1250, 110), (1430, 40, 1), (1470, 210), (1500, 400), (1480, 560), (1520, 700, 1), (1400, 650), (1330, 720, 1), (1210, 650), (1070, 760, 1), (1090, 580), (1030, 430, 1), (1070, 300)), S, ang=70, sila=1.1)
    r.falda(G((1200, 170), (1150, 320), (1165, 480), (1110, 700)), 50); r.falda(G((1330, 110), (1230, 230), (1205, 380)), 34, 1)
    r.ksztalt(G((1395, 170, 1), (1450, 310), (1455, 460), (1400, 640, 1), (1300, 620), (1225, 480, 1), (1240, 330), (1310, 240)), 'pustka', kontur=1.4); r.blik(G((1240, 320), (1218, 440), (1250, 560)), 12, 3)
    r.ksztalt(G((1222, 505, 1), (1310, 545), (1358, 512, 1), (1402, 542), (1468, 480, 1), (1450, 610), (1375, 765, 1), (1275, 640)), Z, ang=80, kontur=.9)
    for a, b in (((1300, 565), (1322, 660)), ((1358, 555), (1366, 700)), ((1415, 560), (1404, 650))): r._tusz(np.array(G(a, b), float), 19, t0=.1, t1=.6)
    oko(r, *G((1246, 385), (1344, 468)), 24, AK); oko(r, *G((1456, 378), (1376, 468)), 23, AK)

def figura():
    W, H = 3020, 2380; a = Rysunek(W, H, ziarno=21); skrzydla(a); aureola(a); odblask_pelny(a, 1290+OX, 640+OY, 560, .22, AK)
    para = slad([(1010, 600), (930, 420), (840, 230), (760, 20)], 105, 30, 14, .6, (1, 4), 5)+slad([(1580, 560), (1660, 380), (1640, 200), (1720, 40)], 95, 28, 13, .6, (1, 4), 9)
    dol = slad([(1240, 1960), (1000, 2020), (620, 2040), (180, 1990)], 130, 30, 34, .55, (1, 4), 6)+slad([(1400, 1980), (1640, 2030), (1960, 2040)], 110, 28, 14, .5, (2, 4), 4)
    F = lambda K: [(x+OX, y+OY, q, s) for x, y, q, s in K if y+OY+q < H-12]
    b = Rysunek(2420, 2190, ziarno=22); szata(b); ramie_przod(b); tulow(b); pas(b); ramie_tyl(b); barki(b); odblask_pelny(b, PX, PY, 500, .36, AK); klatka_zaru(b, obrot(PX, PY, 2), 240, 215, 5, (3,), AK); glowa(b)
    return sklej(a.gotowe(), dymki(F(para), W, H, '#1a1311'), dymki(F(dol), W, H, '#120c10'), np.pad(b.gotowe(), ((OY, H-OY-2190), (OX, W-OX-2420), (0, 0))))

if __name__ == '__main__':
    f = D+'/'+(sys.argv[1] if len(sys.argv) > 1 else 'figura')+'.png'; im = zapisz(f, figura()); print(im.size); Image.fromarray(np.uint8(skala(im, 1800)*255+.5)).save(f)
