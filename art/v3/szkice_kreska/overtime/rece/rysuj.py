"""Pan Nadgodzina (overtime) wg wzorca Dozorcy. Nowe rece (p61): dlonie z dymu. python3 rysuj.py -> figura.png"""
import os, sys; D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, '/tmp/claude-0/s/944135267093/scratchpad/p57_szkice')
from kreska import *
AK = 'zimny'; CX, CY, CR = 1030, 865, 232          # zegar na piersi
GRANAT = ('#121826', '#263347')     # (cien, baza) dloni z dymu
WX, WY, WR = 965, 1440, 138                          # soczewka wahadla

def tyl(r):
    "dwa pekniete sierpy zebatej obreczy jak rogi nad barkami + jedna zebatka"
    sierp(r, 905, 400, 330, 128, 262, 104, 8); sierp(r, 1290, 470, 262, 62, -62, 84, 6)
    zebatka(r, 325, 325, 165, 9, 8, 3, gr=.20, brak=(6,))

def ramie_tyl(r):
    "ramie uniesione w bok, lokiec w gore, szpony zwisaja jak grabie"
    r.jezyk([(430, 700), (400, 920), (330, 1120), (370, 1330)], [190, 150, 80, 0], 'plotno'); r.jezyk([(590, 760), (590, 1020), (500, 1230), (530, 1450)], [240, 180, 100, 0], 'plotno')
    r.szpon((430, 610), (340, 560), (270, 440), 84, 'cialo')
    r.czlon((720, 720), (395, 620), 230, 150, 'plotno'); r.falda([(690, 690), (560, 640), (440, 640)], 40, ang=10)
    rekaw(r, 352, 722, 116, 150, 120, 'plotno'); return dlon_dym(r, 264, 978, 86, 1.12, GRANAT, poza='zwisa', ogon=[(270, 860), (345, 730)], ziarno=4)+slad([(250, 860), (170, 830), (60, 850)], 58, 20, 9, .7, (1, 4), 6)     # zwraca dym przedramienia

def ramie_przod(r):
    "dlugie ramie opuszczone, wyciagniete w przod - szpony tuz nad posadzka"
    r.jezyk([(1390, 800), (1440, 1050), (1380, 1240), (1440, 1450)], [250, 180, 100, 0], 'plotno'); r.jezyk([(1530, 900), (1560, 1100), (1520, 1240), (1570, 1380)], [150, 110, 60, 0], 'plotno')
    r.szpon((1590, 850), (1680, 800), (1730, 690), 78, 'cialo')
    r.czlon((1330, 720), (1600, 890), 230, 145, 'plotno', ang=35); r.falda([(1320, 690), (1440, 780), (1550, 850)], 40, ang=35)
    rekaw(r, 1632, 985, 66, 150, 120, 'plotno', ziarno=6); return dlon_dym(r, 1685, 1270, 72, 1.22, GRANAT, poza='siega', ogon=[(1680, 1130), (1635, 990)], ziarno=7)+slad([(1700, 1130), (1790, 1090), (1880, 1020)], 58, 20, 9, .7, (1, 4), 8)

def kaptur(r):
    "poszarpane barki i maly, wysoki kaptur zgiety w przod; w srodku pustka"
    r.ksztalt([(1000, 560), (1170, 580), (1330, 650), (1470, 790, 1), (1400, 810), (1430, 960, 1), (1310, 850), (1260, 800), (1030, 700), (800, 810), (770, 1010, 1), (700, 870), (640, 1000, 1), (610, 840), (540, 830, 1), (660, 670), (820, 590)], 'plotno', ang=35)
    r.falda([(860, 640), (740, 730), (690, 860)], 40, 1); r.falda([(1200, 640), (1310, 720), (1380, 860)], 40, 1); r.kreska([(790, 640), (670, 730), (610, 800)], 1.2)
    r.ksztalt([(1215, 60, 1), (1160, 150), (1235, 235, 1), (1262, 400, 1), (1235, 540), (1140, 735, 1), (1085, 650, 1), (1030, 705, 1), (960, 640), (815, 760, 1), (838, 600), (790, 470, 1), (862, 285, 1), (985, 130, 1), (1100, 85)], 'plotno', ang=65, kant=1)
    r.blik([(1172, 165), (1236, 260), (1254, 400), (1224, 540)], 12, '#2c4a7c')
    r.falda([(1130, 95), (1000, 200), (915, 340), (885, 500), (845, 710)], 58); r.falda([(1090, 165), (985, 290), (945, 440), (935, 610)], 40, 1)
    r.ksztalt([(1165, 200, 1), (1222, 300), (1226, 420, 1), (1190, 530), (1125, 680, 1), (1035, 560), (985, 430, 1), (1050, 290)], 'pustka', kontur=1.5, kant=1)

