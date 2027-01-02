# Zakład diabła (encounter_wager_bg) – wycinki i mapy ożywionej ilustracji. Oryginał tylko czytany.
#   python3 art/v3/living_art/gen_encounter_wager.py [<katalog na podglądy>]
# Demon za stołem: moneta z poświatą, dłoń, przedramię, głowa; stosy monet na blacie, widownia za mgłą, wskazówki zegara.
import sys

import numpy as np

from kit import Picture, blur, grown

P = Picture("encounter_wager_bg")
OUT = sys.argv[1] if len(sys.argv) > 1 else None

# --- 1. obrysy (px ilustracji) ---
HAND = [(608, 398), (622, 402), (638, 397), (652, 405), (668, 422), (672, 446), (676, 462), (669, 478), (660, 494),
        (649, 506), (647, 530), (616, 530), (615, 505), (612, 480), (611, 470), (606, 450), (606, 434), (618, 433),
        (624, 424), (632, 419), (622, 416), (610, 410)]
ARM = [(562, 588), (571, 572), (578, 556), (594, 538), (600, 524), (607, 510), (617, 493), (650, 493),
       (651, 506), (647, 522), (657, 533),
       (670, 556), (667, 580), (661, 602), (651, 616), (651, 640), (639, 660), (633, 678), (626, 692), (540, 692),
       (550, 640)]
HEAD = [(332, 262), (336, 240), (348, 222), (364, 213), (380, 216), (382, 228), (368, 228), (361, 240), (361, 256),
        (369, 266), (386, 274), (402, 284), (410, 284), (408, 272), (418, 268), (432, 276), (443, 290), (456, 300),
        (466, 313), (471, 312), (471, 294), (477, 280), (489, 262), (494, 246), (506, 246), (505, 290), (503, 328),
        (492, 343), (476, 354), (472, 374), (462, 380), (458, 394), (446, 410), (438, 432), (424, 440), (412, 446),
        (376, 448), (364, 400), (354, 362), (344, 336), (340, 322), (348, 315), (366, 328), (370, 318), (352, 302),
        (338, 284)]
STACK_A = [(684, 620), (694, 611), (716, 608), (736, 611), (745, 622), (745, 690), (688, 690)]
STACK_B = [(742, 638), (752, 631), (772, 628), (792, 634), (800, 646), (799, 692), (741, 692)]
STACK_C = [(645, 670), (654, 662), (672, 658), (690, 662), (694, 689), (650, 689)]
CROWD_A = [(644, 350), (646, 300), (658, 268), (694, 268), (698, 300), (694, 350)]
CROWD_B = [(694, 350), (694, 306), (702, 280), (730, 280), (744, 320), (744, 350)]
TRUNK = P.poly([(130, 690), (130, 560), (210, 410), (270, 335), (325, 347), (353, 358), (392, 392), (418, 438), (537, 484), (500, 518), (540, 560),
                (562, 588), (590, 600), (610, 690)])
TABLE = P.poly([(0, 655), (240, 672), (620, 686), (800, 692), (960, 750), (960, 800), (850, 830), (850, 941), (0, 941)])
SEAT = P.poly([(0, 235), (130, 265), (185, 420), (185, 690), (0, 690)])
FRONT = P.X * 0
for part in (TRUNK, TABLE, SEAT, P.poly(ARM), P.poly(HAND), P.poly(HEAD)):
    FRONT = FRONT + part * (1 - FRONT)
PILLARS = P.poly([(540, 0), (648, 0), (648, 330), (600, 330), (540, 330)], [(745, 0), (1045, 0), (1045, 380), (1172, 400), (1172, 700), (880, 660),
                 (880, 520), (935, 380), (900, 260), (830, 245), (800, 300), (840, 420), (835, 660), (755, 660)],
                 [(60, 0), (190, 0), (260, 90), (258, 220), (195, 420), (60, 240)])
RIGHT = P.poly([(1180, 580), (1290, 640), (1300, 450), (1620, 360), (1605, 180), (1672, 120), (1672, 941), (1180, 941)])
CLOCK = P.disc(1238, 120, 200)

# --- 2. wycinki od najbliższego widza ---
P.cut("coin", P.disc(626, 389, 75), behind=P.poly(HAND), kind="glow")
# w locie poświata ma być cała: dół monety i blasku (za palcami) to odbicie góry, bez odcisku dłoni
name, rgb, alpha = P.layers[-1]
flip = np.clip(2 * 389 - np.arange(alpha.shape[0]), 0, alpha.shape[0] - 1)
k = blur(np.float32((P.Y > 396) * (abs(P.X - 626) < 90) * (P.Y < 470)), 2.5)
P.layers[-1] = (name, rgb * (1 - k[..., None]) + rgb[flip] * k[..., None], alpha * (1 - k) + alpha[flip] * k)
# po zdjęciu blasku dłoń zostaje fioletowa z żółtym palcem – wyrównanie do barwy jej nieoświetlonej części
palm = P.plate[470:500, 622:655].reshape(-1, 3).mean(0)
grey = P.plate.mean(-1, keepdims=True)
tone = palm * np.clip(grey / palm.mean(), 0.9, 1.35)
k = blur(P.poly(HAND), 1.5)[..., None] * np.clip((468 - P.Y) / 20, 0, 1)[..., None]
k = k * np.clip((95 - grey) / 30, 0, 1) * np.where(P.Y < 416, 0.6, 0.9)[..., None]
P.plate = P.plate * (1 - k) + tone * k
P.cut("hand", HAND, behind=P.poly(ARM))
P.cut("arm", ARM, behind=TRUNK)
P.cut("stack_a", STACK_A, behind=TABLE)
P.cut("stack_b", STACK_B, behind=TABLE)
P.cut("stack_c", STACK_C, behind=TABLE)
P.cut("head", HEAD, avoid=TRUNK, behind=TRUNK)
P.cut("crowd_a", CROWD_A, kind="haze")
P.cut("crowd_b", CROWD_B, kind="haze")
P.cut("minute", P.line([(1244, 92), (1290, 114), (1342, 142)], 44), kind="haze")
P.cut("hour", P.line([(1232, 92), (1212, 100), (1190, 122)], 44), kind="haze")

# --- 3. mapy tego, co zostaje na płycie ---
P.depth(0.15, 0.42, [(0.25, PILLARS), (0.45, SEAT), (0.55, grown(TRUNK, 20)), (0.62, TABLE), (0.5, RIGHT)])
P.breathe(TRUNK, x=380, still_y=(500, 665), reach=24)
# wąski prześwit za dłonią: słabszy bieg, inaczej mgła ciągnie tam ciemną smugę z filaru
NARROW = 1 - 0.65 * np.clip((P.X - 620) / 50, 0, 1)
P.mist(up=P.poly([(185, 690), (185, 0), (750, 0), (750, 690)]) * NARROW, side=1.0 * (P.X > 750),
       hold=[FRONT, PILLARS, RIGHT, CLOCK])
P.shine((1 - FRONT) * (1 - PILLARS) * (1 - RIGHT), soft=20)
P.smoke_room((FRONT, 0.75), (RIGHT, 0.6), (PILLARS, 0.45))

# --- 4. zapis plików i wpisów w data/assets.json ---
P.save(OUT)
