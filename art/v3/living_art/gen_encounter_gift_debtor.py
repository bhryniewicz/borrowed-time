# Dar: dłużnik (encounter_gift_debtor_bg) – wycinki i mapy ożywionej ilustracji. Oryginał tylko czytany.
#   python3 art/v3/living_art/gen_encounter_gift_debtor.py [<katalog na podglądy>]
# Starzec chwieje się na nogach, w dłoni laska i przywiązana sakiewka; za nim łańcuchy, wokół fioletowa mgła.
import sys

import cv2
import numpy as np

from kit import Picture, blur, fill_in, grown, smooth

P = Picture("encounter_gift_debtor_bg")
OUT = sys.argv[1] if len(sys.argv) > 1 else None

# --- 1. obrysy (px ilustracji) ---
HEAD = [(447, 285), (449, 276), (456, 270), (472, 270), (484, 261), (496, 248), (503, 240), (516, 230), (528, 229),
        (544, 234), (560, 247), (568, 264), (577, 288), (585, 309), (593, 328), (595, 342), (588, 352), (571, 353),
        (560, 350), (545, 340), (530, 331), (512, 326), (498, 328), (470, 345), (452, 340)]
PURSE = [(612, 568), (643, 568), (645, 579), (652, 594), (663, 606), (670, 626), (668, 636), (674, 656), (673, 678),
         (667, 692), (656, 702), (640, 708), (609, 708), (590, 700), (580, 688), (576, 671), (580, 648), (585, 626),
         (597, 608), (602, 592)]
STAFF = [(590, 871), (607, 873), (626, 706), (639, 566), (624, 566), (609, 706)]
ARM = [(548, 452), (560, 436), (580, 431), (597, 449), (612, 464), (624, 474), (637, 491), (640, 507), (652, 519),
       (659, 536), (655, 556), (646, 566), (645, 576), (610, 576), (597, 564), (596, 548), (602, 538), (599, 531),
       (590, 538), (582, 532), (560, 530), (544, 500)]
HEM = [(482, 560), (555, 560), (556, 600), (562, 650), (563, 700), (570, 740), (574, 790), (575, 812), (569, 822),
       (556, 812), (548, 794), (532, 822), (517, 822), (508, 814), (494, 818), (494, 800), (512, 780), (512, 760),
       (502, 740), (482, 715)]
TAIL = [(345, 610), (286, 618), (270, 636), (260, 660), (248, 690), (242, 706), (262, 718), (274, 728), (272, 758),
        (284, 768), (292, 777), (306, 766), (314, 752), (330, 737), (345, 730)]
AREA = P.poly([(236, 575), (236, 480), (246, 440), (258, 380), (300, 352), (322, 330), (345, 285), (420, 268), (446, 278),
               (560, 340), (584, 380), (576, 404), (602, 436), (594, 454), (584, 540), (580, 575), (566, 592), (556, 580),
               (580, 815), (600, 858), (360, 852), (336, 795), (236, 800), (236, 712), (270, 640), (268, 580)])
GROUND = P.poly([(0, 250), (110, 262), (155, 280), (160, 400), (188, 430), (190, 550), (232, 570), (232, 700), (258, 715),
                 (260, 790), (350, 800), (372, 850), (500, 858), (605, 872), (860, 896), (1100, 941), (0, 941)])
LEGS = P.poly([(338, 735), (420, 660), (500, 680), (540, 730), (540, 790), (500, 812), (482, 840), (500, 858), (370, 856), (336, 800)])
ARCH = P.poly([(200, 0), (1040, 0), (1060, 210), (1150, 380), (1222, 420), (1225, 560), (1050, 760), (820, 740), (690, 765),
               (690, 870), (690, 610), (815, 540), (800, 440), (815, 360), (812, 260), (780, 200), (680, 150), (520, 110),
               (400, 100), (330, 130), (290, 210), (280, 370), (200, 560)])
RIGHT = P.poly([(860, 896), (1010, 830), (1010, 780), (1130, 740), (1130, 680), (1200, 650), (1200, 580), (1280, 550),
                (1280, 400), (1672, 290), (1672, 941), (1000, 941)])
