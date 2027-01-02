# Mapy i wycinki ożywionej ilustracji „Dar: kurier” (encounter_gift_courier). Ilustracji NIE zmienia, tylko ją czyta.
#   python3 art/v3/living_art/gen_encounter_gift_courier.py [<katalog na podglądy>]
# Wycinki: dłonie na pasach, kaptur, chusta, tułów, plecak, zrolowany tobół na plecaku, łańcuchy w bramie i na filarze.
import sys

import numpy as np

from kit import Picture, blur, grown, smooth

P = Picture("encounter_gift_courier_bg")
OUT = sys.argv[1] if len(sys.argv) > 1 else None

# --- sylwetka kuriera na tle mgły (brzeg z jasności) ---
AREA = P.poly([(172, 590), (172, 395), (192, 280), (262, 256), (400, 268), (458, 240), (520, 290), (600, 430),
               (602, 560), (560, 575), (620, 815), (600, 850), (330, 850), (320, 762), (276, 712), (262, 640), (262, 592)])
SIL = P.dark(AREA, 68)
ALL = grown(SIL, 5)

# --- granice ciemne na ciemnym: obrysy z rysunku ---
PACK = P.poly([(160, 600), (160, 250), (408, 250), (414, 294), (432, 306), (432, 560), (300, 590)])
ROLL = P.poly([(271, 296), (274, 258), (338, 262), (343, 284), (342, 300), (334, 312), (318, 317), (298, 314), (278, 303)])
TORSO = P.poly([(335, 346), (366, 340), (400, 350), (430, 356), (508, 358), (519, 349), (540, 340), (610, 420), (610, 560), (620, 800), (270, 800),
                (240, 604), (284, 596), (281, 582), (274, 562), (272, 545), (267, 528), (265, 500), (267, 470), (279, 440), (297, 415), (305, 388), (318, 362)])
HEAD = P.poly([(417, 290), (424, 262), (456, 240), (500, 250), (524, 320), (516, 345), (506, 374), (484, 396), (462, 406),
               (440, 396), (412, 388), (400, 365), (397, 335), (404, 308)])
SCARF = P.poly([(402, 436), (404, 404), (424, 374), (462, 404), (512, 366), (512, 440), (486, 490), (458, 524), (428, 486)])
HAND_L = P.poly([(334, 349), (366, 342), (386, 368), (394, 392), (402, 394), (407, 420), (405, 438), (394, 448), (388, 462),
                 (380, 462), (372, 452), (352, 460), (344, 444), (352, 424), (370, 394), (356, 366)])
HAND_R = P.poly([(520, 356), (548, 372), (548, 394), (558, 410), (557, 440), (544, 458), (526, 464), (522, 444), (512, 424),
                 (512, 404), (522, 392)])
PACK_FULL = np.maximum(SIL * PACK, P.poly([(300, 300), (400, 292), (432, 304), (432, 560), (290, 580)]))
LOAD = PACK_FULL * (1 - P.poly([(268, 240), (342, 240), (344, 296), (300, 302), (270, 299)]))  # plecak bez tobołu
BODY = np.maximum(SIL * TORSO, P.poly([(430, 350), (520, 356), (520, 480), (380, 480)]))

# --- wycinki od najbliższego ---
P.cut("hand_l", HAND_L, edge=0, feather=1.5, grow=4)
P.cut("hand_r", HAND_R * grown(SIL, 2), edge=0, feather=1.5, grow=4, behind=SIL)
P.cut("head", HEAD * grown(SIL, 2), behind=np.maximum(PACK_FULL, BODY), avoid=ALL)
P.cut("scarf", SCARF, edge=0, feather=1.5, grow=4)
P.cut("torso", TORSO * grown(SIL, 2), behind=PACK_FULL, avoid=ALL)
P.cut("roll", ROLL * grown(SIL, 2), behind=LOAD, avoid=ALL)
P.cut("pack", grown(LOAD, 2), avoid=ALL)
P.cut("loop", P.poly([(572, 170), (624, 170), (624, 246), (636, 236), (634, 214), (668, 214), (682, 240), (668, 290), (625, 306),
                      (585, 290), (572, 250)]), kind="haze")
P.cut("chain", P.poly([(676, 244), (724, 244), (728, 395), (672, 395)]), kind="haze")
P.cut("hang", P.poly([(796, 0), (850, 0), (852, 196), (796, 196)]), kind="glow", guide="columns")

# --- mapy tego, co zostaje na płycie ---
ARCH = P.poly([(140, 900), (140, 200), (190, 110), (300, 70), (600, 85), (720, 180), (775, 260), (770, 380), (785, 700),
               (770, 760), (960, 780), (840, 860), (600, 866), (560, 860)])
FRONT = P.poly([(0, 850), (420, 852), (700, 868), (1040, 886), (1130, 941), (0, 941)])
STAIRS = P.poly([(0, 0), (64, 0), (160, 170), (150, 560), (200, 590), (204, 652), (265, 660), (262, 720), (330, 765), (340, 860),
                 (0, 860)])
RIGHT = P.poly([(1671, 360), (1560, 410), (1550, 530), (1335, 600), (1330, 740), (1190, 770), (1050, 720), (950, 790),
                (840, 850), (1130, 941), (1671, 941)])
PILLAR = P.poly([(600, 0), (1020, 0), (1060, 190), (1060, 290), (1330, 350), (1430, 460), (1430, 560), (1190, 760), (780, 790),
                 (770, 300), (700, 150), (600, 90)])
WINDOW = P.poly([(1092, 500), (1140, 478), (1188, 500), (1190, 650), (1092, 690)])
LEGS = P.poly([(262, 590), (545, 560), (604, 800), (582, 865), (330, 865), (330, 770), (262, 710)])
P.depth(0.2, 0.42, [(0.48, PILLAR), (0.2, WINDOW), (0.56, np.maximum(ALL, LEGS)), (0.66, STAIRS), (0.62, RIGHT), (0.8, FRONT)])
P.breathe(ALL, x=430, still_y=(540, 720))
P.sway(P.poly([(520, 640), (562, 640), (606, 806), (590, 815), (540, 800)]), (530, 650), (595, 805), x=1, y=0.15, waves=0.3)
LOW = LEGS * (P.Y > 655)  # wyżej postać jest wycięta, a pod nią jest domalowana mgła – też ma żyć
HOLD = [LOW, FRONT, STAIRS, P.poly([(200, 90), (250, 90), (245, 330), (200, 330)]), P.poly([(590, 415), (690, 405), (690, 640),
        (590, 640)]), P.poly([(715, 410), (790, 410), (790, 700), (715, 700)]), P.poly([(590, 635), (745, 635), (745, 745), (590, 745)])]
P.mist(up=ARCH, side=1.0 * (P.Y > 740) * (P.X > 590), hold=HOLD)
LIT = smooth(26, 60, blur(P.plate.max(-1), 3))  # jaśnieje i gaśnie tylko mgła, nie kamień
P.shine(LIT * (1 - np.maximum.reduce([LOW, FRONT, STAIRS, PILLAR * (1 - WINDOW), RIGHT])))
P.glow(ARCH * (1 - np.maximum.reduce([LOW, STAIRS, FRONT])))
P.smoke_room((FRONT, 0.55), (STAIRS, 0.85), (P.poly([(770, 0), (1060, 0), (1060, 680), (785, 700), (770, 300), (560, 90), (560, 0)]), 0.85))

P.save(OUT)
