# SZABLON generatora ożywionej ilustracji – skopiuj na gen_<nazwa>.py (nazwa = id ilustracji bez „_bg”) i podmień
# punkty. Ilustracji NIE zmienia, tylko ją czyta. Uruchomienie z katalogu gry:
#   python3 art/v3/living_art/gen_<nazwa>.py [<katalog na podglądy warstwy.png i mapy.png>]
# Przykład to robocza próba Zakładu (encounter_wager): moneta z poświatą w dłoni, głowa, dwie wskazówki zegara.
import sys

from kit import Picture

P = Picture("encounter_wager_bg")
OUT = sys.argv[1] if len(sys.argv) > 1 else None

# --- 1. obrysy w px ilustracji (kit.py siatka), z zapasem 2–4 px ---
HAND = [(610, 400), (622, 408), (638, 399), (652, 408), (668, 424), (670, 446), (675, 462), (668, 478), (658, 494),
        (648, 506), (646, 524), (658, 536), (667, 554), (660, 584), (650, 604), (560, 604), (560, 588), (572, 576),
        (574, 560), (588, 548), (600, 528), (608, 512), (616, 510), (614, 484), (614, 470), (608, 450), (608, 438),
        (618, 436), (624, 424), (634, 420), (622, 414), (612, 410)]
HEAD = [(334, 262), (340, 240), (352, 222), (368, 215), (380, 222), (378, 228), (366, 226), (358, 240), (358, 256),
        (366, 266), (384, 274), (402, 286), (412, 286), (410, 274), (418, 271), (430, 278), (440, 292), (454, 302),
        (466, 316), (473, 314), (473, 294), (480, 280), (494, 262), (500, 250), (502, 290), (500, 326), (490, 340),
        (474, 352), (470, 362), (472, 372), (462, 378), (460, 392), (448, 410), (438, 434), (420, 438), (412, 446),
        (360, 420), (350, 370), (354, 360), (344, 336), (340, 322), (348, 316), (366, 328), (370, 318), (352, 300),
        (338, 282)]
BODY = P.poly([(150, 900), (180, 360), (340, 340), (520, 480), (540, 600), (600, 900)])
COAT = P.poly([(260, 330), (420, 440), (540, 480), (500, 520), (540, 600), (600, 560), (640, 700), (0, 700), (0, 330)])
FRONT = P.poly([(0, 330), (420, 330), (540, 480), (640, 600), (640, 941), (0, 941)])  # postać, fotel, stół

# --- 2. wycinki OD NAJBLIŻSZEGO widza (rysowane są odwrotnie: kolejność listy `layers` w JSON) ---
P.cut("coin", P.disc(627, 389, 75), behind=P.poly(HAND), kind="glow")
P.cut("hand", HAND)  # nasada rozpływa się wg `hinge` wpisu „hand” w JSON
P.cut("head", HEAD, avoid=COAT)  # pod głową mgła, nie płaszcz
P.cut("hour", P.line([(1236, 87), (1212, 98), (1190, 122)], 44), kind="haze")
P.cut("minute", P.line([(1230, 86), (1290, 110), (1342, 142)], 44), kind="haze")

# --- 3. mapy tego, co zostaje na płycie ---
P.depth(0.15, 0.4, [(0.55, BODY)])
P.breathe(BODY, x=380, still_y=(560, 800))
P.mist(up=P.poly([(150, 900), (150, 0), (560, 0), (700, 600), (700, 900)]), side=1.0 * (P.X > 700), hold=[FRONT])
P.shine(1 - FRONT)
P.smoke_room((FRONT, 0.7))

# --- 4. zapis plików i wpisów w data/assets.json ---
P.save(OUT)
