# NIMB – ekran umów (deal_heaven_bg): wycinki i mapy ożywionej ilustracji. Oryginał tylko czytany.
#   python3 art/v3/living_art/gen_deal_heaven.py [<katalog na podglądy>]
# Aureola obraca się za głową (część zasłonięta przez postać dorobiona z widocznej połowy), głowa i dłoń są osobno,
# tułów zasłania aureolę; po prawej obręcze armilli.
import sys

import cv2
import numpy as np

from kit import Picture, blur, grown, smooth

P = Picture("deal_heaven_bg")
OUT = sys.argv[1] if len(sys.argv) > 1 else None

# --- 1. obrysy (px ilustracji) ---
HEAD = [(338, 412), (350, 402), (365, 387), (372, 370), (380, 350), (388, 338), (402, 330), (420, 325), (434, 328), (447, 340),
        (456, 350), (462, 372), (466, 395), (474, 412), (478, 430), (490, 447), (500, 458), (480, 480), (430, 478),
        (385, 452), (350, 432)]
BODY = [(222, 520), (214, 490), (216, 470), (243, 455), (255, 440), (268, 425), (285, 418), (300, 420), (318, 417), (335, 413),
        (350, 428), (395, 447), (440, 456), (484, 452), (500, 455), (512, 467), (524, 475), (540, 480),
        (552, 488), (562, 500), (572, 518), (582, 535), (598, 552), (620, 562), (640, 580), (655, 592), (676, 593),
        (690, 598), (690, 690), (460, 700), (290, 690), (226, 615)]  # z lewej zachodzi na mur
HAND = [(684, 594), (697, 600), (706, 608), (722, 609), (742, 615), (752, 628), (761, 637), (768, 652), (766, 668), (752, 672),
        (730, 668), (724, 660), (718, 652), (708, 646), (690, 650), (672, 650), (670, 600)]
THUMB_GAP = [(706, 640), (724, 652), (731, 665), (712, 668), (706, 656)]
STEPS = P.poly([(0, 310), (130, 340), (135, 410), (215, 430), (220, 510), (238, 520), (238, 610), (300, 625), (310, 678),
                (455, 695), (462, 742), (640, 760), (645, 800), (940, 825), (1160, 885), (1300, 800), (1300, 750),
                (1450, 765), (1480, 690), (1600, 690), (1672, 700), (1672, 941), (0, 941)])
ARMREST = P.poly([(590, 690), (680, 668), (760, 670), (835, 675), (850, 700), (850, 800), (640, 770)])
HUB = (415.0, 360.0)  # środek aureoli
RAYS = [[(430, 276), (435, 158)], [(378, 268), (343, 205)], [(349, 287), (296, 233)], [(335, 322), (238, 291)],
        [(472, 290), (517, 241)], [(498, 320), (552, 288)], [(508, 364), (590, 381)]]
GLOBE = (1540.0, 585.0)

# --- 2. wycinki od najbliższego widza ---
body = P.poly(BODY)
shoulders = P.poly([(232, 520), (243, 455), (285, 418), (335, 420), (400, 450), (500, 462), (560, 500), (600, 700), (240, 700)])
P.cut("hand", P.poly(HAND) * (1 - P.poly(THUMB_GAP)), behind=ARMREST)
P.cut("head", HEAD, behind=shoulders)
P.cut("body", body, behind=grown(STEPS, 3), avoid=ARMREST)

dist, angle = np.hypot(P.X - HUB[0], P.Y - HUB[1]), np.degrees(np.arctan2(P.Y - HUB[1], P.X - HUB[0]))
wheel = np.float32((dist > 88) & (dist < 110))
for ray in RAYS:
    wheel = np.maximum(wheel, P.line(ray, 22))