PILLARS = P.poly([(1290, 0), (1382, 0), (1382, 400), (1290, 400)], [(1535, 0), (1642, 0), (1642, 320), (1535, 350)])
SHOULDERS = P.poly([(430, 285), (470, 300), (520, 318), (556, 340), (566, 356), (590, 420), (430, 420)])

# --- 2. wycinki od najbliższego widza ---
body = np.maximum(P.dark(AREA, 50), P.poly([(300, 380), (540, 360), (560, 420), (545, 600), (470, 740), (350, 700),
                                            (290, 600)]))
staff = P.poly(STAFF)
P.cut("head", HEAD, behind=SHOULDERS)
P.cut("purse", PURSE, behind=np.maximum(staff, P.poly(ARM)))
P.cut("staff", staff, behind=GROUND)
P.cut("arm", ARM, behind=body * (P.X < 578))
hem = P.poly(HEM)
P.cut("hem", hem, behind=LEGS, avoid=GROUND)
P.cut("tail", TAIL, behind=np.maximum(LEGS, GROUND))
# tułów: wszystko, co z postaci zostało ciemne na płycie po zdjęciu głowy, ręki i poł płaszcza
left = blur(cv2.cvtColor(np.uint8(P.plate), cv2.COLOR_BGR2GRAY), 1.2)
trunk = np.float32(left < 52) * np.maximum.reduce([AREA, P.poly(HEAD), P.poly(ARM)]) * (P.Y < 800) * (1 - GROUND)
trunk = cv2.morphologyEx(np.uint8(trunk), cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8))
trunk = np.float32(cv2.morphologyEx(trunk, cv2.MORPH_OPEN, np.ones((5, 5), np.uint8)))
P.cut("trunk", trunk, avoid=np.maximum(LEGS, GROUND))
# brzeg wycinków w barwie ich wnętrza: w ruchu, na ściemniałej mgle, nie świeci jasna obwódka
# (postać ma jasność do ~52, mgła za nią od ~70)
light = cv2.cvtColor(np.uint8(P.art), cv2.COLOR_BGR2GRAY)
for i, (name, rgb, a) in enumerate(P.layers):
    a = a * (1 - smooth(54, 72, np.float32(light)))
    core = grown((a > 0.97) & (light < 53), -2)
    k = blur(1 - grown(core, 1), 1)[..., None]
    P.layers[i] = (name, rgb * (1 - k) + fill_in(rgb, 1 - core) * k, a)
P.cut("chain_a", P.line([(666, 130), (666, 350)], 46), kind="haze")
P.cut("chain_b", P.line([(762, 185), (762, 474)], 42), kind="haze")

# --- 3. mapy ---
P.depth(0.18, 0.45, [(0.32, ARCH), (0.55, grown(body, 30)), (0.62, GROUND), (0.5, RIGHT * 1.0)])
P.breathe(np.maximum(body, P.poly(HEAD)), x=420, still_y=(480, 720), reach=30)
P.sway(P.line([(540, 130), (560, 180), (590, 200), (620, 165), (632, 138)], 24), (585, 125), (585, 205), x=1.0, y=0.5)
fog = P.poly([(232, 0), (815, 0), (815, 560), (690, 620), (690, 890), (232, 890)])
P.mist(up=np.maximum(fog, P.poly([(110, 0), (205, 0), (205, 560), (160, 400)])),
       side=P.poly([(1040, 0), (1290, 0), (1290, 560), (1225, 560), (1150, 380)]),
       hold=[GROUND, grown(LEGS, 6), ARCH, RIGHT, PILLARS])
# za połami i laską mgła nie ciemnieje, bo ich sylwetka ginęłaby w tle
LOW = P.poly([(200, 560), (700, 560), (700, 900), (200, 900)])
P.shine((1 - GROUND) * (1 - RIGHT) * (1 - PILLARS) * (1 - LEGS) * (1 - LOW), soft=24)
P.smoke_room((GROUND, 0.72), (grown(LEGS, 4), 0.85), (RIGHT, 0.6), (ARCH, 0.35), (PILLARS, 0.6))
P.save(OUT)
