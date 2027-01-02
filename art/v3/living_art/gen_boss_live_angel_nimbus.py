# Ożywiona ilustracja bossa: Upadły Anioł NIMB-u (boss_splash_angel_nimbus). Mapy i wycinki dla LivingArt,
# dane: data/living_art/boss_splash_angel_nimbus.json. Ilustracji nie zmienia. Uruchomienie z katalogu gry:
#   python3 art/v3/living_art/gen_boss_live_angel_nimbus.py [<katalog na podglądy warstwy.png i mapy.png>]
import sys

import cv2
import numpy as np

from kit import Picture, blur, grown, smooth

P = Picture("boss_splash_angel_nimbus")
OUT = sys.argv[1] if len(sys.argv) > 1 else None


def mend(name, at, where, deg):
    """Zasłonięta część koła (maska `where`) brana z tego samego koła obróconego o `deg` – żeby mogło się kręcić."""
    i = next(n for n, l in enumerate(P.layers) if l[0] == name)
    _, rgb, a = P.layers[i]
    R = cv2.getRotationMatrix2D(at, deg, 1)
    pre = cv2.warpAffine(np.dstack([np.float32(rgb) * a[..., None], a]).astype(np.float32), R, (P.W, P.H), flags=cv2.INTER_CUBIC)
    now = np.dstack([rgb * a[..., None], a])
    mix = np.clip(now * (1 - where[..., None]) + pre * where[..., None], 0, 255)
    al = np.clip(mix[..., 3], 0, 1)
    P.layers[i] = (name, np.where(al[..., None] > 0.01, mix[..., :3] / np.maximum(al, 0.01)[..., None], rgb), al)


# --- 1. obrysy (px ilustracji) ---
HALO, WHEEL = (872, 207), (1267, 670)
BODY = P.poly([(845, 250), (925, 250), (985, 295), (1005, 400), (1000, 560), (1030, 660), (1110, 800), (1100, 941), (600, 941),
               (700, 790), (690, 640), (740, 520), (740, 400), (760, 310), (800, 255)])
HEAD = [(848, 196), (858, 182), (874, 173), (892, 170), (908, 176), (920, 190), (926, 212), (921, 232), (927, 250), (942, 268),
        (968, 288), (990, 336), (760, 336), (764, 300), (772, 272), (798, 254), (830, 252), (842, 236), (845, 214)]
WING_L = [(780, 262), (740, 236), (716, 232), (706, 200), (702, 130), (660, 84), (600, 45), (470, 14), (450, 30), (395, 36), (310, 56), (250, 104),
          (204, 126), (198, 168), (255, 160), (318, 142), (322, 164), (278, 184), (244, 208), (204, 250), (212, 262), (262, 240),
          (300, 232), (348, 202), (384, 224), (362, 250), (318, 242), (286, 262), (276, 330), (350, 335), (372, 362), (430, 352), (455, 380), (462, 440), (515, 445), (530, 395),
          (590, 465), (625, 465), (650, 425), (690, 440), (720, 372), (772, 330)]
WING_R = [(985, 300), (1002, 272), (1004, 226), (1040, 206), (1085, 212), (1110, 198), (1160, 190), (1335, 230), (1348, 325), (1306, 345),
          (1290, 420), (1222, 440), (1155, 460), (1152, 528), (1118, 520), (1085, 510), (1058, 480), (1040, 440), (1012, 408), (1000, 350)]
DROP = [(536, 378), (582, 378), (584, 430), (566, 455), (556, 512), (530, 512), (532, 430)]
ARM = [(992, 430), (1030, 450), (1052, 505), (1070, 540), (1094, 572), (1170, 598), (1200, 612), (1226, 604), (1240, 630), (1320, 672), (1396, 724),
       (1385, 732), (1300, 712), (1232, 682), (1212, 690), (1196, 700), (1180, 680), (1184, 658), (1158, 636), (1094, 606), (1078, 618),
       (1060, 602), (1040, 584), (1030, 572), (975, 556), (975, 520), (1020, 535), (1006, 480)]
SHAFT = P.line([(1210, 640), (1267, 670), (1390, 722)], 26)
RAG_A = [(715, 440), (690, 480), (640, 512), (600, 522), (580, 548), (570, 572), (528, 580), (530, 592), (585, 590), (582, 614), (625, 605),
         (655, 575), (700, 545), (730, 520)]
RAG_B = [(700, 600), (640, 625), (590, 652), (560, 645), (545, 618), (518, 606), (518, 640), (535, 672), (560, 690), (600, 706), (650, 694), (705, 680)]
RAG_C = [(700, 672), (640, 704), (560, 728), (510, 752), (466, 806), (478, 814), (520, 790), (548, 775), (572, 780), (543, 815), (548, 838),
         (580, 800), (625, 776), (690, 760), (710, 740)]
BOLT_T = P.line([(1264, 616), (1258, 598), (1268, 582), (1250, 562), (1248, 548), (1262, 532), (1280, 518), (1286, 490)], 34)
BOLT_T = np.maximum(BOLT_T, P.line([(1250, 546), (1226, 538), (1210, 522)], 20))
BOLT_R = P.line([(1308, 636), (1334, 632), (1350, 644), (1350, 672), (1366, 686), (1400, 674), (1424, 696), (1436, 716), (1458, 728),
                 (1458, 752), (1480, 768), (1500, 786)], 36)
BOLT_R = np.maximum(BOLT_R, P.line([(1424, 694), (1448, 674), (1480, 670), (1496, 654), (1514, 650)], 30))
BOLT_S = P.line([(1160, 575), (1184, 594), (1196, 618)], 20)
RING = P.disc(*HALO, 101, 58)

