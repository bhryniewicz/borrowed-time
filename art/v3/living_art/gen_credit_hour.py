# Dział umów (credit_hour_bg) – wycinki i mapy ożywionej ilustracji. Oryginał tylko czytany.
#   python3 art/v3/living_art/gen_credit_hour.py [<katalog na podglądy>]
# Zakapturzony urzędnik: pieczątka w uniesionej ręce, kartka w drugiej; za nim zegar, zielone okno, chorągwie, akta.
import sys

import numpy as np

from kit import Picture, blur, fill_in, grown, smooth

P = Picture("credit_hour_bg")
OUT = sys.argv[1] if len(sys.argv) > 1 else None

# --- 1. obrysy (px ilustracji 1920×1080) ---
# sylwetka z tym, co zasłaniają ręce i kartka (lewy bok pod dłonią, prawy pod kartką i rękawem)
BODY = P.poly([(500, 383), (540, 370), (592, 376), (600, 345), (650, 258), (700, 186), (748, 160), (800, 186), (850, 262),
               (880, 338), (914, 395), (910, 432), (950, 450), (985, 486), (1014, 498), (1008, 540), (1022, 590),
               (1046, 640), (1070, 720), (1095, 820), (1115, 920), (1130, 1080), (345, 1080), (345, 960), (350, 850),
               (372, 760), (402, 640), (440, 520), (480, 425)])
SHOULDERS = P.poly([(480, 383), (592, 378), (690, 392), (850, 412), (913, 432), (1012, 498), (1020, 720), (430, 720)])
HEAD = [(588, 384), (590, 346), (622, 304), (646, 254), (672, 210), (698, 180), (746, 156), (792, 170), (826, 204),
        (854, 250), (872, 300), (894, 350), (919, 394), (915, 436), (884, 452), (850, 512), (800, 572), (740, 530),
        (660, 474), (604, 404)]
ARM = [(296, 574), (292, 545), (308, 518), (322, 496), (320, 470), (334, 450), (356, 442), (366, 412), (384, 398),
       (400, 394), (412, 378), (440, 370), (468, 375), (488, 398), (494, 425), (486, 455), (482, 485), (494, 505),
       (500, 530), (497, 548), (522, 546), (538, 566), (549, 604), (545, 626), (480, 640), (470, 690), (456, 760),
       (428, 850), (396, 962), (335, 962), (335, 835), (204, 806), (206, 752), (222, 700), (244, 656), (276, 616)]
SHEET = [(924, 650), (1000, 645), (1060, 636), (1110, 624), (1150, 615), (1148, 636), (1176, 634), (1168, 658),
         (1146, 698), (1122, 742), (1148, 752), (1152, 796), (1166, 842), (1178, 900), (1190, 970), (1200, 1080),
         (1046, 1080), (1030, 990), (1026, 940), (900, 950), (800, 962), (752, 990), (792, 920), (846, 838), (890, 752),
         (910, 690)]
# pod blatem rękaw ciągnie się dalej, żeby po wysunięciu ręki nie było widać uciętego rogu
CUFF = [(204, 790), (335, 820), (335, 965), (300, 950), (230, 900), (204, 850)]
DESK = P.poly([(0, 1080), (0, 770), (120, 782), (212, 800), (340, 829), (338, 962), (450, 992), (455, 1080)])
STACKS = P.poly([(0, 240), (110, 205), (170, 192), (225, 232), (300, 290), (292, 400), (285, 470), (150, 500), (205, 635),
                 (230, 700), (205, 800), (0, 800)],
                [(1160, 826), (1222, 812), (1215, 630), (1315, 625), (1320, 715), (1362, 705), (1362, 555), (1560, 535),
                 (1640, 290), (1920, 290), (1920, 1080), (1190, 1080)])

# --- 2. wycinki od najbliższego widza ---
P.cut("desk", DESK, behind=P.poly(ARM, CUFF), edge=0, feather=3)
P.cut("arm", P.poly(ARM, CUFF), behind=BODY, avoid=DESK)
P.cut("sheet", SHEET, behind=BODY)
# ręka i kartka odjeżdżają daleko od okna: brzeg w barwie ich wnętrza, żeby nie jechała z nimi zielona obwódka
light = blur(P.art.max(-1), 1)
for i, (name, rgb, a) in enumerate(P.layers):
    if name != "desk":
        # tylko jasna obwódka od okna; ciemny brzeg i rozpływająca się nasada zostają jak na obrazie
        rim = light > 44
        k = blur(grown(rim, 1) * smooth(40, 50, blur(light, 1)), 1)[..., None]
        core = (a > 0.97) & (light < 40)
        P.layers[i] = (name, rgb * (1 - k) + fill_in(rgb, 1 - grown(core, -2)) * k, a * (1 - smooth(56, 84, light)))
P.cut("head", HEAD, behind=SHOULDERS)
P.cut("banner", P.poly([(1455, 0), (1600, 0), (1604, 402), (1462, 402)]), kind="glow")
P.cut("hour", P.line([(1220, 148), (1162, 250), (1096, 292)], 46), kind="haze")
P.cut("minute", P.line([(1162, 250), (1272, 332)], 46), kind="haze")

# --- 3. mapy ---
P.depth(0.2, 0.5, [(0.5, STACKS), (0.55, BODY), (0.6, DESK)])
P.breathe(BODY, x=770, still_y=(640, 960), reach=30)
P.sway(P.poly([(150, 0), (238, 0), (238, 225), (170, 190)]), (190, 20), (190, 230), x=0.8, y=0.15, reach=6)
# szyby: zielone i jaśniejsze od ramy
b, g, r = (blur(P.art[..., i], 1.5) for i in range(3))
panes = smooth(6, 30, g - np.maximum(r, b)) * P.poly([(262, 0), (530, 0), (530, 400), (470, 440), (290, 460)])
P.glow(panes, soft=2)
FOG = P.poly([(500, 0), (900, 0), (900, 440), (500, 380)], [(900, 380), (1060, 500), (1240, 560), (1360, 700), (1220, 820),
              (1060, 760), (1000, 480)])
P.mist(up=FOG, hold=[grown(BODY, 4), STACKS, DESK, P.disc(1165, 250, 290)])
P.shine((1 - BODY) * (1 - DESK) * (1 - 0.6 * STACKS), soft=24)
P.smoke_room((BODY, 0.55), (DESK, 0.6), (STACKS, 0.5))
P.save(OUT)
