# Mapy i wycinki ożywienia ilustracji „Zepsuty bęben” (encounter_bad_drum_bg). Ilustracji NIE zmienia, tylko ją czyta.
#   python3 art/v3/living_art/gen_encounter_bad_drum.py [<katalog na podglądy warstwy.png i mapy.png>]
# Diabeł: barki z ramieniem, przedramię z pięścią, młot, głowa i ogon to osobne, sztywne wycinki (łokieć i bark chowają
# się w ciemnej sylwetce, więc zamach może być szeroki i nic się nie rozciąga). Bębny: w trzech oknach jeżdżą domalowane
# symbole (`reel…`) i smugi (`streak…`) – na oryginale okna są puste.
# Tu też jest zamach: tabela POSES (kąty na ekranie) → krzywe `swing_…` w data/living_art/encounter_bad_drum_bg.json.
import json
import sys

from kit import Picture, blur, cv2, near, np, register, smooth

P = Picture("encounter_bad_drum_bg")
OUT = sys.argv[1] if len(sys.argv) > 1 else None

# --- 0. zamach: [s od początku zdarzenia, przesunięcie barku x, y, kąt ramienia, przedramienia, młota, głowa] ---
# kąty bezwzględne: 0 = w prawo, 90 = w dół; pierwszy wiersz to namalowana poza
POSES = [(0.0, 0, 0, 180, -90, -45, 0), (0.7, -14, -8, 195, -112, -84, -7), (0.98, -17, -9, 198, -116, -92, -9),
         (1.04, 14, 0, 196, -38, -20, 2), (1.08, 26, 36, 138, -6, -4, 9), (1.12, 37, 66, 79, 31, 9, 12),
         (1.3, 35, 62, 82, 28, 6, 10), (1.7, 4, 6, 190, -62, -50, -4), (1.86, 2, 2, 194, -70, -58, -6),
         (1.91, 18, 8, 190, -34, -18, 3), (1.95, 30, 40, 134, -4, -2, 11), (1.99, 39, 68, 79, 31, 9, 15),
         (2.9, 36, 64, 81, 30, 8, 12), (3.5, 16, 14, 174, -24, -18, 3), (4.3, 0, 0, 180, -90, -45, 0)]


def swing():
    first = POSES[0]
    path = "data/living_art/%s.json" % P.id
    text = open(path, encoding="utf-8").read()
    rows = {"swing_x": lambda p: p[1], "swing_y": lambda p: p[2], "swing_arm": lambda p: p[3] - first[3],
            "swing_fore": lambda p: (p[4] - first[4]) - (p[3] - first[3]),
            "swing_hammer": lambda p: (p[5] - first[5]) - (p[4] - first[4]), "swing_head": lambda p: p[6]}
    lines = text.split("\n")
    for name, get in rows.items():
        i = next(n for n, l in enumerate(lines) if l.startswith('    "%s":' % name))
        lines[i] = '    "%s": %s%s' % (name, json.dumps([[p[0], get(p)] for p in POSES]), "," * lines[i].endswith(","))
    json.loads("\n".join(lines))
    open(path, "w", encoding="utf-8").write("\n".join(lines))


swing()

# --- 1. obrysy w px ilustracji, z zapasem 2–4 px ---
HAMMER = [(464, 262), (482, 240), (502, 222), (530, 196), (546, 174), (562, 152), (574, 142), (566, 128), (562, 112),
          (566, 100), (580, 88), (598, 83), (612, 88), (624, 100), (638, 120), (653, 140), (640, 154), (632, 170),
          (620, 181), (606, 177), (596, 164), (586, 164), (572, 178), (558, 194), (540, 214), (514, 240), (494, 262),
          (482, 276), (468, 273)]
FORE = [(516, 186), (528, 175), (546, 178), (556, 192), (563, 208), (558, 222), (551, 236), (551, 252), (560, 272),
        (566, 290), (556, 312), (540, 324), (518, 318), (509, 300), (512, 280), (518, 262), (518, 242), (504, 232),
        (500, 216), (502, 200)]
ARM = [(516, 274), (530, 268), (556, 272), (566, 274), (600, 276), (618, 266), (640, 266), (656, 282), (662, 300),
       (656, 322), (640, 334), (616, 338), (598, 330), (584, 328), (560, 324), (530, 327), (512, 314), (509, 294)]
HEAD = [(700, 226), (704, 212), (716, 200), (732, 190), (752, 184), (776, 188), (776, 200), (758, 202), (744, 208),
        (738, 220), (740, 236), (750, 248), (768, 254), (780, 266), (784, 275), (812, 274), (826, 268), (832, 254),
        (832, 236), (840, 234), (848, 250), (848, 268), (842, 284), (828, 296), (806, 302), (796, 312), (786, 326),
        (782, 340), (768, 347), (750, 352), (738, 346), (733, 337), (722, 322), (712, 306), (700, 300), (688, 290),
        (678, 280), (677, 250), (682, 233), (690, 240), (700, 254), (706, 254), (706, 240)]
