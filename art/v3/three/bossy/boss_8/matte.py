# Krok 1: ilustracja autora -> tekstura postaci (kolor + krycie), relief i maski ramion dla three.js.
# python3 matte.py <boss_8.png> <katalog roboczy>
import json
import sys
from pathlib import Path

import cv2
import numpy as np

SRC, OUT = sys.argv[1], Path(sys.argv[2])
OUT.mkdir(parents=True, exist_ok=True)
H, W = 940, 1400  # układ źródła (px ilustracji)
GROUND = 888

OUTLINE = """515,874 530,830 545,800 540,778 548,765 565,750 585,735 600,715 620,690 640,680 655,672 640,668 636,640
627,653 622,640 618,612 605,612 597,635 595,660 588,674 578,655 570,665 572,685 568,706 560,692 554,680 551,648 558,630
570,610 585,595 600,575 605,555 620,540 632,510 640,490 647,475 646,455 638,440 640,420 652,400 700,410 675,393 662,387 654,385
649,362 600,334 577,308 605,317 650,344 668,343 680,352 700,363 720,374 730,360 742,340 744,330 735,330 727,315 730,300 697,262
672,231 665,233 655,226 648,205 640,184 655,189 683,198 690,212 720,246 752,279 770,290 768,275 775,255 790,251 800,244
819,237 820,222 807,221 805,213 821,200 820,180 812,140 806,102 793,99 795,90 804,75 800,50 800,13 806,28 815,47 814,60
821,75 838,85 837,95 828,97 833,130 838,160 843,180 845,198 858,202 862,210 856,218 857,232 870,230 885,220 900,203 915,190
925,182 905,160 900,146 908,142 925,147 950,156 975,171 1000,194 1015,212 1022,228 1015,237 1008,231 1000,232 997,245
985,270 971,292 980,302 987,316 1000,309 1018,303 1024,297 1019,290 1030,282 1043,289 1048,296 1058,294 1080,279
1113,269 1105,281 1080,296 1060,308 1055,315 1058,330 1050,340 1040,334 1025,345 1012,355 1015,370 1025,384 1038,394
1043,415 1048,435 1045,455 1052,478 1068,498 1081,512 1093,527 1103,546 1111,560 1131,580 1156,605 1171,630 1179,655
1183,690 1181,725 1173,765 1159,785 1140,803 1145,785 1153,755 1155,735 1148,721 1140,725 1133,745 1117,762 1121,735
1124,700 1134,680 1138,655 1130,640 1115,630 1097,614 1096,650 1100,700 1095,722 1087,745 1090,775 1099,800 1104,826
1096,840 1040,832 950,838 850,850 780,866 700,880 600,886"""
# rękaw razem z ramieniem (strzępy na płaszczu); pod nim płaszcz jest domalowany
ARM_R = """1030,405 1200,405 1240,960 1113,960 1113,650 1098,612 1084,622 1068,608 1046,600 1032,616 1018,640 1006,640
984,622 1003,604 1003,560 994,530 978,498 972,468 984,440 1010,424"""
CLOAK_R = "1034,405 1048,470 1066,540 1084,600 1112,650 1112,960 900,960 900,405"
ARM_L = "520,440 660,440 652,520 640,585 634,606 636,640 560,730 520,730"


def poly(txt):
    return np.array([[float(v) for v in p.split(",")] for p in txt.split()], np.float32)


def fill(p):
    m = np.zeros((H, W), np.uint8)
    cv2.fillPoly(m, [np.round(p).astype(np.int32)], 255)
    return m


img = cv2.imread(SRC)[:H, :W]
rng = np.random.default_rng(8)
base = fill(poly(OUTLINE))
# obrys dociągnięty do plam farby na ilustracji (tylko nad mgłą)
g = np.full((H, W), cv2.GC_BGD, np.uint8)
k = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (13, 13))
g[cv2.dilate(base, k) > 0] = cv2.GC_PR_BGD
g[base > 0] = cv2.GC_PR_FGD
g[cv2.erode(base, k) > 0] = cv2.GC_FGD
bright = np.clip(img.astype(np.float32) * 2.2, 0, 255).astype(np.uint8)
gc = g.copy()
cv2.grabCut(bright, gc, None, np.zeros((1, 65)), np.zeros((1, 65)), 3, cv2.GC_INIT_WITH_MASK)
cut = np.where((gc == 1) | (gc == 3), 255, 0).astype(np.uint8)
mask = np.where(np.arange(H)[:, None] < 740, cut, base)
# iglice są cienkie: wielokąt pewny
spikes = base.copy()
spikes[330:] = 0
mask = cv2.bitwise_or(mask, cv2.erode(spikes, np.ones((2, 2))))
# postrzępiony rąbek: płynny szum + kilka długich strzępów
def wave(step, amp):
    n = W // step + 3
    return np.interp(np.arange(W) / step, np.arange(n), rng.uniform(-1, 1, n)) * amp


