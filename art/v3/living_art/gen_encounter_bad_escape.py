# Mapy ożywienia ilustracji „Ucieczka z kapsuły” (encounter_bad_escape_bg) – scripts/ui/living_art.gd. Ilustracji NIE
# zmienia, tylko ją czyta.   python3 art/v3/living_art/gen_encounter_bad_escape.py [<katalog na podgląd map>]
# _depth: R głębia (jasne = bliżej), G rytm ruchu (0 oddech, 0.5 węże, 1 palce), B szkło (poświata, bąbelki)
# _move : RG kierunek i siła przesunięcia (128 = stoi), B faza
# _light: R mgła w szkle i G mgła w tle, które płyną (0 przy konturach), B poświata mgły i snopów w tle
# Demon jest rozcięty na wycinki (mocniejszy ruch, 1.01.2027): _plate to ilustracja bez głowy, przedramienia i łapy
# z domalowaną mgłą, _head/_arm/_hand to wycinki z przezroczystością; złożone w spoczynku dają oryginał.
# _rig  : lewa połowa R palec (nr·40), G luz nasady, B luz kolanka (0 = zrośnięte z dłonią); prawa R łapa, G ramię, B głowa
# _smoke: gdzie widać kłęby – R w szkle, G poza szkłem; _puffs: 4 malowane kłęby dymu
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
# palce: nasada, dalsze kolanko, pazur – te same punkty co ui.living_art.pictures.*.fingers
FINGERS = [[(684, 388), (704, 367), (726, 348)], [(716, 405), (752, 400), (788, 445)],
           [(738, 436), (742, 474), (728, 540)], [(738, 436), (758, 470), (777, 519)],
           [(682, 462), (683, 490), (664, 527)], [(622, 430), (588, 443), (571, 478)]]
# wycinki – obrys z zapasem, dokładny brzeg liczy `matte` z jasności
HAND_CUT = [(640, 399), (662, 386), (670, 370), (690, 359), (712, 353), (722, 348), (730, 345), (728, 352), (716, 366),
            (704, 380), (693, 394), (697, 400), (720, 394), (750, 389), (767, 402), (778, 420), (789, 444), (778, 442),
            (752, 427), (736, 414), (716, 420), (722, 424), (744, 426), (756, 433), (762, 450), (762, 465), (778, 485),
            (780, 506), (776, 519), (764, 496), (750, 487), (744, 515), (727, 541), (724, 535), (727, 500), (728, 458),
            (710, 454), (692, 470), (693, 492), (684, 512), (664, 527), (663, 514), (672, 492), (667, 468), (655, 456),
            (640, 449), (612, 445), (598, 458), (585, 460), (572, 478), (568, 456), (578, 440), (594, 423), (618, 416)]
ARM_CUT = [(520, 320), (560, 332), (578, 352), (588, 374), (604, 378), (634, 396), (662, 388), (690, 400), (690, 440),
           (640, 442), (612, 428), (584, 424), (560, 432), (520, 440)]
HEAD_CUT = [(384, 205), (390, 210), (392, 226), (404, 238), (418, 243), (430, 242), (442, 258), (452, 262), (464, 246),
            (478, 251), (487, 242), (494, 246), (505, 259), (520, 275), (530, 268), (534, 254), (530, 216), (536, 220),
            (546, 238), (553, 258), (550, 278), (545, 290), (532, 300), (530, 322), (522, 345), (510, 400), (440, 400),
            (430, 340), (430, 300), (421, 280), (419, 266), (400, 256), (388, 242), (383, 228)]
SHOULDERS = [(200, 345), (262, 303), (322, 313), (352, 290), (400, 300), (432, 304), (470, 312), (527, 329), (558, 333),
             (580, 362), (600, 378), (560, 480), (200, 480)]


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


glass, head, body = poly(GLASS), poly(HEAD), poly(BODY)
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
depth = depth * (1 - torso) + 0.52 * torso
depth = depth * (1 - frame) + 0.78 * frame
base = poly(BASE) * (1 - glass)
depth = depth * (1 - base) + 0.95 * base
depth = blur(depth, 5)

# --- ruch ---
move = np.zeros((H, W, 2), np.float32)
phase = np.zeros((H, W), np.float32)
rhythm = np.zeros((H, W), np.float32)
# oddech: barki w górę i lekko na boki, głowa później, dół tułowia stoi
whole = np.maximum(body, head)
inside = cv2.distanceTransform(np.uint8(glass > 0.5), cv2.DIST_L2, 5)
chest = blur(near(whole, 40) * smooth(0, 30, inside + 60 * smooth(640, 690, X)), 8) * (1 - smooth(440, 720, Y))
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
move = np.dstack([blur(move[..., 0], 2), blur(move[..., 1], 2)])
phase, rhythm = blur(phase, 3), blur(rhythm, 3)

