"""Audytor generalny (main) wg wzorca Dozorcy. python3 rysuj.py [nazwa] -> figura.png"""
import os, sys; D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, '/tmp/claude-0/s/944135267093/scratchpad/p57_szkice')
from kreska import *
AK, S, B = 'pieczec', 'toga', 'kosc_cz'
CIEMNA = ('#171b24', '#29313c')     # (cien, baza) rak: jedna plama, jeden ton cienia

def strzepy(r, W, mat=S):
    for p, w in W: r.jezyk(p, [w*.4, w, w*.62, 0], mat)

def skrzydla(r):
    "lewe rozpostarte szeroko i nisko, prawe uniesione i wezsze; haczyk w kolorze kosci skrzydla"
    jasny = MAT['szpon']; MAT['szpon'] = MAT[B]
    skrzydlo(r, (1330, 640), (1500, 420), (1650, 130), [((1980, 300), (2150, 960)), ((1850, 520), (1890, 1090)), ((1710, 520), (1690, 930))], (1420, 850), 60, pazur=(-10, -62, 88, -84))
    skrzydlo(r, (850, 660), (600, 560), (360, 360), [((110, 640), (50, 1450)), ((215, 780), (240, 1330)), ((380, 740), (430, 1160))], (740, 960), 64, pazur=(-60, -70, -20, -160))
    MAT['szpon'] = jasny

def ramie_przod(r):
    "dlugie, opuszczone ramie: dlon przy posadzce"
    strzepy(r, [([(1495, 860), (1545, 1040), (1505, 1180), (1535, 1330)], 190)])
    dlon_rekaw(r, 1628, 1272, 93, 1.02, CIEMNA, lustro=-1, od=[(1500, 940, 150), (1585, 1120, 118)], wn=84)     # przedramie i dlon = jedna plama; rekaw szaty nizej
    r.ksztalt([(1230, 640), (1370, 640), (1480, 730), (1580, 880), (1695, 1090, 1), (1615, 1060), (1625, 1210, 1), (1530, 1090), (1480, 1190, 1), (1400, 1040), (1320, 940), (1240, 860)], S, ang=62)
    r.falda([(1370, 740), (1440, 870), (1500, 1030)], 44, 0); r.falda([(1300, 800), (1370, 900), (1440, 1080)], 34, 0)

def szata(r):
    "ciezkie barki, waski pas, dol jak rozwarte ostrza, ciagniety w lewo"
    strzepy(r, [([(880, 1130), (800, 1330), (690, 1500), (440, 1660)], 250), ([(1240, 1130), (1310, 1340), (1360, 1500), (1430, 1660)], 220)])
    r.ksztalt([(760, 660), (1060, 580), (1360, 650), (1370, 830), (1270, 980), (1250, 1090), (1310, 1290), (1380, 1480), (1360, 1650, 1), (1270, 1560), (1220, 1690, 1), (1140, 1570), (1070, 1700, 1), (990, 1570), (880, 1690, 1), (850, 1560), (700, 1670, 1), (740, 1480), (850, 1280), (890, 1100), (860, 960), (740, 820)], S, ang=82, sila=.7)
    for p, w in (([(900, 1100), (890, 1300), (770, 1600)], 64), ([(960, 1140), (950, 1360), (900, 1620)], 44), ([(1235, 1100), (1270, 1330), (1330, 1580)], 60)): r.falda(p, w, 0)

def stula(r):
    "popielata stula z czerwonym brzegiem, pas i klamra"
    r.ksztalt([(1030, 700, 1), (1200, 700, 1), (1180, 1060), (1190, 1330), (1230, 1590, 1), (1160, 1540), (1110, 1650, 1), (1060, 1530), (980, 1610, 1), (1000, 1330), (1030, 1060)], B, ang=86, sila=.6)
    r.ksztalt([(1082, 700, 1), (1150, 700, 1), (1140, 1060), (1140, 1330), (1165, 1500, 1), (1110, 1450), (1085, 1560, 1), (1055, 1440), (1025, 1500, 1), (1045, 1330), (1065, 1060)], 'stula', ang=88, kontur=.7); r.falda([(1090, 1120), (1088, 1290), (1100, 1440)], 26, 0)
    r.ksztalt([(850, 1010, 1), (1080, 1040), (1290, 985, 1), (1285, 1080, 1), (1090, 1135), (870, 1105, 1)], 'metal', ang=0); r.ksztalt(elipsa(1172, 1085, 82, 82, 0, 12), 'metal', dziura=elipsa(1172, 1085, 44, 44, 0, 9)); r.szpon((1172, 1160), (1168, 1200), (1180, 1260), 50, 'metal')

