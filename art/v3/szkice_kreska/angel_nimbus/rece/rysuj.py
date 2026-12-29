"""Aniol NIMB-u (angel_nimbus) wg wzorca Dozorcy. python3 rysuj.py [nazwa] -> figura.png"""
import os, sys; D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, '/tmp/claude-0/s/944135267093/scratchpad/p57_szkice')
from kreska import *
AK, S = 'nimb', 'calun'
CIEMNA = ('#1a202c', '#313b4a')     # (cien, baza) rak: jedna plama, jeden ton cienia

def cicho(r, ziarno=None):
    "bez ziarna: atrapa z losem r - stare rece tylko przewijaja los, wiec reszta postaci jest identyczna jak w p57; z ziarnem: wlasny los nowych rak"
    d = Rysunek(r.W, r.H)
    if ziarno is None: d.rng = r.rng
    else: d.im = r.im; d.rng = np.random.default_rng(ziarno)
    return d
def stara_laska(r):
    X, Y = -70, -52; r.ksztalt([(1500+X, 1120+Y, 1), (1580+X, 1090+Y), (1660+X, 1130+Y), (1690+X, 1220+Y, 1), (1610+X, 1290+Y), (1520+X, 1230+Y)], 'cialo', kant=1)
    for x, y in ((1655, 1240), (1612, 1212), (1568, 1182), (1526, 1150)): x += X; y += Y; r.szpon((x-10, y+20), (x-34, y+90), (x-95, y+128), 42); r.czlon((x+22, y-44), (x-6, y+44), 46, 42)
def stare_ramie(r):
    r.palec([(725, 1370), (790, 1450), (820, 1530), (800, 1610), (720, 1700)], 62)
    r.czlon((740, 1010), (690, 1300), 150, 116); r.falda([(735, 1090), (705, 1190), (690, 1260)], 24)
    r.palec([(700, 1390), (700, 1490), (680, 1580), (650, 1680), (590, 1780)], 70)
    r.palec([(665, 1380), (620, 1470), (590, 1550), (540, 1640), (490, 1730)], 68)
    r.palec([(640, 1345), (560, 1400), (505, 1470), (440, 1530), (410, 1630)], 60)
    r.ksztalt([(610, 1310, 1), (690, 1270), (765, 1320), (760, 1405), (690, 1440), (625, 1400)], 'cialo', kant=1)

def strzepy(r, W, mat=S):
    for p, w in W: r.jezyk(p, [w*.4, w, w*.62, 0], mat)

def skrzydla(r):
    "lewe wielkie, uniesione; prawe nizsze, z wyrwana lotka - zebatki w stawach"
    skrzydlo_pior(r, (1290, 760), (1500, 610), (1670, 330), [(2010, 60), (2130, 250), (2150, 450), (2145, 650), (2120, 840), (2020, 990), (1890, 1100), (1740, 1170), (1590, 1170)], 98, -1, brak=(4,))
    zebatka(r, 1670, 330, 92, 9, 10, 4, mat='spiz'); zebatka(r, 1500, 610, 74, 8, 0, 3, mat='spiz')
    skrzydlo_pior(r, (930, 780), (690, 590), (500, 230), [(230, 46), (75, 140), (25, 320), (20, 530), (35, 740), (75, 940), (140, 1120), (230, 1270), (345, 1390), (480, 1460), (620, 1450)], 108, 1, brak=(4,))
    zebatka(r, 500, 230, 120, 10, 5, 5, mat='spiz', brak=(3,)); zebatka(r, 690, 590, 86, 8, 12, 3, mat='spiz')

def nimb(r):
    "ciezkie kolo zebate za glowa, wylamane zeby"
    zebatka(r, 1115, 380, 290, 12, 9, 5, .20, 'spiz', brak=(1, 6, 7))

def laska(r):
    "drzewce ukosem w dol, kolo zebate, grot; na piascie krysztal i pioruny"
    r.rura([(1240, 960), (1890, 1440)], 54, kolnierze=(.66, .76)); r.ksztalt([(1870, 1360, 1), (1960, 1450), (2010, 1520), (2150, 1720, 1), (1950, 1605), (1880, 1560), (1810, 1450, 1)], 'metal', ang=45)
    zebatka(r, 1895, 1450, 130, 10, 0, 4, .24, 'spiz'); odblask_pelny(r, 1895, 1450, 190, .22); krysztal(r, 1895, 1447, 92, 128, -50, AK, False)
    piorun(r, [(1925, 1395), (1935, 1290), (1985, 1300), (1960, 1180), (2010, 1100)], 40, AK); piorun(r, [(1945, 1460), (2050, 1440), (2065, 1500), (2150, 1475)], 36, AK)

def rekaw_laska(r):
    r.ksztalt([(1200, 690), (1330, 680), (1430, 790), (1490, 940), (1620, 1080, 1), (1530, 1070), (1545, 1240, 1), (1450, 1110), (1400, 1250, 1), (1330, 1060), (1250, 930)], S, ang=62); r.falda([(1350, 830), (1400, 920), (1480, 1040)], 44); r.falda([(1290, 870), (1330, 950), (1385, 1120)], 34)
def dlon_laska(r):
    "piesc na drzewcu, wychodzi spod rekawa (rekaw rysowany po niej jest mankietem)"
    piesc(cicho(r, 21), 1630, 1121, 100, 1.0, CIEMNA, od=[(1475, 1025, 96)], wn=92)

