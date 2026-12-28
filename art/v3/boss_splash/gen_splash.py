# Ilustracje bossów z puli do scenki przed salą (scripts/ui/boss_card.gd): kopiuje obrazy autora BEZ zmian, dokłada
# mapę głębi (gdzie stoi postać, gdzie pierwszy plan – tylko do paralaksy w shaders/boss_splash.gdshader) i mgłę.
#   python3 art/v3/boss_splash/gen_splash.py <katalog z boss_1.png…> <id1,id2,…> [boss_6_nowa_reka.png]
import shutil
import sys

import cv2
import numpy as np

OUT = "assets/sprites/v3/boss_splash/"
W, H = 1672, 941
BODY = [  # zgrubny obrys postaci w px ilustracji
    [(820, 120), (860, 30), (980, 100), (1060, 240), (1160, 180), (1330, 440), (1320, 700), (1180, 700), (1060, 520),
     (1080, 900), (700, 900), (480, 640), (560, 560), (440, 480), (460, 380), (640, 300), (640, 100)],
    [(700, 130), (1000, 60), (1080, 320), (1340, 560), (1340, 740), (1180, 700), (1060, 600), (1100, 930), (500, 930),
     (560, 640), (370, 680), (380, 520), (540, 420), (560, 280)],
    [(900, 130), (1000, 130), (1060, 360), (1340, 600), (1350, 740), (1200, 740), (1120, 700), (1200, 900),
     (600, 900), (440, 780), (360, 600), (520, 520), (640, 360)],
    [(700, 20), (1060, 20), (1080, 330), (1240, 640), (1400, 860), (1200, 900), (1300, 940), (560, 940), (640, 640),
     (560, 720), (560, 380), (500, 260), (560, 180), (700, 360)],
    [(780, 40), (950, 90), (1060, 200), (1040, 300), (1100, 480), (1310, 630), (1290, 700), (1180, 640), (1260, 880),
     (520, 900), (640, 660), (560, 660), (510, 380), (440, 240), (520, 150), (600, 330), (760, 200)],
    [(830, 60), (910, 110), (1000, 230), (1150, 340), (1330, 520), (1460, 700), (1390, 760), (1300, 740), (1330, 900),
     (400, 860), (560, 640), (430, 560), (260, 520), (260, 450), (470, 400), (620, 240), (760, 180)],
    [(800, 60), (1000, 60), (1000, 250), (1100, 260), (1120, 180), (1200, 200), (1190, 560), (1080, 640), (1180, 900),
     (560, 900), (640, 640), (400, 680), (320, 620), (440, 380), (660, 200)],
    [(800, 20), (900, 150), (980, 140), (1110, 280), (1060, 380), (1180, 640), (1180, 780), (1080, 760), (1120, 930),
     (560, 930), (620, 680), (560, 640), (700, 400), (590, 310), (640, 190), (760, 260)],
]


def depth(pts):
    m = np.zeros((H, W), np.float32)
    cv2.fillPoly(m, [np.array(pts, np.int32)], 0.6)
    m = cv2.GaussianBlur(cv2.dilate(m, np.ones((25, 25))), (0, 0), 30)
    low = np.clip((np.arange(H) - 700) / 240.0, 0, 1)[:, None] ** 1.5
    return cv2.resize(np.maximum(m, low), (418, 236), interpolation=cv2.INTER_AREA)


def fog(w=1024, h=512, seed=4):
    """Mgła bez szwów: szum o widmie potęgowym, rozciągnięty w poziomie, zebrany w plamy pędzla."""
    r = np.random.default_rng(seed)
    fy, fx = np.fft.fftfreq(h)[:, None] * h, np.fft.fftfreq(w)[None] * w
    f = np.hypot(fx * 1.0, fy * 1.3)
    f[0, 0] = 1
    s = np.fft.fft2(r.standard_normal((h, w))) / f ** 1.75
    s[0, 0] = 0
    n = np.fft.ifft2(s).real
    n = np.clip(0.5 + n / n.std() * 0.24, 0, 1)
    big = np.tile((n * 255).astype(np.uint8), (3, 3))
    return cv2.medianBlur(cv2.medianBlur(big, 9), 9)[h:2 * h, w:2 * w]


if __name__ == "__main__":
    src, ids = sys.argv[1], sys.argv[2].split(",")
    for i, d in enumerate(ids):
        shutil.copyfile(f"{src}/boss_{i + 1}.png", f"{OUT}boss_splash_{d}.png")
        cv2.imwrite(f"{OUT}boss_splash_{d}_depth.png", np.uint8(depth(BODY[i]) * 255))
        if i == 5 and len(sys.argv) > 3:
            shutil.copyfile(f"{src}/boss_6.png", f"{OUT}boss_splash_{d}_orig.png")
            shutil.copyfile(sys.argv[3], f"{OUT}boss_splash_{d}.png")
    cv2.imwrite(OUT + "boss_splash_fog.png", fog())

    # pasek zapowiedzi: ten sam papier i odcinek co kwitki w menu
    sys.path.insert(0, "art/menu")
    import pathlib

    import gen_menu_buttons as gm

    gm.OUT = pathlib.Path(OUT)
    gm.slip("boss_splash_note", 1240, 112, 91)
