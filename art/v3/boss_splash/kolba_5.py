# Ilustracja 5. bossa (Główny destylator): wnętrze kolby, struga z dzioba i światło na najbliższych fałdach w neonowej
# zieleni ektoplazmy (rampa ECT z art/v3/three/panel_bojowy_a2/pack.py) zamiast szarozielonej. Barwa z rampy, jasność
# i plamy pędzla z obrazu autora; poza maską obraz zostaje co do piksela. Warstwa _depth bez zmian.
#   python3 art/v3/boss_splash/kolba_5.py <oryginał.png> <wynik.png> [maska.png]
import sys

import cv2
import numpy as np

SS = 4
src = cv2.imread(sys.argv[1]).astype(np.float32)[..., ::-1]
H, W = src.shape[:2]
ECT = np.array([[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in (
    "0d1a0e", "173318", "27592a", "3f8a40", "5fb85c", "84d67c", "aaeb9e", "cff8c2", "f0ffe8")], np.float32)


def poly(pts, soft):
    m = np.zeros((H * SS, W * SS), np.uint8)
    cv2.fillPoly(m, [np.round(np.array(pts, np.float32) * SS).astype(np.int32)], 255, cv2.LINE_AA)
    return cv2.GaussianBlur(cv2.resize(m, (W, H), interpolation=cv2.INTER_AREA).astype(np.float32) / 255, (0, 0), soft)


def ramp(t):
    t = np.clip(t, 0, len(ECT) - 1.001)
    i = t.astype(int)
    f = (t - i)[..., None]
    return ECT[i] * (1 - f) + ECT[i + 1] * f


def mix(a, b, k):
    return a * (1 - k[..., None]) + b * k[..., None]


GLASS = [(890, 328), (935, 330), (980, 350), (1010, 380), (1030, 415), (1045, 450), (1048, 480), (1047, 520), (1040, 555),
         (1025, 590), (1005, 620), (980, 645), (955, 665), (935, 668), (912, 655), (905, 645), (907, 625), (885, 617),
         (865, 595), (872, 580), (860, 563), (840, 557), (820, 560), (807, 540), (805, 525), (812, 512), (800, 500),
         (792, 480), (790, 450), (790, 425), (805, 390), (825, 355), (850, 335)]
STREAM = [(864, 146), (883, 146), (884, 178), (886, 218), (889, 252), (897, 281), (872, 281), (876, 262), (872, 236), (871, 190)]
lum = src @ np.array([.30, .59, .11], np.float32)
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
glass, stream = poly(GLASS, 1.6), poly(STREAM, 1.0)

# płyn: jasność malunku → stopień rampy; kopuła nad lustrem ciemniejsza, osad na dnie zostaje w cieniu
ring = 412 + 34 * ((xx - 905) / 130) ** 2  # łuk lustra
air = np.clip((ring - 6 - yy) / 6, 0, 1)
low = np.clip((yy - 590) / 40, 0, 1)
heart = np.exp(-((xx - 915) / 95) ** 2 - ((yy - 565) / 62) ** 2)  # kłąb nad cieczą świeci najmocniej
t = np.clip((lum - 22) / 78, 0, 1.25) ** .80 * 5.0 + 1.5 * heart * np.clip((lum - 30) / 25, 0, 1)
t = t * (1 - .34 * air) - .35 * low
glint = np.clip((lum - 74) / 30, 0, 1) * air  # blik na szkle zostaje biały
out = mix(src, mix(ramp(t), src * 1.15, np.maximum(glint, .30 * air)), glass)
out = mix(out, ramp(np.clip((lum - 34) / 58, 0, 1.2) ** 1.25 * 4.2 + 1.3), stream * .92)

# poświata: światło na materii wokół; zielenieją i jaśnieją same fałdy, czerń między nimi zostaje czernią
r = np.hypot((xx - 918) / 134, (yy - 500) / 172)  # 1 = brzeg szkła
fall = np.clip(1 - (r - .97) / .42, 0, 1) ** 1.6 * np.clip((yy - 330) / 110, 0, 1) * np.clip(.4 + (yy - 400) / 200, .3, 1)
near = np.clip(cv2.GaussianBlur(stream, (0, 0), 9) * 1.6, 0, .6)  # struga oświetla kaptur i kołnierz tuż obok
k = np.maximum(fall * .85, near) * (1 - np.maximum(glass, stream)) * np.clip((lum - 21) / 14, 0, 1)
lit = ECT[4] / (ECT[4] @ np.array([.30, .59, .11], np.float32)) * (lum * 1.38)[..., None]
out = mix(out, lit * .8 + src * .3, k * .8)

mask = np.maximum.reduce([glass, stream, k]) > .004
out[~mask] = src[~mask]
res = np.clip(np.round(out), 0, 255).astype(np.uint8)
cv2.imwrite(sys.argv[2], res[..., ::-1])
if len(sys.argv) > 3:
    cv2.imwrite(sys.argv[3], mask.astype(np.uint8) * 255)
print("zmienione piksele:", round(float((res != src.astype(np.uint8)).any(2).mean()) * 100, 1), "%")
