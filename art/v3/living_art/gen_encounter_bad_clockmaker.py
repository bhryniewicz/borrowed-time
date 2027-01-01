# Zły event: Zegarmistrz – mapy i wycinki ożywionej ilustracji. Ilustracji NIE zmienia, tylko ją czyta.
#   python3 art/v3/living_art/gen_encounter_bad_clockmaker.py [<katalog na podglądy>]
# Demon (tors, głowa, dwie łapy), dwie wskazówki z piastą i dwa koła zębate. Pierścień i rama tarczy domalowane pod
# wskazówkami po obwodzie tarczy. Koła są narysowane od nowa w całości (na obrazie widać tylko ich kawałek), w miejscu
# i barwie namalowanych; zasłania je nieruchomy wycinki `frame`, `stones` (rama zegara, głazy).
import sys

import cv2
import numpy as np

import kit
from kit import Picture, blur, fill_in, near, smooth

P = Picture("encounter_bad_clockmaker_bg")
OUT = sys.argv[1] if len(sys.argv) > 1 else None

# --- obrysy w px ilustracji ---
HEAD = [(372, 392), (362, 380), (363, 370), (352, 362), (345, 352), (338, 334), (341, 318), (350, 305), (364, 296),
        (375, 286), (380, 272), (385, 278), (385, 292), (378, 303), (371, 314), (372, 328), (386, 335), (400, 328),
        (412, 329), (421, 322), (430, 330), (434, 336), (447, 344), (454, 355), (462, 352), (461, 338), (455, 322),
        (454, 306), (460, 293), (466, 295), (467, 310), (474, 324), (486, 340), (494, 356), (492, 378), (484, 392),
        (472, 401), (462, 404), (464, 414), (452, 424), (420, 440), (390, 430)]
ARM_UP = [(440, 450), (455, 422), (470, 428), (490, 425), (501, 432), (515, 425), (530, 413), (540, 401), (548, 390),
          (556, 378), (575, 376), (590, 388), (588, 408), (580, 424), (579, 434), (570, 450), (568, 470), (560, 490),
          (552, 498), (545, 483), (539, 486), (533, 502), (523, 516), (515, 509), (509, 502), (500, 505), (478, 504),
          (455, 484)]
ARM_LOW = [(490, 556), (498, 540), (510, 535), (530, 535), (540, 526), (552, 511), (560, 514), (567, 507), (568, 490),
           (577, 474), (590, 468), (600, 460), (608, 463), (616, 453), (627, 440), (638, 426), (648, 416), (664, 418),
           (669, 440), (660, 450), (653, 462), (640, 466), (632, 474), (626, 484), (630, 495), (624, 508), (626, 518),
           (618, 530), (613, 547), (604, 542), (597, 550), (595, 562), (596, 580), (592, 594), (582, 613), (573, 600),
           (562, 590), (556, 603), (541, 623), (529, 616), (520, 622), (500, 600)]
TORSO = [(295, 344), (303, 343), (314, 350), (325, 356), (341, 363), (353, 372), (366, 378), (400, 384), (440, 396),
         (460, 404), (462, 424), (480, 434), (506, 446), (512, 470), (504, 498), (500, 520), (497, 540), (510, 535),
         (530, 535), (546, 556), (556, 582), (553, 604), (541, 623), (529, 616), (524, 628), (538, 650), (553, 668), (562, 700), (568, 740), (170, 740), (150, 640),
         (150, 556), (190, 551), (215, 531), (240, 501), (253, 470), (258, 440), (278, 412), (288, 402), (300, 400),
         (314, 395), (302, 384), (297, 368), (300, 358)]
MINUTE = [(492, 336), (520, 338), (525, 326), (539, 310), (560, 298), (576, 294), (601, 301), (614, 317), (650, 301),
          (690, 280), (710, 269), (720, 255), (731, 234), (745, 233), (758, 239), (775, 239), (790, 226), (810, 220),
          (830, 210), (850, 203), (888, 190), (905, 206), (880, 226), (862, 236), (850, 244), (832, 257), (819, 266),
          (818, 273), (829, 270), (828, 282), (813, 300), (800, 302), (788, 294), (775, 300), (766, 304), (755, 311),
          (735, 310), (700, 322), (660, 344), (636, 354), (639, 368), (635, 382), (620, 396), (600, 404), (576, 408),
          (552, 402), (534, 388), (524, 376), (510, 379), (494, 376), (488, 356)]
