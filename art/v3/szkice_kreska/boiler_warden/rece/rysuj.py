"""Dozorca kotlowni - WZORZEC kreski bossow. python3 rysuj.py -> figura_w1.png, figura_w2.png, figura.png"""
import os, sys, shutil; D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, '/tmp/claude-0/s/944135267093/scratchpad/p57_szkice')
from kreska import *

CIEMNA = ('#171b24', '#29313c')     # (cien, baza) rak: pol tonu ciemniej niz 'cialo'
def tyl(r):
    "maszyneria na grzbiecie: kolo zaworu jak czarna aureola, peknieta rura, zegar"
    r.rura([(700, 900), (520, 800), (420, 640), (400, 400)], 92, kolnierze=(.45, .72))
    r.ksztalt([(352, 450, 1), (364, 330, 1), (440, 330, 1), (452, 450, 1)], 'metal', ang=90); r.zegar(400, 270, 122, -30)
    r.kolo_zaworu(850, 430, 320, 7, -97, .26, .20)

def ramie_tyl(r):
    "dlugie, opuszczone ramie - szpony prawie do posadzki"
    r.czlon((600, 800), (380, 1060), 190, 130); r.falda([(560, 780), (500, 900), (410, 1000)], 40)
    r.szpon((400, 1010), (300, 1000), (210, 910), 74, 'cialo'); dlon_rekaw(r, 356, 1340, 97, 1.2, CIEMNA, od=[(392, 1040, 128), (358, 1190, 120)], wn=70); rekaw(r, 374, 1110, 98, 158, 130, 'cialo')     # przedramie i dlon = jedna plama

def ramie_przod(r):
    r.czlon((1300, 800), (1530, 930), 190, 125, ang=30); r.falda([(1290, 760), (1400, 850), (1500, 890)], 34)
    pass

def latarnia(r):
    x = 1700
    r.ksztalt(elipsa(x, 800, 78, 88, 0, 12), 'metal', dziura=elipsa(x, 800, 50, 60, 0, 10))
    r.ksztalt([(x-26, 868, 1), (x+26, 868, 1), (x+36, 930, 1), (x-36, 930, 1)])
    r.ksztalt([(x-120, 1070, 1), (x+120, 1070, 1), (x+112, 1330, 1), (x-112, 1330, 1)], 'pustka')
    r.szklo([(x-112, 1062, 1), (x+112, 1062, 1), (x+104, 1335, 1), (x-104, 1335, 1)]); r.ton([(x-52, 1075), (x+52, 1075), (x+50, 1330), (x-50, 1330)], 3, 90, .55); r.plomien(x, 1330, 120, 250, przechyl=.05)
    for d in (-106, -58, 58, 106): r.ksztalt([(x+d-13, 1050, 1), (x+d+13, 1050, 1), (x+d*.95+13, 1345, 1), (x+d*.95-13, 1345, 1)], 'metal', ang=90, kontur=.8, tony=1)
    r.ksztalt([(x, 900, 1), (x+70, 960), (x+110, 1010), (x+185, 1085, 1), (x+90, 1066), (x-90, 1066), (x-185, 1085, 1), (x-110, 1010), (x-70, 960)], ang=60); r.kreska([(x-20, 950), (x-50, 1010), (x-70, 1055)]); r.kreska([(x+25, 950), (x+55, 1010), (x+72, 1055)])
    r.ksztalt([(x-150, 1325, 1), (x+150, 1325, 1), (x+120, 1395, 1), (x+48, 1430), (x+18, 1470), (x, 1560, 1), (x-18, 1470), (x-48, 1430), (x-120, 1395, 1)], ang=10); r.kreska([(x-116, 1388), (x, 1398), (x+116, 1388)], 1.3, .2)
    for d in (-105, 0, 105): r.nit(x+d, 1356, 10)
    piesc(r, 1606, 742, 6, .92, CIEMNA, od=[(1518, 938, 120), (1556, 830, 108)], wn=84)     # przedramie i piesc = jedna plama

def piers(r):
    "pionowa jama - paszcza z zelaznymi zebami, w srodku plomien"
    r.ksztalt([(1010, 800, 1), (1130, 850, 1), (1165, 980), (1130, 1130), (1050, 1270, 1), (960, 1140), (925, 990), (940, 860, 1)], 'pustka'); r.plomien(1045, 1170, 160, 330, przechyl=-.05)
    for y, d, k in ((880, 0, 1), (985, -14, 1.1), (1095, 14, .9)):
        r.szpon((890+d, y-34), (960, y-6), (1012+d*.4, y+62*k), 58, 'metal'); r.szpon((1200-d, y-34), (1132, y-4), (1082-d*.4, y+66*k), 58, 'metal')

