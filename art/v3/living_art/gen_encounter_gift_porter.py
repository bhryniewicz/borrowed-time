# Generator ożywionej ilustracji „Dar: portier” (wg gen_SZABLON.py i README.md obok). Ilustracji NIE zmienia.
#   python3 art/v3/living_art/gen_encounter_gift_porter.py [<katalog na podglądy>]
# Postać ma brzeg miękki na ok. 10 px, więc dostaje szersze krycie (SoftPicture); łańcuchy i dzwonek są ostrzejsze.
import sys

import numpy as np

from kit import Picture, blur, fill_in, grown, inner, smooth


class SoftPicture(Picture):
    """Krycie brzegu liniowe w całym miękkim pasie – inaczej wokół ruszającej się części zostaje kreska."""

    wide = False

    def _matte(self, m, back, under, edge, feather):
        if not self.wide:
            return super()._matte(m, back, under, edge, feather)
        core = grown(m, -feather)
        ink = fill_in(self.plate, 1 - core)
        gap = back - ink
        a = np.sum((back - self.plate) * gap, -1) / np.maximum(np.sum(gap * gap, -1), 1)
        weak = blur(1 - smooth(16, 36, np.linalg.norm(gap, axis=-1)), 3)  # ciemne na ciemnym: brzeg z obrysu
        a = np.clip(a, 0, 1) * (1 - weak) + blur(m, 5) * weak
        a = np.maximum(a, blur(core, 2)) * smooth(0, 1, inner(grown(m, edge), edge))
        col = (self.plate - under * (1 - a[..., None])) / np.maximum(a, 0.02)[..., None]
        trust = smooth(0.35, 0.8, a)[..., None]
        return np.clip(col, 0, 255) * trust + ink * (1 - trust), a


P = SoftPicture("encounter_gift_porter_bg")
OUT = sys.argv[1] if len(sys.argv) > 1 else None

BELL = [(398, 588), (405, 584), (413, 589), (415, 600), (410, 608), (418, 615), (432, 620), (438, 630), (442, 639), (455, 645),
        (453, 658), (451, 668), (356, 668), (354, 650), (367, 640), (370, 625), (378, 613), (392, 610), (398, 606), (396, 596)]
GAP = [(590, 576), (604, 582), (613, 605), (625, 631), (616, 632), (605, 622), (599, 600)]  # prześwit pod ręką
TORSO = [(412, 672), (415, 625), (420, 608), (430, 590), (436, 566), (445, 553), (463, 549), (478, 550), (498, 562), (516, 570), (545, 574), (590, 572),
         (604, 582), (625, 631), (640, 672)]
HEAD = [(474, 556), (476, 545), (486, 538), (505, 535), (520, 520), (534, 500), (548, 487), (570, 477), (588, 485), (600, 501), (605, 520), (607, 540), (604, 572),
        (597, 600), (570, 620), (520, 620), (494, 590)]
ARM = [(570, 540), (588, 529), (606, 533), (619, 537), (625, 550), (631, 568), (641, 585), (652, 605), (661, 625), (671, 640), (677, 658),
       (679, 674), (624, 674), (625, 640), (622, 624), (613, 604), (604, 583), (594, 577), (576, 570), (567, 556)]
CHAIN_L = P.poly([(311, 335), (350, 335), (350, 380), (362, 425), (385, 438), (400, 432), (404, 400), (408, 335), (448, 335), (446, 385), (440, 430),
                  (414, 462), (385, 472), (360, 462), (342, 446), (346, 515), (332, 522), (334, 552), (310, 552), (306, 500), (309, 400)])
CHAIN_R = P.poly([(704, 340), (738, 340), (740, 378), (752, 402), (775, 400), (792, 400), (792, 426), (760, 430), (744, 418), (744, 460), (726, 470), (708, 460),
                  (701, 420)])
BODY = P.poly(TORSO, HEAD, ARM) * (1 - P.poly(GAP))
ROOM = P.poly([(290, 362), (700, 362), (780, 385), (780, 668), (360, 668), (360, 555), (285, 550)])  # jasne okienko portierni
AROUND = np.maximum(grown(BODY, 12), 1 - ROOM)  # pod postacią ma być tylko poświata okienka