HOUR = [(570, 340), (600, 340), (630, 372), (656, 397), (668, 388), (677, 390), (680, 398), (686, 402), (684, 411),
        (678, 418), (690, 426), (700, 422), (710, 419), (726, 426), (734, 440), (762, 474), (778, 494), (792, 512),
        (806, 533), (785, 527), (760, 520), (740, 512), (715, 502), (695, 496), (676, 481), (670, 465), (670, 456),
        (661, 448), (648, 441), (633, 427), (611, 408), (590, 404), (566, 380)]
BODY = P.poly(TORSO, HEAD, ARM_UP, ARM_LOW, [(0, 560), (560, 560), (560, 690), (640, 820), (640, 941), (0, 941)])
FLOOR = P.poly([(0, 0), (130, 0), (215, 130), (205, 220), (120, 240), (140, 300), (130, 480), (160, 560), (110, 620),
                (0, 700)])  # kolumna po lewej

# --- pierścień i rama tarczy ciągną się pod wskazówkami: wypełnianie dziury po obwodzie elipsy ---
RING = np.float32([(230, 380), (776, 400), (500, 153), (640, 190), (715, 235), (762, 320), (775, 440), (745, 525),
                   (690, 600), (560, 655), (330, 195), (262, 270)])
(CX, CY), (DA, DB), TILT = cv2.fitEllipse(RING)
TURN = np.deg2rad(TILT)
plain_columns = kit.columns  # oryginał; niżej podmieniony
AN, RN = 3000, 620  # kąty × promienie (1 = pierścień = 340 wierszy)
ang, rad = np.meshgrid(np.arange(AN, dtype=np.float32) / AN * 2 * np.pi, np.arange(RN, dtype=np.float32) / 340)
eu, ev = np.cos(ang) * rad * DA / 2, np.sin(ang) * rad * DB / 2
TO_X = np.float32(CX + eu * np.cos(TURN) - ev * np.sin(TURN))
TO_Y = np.float32(CY + eu * np.sin(TURN) + ev * np.cos(TURN))
du, dv = P.X - CX, P.Y - CY
bu = (du * np.cos(TURN) + dv * np.sin(TURN)) / (DA / 2)
bv = (-du * np.sin(TURN) + dv * np.cos(TURN)) / (DB / 2)
RAD = np.hypot(bu, bv)
ANG = np.mod(np.arctan2(bv, bu), 2 * np.pi)
SHIFT = AN // 2  # szew kąta 0 (prawa strona) z dala od dziury