def kaptur(r):
    "kolnierz w strzepach + spiczasty kaptur z czarna dziura; glowa nisko, miedzy barkami"
    r.ksztalt([(1060, 640), (1210, 690), (1330, 800), (1390, 930, 1), (1270, 850), (1215, 960, 1), (1150, 840), (1085, 905, 1), (1030, 815), (950, 900, 1), (890, 840), (850, 990, 1), (800, 860), (715, 930, 1), (735, 790), (800, 680), (900, 610)], 'plotno', ang=40)
    r.falda([(880, 740), (850, 840), (848, 950)], 34, 1); r.falda([(1190, 730), (1240, 800), (1350, 890)], 40, 1); r.falda([(1120, 760), (1160, 830), (1208, 930)], 30, 1)
    Z = lambda *P: [(980+(p[0]-980)*.84, 790+(p[1]-790)*.84, *p[2:]) for p in P]     # glowa 0,84 - mala glowa przy ciezkich barkach = monumentalnie
    r.ksztalt(Z((690, 60, 1), (850, 115), (1010, 175), (1155, 275, 1), (1190, 420), (1180, 580), (1095, 790, 1), (1010, 740), (900, 770), (790, 830, 1), (745, 660), (720, 480), (760, 300), (790, 200)), 'plotno', ang=65)
    r.falda(Z((735, 112), (850, 200), (850, 340), (795, 500), (800, 760)), 62); r.falda(Z((860, 160), (940, 270), (900, 400), (872, 540), (915, 730)), 44, 1); r.kreska(Z((960, 190), (1010, 240), (985, 300)), 1.2)
    r.ksztalt(Z((1125, 300, 1), (1160, 430), (1140, 580), (1080, 735, 1), (985, 640), (930, 500, 1), (965, 370)), 'pustka', kontur=1.5)
    r.blik(Z((945, 345), (905, 480), (955, 640)), 14, 3)
    r.m = None; r._tusz(np.array(Z((1158, 300), (1183, 420), (1172, 560), (1130, 690))), 7, '#28573f', t0=.4, t1=.7, sucho=.3)     # skapy zimny odblask latarni na krawedzi

def cialo_w1(r):
    "dym malowany: szerokie barki, zwezenie w jeden porwany ogon; malo duzych klebow"
    J, K = r.jezyk, r.klab
    J([(620, 760), (520, 640), (500, 520), (420, 420)], [230, 150, 80, 0]); J([(1290, 740), (1420, 640), (1440, 540), (1530, 430)], [230, 140, 70, 0])
    J([(1230, 1080), (1330, 1300), (1270, 1480), (1330, 1660)], [240, 170, 90, 0]); J([(760, 1080), (640, 1260), (660, 1420), (570, 1560)], [250, 170, 90, 0])
    J([(1110, 1400), (1150, 1620), (1080, 1760), (1110, 1890)], [230, 160, 80, 0]); J([(760, 1760), (600, 1850), (470, 1840), (350, 1890)], [170, 120, 60, 0]); J([(960, 1560), (840, 1660), (700, 1660), (600, 1600)], [170, 110, 60, 0])
    for a in ((700, 1790, 120, 84, 160), (850, 1710, 165, 125, 145), (1000, 1570, 200, 150, 125), (1180, 1420, 180, 160, 70), (900, 1390, 220, 170, 120), (1060, 1270, 265, 185, 95), (1300, 1130, 185, 190, 65), (750, 1130, 215, 195, 125), (1000, 1000, 280, 240, 90), (1340, 870, 205, 215, 50), (640, 880, 215, 225, 130)): K(*a)

def swiatla(r, m=1.): r.odblask(1050, 1040, 330, .75*m); r.odblask(1690, 1230, 400, .45*m)
def w1():
    r = Rysunek(ziarno=5); tyl(r); ramie_tyl(r); ramie_przod(r); cialo_w1(r); kaptur(r); swiatla(r); piers(r); latarnia(r); r.odblask(1700, 1230, 250, .3); return r.gotowe()

def w2():
    "dym z prostych kolistych dymkow: gesty rdzen, ogon ciagniety za postacia (w lewo)"
    a = Rysunek(ziarno=5); tyl(a); ramie_tyl(a); ramie_przod(a); swiatla(a)
    K = [(1010, 960, 215, 0), (740, 850, 150, 1), (1290, 850, 145, 1), (850, 1060, 170, 1), (1190, 1060, 170, 1), (1020, 1230, 185, 1), (930, 1420, 150, 2), (610, 760, 105, 2), (1390, 760, 95, 2), (510, 860, 85, 3), (1430, 890, 80, 3)]
    K += slad([(1010, 1180), (1010, 1430), (860, 1640), (560, 1740), (160, 1760), (-280, 1700)], 175, 38, 44, .75, (2, 4), 3)+slad([(760, 1000), (640, 1230), (600, 1420), (520, 1600)], 110, 30, 13, .7, (2, 4), 8)+slad([(1210, 1050), (1290, 1330), (1220, 1600)], 110, 30, 13, .7, (2, 4), 5)+slad([(640, 800), (380, 740), (60, 800), (-220, 900)], 105, 30, 15, .7, (2, 4), 12)
    b = Rysunek(ziarno=9); kaptur(b); swiatla(b); piers(b); latarnia(b); b.odblask(1700, 1230, 250, .3)
    L = lambda im: np.pad(im, ((0, 40), (400, 0), (0, 0)))                     # miejsce na slad za postacia
    return sklej(L(a.gotowe()), dymki([(x+400, y, q, s) for x, y, q, s in K], 2400, 2000), L(b.gotowe()))

if __name__ == '__main__': zapisz(D+'/figura.png', w2())     # tylko wariant 2 (koliste dymki)