P.cut("flame", P.poly([(722, 600), (752, 600), (752, 636), (722, 636)]), kind="glow", grow=3)
SHELF = np.maximum(np.float32(P.Y > 666), P.poly([(200, 556), (358, 556), (358, 600), (353, 604), (353, 680), (200, 680)]))  # lada i skrzynia
P.cut("bell", BELL, avoid=np.maximum(grown(BODY, 8), 1 - ROOM) * (1 - SHELF), behind=np.maximum(P.poly(TORSO), SHELF), edge=2,
      feather=1.5, soft=1.5)
P.cut("chain_l", CHAIN_L, kind="haze", avoid=P.Y > 555, grow=3)
P.cut("chain_r", CHAIN_R, kind="haze", behind=P.poly([(778, 385), (870, 385), (870, 700), (779, 700)]), grow=3)
P.wide = True
P.cut("arm", ARM, avoid=AROUND, behind=np.maximum(P.poly(TORSO), P.poly(HEAD)) * (1 - P.poly(GAP)), edge=9, feather=5, grow=10)
P.cut("head", P.poly(HEAD) * (1 - grown(P.poly(GAP), 3)), avoid=AROUND, behind=blur(P.poly([(440, 560), (505, 552), (540, 568), (590, 572), (606, 590), (625, 640), (625, 672), (412, 672)]), 5),
      edge=9, feather=6, grow=11)
P.cut("torso", P.poly(TORSO) * (1 - P.poly(GAP)), avoid=AROUND, edge=9, feather=6, grow=11)
CLOCK = [(1290, 214), (1240, 229)], [(1290, 214), (1332, 150)], [(1290, 214), (1378, 292)]
P.cut("hour", np.maximum(P.line(CLOCK[0], 40), P.line(CLOCK[1], 40)), kind="haze")
P.cut("minute", P.line(CLOCK[2], 40) * P.disc(1290, 214, 104), kind="haze")

BOOTH = np.clip(P.poly([(90, 560), (165, 560), (190, 120), (480, 110), (945, 190), (930, 640), (1030, 700), (1030, 941), (90, 941)]) - ROOM, 0, 1)
RUINS = P.poly([(0, 280), (70, 290), (130, 340), (150, 680), (100, 941), (0, 941)], [(930, 300), (1050, 300), (1060, 530), (1200, 530), (1240, 941), (930, 941)],
               [(1340, 941), (1350, 790), (1430, 760), (1440, 560), (1672, 400), (1672, 941)])
FLAG_L, FLAG_R = P.poly([(140, 0), (236, 0), (190, 268), (126, 240)]), P.poly([(918, 0), (1000, 0), (1002, 352), (940, 310)])
DIAL = P.disc(1290, 222, 225)
THINGS = P.poly([(698, 520), (775, 520), (775, 680), (698, 680)])
P.depth(0.15, 0.5, [(0.55, BOOTH), (0.3, ROOM), (0.35, RUINS), (0.5, np.maximum(grown(BODY, 6), THINGS)),
                    (0.8, P.poly([(870, 941), (890, 820), (1020, 800), (1165, 800), (1200, 941)]))], soft=6)
P.sway(FLAG_L * (1 - BOOTH), (180, 40), (160, 260))
P.sway(FLAG_R * (1 - BOOTH), (960, 60), (970, 345))
P.mist(up=np.maximum(ROOM, P.poly([(1230, 480), (1440, 480), (1340, 860), (1230, 860)])),
       side=P.poly([(0, 850), (870, 850), (870, 941), (0, 941)]), hold=[BOOTH, RUINS, DIAL, THINGS, FLAG_L, FLAG_R])
P.shine(1 - np.maximum.reduce([BOOTH, RUINS, DIAL]))
P.glow(ROOM * (1 - THINGS), soft=12)
P.smoke_room((BOOTH, 0.75), (DIAL, 0.5), (RUINS, 0.6), full=np.clip((P.Y - 660) / 60, 0, 1))
P.save(OUT)