def zegar(r):
    "wahadlo na dwoch pretach, wielki zegar trzymany zelaznymi szponami"
    r.rura([(CX-88, CY+190), (CX-108, 1180), (WX-62, WY-90)], 30); r.rura([(CX+72, CY+190), (CX+58, 1180), (WX+66, WY-90)], 30)
    r.rura([(CX-6, CY+190), (CX-22, 1180), (WX+2, WY-90)], 50, kolnierze=(.55,))
    soczewka(r, WX, WY, WR, AK, 1.0)
    tarcza_zegara(r, CX, CY, CR, ((-94, .70, .62), (158, .46, .95), (38, .70, .30)))
    for a, s in ((-150, 1), (-28, 1), (28, .9), (152, .9)):
        f = _b(a); r.szpon(f(CR*1.42*s+10, -10 if a < -90 or a > 90 else 10), f(CR*1.16, 0), f(CR*.74, 22), 66, 'metal')
def _b(a):
    c, z = math.cos(math.radians(a)), math.sin(math.radians(a)); return lambda q, w: (CX+c*q-z*w, CY+z*q+c*w)

def swiatla(r): r.odblask(CX, CY, 370, .34, AK); r.odblask(WX, WY, 290, .42, AK)
def w2():
    a = Rysunek(ziarno=5); tyl(a); rece = ramie_tyl(a)+ramie_przod(a); swiatla(a)
    K = [(1020, 950, 220, 0), (740, 860, 150, 1), (1300, 860, 145, 1), (850, 1090, 175, 1), (1190, 1090, 175, 1), (1010, 1260, 190, 0), (930, 1440, 190, 1), (560, 790, 100, 2), (1420, 800, 95, 2), (1110, 1420, 140, 2)]
    K += slad([(1000, 1250), (980, 1480), (840, 1630), (540, 1700), (160, 1700), (-220, 1610)], 185, 38, 46, .75, (2, 4), 3)+slad([(740, 1050), (650, 1280), (610, 1480), (500, 1640)], 115, 30, 14, .7, (2, 4), 8)+slad([(1220, 1080), (1310, 1360), (1250, 1640)], 115, 30, 14, .7, (2, 4), 5)+slad([(560, 760), (300, 720), (0, 790), (-190, 860)], 90, 28, 14, .7, (2, 4), 12)
    b = Rysunek(ziarno=9); kaptur(b); swiatla(b); zegar(b)
    L = lambda im: np.pad(im, ((0, 40), (400, 0), (0, 0)))
    return sklej(dymki([(x+400, y, q, s) for x, y, q, s in rece], 2400, 2000), L(a.gotowe()), dymki([(x+400, y, q, s) for x, y, q, s in K], 2400, 2000), L(b.gotowe()))

if __name__ == '__main__':
    im = w2(); al = im[..., 3:]; I = Image.fromarray(np.uint8(np.clip(np.dstack([im[..., :3]/np.maximum(al, 1e-4), al]), 0, 1)*255+.5)); y, x = np.where(al[..., 0] > .03)
    x0, y0 = max(0, x.min()-20), max(0, y.min()-20); I.crop((x0, y0, x0+2395, y0+1964)).save(D+'/figura.png'); print(x.min(), x.max(), y.min(), y.max())     # kadr jak w p57