hem = np.array([(np.where(base[:, x] > 0)[0][-1] if base[:, x].any() else 0) for x in range(W)], np.float32)
hem += -14 - np.abs(wave(33, 26)) + wave(9, 7) + wave(4, 3)
for x, w, d in [(562, 15, 22), (640, 12, 18), (742, 16, 34), (806, 10, 26), (868, 18, 40), (948, 11, 26), (1003, 17, 38), (1062, 12, 34)]:
    t = np.clip(1 - np.abs(np.arange(W) - x) / w, 0, 1)
    hem += d * t**0.8
hem = np.minimum(hem, GROUND)
yy0 = np.arange(H)[:, None]
low = yy0 > 800
span = (np.arange(W) > 517) & (np.arange(W) < 1104)
mask = np.where(low & span & (yy0 < hem), 255, np.where(low & (np.arange(W) < 1108), 0, mask)).astype(np.uint8)
# jasne okruchy tła przy krawędzi
lum = cv2.GaussianBlur(img, (3, 3), 0).max(2).astype(np.float32)
near_edge = cv2.distanceTransform(mask, cv2.DIST_L2, 5) < 16
gap = (yy0 > 560) & ((np.arange(W) > 1096) | (np.arange(W) < 700))
mask[gap & (lum > 78)] = 0
mask[(lum > 92) & near_edge & ~((yy0 > 280) & (yy0 < 640) & (np.arange(W) > 940) & (np.arange(W) < 1100))] = 0
mask = cv2.morphologyEx(mask, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)) | (cv2.erode(spikes, np.ones((2, 2))))
thin = cv2.morphologyEx(mask, cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (7, 7)))
mask = np.where(gap, thin, mask).astype(np.uint8)
n, lab, st, _ = cv2.connectedComponentsWithStats(mask)
mask = np.where(lab == 1 + np.argmax(st[1:, 4]), 255, 0).astype(np.uint8)
alpha = cv2.GaussianBlur(mask, (0, 0), 1.1).astype(np.float32) / 255
alpha = np.clip((alpha - 0.25) / 0.6, 0, 1)

# kolor: mgła przy ziemi zdjęta, kontrast plam podbity, kolory rozlane pod krawędź
f = img.astype(np.float32) / 255
m = (mask > 0).astype(np.float32)
soft = cv2.GaussianBlur(f * m[..., None], (0, 0), 34) / (cv2.GaussianBlur(m, (0, 0), 34)[..., None] + 1e-3)
want = soft[(mask > 0) & (np.arange(H)[:, None] > 480) & (np.arange(H)[:, None] < 680)].mean(0)
fog = np.clip((np.arange(H, dtype=np.float32) - 640) / 180, 0, 1)[:, None, None]
f = f * (1 - fog) + fog * np.clip(want + (f - soft) * 1.5, 0, 1)
inner = cv2.erode(mask, np.ones((5, 5)))
inner[(lum > 100) & (cv2.distanceTransform(mask, cv2.DIST_L2, 5) < 22)] = 0
spread = cv2.distanceTransformWithLabels(255 - inner, cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)[1]
ys, xs = np.where(inner > 0)
seed = np.zeros(spread.max() + 1, np.int64)
seed[spread[ys, xs]] = ys * W + xs
f = f.reshape(-1, 3)[seed[spread]].reshape(H, W, 3)
mean = f[inner > 0].mean(0)
f = np.clip(mean * 1.5 + (f - mean) * 3.0, 0.015, 1)

# relief: wypukłość z odległości od krawędzi
d = cv2.distanceTransform(mask, cv2.DIST_L2, 5)
z = np.sqrt(np.clip(d, 0, 170) / 170)
z = cv2.GaussianBlur(z, (0, 0), 7)

