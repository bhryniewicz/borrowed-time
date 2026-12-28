# Boss 7 (Krupier z automatem w piersi) – krok 1: z ilustracji autora wycina tekstury i relief do sceny three.js.
# python3 prep.py <boss_7.png> <katalog roboczy>
import json, sys
import cv2
import numpy as np
from scipy import ndimage as nd

SRC, OUT = sys.argv[1], sys.argv[2]
img = cv2.imread(SRC).astype(np.float32)
H, W = img.shape[:2]
rng = np.random.default_rng(7)


def P(pts):  # punkty z podglądu ×1,5 (lewy górny róg 280, 40)
    return np.array([[x / 1.5 + 280, y / 1.5 + 40] for x, y in pts], np.float32)


BODY = P([(828, 150), (822, 232), (780, 240), (740, 216), (690, 235), (683, 278), (622, 298), (612, 330), (520, 390),
          (512, 440), (450, 482), (442, 545), (380, 533), (340, 520), (270, 560), (213, 625), (218, 662), (252, 630),
          (300, 625), (280, 690), (165, 745), (150, 780), (80, 795), (52, 870), (75, 927), (87, 850), (132, 825),
          (114, 890), (130, 950), (152, 1008), (166, 995), (160, 960), (202, 966), (163, 930), (167, 880), (190, 840),
          (205, 900), (247, 957), (260, 950), (242, 890), (247, 845), (280, 840), (300, 870), (345, 897), (354, 882),
          (320, 850), (318, 802), (365, 804), (392, 760), (365, 715), (420, 705), (408, 760), (400, 860), (425, 930),
          (470, 862), (520, 862), (560, 800), (640, 742), (650, 812), (712, 786), (716, 850), (680, 890), (600, 930),
          (590, 965), (632, 985), (600, 1010), (560, 1022), (482, 1085), (445, 1150), (415, 1210), (410, 1275),
          (1490, 1275), (1470, 1200), (1420, 1120), (1350, 1090), (1350, 1025), (1240, 985), (1230, 930), (1175, 860),
          (1250, 810), (1300, 720), (1290, 620), (1245, 540), (1170, 450), (1110, 390), (1050, 335), (1012, 300),
          (1016, 262), (1010, 200), (950, 160), (880, 130)])
HAT = P([(778, 72), (800, 72), (838, 106), (868, 110), (882, 72), (905, 56), (960, 54), (992, 66), (1002, 92),
         (1028, 102), (1028, 160), (1022, 192), (1060, 218), (1116, 238), (1090, 246), (1046, 244), (1000, 226),
         (930, 188), (870, 158), (830, 152), (806, 112), (784, 92)])
LEVER = P([(1256, 262), (1272, 236), (1308, 228), (1346, 240), (1364, 280), (1352, 314), (1328, 336), (1328, 354),
           (1318, 366), (1300, 526), (1326, 532), (1340, 580), (1366, 640), (1372, 690), (1340, 752), (1304, 808),
           (1262, 812), (1222, 742), (1204, 690), (1204, 620), (1212, 560), (1230, 530), (1260, 524), (1282, 366),
           (1284, 334), (1262, 312)])
# szyby bębnów: LG, PG, PD, LD
REELS = [P(q) for q in ([(870, 446), (952, 450), (972, 646), (892, 648)], [(970, 452), (1064, 474), (1068, 654), (990, 646)],
                        [(1070, 476), (1132, 496), (1128, 664), (1086, 654)])]


def fill(p):
    m = np.zeros((H, W), np.uint8)
    cv2.fillPoly(m, [np.round(p * 16).astype(np.int32)], 255, cv2.LINE_AA, 4)
    return m.astype(np.float32) / 255


def rag(m, amp, seed):  # poszarpana, malarska krawędź: próg z szumu plam
    r = np.random.default_rng(seed)
    n = cv2.GaussianBlur(r.standard_normal((H, W)).astype(np.float32), (0, 0), 6)
    n2 = cv2.GaussianBlur(r.standard_normal((H, W)).astype(np.float32), (0, 0), 2.5)
    n = n / n.std() + 0.6 * n2 / n2.std()
    d = nd.distance_transform_edt(m > .5) - nd.distance_transform_edt(m <= .5)
    return np.clip((d + n * amp) / 3 + .5, 0, 1).astype(np.float32)


body, hat, lever = fill(BODY), fill(HAT), fill(LEVER)
# dopasowanie obrysu do obrazu w pasie wokół wielokąta (powyżej rąbka szaty)
g = np.clip((img / 255) ** .5 * 255, 0, 255).astype(np.uint8)
g = cv2.bilateralFilter(g, 9, 30, 9)
band = 9
gc = np.full((H, W), cv2.GC_BGD, np.uint8)
gc[cv2.dilate(body, np.ones((band, band))) > .5] = cv2.GC_PR_BGD
gc[body > .5] = cv2.GC_PR_FGD
gc[cv2.erode(body, np.ones((band, band))) > .5] = cv2.GC_FGD
cv2.grabCut(g, gc, None, np.zeros((1, 65)), np.zeros((1, 65)), 4, cv2.GC_INIT_WITH_MASK)
m = ((gc == 1) | (gc == 3)).astype(np.float32)
m[620:] = body[620:]
m = cv2.GaussianBlur(m, (0, 0), 2)
m[:, :552] = np.maximum(m, fill(BODY) * (m[:, :] * 0 + 1))[:, :552]
body = rag((m > .5).astype(np.float32), .8, 1)
low = rag(fill(BODY), 3, 2)
low[:, :552] = body[:, :552]  # szpony bez strzępienia
k = np.clip((np.arange(H) - 600) / 80, 0, 1)[:, None].astype(np.float32)
body = body * (1 - k) + low * k
xs = np.arange(W)  # rąbek w strzępach: ostre języki tkaniny, spod nich widać buty
tong = np.interp(xs, np.cumsum(rng.uniform(16, 62, 160)), np.where(np.arange(160) % 2, rng.uniform(16, 52, 160), rng.uniform(0, 14, 160)))
body *= np.clip((888 - tong[None, :] - np.arange(H)[:, None]) / 4 + .5, 0, 1).astype(np.float32)
hat, lever = rag(hat, .7, 3), rag(lever, .5, 4)

