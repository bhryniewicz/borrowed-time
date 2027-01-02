# Ożywione tło „Co dalej?” (room_choice_bg, trzy portale). Ilustracji NIE zmienia, tylko ją czyta. Mapy ruchu dla
# LivingArt (data/living_art/room_choice_bg.json) i maska wnętrza portali dla shaders/room_portals.gdshader.
#   python3 art/v3/living_art/gen_room_choice.py [<katalog na podgląd mapy.png>]
import sys

import numpy as np
from kit import Picture, blur, inner, near, register

P = Picture("room_choice_bg")
OUT = sys.argv[1] if len(sys.argv) > 1 else None

# obrysy światła w px ilustracji: lewy, środkowy, prawy
PORTALS = [
    [(185, 603), (318, 617), (322, 500), (318, 400), (318, 330), (312, 290), (295, 255), (268, 232), (235, 220),
     (205, 224), (175, 240), (148, 266), (132, 295), (130, 330), (125, 380), (115, 430), (108, 480), (108, 517),
     (165, 525), (180, 545)],
    [(540, 648), (688, 662), (692, 560), (690, 420), (688, 385), (672, 350), (645, 322), (610, 310), (575, 318),
     (548, 338), (530, 368), (526, 400), (520, 440), (518, 590), (535, 610)],
    [(872, 675), (972, 682), (976, 600), (970, 470), (966, 440), (950, 405), (930, 380), (905, 369), (880, 378),
     (860, 400), (848, 430), (846, 470), (845, 612), (862, 625)],
]
INSIDE = [P.poly(p) for p in PORTALS]
LIGHT = np.maximum.reduce(INSIDE)
# bryły na pierwszym planie i daleka sala po prawej
ROCKS = P.poly([(0, 560), (80, 545), (80, 625), (185, 635), (190, 745), (285, 760), (295, 815), (420, 825), (430, 880),
                (560, 900), (590, 941), (0, 941)],
               [(1672, 480), (1400, 520), (1395, 575), (1425, 600), (1425, 680), (1365, 690), (1370, 770), (1672, 760)],
               [(1672, 640), (1590, 655), (1590, 755), (1475, 770), (1470, 850), (1270, 860), (1200, 941), (1672, 941)])
HALL = P.poly([(770, 0), (1672, 0), (1672, 480), (1400, 520), (1395, 600), (1230, 640), (1220, 560), (1130, 480),
               (1060, 470), (1050, 290), (940, 190), (770, 130)])
FLOOR = P.poly([(430, 800), (960, 790), (1080, 700), (1420, 660), (1470, 760), (1470, 941), (590, 941)])

P.depth(0.3, 0.55, [(0.12, HALL), (0.9, ROCKS), (0.4, near(LIGHT, 90))], soft=9)  # portale stoją: maska się nie rozjeżdża
P.sway(P.poly([(1272, 60), (1352, 60), (1356, 250), (1276, 256)]), (1312, 50), (1312, 255), x=1.0, y=0.1, waves=0.35)
P.sway(P.poly([(920, 130), (960, 190), (1010, 212), (1060, 196), (1092, 120), (1070, 100), (1000, 180), (945, 110)]),
       (1085, 90), (985, 205), x=0.9, y=0.5)
P.mist(side=np.maximum(FLOOR, HALL * (P.Y > 260)), hold=[near(LIGHT, 20), ROCKS])
P.m["up"] = np.maximum(P.m["up"], sum(blur(inner(m, 34), 3) for m in INSIDE))  # brzeg światła stoi
P.used.add("light")
P.shine(np.maximum(HALL, FLOOR * 0.6) * (1 - near(LIGHT, 60)), soft=45)
P.glow(LIGHT, soft=6)
P.smoke_room((ROCKS, 0.75))
P.save(OUT)

# R, G, B = wnętrze lewego, środkowego, prawego portalu
out = []
P._put(out, "portals_mask", P._half(np.dstack([blur(m, 5) for m in INSIDE]) * 255), ".png")
out[0][1].update({"status": "ok", "note": "maska wnętrza portali dla shaders/room_portals.gdshader "
                  "(R, G, B = lewy, środkowy, prawy)"})
register(out)