def around(img, hole):
    polar = cv2.remap(np.float32(img), TO_X, TO_Y, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
    gap = cv2.remap(np.float32(hole), TO_X, TO_Y, cv2.INTER_LINEAR)
    polar, gap = np.roll(polar, SHIFT, 1).transpose(1, 0, 2), np.roll(gap, SHIFT, 1).T
    done = np.roll(plain_columns(polar, gap).transpose(1, 0, 2), -SHIFT, 1)
    back = cv2.remap(done, np.float32(ANG / (2 * np.pi) * AN), np.float32(RAD * 340), cv2.INTER_LINEAR,
                     borderMode=cv2.BORDER_REPLICATE)
    k = (smooth(0.78, 0.9, RAD) * hole)[..., None]
    return img * (1 - k) + back * k


kit.columns = around  # guide="columns" = po obwodzie tarczy

# --- to, co zasłania koła zębate (stoi, więc bez domalowywania pod spodem) ---
FRAME = P.poly([(960, 200), (1030, 200), (1040, 262), (1046, 290), (1052, 306), (1056, 340), (1058, 400), (1062, 432),
                (1068, 452), (1070, 480), (1074, 500), (1072, 570), (960, 570)])
STONES = P.poly([(1224, 646), (1232, 632), (1250, 618), (1290, 604), (1420, 560), (1420, 941), (980, 941), (980, 850),
                 (1012, 826), (1040, 832), (1062, 842), (1110, 850), (1130, 840), (1160, 833), (1208, 842),
                 (1211, 820), (1222, 808), (1250, 800), (1248, 770), (1250, 752), (1262, 745), (1288, 744),
                 (1289, 720), (1283, 690), (1286, 656), (1262, 652), (1240, 648)])
def only_by(x, y, rx, ry):
    """Zasłona sięga tylko tam, gdzie chodzi koło, i gaśnie na boki – jej reszta nie odcina się przy rozbłysku."""
    return 1 - smooth(1.0, 1.3, np.hypot((P.X - x) / rx, (P.Y - y) / ry))


P.layers.append(("stones", P.art.copy(), blur(STONES, 1.6) * only_by(1178, 782, 158, 158)))
P.layers.append(("frame", P.art.copy(), blur(FRAME, 1.6) * only_by(1060, 398, 94, 116)))


def no_mist(px=12):
    """Obrys bywa szerszy od sylwetki: skrawki jasnej mgły z brzegu wycinka zostają na płycie."""
    name, rgb, a = P.layers[-1]
    under, art = (cv2.cvtColor(np.uint8(i), cv2.COLOR_BGR2GRAY).astype(np.float32) for i in (P.plate, P.art))
    chip = smooth(0.6, 0.78, art / np.maximum(under, 1)) * smooth(36, 46, under)
    P.layers[-1] = (name, rgb, a * (1 - chip * (1 - kit.inner(np.float32(a > 0.5), px))))


# --- wycinki od najbliższego ---
TOR, HUB = P.poly(TORSO), P.poly(MINUTE, HOUR)
P.cut("head", HEAD, avoid=BODY, behind=TOR)
P.cut("arm_up", ARM_UP, avoid=np.maximum(BODY, HUB), behind=np.maximum(TOR, HUB))
P.cut("arm_low", ARM_LOW, avoid=np.maximum(BODY, HUB), behind=np.maximum(TOR, HUB))
no_mist()
P.cut("torso", TORSO, avoid=np.maximum.reduce([BODY, HUB, FLOOR]))
no_mist()
P.cut("minute", MINUTE, avoid=P.poly(HOUR), behind=P.poly(HOUR), guide="columns")
no_mist()
# czubek w spoczynku ginie w ramie zegara; przy obrocie widać go całego, więc jest zaostrzony
TAPER = P.poly([(480, 180), (835, 180), (850, 204), (880, 199), (904, 197), (882, 213), (852, 241), (835, 300), (835, 420),
                (480, 420)])
P.layers[-1] = P.layers[-1][:2] + (P.layers[-1][2] * blur(TAPER, 1.5),)
P.cut("hour", HOUR, guide="columns")
no_mist()
# okruchy między wycinkami: wszystko ciemniejsze od mgły wokół w środku tarczy
LUM = cv2.cvtColor(np.uint8(P.plate), cv2.COLOR_BGR2GRAY).astype(np.float32)
CRUMBS = P.poly([(372, 360), (640, 330), (720, 480), (640, 640), (552, 640), (522, 560), (470, 500), (372, 420)])
CRUMBS *= np.float32(blur(LUM, 1) < 0.95 * blur(LUM, 22))
k = blur(kit.grown(CRUMBS, 5), 2)[..., None]
P.plate = P.plate * (1 - k) + blur(fill_in(P.plate, kit.grown(CRUMBS, 9)), 3) * (1 + P.strokes(0.022)) * k


# --- koła zębate ---
def gear(name, x, y, squash, r_tip, r_root, r_in, teeth, first_deg, dark, mist, hole):
    """Całe koło narysowane od nowa. `squash` – perspektywa (koło jest rysowane okrągłe, ściska je rodzic w JSON)."""
    rough = sum(blur(P.rng.normal(size=(P.H, P.W)).astype(np.float32), s) * s for s in (5, 10))
    rough /= rough.std()
    dx, dy = P.X - x + rough * 1.8, P.Y - y + np.roll(rough, 40, 0) * 1.8
    r, t = np.hypot(dx, dy), np.rad2deg(np.arctan2(dy, dx))
    step = 360 / teeth
    off = np.abs(np.mod(t - first_deg + step / 2, step) - step / 2) / step  # 0 w środku zęba
    wide = 0.3 - 0.07 * smooth(r_root, r_tip, r)
    tooth = smooth(0.035, -0.035, off - wide)
    edge = r_root + (r_tip - r_root) * tooth
    a = smooth(1.8, -1.8, r - edge) * smooth(-1.8, 1.8, r - r_in)
    deep = cv2.distanceTransform(np.uint8(a > 0.5), cv2.DIST_L2, 5)
    rim = np.exp(-deep / 9)[..., None] * 0.3
    col = np.float32(dark) * (1 - rim) + np.float32(mist) * rim
    col = col * (1 + P.strokes(0.03))
    # pod spodem: mgła z sąsiedztwa zamiast namalowanego kawałka koła
    flat = np.hypot((P.X - x) / squash, P.Y - y)
    spot = np.float32(flat < r_tip + 9) * (1 - np.float32(hole))
    others = np.maximum(np.maximum(FRAME, STONES), P.poly([(900, 720), (1012, 720), (1012, 941), (900, 941)]))
    clean = cv2.GaussianBlur(fill_in(P.plate, np.maximum(spot, others)), (0, 0), 6)
    k = blur(spot, 7)[..., None]
    P.plate = P.plate * (1 - k) + clean * (1 + P.strokes(0.03)) * k
    P.layers.append((name, col, a))


def tone(x, y, r=6):
    return P.art[y - r:y + r, x - r:x + r].reshape(-1, 3).mean(0)


gear("gear_low", 1178, 782, 1.0, 153, 126, 62, 16, 180.0, tone(1130, 700), tone(1060, 680), P.disc(1172, 790, 44))
gear("gear_up", 1060, 398, 0.8, 112, 92, 41, 12, -82.0, tone(1105, 400), tone(1070, 275), P.disc(1074, 398, 15))

# --- mapy ---
LUM = blur(cv2.cvtColor(np.uint8(P.plate), cv2.COLOR_BGR2GRAY), 3)
LOW = P.poly([(120, 556), (200, 545), (300, 520), (420, 540), (520, 610), (560, 690), (640, 820), (640, 941), (0, 941)])
DIAL = np.float32(RAD < 1.5) * (1 - LOW) * (1 - FLOOR) * (P.X < 905)
SOLID = np.maximum.reduce([LOW, FLOOR, FRAME, STONES, P.poly([(560, 800), (1672, 800), (1672, 941), (560, 941)])])
P.depth(0.2, 0.42, [(0.34, P.poly([(900, 0), (1060, 250), (1070, 640), (960, 700), (880, 620), (940, 380), (760, 0)])),
                    (0.34, FRAME), (0.45, STONES), (0.55, BODY), (0.8, FLOOR),
                    (0.8, P.poly([(0, 700), (270, 720), (290, 810), (700, 850), (980, 850), (980, 941), (0, 941)]))])
P.glow(DIAL * smooth(42, 75, LUM))
inside = np.float32(RAD < 0.9) * (1 - LOW)
P.mist(up=np.maximum(inside, DIAL * 0.8), side=np.float32(P.X > 1060) * smooth(26, 42, LUM),
       hold=[SOLID, P.poly([(1400, 200), (1672, 140), (1672, 520), (1400, 520)])])
P.shine((1 - SOLID) * smooth(1080, 1260, P.X) * smooth(150, 230, np.hypot((P.X - 1030) / 0.9, P.Y - 400))
        * smooth(165, 260, np.hypot(P.X - 1178, P.Y - 782)))
P.smoke_room((STONES, 0.5), (FLOOR, 0.9), (BODY, 0.25), (np.float32(P.X > 1180), 0.45))
P.save(OUT)