# --- 2. wycinki od najbliższego ---
P.cut("bolt_t", BOLT_T, kind="glow", strokes=0.0)
P.cut("bolt_r", BOLT_R * (1 - P.disc(*WHEEL, 62)), kind="glow", strokes=0.0)
P.cut("bolt_s", BOLT_S, kind="glow", strokes=0.0)
P.cut("hub", np.maximum.reduce([P.disc(*WHEEL, 17), P.line([(1262, 628), (1268, 646)], 10), P.line([(1288, 658), (1300, 648)], 10)]),
      kind="glow", grow=4, soft=1.5, strokes=0.0)
P.cut("wheel", P.disc(*WHEEL, 66, 24), kind="haze", behind=SHAFT, avoid=P.poly(ARM), strokes=0.0)
turn = np.degrees(np.arctan2(P.Y - WHEEL[1], P.X - WHEEL[0]))
gap = np.maximum(*[1 - smooth(22, 30, np.abs((turn - a + 180) % 360 - 180)) for a in (22, 207)])
mend("wheel", WHEEL, np.float32(gap * (P.disc(*WHEEL, 72) > 0)), 72)
P.cut("staff", grown(np.maximum(P.poly(ARM), SHAFT), 5), kind="haze", avoid=grown(BODY, 4))
hood = P.poly(HEAD)
hood = np.maximum.reduce([P.dark(hood, 84), P.disc(903, 210, 17), hood * (P.X > 785) * (P.X < 950) * (P.Y > 262), hood * (P.Y > 296)])
hood = np.float32(blur(hood, 2) > 0.5)  # sama ciemna sylwetka: jasny brzeg mgły jechałby z głową jak obwódka
P.cut("head", hood, edge=0, feather=1.5, avoid=np.maximum(P.disc(*HALO, 101, 60), grown(P.poly(WING_L, WING_R), 4)), behind=P.poly([(740, 285), (1000, 285), (1000, 420), (740, 420)]))
P.cut("halo", P.disc(*HALO, 102, 30) * (P.Y < 262), kind="haze")
mend("halo", HALO, np.float32(smooth(232, 244, P.Y) * (P.disc(*HALO, 104) > 0)), 180)
for name, shape in (("rag_a", RAG_A), ("rag_b", RAG_B), ("rag_c", RAG_C)):
    P.cut(name, grown(P.poly(shape), 4), kind="haze")
P.cut("drop", DROP, kind="haze", avoid=P.poly(WING_L))
P.cut("wing_l", grown(P.poly(WING_L), 4), kind="haze", avoid=BODY)
P.cut("wing_r", grown(P.poly(WING_R), 4), kind="haze", avoid=np.maximum(BODY, P.poly([(990, 400), (1040, 430), (1100, 590), (1000, 560)])))

# --- 3. mapy płyty ---
FRONT = P.poly([(0, 770), (230, 800), (420, 850), (700, 880), (1200, 890), (1672, 850), (1672, 941), (0, 941)])
RUINS = P.poly([(0, 230), (180, 340), (380, 470), (400, 560), (520, 610), (430, 700), (380, 780), (300, 800), (230, 780), (0, 760)],
               [(1410, 620), (1672, 500), (1672, 880), (1310, 860), (1310, 690)], [(1400, 440), (1520, 440), (1500, 560), (1410, 590)])
WINDOWS = P.poly([(80, 40), (200, 40), (200, 350), (80, 320)], [(260, 300), (335, 300), (335, 450), (260, 420)],
                 [(1400, 90), (1560, 90), (1590, 440), (1420, 480)], [(1535, 630), (1640, 630), (1640, 860), (1535, 860)],
                 [(60, 490), (165, 490), (165, 760), (60, 760)], [(215, 570), (300, 570), (300, 800), (215, 800)])
WINGS, STAFF = P.poly(WING_L, WING_R), P.poly(ARM)
HEM = P.poly([(1010, 640), (1070, 650), (1150, 740), (1185, 800), (1200, 880), (1090, 880), (1060, 790)])
P.depth(0.2, 0.45, [(0.35, np.maximum(RUINS, WINDOWS)), (0.45, WINGS), (0.57, BODY), (0.9, FRONT)])
P.breathe(np.maximum.reduce([BODY, WINGS, STAFF, RING]), x=870, still_y=(560, 800), sides=0.5)
P.sway(HEM, (1010, 620), (1180, 850), x=1.0, y=0.5)
P.sway(P.poly([(700, 640), (800, 690), (720, 800), (620, 860), (560, 880), (600, 790)]), (800, 640), (600, 860), x=1.0, y=0.5)
SKY = P.poly([(200, 0), (1400, 0), (1400, 200), (1000, 210), (960, 120), (790, 130), (700, 240), (700, 90), (500, 0)])
HAZE = P.poly([(430, 400), (680, 420), (560, 600), (430, 560)], [(430, 690), (520, 690), (480, 760), (640, 800), (640, 880), (400, 860)],
              [(1050, 560), (1180, 640), (1300, 740), (1300, 870), (1200, 870), (1170, 760), (1010, 640)], [(1060, 510), (1290, 440), (1400, 440), (1400, 620)])
P.mist(up=HAZE, side=np.maximum(SKY, FRONT * 0.6), hold=[grown(BODY, 10), RUINS, WINDOWS], dark=0.0, low=14, high=34)
P.shine(1 - np.maximum(FRONT, BODY))
P.glow(P.poly([(922, 312), (934, 330), (943, 346), (932, 368), (922, 380), (912, 362), (904, 346), (912, 330)]))
P.smoke_room((FRONT, 0.35), (BODY, 0.3))

P.save(OUT)