def ramie_ksiega(r):
    "rekaw z lewej, ksiega przycisnieta do boku, piesc zacisnieta na dolnym rogu oprawy"
    ksiega(r, 885, 965, 340, 470, -12, AK)
    piesc(r, 752, 1268, -30, 1.0, CIEMNA, od=[(610, 1070, 110), (668, 1210, 96)], wn=88)     # przed rekawem: rekaw zakrywa lokiec
    r.ksztalt([(820, 690), (700, 690), (590, 790), (540, 950), (470, 1130, 1), (560, 1110), (545, 1330, 1), (640, 1200), (690, 1300, 1), (720, 1160), (680, 1010), (715, 880), (800, 790)], S, ang=70); r.falda([(690, 750), (620, 890), (590, 1080)], 46, 0); r.falda([(760, 760), (690, 860), (660, 1050)], 32, 0)

def barki(r):
    "peleryna w ostrych klapach"
    r.ksztalt([(1070, 560), (1240, 570), (1350, 600), (1420, 540), (1570, 520, 1), (1500, 620), (1530, 760, 1), (1410, 730), (1420, 890, 1), (1300, 790), (1250, 920, 1), (1180, 800), (1095, 890, 1), (1010, 800), (920, 940, 1), (880, 800), (750, 910, 1), (760, 780), (620, 820, 1), (640, 660), (560, 530, 1), (720, 570), (900, 590)], S, ang=35)
    r.falda([(920, 650), (830, 710), (775, 850)], 42, 0); r.falda([(970, 700), (930, 780), (922, 890)], 32, 0); r.falda([(1220, 660), (1320, 710), (1395, 840)], 44, 0); r.falda([(1520, 535), (1430, 600), (1400, 680)], 34, 0)
    r.ton([(900, 600, 1), (1290, 590, 1), (1250, 700), (1170, 800, 1), (1110, 740), (1040, 820, 1), (1000, 740), (930, 800, 1), (890, 700)], 0, 40, .9)     # cien pod kapturem

def glowa(r):
    "rogi-kosy z czerwonej kosci, spiczasty kaptur, w czerni dwie szczeliny"
    o = obrot(1085, 620, 4, .90); f = lambda x, y, k=0: o(x-1085, y-620, k); Z = lambda *P: [f(*p) for p in P]
    rog(r, [p[:2] for p in Z((985, 400), (840, 440), (735, 350), (740, 210), (850, 110))], 112, B, 3); rog(r, [p[:2] for p in Z((1190, 400), (1350, 420), (1470, 310), (1455, 150), (1340, 30))], 124, B, 3)
    r.ksztalt(Z((975, 185, 1), (1090, 240), (1205, 320, 1), (1245, 440), (1225, 570), (1130, 730, 1), (1050, 690), (950, 750, 1), (905, 600), (890, 430), (930, 290)), S, ang=68)
    r.falda(Z((985, 215), (985, 330), (940, 480), (945, 690)), 54, 0); r.falda(Z((1060, 270), (1040, 350), (1000, 420)), 30, 0)
    r.ksztalt(Z((1150, 325, 1), (1210, 440), (1190, 560), (1125, 700, 1), (1040, 590), (985, 455, 1), (1040, 375)), 'pustka', kontur=1.4); r.blik(Z((1000, 440), (985, 480), (1030, 590)), 12, 3)
    r.odblask(*f(1100, 540)[:2], 170, .35, AK); oko(r, f(1010, 462)[:2], f(1098, 535)[:2], 26, AK); oko(r, f(1200, 455)[:2], f(1122, 535)[:2], 26, AK)

def figura():
    r = Rysunek(2200, 1740, ziarno=13); skrzydla(r); ramie_przod(r); szata(r); stula(r); barki(r); r.odblask(860, 950, 330, .45, AK); ramie_ksiega(r); glowa(r); return r.gotowe()

if __name__ == '__main__':
    f = D+'/'+(sys.argv[1] if len(sys.argv) > 1 else 'figura')+'.png'; im = zapisz(f, figura()); print(im.size); im = im.crop((0, 0, im.width, round(im.width*1800/2284))); Image.fromarray(np.uint8(skala(im, 1800)*255+.5)).resize((2284, 1800)).save(f)     # kadr identyczny jak p57_szkice/main/figura.png