TAIL = [(440, 382), (426, 380), (404, 388), (384, 406), (370, 424), (363, 446), (364, 470), (378, 490), (396, 500),
        (430, 501), (462, 503), (462, 482), (440, 480), (416, 480), (400, 468), (391, 450), (393, 430), (404, 412),
        (420, 398), (440, 390)]
TORSO = P.poly([(480, 500), (470, 440), (478, 400), (500, 365), (530, 347), (560, 352), (580, 342), (591, 326), (593, 302),
                (602, 281), (620, 264), (645, 257), (668, 265), (684, 282), (708, 296), (722, 318), (738, 345), (754, 365),
                (752, 395), (780, 455), (830, 545), (470, 545)])
FIST = P.poly([(470, 300), (500, 236), (600, 130), (640, 130), (500, 290)])
DRUM = P.poly([(228, 700), (232, 640), (262, 600), (254, 570), (262, 540), (300, 520), (400, 508), (450, 490), (620, 505),
               (780, 540), (880, 545), (930, 568), (980, 585), (1000, 625), (1050, 638), (1066, 735), (1155, 732),
               (1165, 870), (1230, 890), (1240, 941), (228, 941)])
FAR_LEFT = P.poly([(0, 0), (180, 0), (192, 60), (190, 230), (200, 290), (186, 405), (262, 440), (278, 480), (250, 540),
                   (236, 690), (0, 690)])
NEAR_LEFT = P.poly([(0, 650), (110, 670), (230, 705), (330, 800), (330, 941), (0, 941)])
STACK = P.poly([(1246, 0), (1310, 0), (1322, 520), (1362, 540), (1364, 610), (1414, 630), (1410, 800), (1192, 800),
                (1196, 625), (1216, 610), (1220, 535), (1252, 520)])
FAR_RIGHT = P.poly([(1672, 60), (1570, 88), (1500, 130), (1460, 200), (1452, 390), (1412, 440), (1414, 490), (1445, 530),
                    (1450, 700), (1460, 860), (1672, 941)])
BODY = np.maximum.reduce([TORSO, P.poly(ARM), P.poly(HEAD), P.poly(FORE), P.poly(HAMMER)])

# --- 2. wycinki od najbliższego widza ---
P.cut("fore", FORE, behind=np.maximum(P.poly(ARM), FIST * P.poly(HAMMER)))
P.cut("hammer", HAMMER)
P.cut("arm", ARM, behind=TORSO, avoid=P.poly([(470, 360), (560, 345), (590, 335), (590, 420), (470, 420)]))
P.cut("head", HEAD, behind=TORSO)
P.cut("tail", TAIL, avoid=P.poly([(300, 505), (462, 486), (475, 440), (520, 440), (520, 560), (300, 560)]))

# miękki brzeg sylwetki łapie barwę mgły; na tle ciemnego ciała świeciłby, więc wycinki są przyciemnione do tuszu
INK = {"fore": (60, 33, 47), "arm": (58, 32, 45), "hammer": (62, 34, 48), "head": (58, 32, 44)}
for n, (name, rgb, a) in enumerate(P.layers):
    if name in INK:
        cap = np.float32(INK[name])
        P.layers[n] = (name, np.where(rgb > cap, cap + (rgb - cap) * 0.15, rgb), a)

# --- 3. mapy płyty ---
P.depth(0.1, 0.3, [(0.3, STACK), (0.36, FAR_LEFT), (0.5, FAR_RIGHT), (0.58, np.maximum(DRUM, TORSO)), (0.8, NEAR_LEFT)])
P.breathe(np.maximum(TORSO, P.poly(ARM)), x=600, still_y=(390, 500), reach=26)
WINDOWS = [[(536, 612), (646, 634), (660, 700), (660, 822), (530, 806), (538, 700)],
           [(684, 640), (790, 658), (806, 720), (800, 846), (680, 826), (692, 720)],
           [(834, 660), (925, 672), (941, 730), (941, 862), (830, 850), (838, 740)]]
GLASS = P.poly(*WINDOWS)
SOLID = np.maximum.reduce([DRUM, TORSO, FAR_LEFT, NEAR_LEFT, STACK, FAR_RIGHT, P.poly([(440, 530), (470, 330), (600, 340), (600, 530)])])
P.mist(up=np.float32((P.X > 190) & (P.X < 1180)), side=np.float32(P.X >= 1180), hold=[SOLID])
P.shine(1 - 0.9 * SOLID)
P.glow(GLASS, soft=9)
P.smoke_room((TORSO, 0.93), (DRUM, 0.5), (NEAR_LEFT, 0.6))
P.save(OUT)