# --- wycinki demona i domalowane tło ---
rng = np.random.default_rng(7)
art_f = art.astype(np.float32)


def fill_in(img, hole):
    """Wypełnia dziurę barwą z otoczenia: coraz szersze rozmycie samych znanych pikseli."""
    known = np.float32(hole < 0.5)
    out, have = img * known[..., None], known.copy()
    for s in (2, 4, 8, 16, 32, 64, 128):
        both, f = np.dstack([img * known[..., None], known]), max(s // 4, 1)  # szerokie rozmycie na pomniejszeniu
        both = blur(cv2.resize(both, (W // f, H // f), interpolation=cv2.INTER_AREA), s / f)
        both = cv2.resize(both, (W, H), interpolation=cv2.INTER_LINEAR)
        w = both[..., 3]
        avg = both[..., :3] / np.maximum(w, 1e-5)[..., None]
        take = np.clip(w * 6, 0, 1) * (1 - have)
        out += avg * take[..., None]
        have += take
    return out / np.maximum(have, 1e-5)[..., None]


def columns(img, hole):
    """Pionowe pasy (krawędź szkła, rant) ciągną się przez dziurę: przejście między brzegiem nad i pod nią."""
    out = img.copy()
    soft = cv2.GaussianBlur(img, (0, 0), sigmaX=1.0, sigmaY=5)
    for x in np.flatnonzero(hole.max(0) > 0.5):
        ys = np.flatnonzero(hole[:, x] > 0.5)
        for run in np.split(ys, np.flatnonzero(np.diff(ys) > 1) + 1):
            a, b = max(run[0] - 6, 0), min(run[-1] + 6, H - 1)
            t = smooth(0, 1, (run - a) / (b - a))[:, None]
            out[run, x] = soft[a, x] * (1 - t) + soft[b, x] * t
    return out


def strokes(amp):
    """Plamy pędzla jak w namalowanej mgle."""
    n = sum(blur(rng.normal(size=(H, W)).astype(np.float32), s) * s * a for s, a in ((3, 0.5), (7, 0.8), (16, 1.0)))
    return cv2.medianBlur(np.float32(n / n.std()), 5)[..., None] * amp


def solid_cut(pts, grow):
    return np.float32(cv2.dilate(np.uint8(poly(pts) > 0.5), np.ones((grow, grow), np.uint8)))


hole = np.maximum(solid_cut(HAND_CUT, 15), solid_cut(ARM_CUT, 11) * (X > 590))
hole = np.where((Y < 352) & (X > 715), solid_cut(HAND_CUT, 7), hole)  # kciuk prawie dotyka ciemnej gałki ramy
mist = fill_in(art_f, np.maximum(hole, np.float32((poly(ARM_CUT) > 0.5) & (X > 560))))
cols = columns(fill_in(art_f, hole), hole)
mist = mist + (cols - mist) * (smooth(640, 672, X) * (1 - 0.5 * smooth(740, 770, X)))[..., None]
mist = cv2.GaussianBlur(mist, (0, 0), 2.5)
k = np.maximum(hole, blur(hole, 3))
k = np.maximum(k * smooth(580, 632, X), blur(solid_cut(HAND_CUT, 9), 2))[..., None]
plate = art_f * (1 - k) + mist * (1 + strokes(0.022)) * k
# za głową: mgła nad linią barków, pod nią ciemny tors
head_hole = solid_cut(HEAD_CUT, 13) * (Y < 352)
sky = fill_in(art_f, np.maximum(head_hole, poly(SHOULDERS) + np.float32(Y > 335)))
neck = fill_in(art_f, np.maximum(head_hole, 1 - poly(SHOULDERS) * (Y > 306)))
line = blur(poly(SHOULDERS), 3)[..., None]
behind = (sky * (1 - line) + neck * line) * (1 + strokes(0.022))
k = (head_hole * (1 - smooth(300, 324, Y)))[..., None]
plate = plate * (1 - k) + behind * k


def matte(pts, back_of):
    """Krycie brzegu z jasności między tłem a wycinkiem; kolor dobrany tak, by w spoczynku wyszedł oryginał."""
    m = np.uint8(poly(pts) > 0.5)
    core = cv2.erode(m, np.ones((7, 7), np.uint8))
    zone = cv2.dilate(m, np.ones((7, 7), np.uint8))
    ink = fill_in(art_f, 1 - core.astype(np.float32))
    gap = back_of - ink
    a = np.sum((back_of - art_f) * gap, -1) / np.maximum(np.sum(gap * gap, -1), 1)
    a = smooth(0.15, 0.85, a) * zone
    weak = 1 - smooth(20, 40, np.linalg.norm(gap, axis=-1))  # ciemne na ciemnym: brzeg z obrysu
    a = a * (1 - weak) + blur(poly(pts), 1) * weak
    a = np.maximum(a, blur(core.astype(np.float32), 1))
    col = (art_f - plate * (1 - a[..., None])) / np.maximum(a, 0.02)[..., None]
    trust = smooth(0.55, 0.95, a)[..., None]
    return np.clip(col, 0, 255) * trust + ink * (1 - trust), a


hand_rgb, hand_a = matte(HAND_CUT, mist)
hand_rgb = np.minimum(hand_rgb, fill_in(art_f, 1 - np.float32(cv2.erode(np.uint8(poly(HAND_CUT) > 0.5), np.ones((9, 9), np.uint8)))) * 1.25 + 6)
arm_rgb, arm_a = matte(ARM_CUT, mist)
arm_rgb = np.where((hand_a[..., None] > 0.5) & (X[..., None] > 556), fill_in(art_f, np.maximum(
    1 - np.float32(arm_a > 0.9), np.float32(hand_a > 0.05))), arm_rgb)  # pod łapą ciągnie się przedramię
arm_a = arm_a * smooth(548, 578, X) * (1 - smooth(660, 684, X)) * (1 - smooth(408, 430, Y) * (1 - smooth(600, 640, X)))
head_rgb, head_a = matte(HEAD_CUT, sky)
# broda rozpływa się w torsie, bez krawędzi, którą zdradziłby dym za głową
chin = 1 - smooth(0.5, 1, np.hypot((X - 480) / 60, (Y - 318) / 52))
head_a = head_a * np.maximum(chin * (Y < 380), 1 - smooth(318, 334, Y))
plate = np.clip(plate, 0, 255)
rest = plate.copy()
for rgb, al in ((arm_rgb, arm_a), (head_rgb, head_a), (hand_rgb, hand_a)):
    rest = rest * (1 - al[..., None]) + rgb * al[..., None]
gap = np.abs(rest - art_f).max(-1)
print("zlozenie a oryginal: srednio %.2f, najwiecej %.0f w %s" % (gap.mean(), gap.max(), np.unravel_index(gap.argmax(), gap.shape)))
plate = np.uint8(plate + 0.5)

# --- szkielet łapy ---
finger = np.argmin(np.stack([line_dist(f) for f in FINGERS]), 0)
solid = cv2.dilate(np.uint8(hand_a > 0.5), np.ones((3, 3), np.uint8))
loose = []
for same in (np.where(finger == 3, 2, finger), finger):  # w litej dłoni palce rozchodzą się łagodnie; 2 i 3 mają wspólną nasadę
    seam = (cv2.erode(np.uint8(same), np.ones((3, 3), np.uint8)) != same) & (solid > 0)
    loose.append(smooth(0, 18, cv2.distanceTransform(np.uint8(~seam), cv2.DIST_L2, 5)))
rig = np.hstack([np.dstack([finger * 40.0, loose[0] * 255, loose[1] * 255]),
                 np.dstack([np.full((H, W), 255.0), smooth(545, 655, X) * 255, (1 - smooth(318, 392, Y)) * 255])])

# --- kłęby: cztery plamy dymu, jasne od góry, z poszarpanym brzegiem ---
PUFF = 256
yy, xx = np.mgrid[0:PUFF, 0:PUFF].astype(np.float32) / PUFF * 2 - 1
puffs = []
for i in range(4):
    lump, top = np.zeros((PUFF, PUFF), np.float32), np.zeros((PUFF, PUFF), np.float32)
    for _ in range(26):
        t, r0 = rng.uniform(0, 2 * np.pi), 0.55 * np.sqrt(rng.uniform())
        cx, cy, r = np.cos(t) * r0, np.sin(t) * r0 * 0.8, rng.uniform(0.18, 0.36)
        h = np.sqrt(np.clip(1 - ((xx - cx) ** 2 + (yy - cy) ** 2) / r ** 2, 0, 1)) * r
        lit = np.clip(0.55 - (yy - cy) / r * 0.45 - (xx - cx) / r * 0.15, 0, 1)
        top = np.where(h > lump, lit, top)
        lump = np.maximum(lump, h)
    noise = sum(blur(rng.normal(size=(PUFF, PUFF)).astype(np.float32), s) * s for s in (4, 9, 18))
    noise /= noise.std()
    al = smooth(0.02, 0.72, blur(lump, 16) * 1.9 + noise * 0.1) * (1 - smooth(0.38, 0.94, np.hypot(xx, yy)))
    shade = np.clip(blur(top, 10) + noise * 0.07, 0, 1)
    shade = cv2.medianBlur(np.uint8(shade * 255), 9)
    al = cv2.medianBlur(np.uint8(al * 255), 7)
    puffs.append(np.dstack([cv2.GaussianBlur(shade, (0, 0), 1.5)] * 3 + [cv2.GaussianBlur(al, (0, 0), 1.5)]))
cv2.imwrite(NAME + "_puffs.png", np.vstack([np.hstack(puffs[:2]), np.hstack(puffs[2:])]))

# --- światło i mgła: płynie tylko to, co nie ma ostrego konturu ---
L = cv2.cvtColor(plate, cv2.COLOR_BGR2GRAY)
edge = cv2.Canny(cv2.GaussianBlur(L, (0, 0), 2.2), 16, 38)
n, lab, stats, _ = cv2.connectedComponentsWithStats(edge, connectivity=8)
for i in range(1, n):  # krótkie kreski to pociągnięcia pędzla w mgle, nie kontur
    if stats[i, cv2.CC_STAT_AREA] < 60:
        edge[lab == i] = 0
solid = np.maximum.reduce([frame, hose, near(poly(BODY), 1) * (1 - smooth(300, 420, Y))])
hold = np.uint8((edge > 0) | (solid > 0.5) | (glass < 0.5) & (X < 735)) * 255
for _, pts in BACK:  # zbiorniki i rury w tle stoją, płynie powietrze między nimi
    hold[poly(pts) > 0.5] = 255
hold[(X > 655) & (X < 740) & (Y > 500) & (Y < 870)] = 255  # jasny rant szkła
free = cv2.distanceTransform(255 - hold, cv2.DIST_L2, 5)
flow_in = blur(smooth(3, 42, free), 4) * glass
outside = (1 - glass) * (1 - frame) * (1 - hose)
flow_out = blur(smooth(3, 42, free), 4) * outside * smooth(740, 790, X)
# ta sama zmiana jasności na wężach i łapie co obok nich – inaczej świeci im obwódka
air = blur((1 - glass) * (1 - frame) * np.clip(1.25 - back * 1.5, 0.1, 1), 10) * (1 - glass) * (1 - 0.7 * frame)
shine = blur(glass, 3) * glass * (1 - 0.55 * torso)


def save(tag, bgr_from_rgb):
    img = np.dstack(bgr_from_rgb[::-1])
    img = cv2.resize(img, None, fx=OUT_SCALE, fy=OUT_SCALE, interpolation=cv2.INTER_AREA)
    img = np.uint8(np.clip(img, 0, 255) + 0.5)
    cv2.imwrite("%s_%s.png" % (NAME, tag), img)
    return img


def cut(tag, rgb, al, box):
    x, y, w, h = box
    cv2.imwrite("%s_%s.png" % (NAME, tag), np.uint8(np.clip(np.dstack([rgb, al * 255]), 0, 255) + 0.5)[y:y + h, x:x + w])


cv2.imwrite(NAME + "_plate.webp", plate, [cv2.IMWRITE_WEBP_QUALITY, 97])
cut("hand", hand_rgb, hand_a, (540, 320, 272, 240))
cut("arm", arm_rgb, arm_a, (520, 300, 180, 180))
cut("head", head_rgb, head_a, (360, 190, 220, 220))
save("rig", [rig[..., 0], rig[..., 1], rig[..., 2]])
room = blur(np.float32(glass > 0.5) * smooth(0, 10, inside), 3)
room *= 1 - 0.85 * blur(body, 12) * (1 - smooth(385, 470, Y))  # barki i ramię zostają czytelną sylwetką
save("smoke", [room * 255, blur(1 - 0.75 * np.maximum(frame, base), 12) * 255, room * 0])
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
    x, y, w, h = 360, 190, 452, 370
    show = []
    for img in (art_f, np.float32(plate), rest):
        show.append(img[y:y + h, x:x + w])
    for rgb, al in ((head_rgb, head_a), (arm_rgb, arm_a), (hand_rgb, hand_a)):
        show.append((rgb * al[..., None] + np.float32([150, 60, 150]) * (1 - al[..., None]))[y:y + h, x:x + w])
    shots = []
    for c, cap in zip(show, ["oryginal", "tlo domalowane pod demonem", "zlozone w spoczynku", "glowa", "przedramie",
                             "lapa"]):
        shots.append(np.uint8(np.clip(c, 0, 255)))
        cv2.putText(shots[-1], cap, (8, h - 10), cv2.FONT_HERSHEY_SIMPLEX, 0.6, (255, 255, 255), 1, cv2.LINE_AA)
    grid = np.vstack([np.hstack(shots[:3]), np.hstack(shots[3:])])
    cv2.imwrite(sys.argv[1] + "/warstwy.png", cv2.resize(grid, None, fx=1.5, fy=1.5, interpolation=cv2.INTER_CUBIC))
