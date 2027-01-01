# Mapy ożywienia ilustracji „Ucieczka z kapsuły” (encounter_bad_escape_bg) – scripts/ui/living_art.gd. Ilustracji NIE
# zmienia, tylko ją czyta.   python3 art/v3/living_art/gen_encounter_bad_escape.py [<katalog na podgląd map>]
# _depth: R głębia (jasne = bliżej), G rytm ruchu (0 oddech, 0.5 węże, 1 palce), B szkło (poświata, bąbelki)
# _move : RG kierunek i siła przesunięcia (128 = stoi), B faza
# _light: R mgła w szkle i G mgła w tle, które płyną (0 przy konturach), B poświata mgły i snopów w tle
import sys

import cv2
import numpy as np

DIR = "assets/sprites/v3/encounter/"
NAME = DIR + "encounter_bad_escape"
OUT_SCALE = 0.5
art = cv2.imread(NAME + ".webp", cv2.IMREAD_COLOR)
H, W = art.shape[:2]
Y, X = np.mgrid[0:H, 0:W].astype(np.float32)

GLASS = [(235, 135), (300, 115), (360, 108), (440, 115), (540, 145), (620, 185), (665, 225), (690, 275), (688, 320),
         (694, 365), (730, 380), (728, 540), (733, 680), (735, 855), (650, 855), (635, 880), (590, 868), (500, 850),
         (375, 840), (375, 795), (350, 775), (310, 770), (305, 725), (228, 710), (232, 640), (215, 610), (185, 605),
         (190, 545), (180, 530), (183, 480), (170, 450), (150, 440), (155, 400), (165, 355), (185, 340), (188, 310),
         (168, 295), (205, 240), (215, 200)]
HEAD = [(386, 208), (392, 230), (415, 245), (432, 260), (460, 252), (490, 245), (515, 262), (533, 255), (530, 220),
        (545, 232), (549, 268), (530, 295), (528, 335), (500, 365), (450, 365), (432, 320), (425, 275), (395, 250)]
BODY = [(215, 320), (275, 297), (320, 312), (350, 288), (432, 300), (530, 325), (560, 332), (578, 362), (600, 378),
        (640, 396), (645, 440), (580, 440), (520, 470), (490, 520), (490, 620), (330, 620), (300, 530), (340, 470),
        (345, 430), (260, 450), (225, 490), (215, 400)]
HAND = [(632, 396), (660, 388), (680, 366), (725, 346), (700, 385), (700, 400), (745, 390), (765, 405), (787, 444),
        (762, 436), (760, 460), (778, 485), (776, 518), (755, 495), (728, 540), (725, 462), (692, 466), (692, 495),
        (664, 527), (672, 470), (640, 448), (600, 458), (571, 478), (568, 455), (600, 420)]
FRAME = [(0, 0), (600, 0), (690, 70), (725, 120), (748, 200), (752, 260), (785, 290), (788, 322), (760, 352), (694, 365),
         (735, 850), (800, 870), (840, 895), (850, 941), (0, 941)]
BASE = [(0, 415), (100, 420), (165, 450), (185, 600), (232, 640), (232, 710), (305, 725), (310, 770), (375, 795),
        (375, 840), (640, 880), (850, 941), (0, 941)]
# tło: wielokąt, głębia
BACK = [
    (0.22, [(755, 200), (880, 200), (880, 340), (840, 390), (860, 460), (865, 520), (940, 540), (940, 941), (740, 941),
            (735, 400)]),
    (0.34, [(1345, 500), (1410, 468), (1480, 500), (1490, 600), (1480, 700), (1360, 700)]),
    (0.34, [(1195, 670), (1250, 650), (1315, 670), (1310, 860), (1195, 860)]),
    (0.55, [(1095, 890), (1150, 845), (1250, 850), (1310, 740), (1370, 700), (1490, 680), (1672, 640), (1672, 941),
            (1095, 941)]),
    (0.7, [(1515, 290), (1580, 255), (1672, 240), (1672, 941), (1490, 700), (1490, 590), (1535, 530)]),
    (0.8, [(1380, 941), (1430, 880), (1540, 845), (1672, 840), (1672, 941)]),
]
HOSES = [[(730, 0), (750, 90), (820, 190), (950, 235), (1080, 215), (1180, 150), (1260, 70), (1300, 0)],
         [(1110, 160), (1190, 210), (1290, 255), (1420, 262), (1540, 235), (1610, 200)],
         [(1322, 0), (1335, 130), (1380, 210), (1440, 250)]]