# światło malowane w teksturze: czerwień aureoli zza pleców na krawędziach i bladofioletowe od góry
gx, gy = cv2.Sobel(cv2.GaussianBlur(alpha, (0, 0), 4), cv2.CV_32F, 1, 0), cv2.Sobel(cv2.GaussianBlur(alpha, (0, 0), 4), cv2.CV_32F, 0, 1)
nl = np.hypot(gx, gy) + 1e-4
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
hx, hy = 865 - xx, 240 - yy
hl = np.hypot(hx, hy) + 1
face = np.clip(-(gx * hx + gy * hy) / nl / hl * 0.8 + 0.35, 0, 1)
near = np.exp(-hl / 330)
blot = cv2.GaussianBlur(rng.random((H, W), np.float32), (0, 0), 7)
blot = np.clip((blot - blot.mean()) / blot.std() * 0.5 + 0.6, 0, 1)
rim = np.exp(-np.maximum(d - 1.5, 0) / 6) * face * near * blot
RED = np.array([72, 52, 205], np.float32) / 255
f = f * (1 - 0.8 * np.clip(rim * 1.9, 0, 1)[..., None]) + RED * np.clip(rim * 1.9, 0, 1)[..., None]
top = np.exp(-np.maximum(d - 1.5, 0) / 9) * np.clip(-gy / nl * -1, 0, 1) * blot * (1 - near)
f += np.array([150, 112, 138], np.float32) / 255 * top[..., None] * 0.55
# pędzel: łata Kuwahary scala dopiski z farbą ilustracji
u8 = (np.clip(f, 0, 1) * 255).astype(np.uint8)
torn = cv2.GaussianBlur(fill(np.float32([[610, 365], [668, 372], [706, 412], [660, 480], [610, 500]])), (0, 0), 6).astype(np.float32)[..., None] / 255
u8 = (u8 * (1 - 0.55 * torn)).astype(np.uint8)  # strzęp za lewym barkiem: ciemniejszy niż żar za nim
glow = u8.max(2).astype(np.float32)
top_l = np.where((np.arange(H)[:, None] > 440) & (np.arange(W) < 700), 88, 118)
u8 = (u8 * np.minimum(1, (top_l + (glow - top_l).clip(0) * 0.3) / np.maximum(glow, 1))[..., None]).astype(np.uint8)
u8 = cv2.edgePreservingFilter(u8, flags=1, sigma_s=7, sigma_r=0.18)

cv2.imwrite(str(OUT / "color.png"), np.dstack([u8, np.full((H, W), 255, np.uint8)]))
aR, aL = fill(poly(ARM_R)), fill(poly(ARM_L))
soft_r = cv2.GaussianBlur(aR, (0, 0), 3.5).astype(np.float32) / 255
soft_r[:, 1098:] = (aR[:, 1098:] > 0)
soft_r *= np.clip((np.arange(H, dtype=np.float32) - 408) / 46, 0, 1)[:, None]  # bark wtapia się w płaszcz
body = alpha.copy()
body[(cv2.erode(aL, np.ones((17, 17))) > 0) & (np.arange(H)[:, None] >= 552)] = 0
cloak = cv2.GaussianBlur(fill(poly(CLOAK_R)), (0, 0), 1.2).astype(np.float32) / 255
right = (np.arange(W) > 1000) & (np.arange(H)[:, None] > 405)
body = np.where(right, np.minimum(np.where((aR > 0) & (np.arange(H)[:, None] < 660), 1, alpha), cloak), body)
# płaszcz pod rękawem: farba przesunięta z sąsiedniej, ciemnej fałdy
under = u8.copy()
patch = np.roll(u8, 104, axis=1)
wear = cv2.GaussianBlur(cv2.dilate(aR, np.ones((9, 9))), (0, 0), 3).astype(np.float32)[..., None] / 255
wear *= np.clip((np.arange(H, dtype=np.float32) - 440) / 40, 0, 1)[:, None, None]
under = (under * (1 - wear) + patch * wear * 0.8).astype(np.uint8)
cv2.imwrite(str(OUT / "under.png"), np.dstack([under, np.full((H, W), 255, np.uint8)]))
cv2.imwrite(str(OUT / "mask.png"), (np.dstack([alpha * (aL > 0), alpha * np.minimum(1, soft_r), body]) * 255).astype(np.uint8))  # BGR
cv2.imwrite(str(OUT / "relief.png"), (z * 255).astype(np.uint8))
json.dump({"w": W, "h": H, "ground": GROUND}, open(OUT / "meta.json", "w"))
prev = u8 * alpha[..., None] + np.array([96, 92, 100]) * (1 - alpha[..., None])
cv2.imwrite(str(OUT / "prev.png"), prev[:, 440:1260])
