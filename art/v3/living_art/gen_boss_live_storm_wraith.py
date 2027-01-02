# Ożywiona ilustracja bossa: Burzowa Zjawa (boss_splash_storm_wraith). Mapy i wycinki dla LivingArt,
# dane: data/living_art/boss_splash_storm_wraith.json. Ilustracji nie zmienia. Uruchomienie z katalogu gry:
#   python3 art/v3/living_art/gen_boss_live_storm_wraith.py [<katalog na podglądy warstwy.png i mapy.png>]
import sys

import cv2
import numpy as np

from kit import Picture, blur, register

P = Picture("boss_splash_storm_wraith")
OUT = sys.argv[1] if len(sys.argv) > 1 else None

# --- 1. obrysy (px ilustracji) ---
UP = [(733, 130), (724, 110), (728, 90), (719, 72), (694, 75), (685, 64), (677, 46), (684, 32), (676, 20)]
LEFT = [(733, 130), (708, 121), (692, 126), (675, 116), (657, 124), (653, 142), (640, 154), (632, 162), (631, 174)]
HEAD = [(800, 190), (790, 150), (800, 118), (825, 85), (880, 72), (915, 90), (925, 130), (960, 145), (1010, 125), (1022, 165), (1000, 205),
        (950, 210), (935, 240), (935, 285), (905, 310), (835, 310), (770, 262), (765, 205)]
COIL = [(716, 156), (719, 143), (735, 130), (755, 124), (770, 128), (778, 140), (776, 151), (772, 155), (781, 178), (795, 175), (802, 180),
        (805, 194), (790, 212), (760, 212), (756, 196), (744, 181), (737, 171), (726, 170), (718, 163)]
RING = [(752, 206), (740, 196), (722, 188), (703, 182), (680, 187), (660, 197), (646, 213), (637, 235), (638, 260), (648, 278), (662, 289),
        (681, 295), (683, 302), (673, 309), (671, 320), (684, 324), (704, 318), (722, 312), (727, 290), (738, 272), (770, 260), (775, 250),
        (758, 238), (745, 233), (760, 222), (764, 206)]
RING_HOLES = [[(657, 236), (668, 215), (686, 205), (704, 203), (720, 210), (727, 216), (714, 226), (712, 239), (719, 242), (710, 254),
               (711, 261), (702, 268), (692, 264), (685, 278), (672, 270), (661, 258)], [(729, 231), (736, 221), (742, 229), (733, 232)]]
TAIL_A = [(712, 322), (650, 332), (600, 312), (570, 306), (525, 322), (508, 372), (524, 374), (545, 340), (590, 334), (625, 362), (680, 366), (712, 352)]
TAIL_B = [(625, 404), (560, 414), (505, 402), (440, 402), (345, 428), (316, 470), (326, 535), (350, 548), (362, 512), (398, 560), (425, 578),
          (424, 540), (396, 500), (364, 484), (386, 456), (430, 448), (478, 428), (520, 470), (560, 474), (590, 440), (625, 436)]
TAIL_C = [(650, 505), (600, 520), (555, 540), (530, 566), (470, 576), (420, 590), (430, 612), (500, 618), (565, 600), (580, 556), (640, 546)]
CLAWS = [(810, 600), (760, 618), (712, 632), (684, 650), (658, 664), (636, 686), (626, 712), (634, 720), (648, 700), (666, 692), (657, 715),
         (656, 750), (664, 776), (690, 802), (700, 800), (688, 780), (686, 750), (704, 732), (750, 708), (810, 690)]
ARM_R = [(1030, 480), (1062, 530), (1110, 544), (1138, 560), (1140, 538), (1195, 548), (1232, 585), (1236, 625), (1215, 650), (1196, 660),
         (1180, 700), (1128, 708), (1126, 690), (1164, 672), (1190, 630), (1212, 620), (1205, 585), (1170, 585), (1162, 620), (1140, 662),
         (1112, 660), (1098, 615), (1075, 575), (1030, 570)]
CAGE = [(1196, 214), (1230, 214), (1262, 250), (1268, 300), (1268, 375), (1240, 392), (1232, 420), (1208, 420), (1200, 390), (1168, 376),
        (1170, 255)]
BODY = P.poly([(800, 110), (900, 90), (945, 200), (950, 290), (1000, 420), (1050, 440), (1080, 570), (1030, 680), (950, 720), (880, 800), (700, 800),
               (620, 720), (700, 640), (590, 560), (620, 440), (560, 420), (600, 330), (720, 300), (760, 210)])

# --- 2. wycinki od najbliższego ---
P.cut("bolt_up", P.line(UP, 34), kind="glow", avoid=P.poly(COIL), strokes=0.0)
P.cut("bolt_l", P.line(LEFT, 30), kind="glow", avoid=P.poly(COIL), strokes=0.0)
P.cut("head", HEAD, kind="glow", avoid=np.maximum(BODY, P.poly(COIL)))
P.cut("arm_r", ARM_R, kind="glow", avoid=BODY)
P.cut("claws", CLAWS, kind="haze", avoid=P.poly([(790, 560), (900, 560), (900, 720), (760, 720)]))
for name, shape in (("tail_a", TAIL_A), ("tail_b", TAIL_B), ("tail_c", TAIL_C)):
    P.cut(name, shape, kind="glow", avoid=BODY)
P.cut("coil", COIL, edge=2)
P.cut("ring", P.poly(RING) * (1 - P.poly(*RING_HOLES)), edge=2, avoid=P.poly(COIL))
P.cut("cage", CAGE, kind="haze")

