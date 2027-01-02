# Tło podsumowania po przegranej – mapy i wycinki ożywionej ilustracji. Ilustracji NIE zmienia, tylko ją czyta.
#   python3 art/v3/living_art/gen_summary_fail.py [<katalog na podglądy>]
# Szef (tułów, głowa, ręka), dwa znaki złości, pracownik (tułów, głowa z dłońmi), kartki w powietrzu, chorągwie,
# wskazówka zegara. Prawą stronę (x od 1080) zakrywa na ekranie druk raportu.
import sys

import cv2
import numpy as np

from kit import Picture, blur, grown

P = Picture("summary_bg_fail")
OUT = sys.argv[1] if len(sys.argv) > 1 else None


def past(pts, hinge, body):
    """Kończyna za zawiasem i poza tułowiem: tam po jej zdjęciu jest już mgła, więc tułów nie może jej zabrać ze sobą."""
    return grown(P.poly(pts), 4) * (P.along(hinge[:2], hinge[2:]) > 0.9) * (1 - body)


def tight(pts, flag=False, red=False):
    """Obrys przyciągnięty do malunku: sama ciemna sylwetka w wielokącie, bez jasnej obwódki mgły. `flag` – chorągiew
    gasnąca ku górze: czerwień liczona względem najczerwieńszego miejsca w okolicy wiersza."""
    area, near_by = P.poly(pts), grown(P.poly(pts), 5) > 0.5
    art = np.uint8(blur(P.art, 0.8))
    if flag:
        v = np.maximum(np.float32(art[..., 2]) - art[..., 1], 0)
        top = np.float32([np.percentile(r[n], 90) if n.any() else 0 for r, n in zip(v, near_by)])
        low = np.float32([np.percentile(r[n], 3) if n.any() else 0 for r, n in zip(v, near_by)])
        top = blur(cv2.dilate(top[:, None], np.ones((31, 1))), 8)
        m = np.uint8((v > (top + low[:, None] * 1.9) * 0.35) & (area > 0.5))
    else:
        v = cv2.subtract(art[..., 2], art[..., 1]) if red else 255 - cv2.cvtColor(art, cv2.COLOR_BGR2GRAY)
        level, _ = cv2.threshold(v[near_by].reshape(-1, 1), 0, 255, cv2.THRESH_BINARY + cv2.THRESH_OTSU)
        m = np.uint8((v > level) & (area > 0.5))
    m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((7, 7), np.uint8))
    lines, _ = cv2.findContours(m, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    out = np.zeros_like(m)
    big = max(cv2.contourArea(c) for c in lines)
    cv2.drawContours(out, [c for c in lines if cv2.contourArea(c) > big * 0.12], -1, 1, -1)
    return np.float32(out)


ARM = [(606, 524), (618, 502), (632, 520), (658, 515), (664, 521), (676, 514), (692, 506), (688, 500), (692, 486),
       (700, 482), (704, 492), (716, 483), (724, 480), (736, 490), (736, 504), (730, 508), (728, 518), (716, 526),
       (704, 528), (694, 540), (678, 550), (664, 554), (656, 566), (620, 572), (600, 560)]
HEAD = [(536, 400), (552, 396), (564, 388), (582, 381), (604, 378), (618, 384), (624, 398), (632, 414), (641, 428),
        (637, 442), (622, 450), (618, 460), (608, 468), (600, 480), (560, 488), (530, 470)]
BOSS = [(326, 548), (340, 524), (356, 504), (374, 478), (392, 462), (406, 448), (420, 430), (444, 418), (480, 408),
        (486, 400), (508, 396), (526, 390), (544, 394), (560, 388), (580, 381), (604, 378), (618, 384), (624, 398),
        (632, 414), (641, 428), (637, 442), (622, 450), (606, 466), (616, 478), (620, 492), (618, 502), (632, 522),
        (660, 516), (700, 490), (734, 500), (700, 530), (664, 556), (660, 604), (572, 584), (560, 572), (552, 554),
        (540, 536), (534, 517), (524, 530), (521, 552), (514, 574), (470, 568), (440, 580), (330, 578)]
BOSS_BODY = [p for p in BOSS if p not in ((660, 516), (700, 490), (734, 500), (700, 530))]
BOLT_A = [(643, 330), (650, 334), (643, 360), (654, 362), (664, 358), (659, 350), (668, 334), (684, 322), (700, 322),
          (682, 358), (668, 364), (648, 392), (652, 374), (632, 380), (636, 366), (626, 352)]
BOLT_B = [(718, 360), (700, 388), (720, 390), (712, 404), (700, 410), (680, 408), (684, 417), (656, 417), (660, 408),
          (670, 402), (660, 398), (668, 388), (690, 372)]
W_HEAD = [(1000, 673), (1014, 662), (1040, 651), (1062, 660), (1070, 690), (1066, 740), (1056, 784), (1044, 788),
          (1036, 806), (1012, 824), (996, 818), (988, 792), (976, 766), (966, 742), (968, 728), (980, 716), (975, 696),
          (980, 680), (990, 671)]
WORKER = [(1000, 673), (1014, 662), (1040, 651), (1060, 658), (1086, 678), (1108, 688), (1126, 710), (1142, 736),
          (1160, 764), (1178, 794), (1188, 828), (1200, 862), (1206, 884), (1216, 892), (1238, 906), (1260, 960),
          (970, 960), (966, 930), (980, 904), (1000, 890), (1014, 872), (1034, 866), (1048, 848), (1046, 830),
          (1050, 820), (1048, 790), (1036, 806), (1012, 824), (996, 818), (988, 792), (976, 766), (966, 742),
          (968, 728), (980, 716), (975, 696), (980, 680), (990, 671)]
W_BODY = P.poly([(1060, 658), (1086, 678), (1108, 688), (1160, 764), (1206, 884), (1260, 960), (970, 960), (1000, 890),
                 (1048, 848), (1050, 786), (1030, 750), (1030, 700)])
FLAG_LEFT = [(102, 0), (234, 0), (226, 150), (216, 252), (200, 262), (186, 214), (160, 200), (152, 172), (134, 196),
             (122, 176), (122, 120), (110, 130), (106, 168), (94, 168), (100, 100)]
FLAG = [(772, 158), (838, 158), (838, 380), (838, 518), (820, 512), (812, 480), (802, 506), (788, 484), (780, 458),
        (766, 482), (758, 480), (758, 350), (766, 250)]
PAPERS = {
    "paper_hang": [(540, 612), (600, 626), (602, 692), (572, 690), (546, 684)],
    "paper_back": [(760, 724), (804, 732), (806, 796), (778, 794), (768, 776)],
    "paper_left": [(258, 740), (284, 706), (306, 698), (360, 696), (332, 728), (300, 738)],
    "paper_mid": [(470, 816), (548, 822), (560, 842), (592, 874), (526, 874), (502, 856)],
    "paper_right": [(714, 830), (768, 832), (784, 850), (808, 880), (800, 888), (754, 884), (730, 858)]}

for name, shape in PAPERS.items():
    P.cut(name, shape, grow=7)
P.cut("bolt_a", tight(BOLT_A, red=True), edge=2, grow=9)
P.cut("bolt_b", tight(BOLT_B, red=True), edge=2, grow=9)
BOSS_IN = P.poly(BOSS_BODY) * (1 - P.poly([(548, 370), (660, 370), (660, 470), (606, 472)]))
NO_BOSS = np.maximum(past(ARM, (628, 546, 672, 528), BOSS_IN), past(HEAD, (540, 452, 590, 430), BOSS_IN))
P.cut("arm", tight(ARM), behind=P.poly(BOSS_BODY), edge=2, grow=9)
P.cut("head", tight(HEAD), behind=BOSS_IN, edge=2, grow=9)
P.cut("boss", tight(BOSS) * (1 - NO_BOSS), edge=2, grow=9)
P.cut("w_head", tight(W_HEAD), behind=W_BODY, edge=2, grow=9)
P.cut("worker", tight(WORKER) * (1 - past(W_HEAD, (1070, 722, 1024, 732), W_BODY)), edge=2, grow=9)
P.cut("flag_left", tight(FLAG_LEFT, True), edge=2, grow=16)
P.cut("flag", tight(FLAG, True), edge=2, grow=16)
P.cut("minute", P.line([(1232, 194), (1262, 228), (1290, 256)], 34), kind="haze")

# --- mapy ---
DESK = P.poly([(0, 440), (210, 480), (245, 560), (340, 574), (600, 585), (912, 735), (905, 930), (960, 950), (1300, 900),
               (1760, 950), (1760, 1080), (0, 1080)])
CROWD = P.poly([(205, 480), (225, 400), (262, 380), (296, 420), (340, 405), (375, 375), (398, 400), (440, 385),
                (475, 395), (400, 460), (330, 545), (240, 560)])
FAR = P.poly([(700, 640), (705, 605), (735, 598), (760, 612), (770, 655), (800, 690), (800, 605), (836, 588),
              (870, 640), (874, 715)])
BOSS_M, WORK_M = P.poly(BOSS), P.poly(WORKER)
P.depth(0.2, 0.42, [(0.3, CROWD), (0.3, FAR), (0.45, DESK), (0.5, BOSS_M), (0.55, WORK_M)])
P.breathe(CROWD, x=330, still_y=(440, 520), late=0.3, reach=12)
for base, tip, half in (((938, 568), (938, 490), 40), ((100, 756), (100, 585), 46), ((1592, 308), (1592, 210), 44),
                        ((1468, 856), (1470, 760), 26), ((1826, 765), (1835, 650), 50), ((1666, 862), (1670, 800), 22)):
    P.flame(P.poly([(base[0] - half, base[1]), (tip[0] - half * 0.5, tip[1]), (tip[0] + half * 0.5, tip[1]),
                    (base[0] + half, base[1])]), base, tip, x=1.3, y=0.7)
P.mist(up=P.poly([(470, 180), (1100, 180), (1100, 640), (900, 700), (650, 600), (470, 400)]), side=1.0 * (P.Y > 700),
       hold=[DESK * (P.Y < 900), BOSS_M, WORK_M, CROWD, FAR])
P.shine(P.poly([(200, 0), (1100, 0), (1100, 700), (900, 720), (600, 585), (240, 560)]))
P.glow(P.poly([(250, 20), (480, 60), (470, 400), (380, 460), (235, 420)]) * (1 - CROWD), soft=20)
P.smoke_room((DESK * (P.Y < 900), 0.6), (BOSS_M, 0.7), (WORK_M, 0.7))
P.save(OUT)