# palce: staw, dalsze kolanka aż po pazur, pół grubości, kierunek zgięcia, faza
FINGERS = [([(688, 385), (722, 351)], 12, 1, 0.0), ([(742, 400), (765, 418), (786, 443)], 13, 1, 0.12),
           ([(745, 452), (737, 490), (729, 536)], 14, 1, 0.3), ([(752, 462), (768, 485), (776, 516)], 11, 1, 0.3),
           ([(682, 466), (682, 492), (667, 524)], 13, -1, 0.5), ([(612, 430), (590, 440), (572, 475)], 14, -1, 0.68)]


def poly(pts):
    m = np.zeros((H, W), np.uint8)
    cv2.fillPoly(m, [np.int32(pts)], 255, cv2.LINE_AA)
    return m.astype(np.float32) / 255


def blur(m, s):
    return cv2.GaussianBlur(m, (0, 0), s)


def smooth(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def line_dist(pts):
    m = np.full((H, W), 255, np.uint8)
    cv2.polylines(m, [np.int32(pts)], False, 0, 1)
    return cv2.distanceTransform(m, cv2.DIST_L2, 5)


def near(mask, px):
    """1 w masce, gładko do 0 w odległości px."""
    d = cv2.distanceTransform(np.uint8(mask < 0.5) * 255, cv2.DIST_L2, 5)
    return 1 - smooth(0, px, d)


glass, head, body, hand = poly(GLASS), poly(HEAD), poly(BODY), poly(HAND)
frame = poly(FRAME) * (1 - glass)
hose = near(np.float32(np.min([line_dist(h) for h in HOSES], 0) < 17), 4)

# --- głębia ---
depth = 0.06 + 0.1 * smooth(300, 941, Y)
for d, pts in BACK:
    m = poly(pts)
    depth = depth * (1 - m) + d * m
back = depth.copy()
depth = depth * (1 - hose) + 0.62 * hose
depth = depth * (1 - glass) + 0.36 * glass
torso = np.maximum(blur(body, 14), blur(head, 3)) * glass
depth = depth * (1 - torso) + 0.5 * torso
depth = depth * (1 - frame) + 0.78 * frame
base = poly(BASE) * (1 - glass)
depth = depth * (1 - base) + 0.95 * base
arm = near(hand, 5) * smooth(560, 680, X)
depth = depth * (1 - arm) + 0.86 * arm
depth = blur(depth, 5)

# --- ruch ---
move = np.zeros((H, W, 2), np.float32)
phase = np.zeros((H, W), np.float32)
rhythm = np.zeros((H, W), np.float32)
# oddech: barki w górę i lekko na boki, głowa później, dół tułowia stoi
whole = np.maximum.reduce([body, head, hand])
chest = blur(near(whole, 26), 7) * (1 - smooth(420, 620, Y))
move[..., 0] = chest * np.clip((X - 440) / 260, -1, 1) * 0.35
move[..., 1] = -chest * (1 - 0.35 * smooth(560, 700, X))
phase += 0.1 * smooth(560, 720, X) + 0.07 * blur(near(head, 10), 8)
# węże: im niżej zwisa, tym szersze wychylenie
hang = blur(near(hose, 26), 5) * smooth(0, 230, Y)
hang *= 1 - near(frame, 20)
pick = hang > 0.02
move[..., 0] = np.where(pick, hang, move[..., 0])
move[..., 1] = np.where(pick, hang * 0.3, move[..., 1])
phase = np.where(pick, 0.2 * X / W, phase)
rhythm[near(hose, 40) > 0] = 0.5
# palce: obrót wokół stawu, najmocniej na pazurze
best = np.zeros((H, W), np.float32)
for pts, wide, way, ph in FINGERS:
    w = 1 - smooth(wide, wide + 15, line_dist(pts))
    root, tip = np.float32(pts[0]), np.float32(pts[-1])
    span = tip - root
    along = np.clip(((X - root[0]) * span[0] + (Y - root[1]) * span[1]) / (span @ span), 0, 1.1)
    w = w * along * along
    turn = np.stack([-(Y - root[1]), X - root[0]], -1) / np.linalg.norm(span) * way
    take = w > best
    best = np.where(take, w, best)
    for c in (0, 1):
        move[..., c] = np.where(take, move[..., c] * (1 - w) + turn[..., c] * w, move[..., c])
    phase = np.where(take, phase * (1 - w) + ph * w, phase)
rhythm = np.maximum(rhythm, smooth(0.0, 0.25, best))
move = np.dstack([blur(move[..., 0], 2), blur(move[..., 1], 2)])
phase, rhythm = blur(phase, 3), blur(rhythm, 3)

# --- światło i mgła: płynie tylko to, co nie ma ostrego konturu ---
L = cv2.cvtColor(art, cv2.COLOR_BGR2GRAY)
edge = cv2.Canny(cv2.GaussianBlur(L, (0, 0), 2.2), 16, 38)
n, lab, stats, _ = cv2.connectedComponentsWithStats(edge, connectivity=8)
for i in range(1, n):  # krótkie kreski to pociągnięcia pędzla w mgle, nie kontur
    if stats[i, cv2.CC_STAT_AREA] < 60:
        edge[lab == i] = 0
solid = np.maximum.reduce([head, hand, frame, hose, near(poly(BODY), 1) * (1 - smooth(300, 420, Y))])
hold = np.uint8((edge > 0) | (solid > 0.5) | (glass < 0.5) & (X < 735)) * 255
for _, pts in BACK:  # zbiorniki i rury w tle stoją, płynie powietrze między nimi
    hold[poly(pts) > 0.5] = 255
hold[(X > 655) & (X < 740) & (Y > 500) & (Y < 870)] = 255  # jasny rant szkła
free = cv2.distanceTransform(255 - hold, cv2.DIST_L2, 5)
flow_in = blur(smooth(3, 42, free), 4) * glass
outside = (1 - glass) * (1 - frame) * (1 - hose) * (1 - near(hand, 8))
flow_out = blur(smooth(3, 42, free), 4) * outside * smooth(740, 790, X)
# ta sama zmiana jasności na wężach i łapie co obok nich – inaczej świeci im obwódka
air = blur((1 - glass) * (1 - frame) * np.clip(1.25 - back * 1.5, 0.1, 1), 10) * (1 - glass) * (1 - 0.7 * frame)
shine = blur(glass, 3) * glass * (1 - 0.55 * torso) * (1 - 0.9 * np.maximum(blur(head, 4), blur(hand, 4)))


def save(tag, bgr_from_rgb):
    img = np.dstack(bgr_from_rgb[::-1])
    img = cv2.resize(img, None, fx=OUT_SCALE, fy=OUT_SCALE, interpolation=cv2.INTER_AREA)
    img = np.uint8(np.clip(img, 0, 255) + 0.5)
    cv2.imwrite("%s_%s.png" % (NAME, tag), img)
    return img


maps = [save("depth", [depth * 255, rhythm * 255, shine * 255]),
        save("move", [move[..., 0] * 127 + 128, move[..., 1] * 127 + 128, phase * 255]),
        save("light", [flow_in * 255, flow_out * 255, air * 255])]
if len(sys.argv) > 1:
    half = cv2.resize(art, (maps[0].shape[1], maps[0].shape[0]), interpolation=cv2.INTER_AREA)
    cells = [half]
    for m, cap in zip(maps, ["depth: R glebia  G rytm  B szklo", "move: RG przesuniecie  B faza",
                             "light: R mgla w szkle  G mgla w tle  B poswiata tla"]):
        c = cv2.addWeighted(m, 0.8, half, 0.5, 0)
        cv2.putText(c, cap, (12, 455), cv2.FONT_HERSHEY_SIMPLEX, 0.7, (255, 255, 255), 2, cv2.LINE_AA)
        cells.append(c)
    cv2.imwrite(sys.argv[1] + "/maski.png", np.vstack([np.hstack(cells[:2]), np.hstack(cells[2:])]))