# --- 3. mapy płyty ---
FRONT = P.poly([(0, 620), (230, 640), (380, 730), (540, 830), (760, 900), (1000, 900), (1200, 890), (1400, 800), (1672, 790), (1672, 941), (0, 941)])
RUINS = P.poly([(0, 0), (340, 0), (340, 290), (470, 390), (250, 440), (250, 640), (0, 640)],
               [(1370, 90), (1500, 0), (1672, 0), (1672, 800), (1200, 890), (1200, 760), (1310, 740), (1310, 600), (1180, 470), (1310, 330)],
               [(1000, 780), (1060, 780), (1060, 850), (1000, 850)], [(1128, 340), (1150, 340), (1150, 480), (1128, 480)])
CHAINS = P.poly([(1194, 0), (1222, 0), (1232, 130), (1290, 200), (1375, 225), (1375, 252), (1300, 245), (1230, 180), (1230, 220), (1198, 220)])
LIMBS = P.poly(TAIL_A, TAIL_B, TAIL_C, ARM_R, CLAWS)
RING_R = P.poly([(930, 280), (970, 280), (1000, 320), (995, 360), (965, 405), (940, 395)])
P.depth(0.2, 0.45, [(0.35, RUINS), (0.57, np.maximum(BODY, LIMBS)), (0.52, P.poly(RING)), (0.9, FRONT)])
P.breathe(np.maximum.reduce([BODY, LIMBS, RING_R, P.poly(COIL, RING)]), x=870, still_y=(620, 830), sides=0.5)
P.sway(P.poly([(940, 600), (1040, 590), (1080, 700), (1090, 800), (1040, 800), (960, 800), (920, 720)]), (980, 590), (1010, 790), x=1.0, y=0.4, soft=14, reach=40)
SKY = P.poly([(345, 0), (1190, 0), (1190, 330), (1020, 400), (1010, 250), (1010, 110), (900, 60), (780, 100), (640, 300), (480, 370), (345, 270)],
             [(1235, 0), (1490, 0), (1360, 130), (1360, 210), (1240, 130)])
VEIL = P.poly([(500, 640), (680, 620), (630, 740), (700, 810), (560, 860), (430, 760)], [(700, 780), (880, 690), (940, 720), (940, 860), (740, 880)],
              [(940, 560), (1050, 560), (1100, 680), (1100, 800), (930, 800)], [(590, 440), (700, 420), (700, 620), (600, 620)],
              [(860, 400), (1040, 430), (1050, 560), (930, 560)], [(270, 620), (420, 600), (500, 760), (380, 740)])
P.mist(up=VEIL, side=np.maximum(SKY, FRONT * 0.6), hold=[RUINS, CHAINS], dark=0.0, low=14, high=34)
P.shine(1 - np.maximum(FRONT, BODY))
P.glow(P.poly([(822, 280), (860, 300), (910, 270), (935, 300), (945, 380), (1000, 440), (1050, 480), (1055, 545), (1010, 560), (1010, 630),
               (980, 620), (930, 520), (900, 440), (850, 340)]), soft=12)
P.smoke_room((FRONT, 0.35), (P.poly(HEAD), 0.4))

P.save(OUT)

# --- 4. piorun łańcuchowy: te same namalowane wyładowania (bolt_up, bolt_l) ułożone od punktu do punktu.
# W spoczynku niewidoczny (alpha 0), dlatego zapisany poza złożeniem płyty. ---
STROKE, ENDS = {}, {"bolt_up": UP[1:], "bolt_l": LEFT[1:]}  # bez rozbłysku przy izolatorze: na złączach robił groty strzał
for n, rgb, a in P.layers[:2]:
    a = a * blur(P.line(ENDS[n], 22), 3)
    STROKE[n] = np.dstack([rgb * a[..., None], a * 255]).astype(np.float32)


def strike(name, points, turns):
    """Odcinek łamanej = jedno namalowane wyładowanie obrócone i powiększone; `turns`: które i czy odbite lustrem."""
    sumed = np.zeros((P.H, P.W, 4), np.float32)
    for a, b, (src, flip) in zip(points, points[1:], turns):
        p, q = (np.float32(v) for v in (ENDS[src][0], ENDS[src][-1]))
        a, b = np.float32(a), np.float32(b)
        side = lambda v, s: np.float32([-v[1], v[0]]) * s
        M = cv2.getAffineTransform(np.float32([p, q, p + side(q - p, 1)]), np.float32([a, b, a + side(b - a, -1 if flip else 1)]))
        sumed = np.maximum(sumed, cv2.warpAffine(STROKE[src], M, (P.W, P.H), flags=cv2.INTER_CUBIC))
    a = np.clip(sumed[..., 3] / 255, 0, 1)
    rgb = np.clip(sumed[..., :3] / np.maximum(a, 0.02)[..., None], 0, 255)
    a = np.where(a < 0.012, 0, a)
    ys, xs = np.flatnonzero((a > 0.004).any(1)), np.flatnonzero((a > 0.004).any(0))
    x, y, x1, y1 = max(xs[0] - 6, 0), max(ys[0] - 6, 0), min(xs[-1] + 7, P.W), min(ys[-1] + 7, P.H)
    P._put(EXTRA, name, np.uint8(np.dstack([rgb, a * 255])[y:y1, x:x1] + 0.5), ".png", box=[int(v) for v in (x, y, x1 - x, y1 - y)])


EXTRA = []
strike("zap_cage", [(740, 128), (905, 62), (1065, 128), (1206, 222)], [("bolt_up", False), ("bolt_l", True), ("bolt_up", True)])
strike("zap_gear", [(1222, 405), (1330, 520), (1482, 600)], [("bolt_up", False), ("bolt_l", False)])
strike("zap_tower", [(733, 130), (580, 92), (425, 150), (262, 232)], [("bolt_up", True), ("bolt_l", False), ("bolt_up", False)])
register(EXTRA)
