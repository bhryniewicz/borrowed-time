# Brama Piekła (floor_gate_hell, plansza wejścia na piętro): wycinki i mapy ożywionej ilustracji. Oryginał tylko czytany.
#   python3 art/v3/living_art/gen_floor_gate_hell.py [<katalog na podglądy>]
# Dwa łańcuchy wiszą na obu końcach, więc kołyszą się zwisem (skala w pionie od linii zaczepów); żar w bramie pulsuje.
import sys

import cv2
import numpy as np

from kit import Picture, blur, grown, smooth

P = Picture("floor_gate_hell")
OUT = sys.argv[1] if len(sys.argv) > 1 else None

LEFT = [(618, 372), (632, 387), (652, 400), (672, 409), (690, 412), (712, 411), (735, 403), (755, 390), (775, 376)]
RIGHT = [(1252, 338), (1272, 352), (1295, 365), (1322, 377), (1350, 385), (1378, 387), (1405, 381), (1430, 370), (1456, 358)]
GATE = P.poly([(948, 300), (965, 265), (1000, 248), (1045, 255), (1064, 300), (1074, 380), (1078, 560), (1030, 576), (980, 574), (932, 560),
               (938, 420)])
STAIRS = P.poly([(0, 790), (150, 760), (265, 700), (265, 620), (380, 620), (385, 690), (580, 670), (680, 630), (770, 635), (805, 595),
                 (890, 572), (960, 562), (1030, 578), (1100, 595), (1120, 660), (1060, 690), (1110, 750), (1140, 850), (1175, 941), (0, 941)])

P.cut("chain_l", P.line(LEFT, 32), kind="haze")
P.cut("chain_r", P.line(RIGHT, 32), kind="haze")

light = blur(cv2.cvtColor(np.uint8(P.art), cv2.COLOR_BGR2GRAY), 2)
ROCKS = smooth(36, 28, np.float32(light))
P.depth(0.15, 0.45, [(0.35, GATE), (0.42, ROCKS * smooth(150, 380, P.Y)), (0.72, STAIRS)])
P.flame(GATE * (P.Y > 400), (1000, 578), (1000, 420), x=0.5, y=1.0, soft=8, reach=4)
ALL = np.ones_like(light)
LOW = P.poly([(150, 420), (900, 420), (900, 600), (640, 640), (380, 690), (380, 620), (250, 640), (160, 760), (0, 790), (0, 600)],
             [(1100, 590), (1672, 380), (1672, 900), (1180, 941), (1120, 700)])
P.mist(side=LOW, up=(1 - LOW) * (1 - STAIRS) * ALL, hold=[STAIRS, ROCKS, grown(GATE, 6) * (1 - GATE)], dark=0.78, low=12, high=30)
P.shine((1 - STAIRS) * (1 - 0.8 * ROCKS), soft=14)
P.glow(GATE * smooth(40, 95, np.float32(light)), soft=6)
P.smoke_room((ROCKS * (1 - STAIRS), 0.3))
P.save(OUT)