def ramie_tyl(r):
    "dlugie, opuszczone ramie: przedramie i dlon = jedna plama, wychodzi spod rekawa"
    stare_ramie(cicho(r)); n = cicho(r, 22); dlon_rekaw(n, 662, 1335, 113, 1.08, CIEMNA, od=[(770, 1010, 150), (712, 1190, 120)], wn=84)
    r.ksztalt([(960, 680), (830, 690), (730, 800), (670, 950), (570, 1130, 1), (660, 1100), (640, 1290, 1), (740, 1170), (790, 1260, 1), (850, 1080), (930, 940)], S, ang=112); r.falda([(820, 780), (740, 910), (690, 1080)], 46); r.falda([(890, 800), (820, 940), (790, 1120)], 34)

def szata(r):
    "calun: waski pas, porwany dol ciagniety w lewo"
    strzepy(r, [([(960, 1130), (860, 1360), (660, 1580), (300, 1720)], 270), ([(980, 1250), (880, 1520), (690, 1740), (380, 1900)], 260), ([(1240, 1180), (1350, 1420), (1400, 1600), (1530, 1800)], 200)])
    r.ksztalt([(880, 700), (1120, 620), (1330, 690), (1330, 850), (1240, 1010), (1205, 1130), (1280, 1330), (1340, 1560), (1390, 1830, 1), (1270, 1690), (1220, 1930, 1), (1130, 1740), (1010, 2010, 1), (960, 1770), (800, 1960, 1), (820, 1740), (610, 1880, 1), (760, 1600), (920, 1340), (985, 1130), (950, 990), (850, 860)], S, ang=84, sila=.75)
    for p, w in (([(1010, 1140), (970, 1380), (830, 1720)], 66), ([(1070, 1180), (1050, 1460), (970, 1800)], 50), ([(1180, 1130), (1240, 1400), (1320, 1690)], 60), ([(1130, 1220), (1150, 1470), (1170, 1760)], 44)): r.falda(p, w)

def piers(r):
    "jama w piersi, zelazne zebra, w srodku krysztal"
    r.ksztalt([(1120, 740, 1), (1230, 800, 1), (1262, 920), (1225, 1070), (1140, 1230, 1), (1060, 1080), (1025, 930), (1035, 800, 1)], 'pustka'); odblask_pelny(r, 1140, 950, 290, .42); krysztal(r, 1142, 950, 156, 300, 4, AK)
    for y, d in ((860, 0), (1010, 12)):
        r.szpon((975+d, y-36), (1040, y-8), (1090+d*.4, y+52), 54, 'metal'); r.szpon((1305-d, y-36), (1244, y-6), (1196-d*.4, y+56), 54, 'metal')

def barki(r):
    "peleryna w ostrych klapach; lewy bark wyzszy, sterczacy"
    r.ksztalt([(1080, 590), (1230, 600), (1330, 650), (1480, 600, 1), (1410, 710), (1460, 900, 1), (1340, 800), (1310, 960, 1), (1230, 820), (1140, 870, 1), (1040, 810), (980, 1010, 1), (920, 850), (830, 1000, 1), (815, 850), (660, 930, 1), (720, 760), (640, 560, 1), (790, 650), (930, 610)], S, ang=35)
    r.falda([(930, 690), (870, 750), (838, 920)], 42); r.falda([(1010, 720), (970, 800), (978, 950)], 32); r.falda([(1250, 700), (1295, 770), (1312, 900)], 38); r.falda([(1465, 612), (1380, 680), (1340, 730)], 30); r.falda([(665, 590), (760, 690), (780, 790)], 34)
    r.ton([(900, 630, 1), (1300, 630, 1), (1260, 740), (1150, 840, 1), (1040, 770), (960, 840, 1)], 0, 40, .9)

def glowa(r):
    "spiczasty kaptur, w czerni dwie zimne szczeliny"
    o = obrot(1105, 600, 4, .82); Z = lambda *P: [o(p[0]-1085, p[1]-560, p[2] if len(p) > 2 else 0) for p in P]; f = lambda x, y: Z((x, y))[0][:2]
    r.ksztalt(Z((930, 90, 1), (1070, 165), (1200, 270, 1), (1245, 410), (1225, 560), (1135, 745, 1), (1050, 690), (940, 770, 1), (895, 600), (880, 420), (920, 260)), S, ang=68)
    r.falda(Z((950, 135), (985, 280), (930, 460), (935, 700)), 56); r.falda(Z((1040, 200), (1040, 310), (995, 400)), 32)
    r.ksztalt(Z((1155, 290, 1), (1212, 420), (1190, 560), (1125, 715, 1), (1035, 590), (985, 435, 1), (1040, 345)), 'pustka', kontur=1.4); r.blik(Z((998, 425), (985, 480), (1030, 595)), 12, 3)
    oko(r, f(1012, 452), f(1098, 520), 24, AK); oko(r, f(1200, 445), f(1122, 520), 24, AK)

def figura():
    W, H = 2200, 2120; a = Rysunek(W, H, ziarno=17); skrzydla(a); nimb(a)
    K = slad([(1120, 1650), (1000, 1840), (780, 1920), (460, 1920), (100, 1850)], 150, 30, 40, .7, (1, 4), 6)+slad([(1200, 1600), (1330, 1860), (1500, 1930)], 110, 30, 12, .7, (2, 4), 4)
    K = [k for k in K if k[1]+k[2] < H-24]     # bez kol ucietych brzegiem plotna
    b = Rysunek(W, H, ziarno=18); szata(b); laska(b); dlon_laska(b); rekaw_laska(b); ramie_tyl(b); barki(b); piers(b); stara_laska(cicho(b)); glowa(b)
    return sklej(a.gotowe(), dymki(K, W, H, '#0a0d18'), b.gotowe())

if __name__ == '__main__':
    f = D+'/'+(sys.argv[1] if len(sys.argv) > 1 else 'figura')+'.png'; im = zapisz(f, figura()); print(im.size); Image.fromarray(np.uint8(skala(im, 1800)*255+.5)).save(f)
