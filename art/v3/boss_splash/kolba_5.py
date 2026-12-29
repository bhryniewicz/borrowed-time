# Ilustracja 5. bossa (Główny destylator): wnętrze kolby, struga z dzioba i odblask na najbliższych fałdach w tej samej
# zieleni co zbiorniki W TLE tego obrazu. Barwa (a, b w CIELAB) z krzywej zmierzonej na zbiornikach dla każdej jasności;
# jasność L i plamy pędzla zostają z obrazu autora – nic nie jaśnieje i nie świeci. Poza maską obraz zostaje co do
# piksela. Warstwa _depth bez zmian. Źródło: kolba_5_oryginal.png (obraz autora sprzed zmian).
#   python3 art/v3/boss_splash/kolba_5.py <wynik.png> [siła 0..1, domyślnie 1 = pełne dopasowanie do tła] [maska.png]
import sys
from pathlib import Path

import cv2
import numpy as np

SS = 4
raw = cv2.imread(str(Path(__file__).parent / "kolba_5_oryginal.png"))
K = float(sys.argv[2]) if len(sys.argv) > 2 else 1.0
H, W = raw.shape[:2]
lab = cv2.cvtColor(raw.astype(np.float32) / 255, cv2.COLOR_BGR2LAB)
L, ab = lab[..., 0], lab[..., 1:]


def poly(pts, soft):
    m = np.zeros((H * SS, W * SS), np.uint8)
    cv2.fillPoly(m, [np.round(np.array(pts, np.float32) * SS).astype(np.int32)], 255, cv2.LINE_AA)
    return cv2.GaussianBlur(cv2.resize(m, (W, H), interpolation=cv2.INTER_AREA).astype(np.float32) / 255, (0, 0), soft)


GLASS = [(890, 328), (935, 330), (980, 350), (1010, 380), (1030, 415), (1045, 450), (1048, 480), (1047, 520), (1040, 555),
         (1025, 590), (1005, 620), (980, 645), (955, 665), (935, 668), (912, 655), (905, 645), (907, 625), (885, 617),
         (865, 595), (872, 580), (860, 563), (840, 557), (820, 560), (807, 540), (805, 525), (812, 512), (800, 500),
         (792, 480), (790, 450), (790, 425), (805, 390), (825, 355), (850, 335)]
STREAM = [(864, 146), (883, 146), (884, 178), (886, 218), (889, 252), (897, 281), (872, 281), (876, 262), (872, 236), (871, 190)]
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
glass, stream = poly(GLASS, 1.6), poly(STREAM, 1.0)

# zieleń tła: średnie a, b szkła zbiorników (x0, y0, x1, y1) w przedziałach jasności
TANKS = [(212, 345, 325, 560), (195, 130, 275, 205), (1450, 560, 1530, 640)]
tank = np.concatenate([lab[y0:y1, x0:x1].reshape(-1, 3) for x0, y0, x1, y1 in TANKS])
bins = [(a, a + 5) for a in range(15, 60, 5)]
curve = np.array([tank[(tank[:, 0] >= a) & (tank[:, 0] < b)].mean(0) for a, b in bins])
want = np.stack([np.interp(L, curve[:, 0], curve[:, i]) for i in (1, 2)], -1).astype(np.float32)
want += .5 * (ab - cv2.GaussianBlur(ab, (0, 0), 6))  # drobne różnice barwy między plamami pędzla

air = np.clip((406 + 34 * ((xx - 905) / 130) ** 2 - yy) / 6, 0, 1)  # kopuła nad lustrem
glint = np.clip((L - 36) / 8, 0, 1) * air * (yy < 385)  # blik na szkle zostaje jasny i prawie bezbarwny
low = np.clip((yy - 595) / 40, 0, 1)  # osad na dnie zostaje ciemny, brunatny
r = np.hypot((xx - 918) / 134, (yy - 500) / 172)  # 1 = brzeg szkła
fold = np.clip(1 - (r - .97) / .25, 0, 1) ** 1.6 * np.clip((yy - 330) / 110, 0, 1) * np.clip((L - 14) / 8, 0, 1) * .3
inside = glass * (1 - .7 * glint) * (1 - .12 * air) * (1 - .5 * low)
k = np.maximum.reduce([inside, stream * .9, fold * (1 - np.maximum(glass, stream))])

mask = k > .01
out = lab.copy()
out[..., 1:] = ab + (want - ab) * (k * K)[..., None]
res = np.clip(np.round(cv2.cvtColor(out, cv2.COLOR_LAB2BGR) * 255), 0, 255).astype(np.uint8)
res[~mask] = raw[~mask]
cv2.imwrite(sys.argv[1], res, [cv2.IMWRITE_PNG_COMPRESSION, 9])
if len(sys.argv) > 3:
    cv2.imwrite(sys.argv[3], mask.astype(np.uint8) * 255)
print("zmienione piksele:", round(float((res != raw).any(2).mean()) * 100, 1), "%")