seen = smooth(-176, -168, angle) * (1 - smooth(13, 20, angle))  # tę część aureoli widać na ilustracji
P.cut("halo", wheel * (1 - grown(body, 2)) * (1 - grown(P.poly(HEAD), 2)) * np.float32(seen > 0), kind="glow", grow=5, soft=3)
name, rgb, a = P.layers[-1]  # zasłonięta połowa koła = widoczna obrócona o 180°
turn = cv2.getRotationMatrix2D(HUB, 180, 1.0)
rgb2, a2 = (cv2.warpAffine(v, turn, (P.W, P.H), flags=cv2.INTER_LINEAR) for v in (rgb * a[..., None], a * seen))
rgb2 = cv2.warpAffine(rgb * (a * seen)[..., None], turn, (P.W, P.H)) / np.maximum(a2, 0.004)[..., None]
mine = (a * seen)[..., None]
whole = np.maximum(a * seen, a2)
rgb = np.clip((rgb * mine + rgb2 * a2[..., None]) / np.maximum(mine + a2[..., None], 0.004), 0, 255)
# przy poziomie obręcz ginie w jasnej mgle: wąski pierścień domyka ją tylko tam; barwa jednolita (sam blask)
flat = np.minimum(np.abs(angle), 180 - np.abs(angle))
gap = blur(np.float32(np.abs(dist - 99) < 5), 1.5) * (1 - smooth(18, 34, flat)) * 0.3
whole = np.maximum(whole, gap)
P.layers[-1] = (name, np.ones_like(rgb) * np.float32([244, 224, 190]), np.minimum(whole * 1.25, 1))

ball = P.disc(1537, 584, 30)
band = P.line([(1438, 600), (1470, 594), (1505, 589), (1540, 585), (1580, 582), (1615, 584), (1643, 588)], 36)
P.cut("band", band, behind=ball, kind="haze")
P.cut("ring", P.disc(*GLOBE, 90, 60), behind=P.poly([(1526, 480), (1540, 480), (1546, 690), (1530, 690)]), kind="haze")

# --- 3. mapy ---
light = blur(cv2.cvtColor(np.uint8(P.art), cv2.COLOR_BGR2GRAY), 1.5)
WINDOWS = P.poly([(50, 210), (82, 210), (82, 320), (50, 320)], [(715, 320), (790, 320), (790, 480), (715, 470)],
                 [(860, 170), (936, 170), (936, 565), (860, 560)], [(720, 540), (800, 540), (800, 665), (775, 665), (720, 600)],
                 [(1190, 200), (1320, 200), (1320, 350), (1210, 400), (1190, 400)], [(1240, 520), (1310, 520), (1310, 800), (1240, 800)],
                 [(980, 650), (1075, 650), (1075, 820), (980, 830)])
glass = WINDOWS * smooth(120, 170, np.float32(light))
P.depth(0.15, 0.4, [(0.55, np.maximum(body, P.poly(HEAD))), (0.6, ARMREST), (0.68, STEPS)])
P.breathe(np.maximum(body, P.poly(HEAD)) * (P.X < 585), x=400, still_y=(560, 690), reach=24)
P.mist(up=P.poly([(150, 0), (720, 0), (720, 480), (860, 520), (860, 800), (640, 760), (460, 740), (460, 690), (210, 420)]),
       side=P.poly([(860, 560), (1180, 420), (1350, 300), (1672, 200), (1672, 680), (1450, 760), (1200, 830), (960, 825)]),
       hold=[STEPS, grown(WINDOWS, 4), ARMREST, P.disc(*GLOBE, 118)])
ARM = P.poly([(560, 540), (640, 575), (690, 595), (770, 640), (850, 675), (850, 800), (460, 760), (440, 690)])
P.shine((1 - STEPS) * (1 - grown(ARM, 8)) * (1 - 0.8 * np.maximum(smooth(120, 175, np.float32(light)), P.disc(*HUB, 110))), soft=16)
P.glow(glass)
P.smoke_room((STEPS, 0.35), (ARMREST, 0.3))
P.save(OUT)