lab = img.copy()
# pod dźwignią i kapeluszem: ciemna tkanina z plam, żeby ruch nie odsłaniał kopii
und = np.clip(cv2.dilate(np.maximum(lever, hat), np.ones((13, 13))) * 1.0, 0, 1)
und = cv2.GaussianBlur(und, (0, 0), 3)[..., None]
patch = np.roll(img, (60, -430), (0, 1))  # tkanina z boku szaty
patch = img[400:560, 640:740].mean((0, 1)) + (cv2.GaussianBlur(rng.standard_normal((H, W, 1)).astype(np.float32), (0, 0), 9)[..., None] * 90)
lab = lab * (1 - und) + patch * und
# krawędź bez mgły tła: kolor z wnętrza rozlany na zewnątrz


def bleed(c, a, e):
    core = cv2.erode(a, np.ones((e, e))) > .9
    i = nd.distance_transform_edt(~core, return_distances=False, return_indices=True)
    b = c[i[0], i[1]]
    b = cv2.GaussianBlur(b, (0, 0), 1.5)
    q = cv2.GaussianBlur(core.astype(np.float32), (0, 0), 1.5)[..., None]
    return c * q + b * (1 - q)


def save(n, c, a):
    cv2.imwrite(f"{OUT}/{n}.png", np.dstack([np.clip(c, 0, 255), a * 255]).astype(np.uint8))


save("body", bleed(lab, body, 7), body)
save("hat", bleed(img, hat, 5), hat)
save("lever", bleed(img, lever, 5), lever)
# bębny: wyprostowana szyba = taśma bębna (jedna siódemka na obrót)
for n, q in enumerate(REELS):
    w, h = 96, 192
    M = cv2.getPerspectiveTransform(q, np.array([[0, 0], [w, 0], [w, h], [0, h]], np.float32))
    s = cv2.warpPerspective(img, M, (w, h), flags=cv2.INTER_AREA)
    f = np.minimum(np.arange(h), np.arange(h)[::-1])[:, None, None] / 18  # szew taśmy: ciemna przerwa między symbolami
    s = cv2.GaussianBlur(s, (0, 0), 11) * 1.25 + (s - cv2.GaussianBlur(s, (0, 0), 3)) * .8
    G = np.array([[18, 52], [30, 44], [38, 54], [80, 50], [80, 70], [62, 96], [54, 138], [30, 140], [38, 106], [56, 78], [34, 78], [30, 90], [18, 88]], np.float32)
    G += np.random.default_rng(n + 3).uniform(-2, 2, G.shape)
    for col, wd in (((92, 96, 244), 9), ((22, 8, 34), 0)):  # siódemka: żarząca się krawędź, w środku ciemna plama
        a = np.zeros((h, w), np.uint8)
        cv2.fillPoly(a, [np.round(G * 16).astype(np.int32)], 255, cv2.LINE_AA, 4)
        a = cv2.dilate(a, np.ones((wd, wd))) if wd else a
        a = cv2.GaussianBlur(a, (0, 0), 1.6).astype(np.float32)[..., None] / 255 * (.75 if wd else .95)
        s = s * (1 - a) + np.array(col, np.float32) * a
    s = s * np.clip(f, .25, 1)
    cv2.imwrite(f"{OUT}/reel{n}.png", s.astype(np.uint8))


def relief(a, r, amp):
    d = np.minimum(nd.distance_transform_edt(a > .5), r) / r
    return cv2.GaussianBlur((np.sqrt(np.clip(1 - (1 - d) ** 2, 0, 1)) * amp).astype(np.float32), (0, 0), 7)


z = relief(body, 120, 130)
yy, xx = np.mgrid[:H, :W].astype(np.float32)
z += 60 * np.exp(-(((xx - 940) / 130) ** 2 + ((yy - 410) / 120) ** 2) ** 2)  # skrzynia automatu wystaje
z += 26 * np.exp(-(((xx - 905) / 60) ** 2 + ((yy - 190) / 50) ** 2))
fold = cv2.GaussianBlur(img.mean(2), (0, 0), 5)
z += np.clip(fold - cv2.GaussianBlur(fold, (0, 0), 22), -14, 14) * .5  # fałdy z tonów obrazu
z.astype(np.float32).tofile(f"{OUT}/body_z.f32")
relief(hat, 40, 46).astype(np.float32).tofile(f"{OUT}/hat_z.f32")
relief(lever, 34, 40).astype(np.float32).tofile(f"{OUT}/lever_z.f32")
json.dump({"w": W, "h": H, "reels": [q.tolist() for q in REELS]}, open(f"{OUT}/geo.json", "w"))