# --- 4. bębny: symbole i smugi, rozmyte jak reszta obrazu; brzegi okien gaszą je same, więc nie trzeba maski ---
K = 4  # rysowane większe, potem zmniejszone
WIDE, TALL = 104, 210
CENTERS = [(598, 725), (748, 744), (889, 756)]
yy, xx = np.mgrid[0:TALL * K, 0:WIDE * K].astype(np.float32) / K
yy, xx = yy - TALL / 2, xx - WIDE / 2


def draw(kind, x, y):
    """Prosty znak w kwadracie −1…1 (1 = wypełnione)."""
    r = np.hypot(x, y)
    if kind == "sand":
        tip = np.abs(y) * 0.72 + 0.1
        return np.maximum((np.abs(x) < tip) * (np.abs(y) < 0.8), (np.abs(x) < 0.82) * (np.abs(np.abs(y) - 0.86) < 0.11))
    if kind == "drop":
        return (np.hypot(x, y - 0.28) < 0.6) | ((np.abs(x) < 0.57 * (y + 0.98) / 1.05) & (y < 0.1) & (y > -0.98))
    if kind == "coin":
        return (r < 0.88) & (r > 0.62) | (r < 0.4) & (np.abs(x) < 0.13) | (r < 0.42) & (np.abs(y) < 0.13)
    if kind == "bone":
        u, v = (x + y) * 0.7071, (x - y) * 0.7071
        ends = np.minimum.reduce([np.hypot(u - s * 0.78, v - t * 0.2) for s in (-1, 1) for t in (-1, 1)])
        return (np.abs(v) < 0.15) & (np.abs(u) < 0.8) | (ends < 0.25)
    lid = np.abs(y) < 0.56 * (1 - np.clip(np.abs(x), 0, 1) ** 2)  # oko
    return lid & ~((r < 0.42) & (r > 0.2))


def reel(kinds, lean):
    """Trzy symbole na walcu: środkowy pełny, sąsiednie spłaszczone i gasnące za krawędzią okna."""
    turn = np.arcsin(np.clip(yy / 104, -1, 1))  # kąt na walcu
    ink = np.zeros_like(xx)
    for i, kind in enumerate(kinds):
        v = (turn - (i - 1) * 0.82) / 0.36
        ink = np.maximum(ink, np.float32(draw(kind, (xx + 0) / 37, v - lean * xx / 37) * (np.abs(v) < 1.15)))
    for i in (-0.5, 0.5):  # przerwa między polami
        ink = np.maximum(ink, 0.7 * np.exp(-((turn - i * 0.82 - lean * xx / 104) / 0.022) ** 2))
    return blur(ink, 2.7 * K)


def finish(ink, light):
    """Ciemny tusz z jasną krawędzią od góry; gaśnie ku brzegom okna."""
    edge = np.clip(ink - np.roll(ink, 3 * K, 0), 0, 1) * light * 0.7
    fade = (1 - smooth(50, 92, np.abs(yy))) * (1 - smooth(40, 51, np.abs(xx)))
    a = np.clip(ink * 0.78 + edge * 0.25, 0, 0.9) * fade
    rgb = np.float32([30, 15, 23]) * (1 - edge[..., None]) + np.float32([165, 92, 142]) * edge[..., None]
    img = cv2.resize(np.dstack([rgb, a * 255]), (WIDE, TALL), interpolation=cv2.INTER_AREA)
    return np.uint8(np.clip(img, 0, 255) + 0.5)


def streaks(seed):
    """Smugi rozpędzonego bębna: poziome pasy co 42 px (o tyle przeskakują), mocno rozmyte w pionie."""
    rng = np.random.default_rng(seed)
    v = sum(np.sin(2 * np.pi * (yy - 0.12 * xx) / (42 / n) + rng.uniform(0, 6)) / n for n in (1, 2, 3))
    wide = 0.75 + 0.25 * np.cos(xx / 11 + seed)
    a = (0.5 + 0.5 * v / 1.5) * wide * (1 - smooth(40, 88, np.abs(yy))) * (1 - smooth(38, 51, np.abs(xx))) * 0.6
    rgb = np.ones((*xx.shape, 3), np.float32) * np.float32([176, 100, 152])
    img = cv2.resize(np.dstack([rgb, np.clip(a, 0, 1) * 255]), (WIDE, TALL), interpolation=cv2.INTER_AREA)
    return np.uint8(np.clip(img, 0, 255) + 0.5)


out = []
SETS = {"a": [("coin", "sand", "drop"), ("bone", "eye", "coin"), ("drop", "bone", "sand")],
        "b": [("eye", "drop", "bone"), ("drop", "coin", "sand"), ("sand", "eye", "coin")]}
for i, (cx, cy) in enumerate(CENTERS):
    box = [cx - WIDE // 2, cy - TALL // 2, WIDE, TALL]
    for key, rows in SETS.items():
        P._put(out, "reel%d%s" % (i, key), finish(reel(rows[i], 0.12), 1.0), ".png", box=box)
    P._put(out, "streak%d" % i, streaks(i), ".png", box=box)
register(out)
