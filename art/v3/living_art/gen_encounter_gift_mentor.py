# Generator ożywionej ilustracji „Dar: Mentor” (wg gen_SZABLON.py i README.md obok). Ilustracji NIE zmienia.
#   python3 art/v3/living_art/gen_encounter_gift_mentor.py [<katalog na podglądy>]
# Obraz jest miękki (brzeg sylwetki ma ok. 15 px), dlatego wycinki mają szeroki pas brzegu (edge) i dużą miękkość.
import sys

import numpy as np

from kit import Picture, blur, fill_in, grown, inner, smooth


class SoftPicture(Picture):
    """Własne krycie brzegu: liniowe w całym miękkim pasie (`edge` px od obrysu), bez ucinania półcienia – inaczej
    wokół ruszającej się części zostaje jasna albo ciemna kreska."""

    def _matte(self, m, back, under, edge, feather):
        core = grown(m, -feather)
        ink = fill_in(self.plate, 1 - core)
        gap = back - ink
        a = np.sum((back - self.plate) * gap, -1) / np.maximum(np.sum(gap * gap, -1), 1)
        weak = blur(1 - smooth(16, 36, np.linalg.norm(gap, axis=-1)), 3)  # ciemne na ciemnym: brzeg z obrysu
        a = np.clip(a, 0, 1) * (1 - weak) + blur(m, 6) * weak
        a = np.maximum(a, blur(core, 2)) * smooth(0, 1, inner(grown(m, edge), edge))
        col = (self.plate - under * (1 - a[..., None])) / np.maximum(a, 0.02)[..., None]
        trust = smooth(0.35, 0.8, a)[..., None]
        return np.clip(col, 0, 255) * trust + ink * (1 - trust), a


P = SoftPicture("encounter_gift_mentor_bg")
OUT = sys.argv[1] if len(sys.argv) > 1 else None

BODY = P.poly([(540, 328), (512, 342), (494, 376), (462, 430), (400, 490), (360, 548), (333, 558), (318, 540), (285, 522),
               (258, 536), (268, 566), (296, 582), (290, 650), (276, 760), (250, 941), (705, 941), (765, 830), (784, 760),
               (790, 700), (778, 622), (782, 600), (808, 588), (822, 558), (784, 542), (752, 566), (735, 588), (705, 586),
               (656, 500), (612, 452), (590, 385), (572, 346)])
HAND_L = [(350, 552), (334, 556), (321, 538), (301, 529), (284, 520), (280, 526), (285, 538), (274, 540), (262, 532), (258, 537),
          (263, 554), (268, 565), (278, 575), (294, 584), (300, 606), (350, 606)]
HAND_R = [(728, 588), (742, 583), (752, 561), (770, 548), (789, 540), (792, 548), (784, 562), (800, 562), (819, 556), (822, 562),
          (812, 579), (800, 592), (783, 601), (778, 626), (728, 626)]
ARM_L = [(425, 545), (385, 540), (362, 552), (340, 556), (324, 548), (300, 560), (290, 582), (297, 596), (290, 640), (280, 700),
         (272, 760), (262, 830), (430, 830)]
ARM_R = [(640, 560), (680, 568), (702, 584), (724, 588), (746, 578), (768, 580), (786, 600), (776, 622), (784, 670), (792, 720),
         (786, 770), (766, 850), (620, 850)]
HEAD = [(541, 328), (512, 342), (498, 370), (480, 400), (462, 432), (436, 444), (424, 458), (408, 468), (400, 490), (384, 510), (366, 545),
        (366, 600), (700, 600), (690, 565), (668, 528), (656, 505), (655, 484), (634, 468), (612, 454), (609, 440), (597, 412),
        (583, 368), (570, 345)]
TORSO = blur(P.poly([(395, 500), (372, 560), (366, 640), (350, 740), (318, 860), (290, 941), (720, 941), (742, 860), (722, 740),
                     (700, 650), (690, 590), (655, 505)]), 7)
SHOULDERS = blur(P.poly([(440, 490), (500, 470), (590, 474), (640, 510), (672, 570), (700, 620), (700, 800), (380, 800), (380, 600),
                         (405, 530)]), 8)
AROUND = grown(BODY, 14)  # stąd nie brać barwy mgły

P.cut("hand_l", HAND_L, avoid=AROUND, behind=P.poly(ARM_L) * (P.X > 312), edge=13, feather=5, grow=15)
P.cut("hand_r", HAND_R, avoid=AROUND, behind=P.poly(ARM_R) * (P.X < 764), edge=13, feather=5, grow=15)
P.cut("arm_l", ARM_L, avoid=AROUND, behind=TORSO, edge=13, feather=9, grow=15)
P.cut("arm_r", ARM_R, avoid=AROUND, behind=TORSO, edge=13, feather=9, grow=15)
P.cut("head", HEAD, avoid=AROUND, behind=SHOULDERS, edge=13, feather=9, grow=15)

BOOKS_L = P.poly([(0, 350), (70, 375), (92, 500), (165, 520), (172, 600), (212, 630), (216, 720), (190, 790), (140, 941), (0, 941)])
BOOKS_R = P.poly([(1671, 325), (1560, 335), (1490, 380), (1500, 580), (1410, 610), (1390, 560), (1310, 565), (1305, 740), (1420, 790),
                  (1430, 941), (1671, 941)])
BOOKS_LOW = P.poly([(900, 700), (980, 655), (1060, 650), (1090, 690), (1200, 680), (1250, 720), (1260, 770), (1390, 790), (1420, 941),
                    (900, 941)])
WINDOWS = P.poly([(140, 0), (262, 0), (256, 560), (132, 500)], [(390, 480), (395, 290), (440, 130), (560, 45), (680, 130), (735, 290),
                 (740, 490)], [(890, 680), (890, 260), (935, 110), (990, 220), (1020, 660)], [(1150, 420), (1210, 420), (1225, 680),
                 (1165, 680)])
P.depth(0.15, 0.45, [(0.6, BOOKS_LOW), (0.55, grown(BODY, 6)), (0.8, BOOKS_L), (0.78, BOOKS_R)], soft=7)
P.breathe(BODY, x=545, still_y=(620, 820))
P.mist(up=P.poly([(170, 560), (300, 560), (300, 850), (190, 850)], [(775, 600), (890, 600), (890, 941), (740, 941)]),
       side=P.poly([(700, 800), (1180, 800), (1180, 941), (700, 941)]), hold=[grown(BODY, 8), BOOKS_L, BOOKS_R, WINDOWS])
P.shine(1 - np.maximum.reduce([grown(BODY, 8), BOOKS_L, BOOKS_R]))
P.glow(WINDOWS * (1 - grown(BODY, 8)), soft=12)
P.smoke_room((BODY, 0.75), (BOOKS_L, 0.6), (BOOKS_R, 0.85), full=np.clip((P.Y - 800) / 90, 0, 1))
P.save(OUT)
