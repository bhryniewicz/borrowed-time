"""Farba mat_b2 dla sal: bufory z render.mjs → plansza sali.
python3 -B mat.py BUFORY WYNIK.png [--sala=kotlownia] [--webp=plik.webp]
Kolejność: światło główne + AO + lampy → 3 płaskie tony materiału → plamy i pęknięcia → kontur → kratka światła, winieta.
Barwy i liczby wspólne: mat.json; sali: <sala>.json (nadpisuje te same pola)."""
import json, os, sys
import numpy as np, cv2
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
FONT = os.path.join(HERE, "../../../../assets/fonts/SpecialElite-Regular.ttf")
hx = lambda h: np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], np.float32) / 255
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
rd = lambda d, n: np.asarray(Image.open(f"{d}/{n}.png").convert("RGB"))
bl = lambda a, s: cv2.GaussianBlur(a, (0, 0), s)


def noise(rng, H, band, w, cell, oct=3):
    """Szum całego kadru wycięty do pasa (każdy pas losuje to samo)."""
    out = np.zeros((band[1] - band[0], w), np.float32); k = 1.0
    for o in range(oct):
        c = cell / 2 ** o; g = rng.random((int(H / c) + 4, int(w / c) + 4)).astype(np.float32); g = (g - .5) * 3.1
        out += k * cv2.resize(g, None, fx=c, fy=c, interpolation=cv2.INTER_CUBIC)[band[0]:band[1], :w]; k *= .5
    return out


def main(src, dst, sala="kotlownia", webp=""):
    P = json.load(open(f"{HERE}/mat.json"))
    for k, v in json.load(open(f"{HERE}/{sala}.json")).items():
        P[k] = {**P[k], **v} if isinstance(v, dict) and isinstance(P.get(k), dict) else v
    M = json.load(open(f"{src}/meta.json")); R = {n: rd(src, n) for n in ("idm", "dep", "nrm", "lit")}; h, w = R["idm"].shape[:2]; S = w / M["w"]
    cr = cracks(R["idm"], M, S, P); out = np.zeros((h, w, 3), np.uint8); st, pad = int(np.ceil(h / 6)), int(120 * S)
    for y in range(0, h, st):  # pasami z zakładką – pamięć
        y0, y1 = max(0, y - pad), min(h, y + st + pad); q = paint({k: v[y0:y1] for k, v in R.items()}, cr[y0:y1], (y0, y1), h, M, S, P); out[y:y + st] = q[y - y0:y - y0 + st]
    Image.fromarray(out).save(dst)
    if webp: Image.fromarray(out).save(webp, quality=93, method=5)
    g = out[int(300 * S):int(980 * S):2, int(100 * S):int(1300 * S):2].astype(np.float32) @ np.float32([.299, .587, .114])
    print(dst, out.shape, "strefa gry: jasność %.0f, 5–95%% %.0f–%.0f" % (g.mean(), *np.percentile(g, [5, 95])))


def cracks(idm, M, S, P):
    """Pęknięcia: łamana od krawędzi w głąb wybranej płyty; nie przechodzi na sąsiednią."""
    h, w = idm.shape[:2]; rng = np.random.default_rng(P["ziarno"] + 1); cr = np.zeros((h, w), np.uint8)
    fid = idm[..., 0].astype(np.int32) + ((idm[..., 1].astype(np.int32) & 127) << 8); fid[(idm[..., 2] >> 4) != M["mats"].index("posadzka")] = 0
    lab = np.unique(fid[::8, ::8]); lab = lab[lab > 0]
    for L in lab[rng.random(len(lab)) < P["pekniecia"]]:
        m = fid == L; ys, xs = np.where(m[::4, ::4])
        if len(ys) < 900 * S * S / 16: continue
        x0, x1, y0, y1 = [float(t) * 4 for t in (xs.min(), xs.max(), ys.min(), ys.max())]; side = rng.integers(0, 2)
        p = np.array([rng.uniform(x0, x1), y0 if side else y1]); an = (1 if side else -1) * rng.uniform(.5, 2.6); pts = [p]
        for _ in range(rng.integers(3, 7)): an += rng.normal(0, .55); p = p + np.array([np.cos(an) * 1.5, np.sin(an)]) * rng.uniform(9, 20) * S; pts.append(p)
        lc = np.zeros_like(cr); k = len(pts)
        for i in range(k - 1): cv2.line(lc, *[tuple(np.int32(t * 8)) for t in pts[i:i + 2]], 255, max(1, int(round(S * 2.1 * (1 - i / k)))), cv2.LINE_AA, 3)
        if k > 4: t = pts[k // 2]; cv2.line(lc, tuple(np.int32(t * 8)), tuple(np.int32((t + rng.normal(0, 15, 2) * S) * 8)), 255, max(1, int(S)), cv2.LINE_AA, 3)
        lc[~m] = 0; cr = np.maximum(cr, lc)
    return cr


def paint(R, cr, band, H, M, S, P):
    idm, dep = R["idm"], R["dep"].astype(np.float32); n = R["nrm"].astype(np.float32) / 127.5 - 1; lit = R["lit"][..., 0].astype(np.float32) / 255
    h, w = idm.shape[:2]; rng = np.random.default_rng(P["ziarno"]); nz = lambda cell, o: noise(rng, H, band, w, cell, o)
    ids = idm[..., 0].astype(np.int32) + ((idm[..., 1].astype(np.int32) & 127) << 8); soft = idm[..., 1] > 127
    mat = idm[..., 2] >> 4; v = (idm[..., 2] & 15).astype(np.float32) / 7.5 - 1; names = M["mats"]
    z = 2600 + (dep[..., 0] * 256 + dep[..., 1]) / 65535 * 2600
    # położenie w świecie (lampy, plamy, cień przy ścianie)
    yy, xx = np.mgrid[band[0]:band[1], 0:w].astype(np.float32); c, s = np.cos(M["pitch"]), np.sin(M["pitch"])
    ax, ay = (xx / S - M["mid"]) / M["f"] * z, (M["h"] / 2 - yy / S) / M["f"] * z
    pos = np.stack([M["cam"][0] + ax, M["cam"][1] + ay * c - z * s, M["cam"][2] - ay * s - z * c], -1).astype(np.float32)
    del ax, ay, dep
    # AO z głębi: piksel niżej niż rozmyte otoczenie = ciemniej
    ao = np.zeros((h, w), np.float32); q = cv2.resize(z, None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA); rate = P["ao_skala"]
    for r, k in P["ao"]:
        d = q - bl(np.minimum(q, bl(q, r * S / 2) + 60), r * S / 2); ao += k * cv2.resize(np.clip(d / (rate * r), 0, 1), (w, h))
    # światło główne
    T = P["ton"]; br = nz(T["pedzel_px"] * S, 3); big = nz(210 * S, 2)
    val = T["podstawa"] + T["lampa"] * lit - T["ao"] * ao + T["pedzel"] * .5 * br + T["plama"] * big
    val += T["odcien"] * v * np.isin(mat, [names.index(x) for x in ("posadzka", "mur", "ciosy", "stopnie")])
    wall = (pos[..., 2] < 60) & (pos[..., 1] > 6); below = np.clip(1 - pos[..., 2] / 230, 0, 1) * ~wall
    val -= T["pod_sciana"] * below ** 1.6; val -= T["gora"] * ss(60, 0, yy / S)
    val = bl(val.astype(np.float32), T["gladko_px"] * S * .5)
    a = ss(T["progi"][0] - T["miekko"], T["progi"][0] + T["miekko"], val)[..., None]; b = ss(T["progi"][1] - T["miekko"], T["progi"][1] + T["miekko"], val)[..., None]
    tab = np.zeros((16, 3, 3), np.float32)
    for i, m in enumerate(names): tab[i] = [hx(x) for x in P["barwy"][m]]
    img = tab[mat, 0] * (1 - a) + tab[mat, 1] * a; img = img * (1 - b) + tab[mat, 2] * b
    # odmiany kamienia: stal / śliwka / wino, ledwo
    tint = np.array([hx(x) for x in P["odmiany"]]) ; tint = tint / tint.mean(1, keepdims=True)
    stone = np.isin(mat, [names.index(x) for x in ("posadzka", "mur", "ciosy")])
    pick = (ids * 7919 % 97) % len(tint); img = np.where(stone[..., None], img * (1 + P["odmiana"] * (tint[pick] - 1)), img)
    fl = (mat == names.index("posadzka"))
    # plamy: wilgoć, krew (x, y w px kadru, promienie, siła) – brzeg poszarpany szumem, płasko
    wob = nz(46 * S, 3)
    for X, Y, rx, ry, k, col in P.get("plamy", []):
        d = np.hypot((xx / S - X) / rx, (yy / S - Y) / ry) + .17 * wob; m = (ss(1.0, .93, d) * k * (fl | (mat == 0) | (mat == names.index("ciosy")) | (mat == names.index("stopnie"))))[..., None]
        m = m * (.72 + .28 * ss(.72, .66, d)[..., None]); img = img * (1 - m) + img * hx(col) / .30 * m
    # pęknięcia ze światłem na dolnym brzegu
    hi = np.roll(cr, (int(1.4 * S), int(.7 * S)), (0, 1)); ink = hx(P["kontur"]["barwa"])
    img += (hi.astype(np.float32) / 255 * (cr < 40))[..., None] * .035; img = img + (ink - img) * (cr.astype(np.float32) / 255 * .75)[..., None]
    # zużycie: wyszczerbione odpryski i jasne otarcia na płytach, rzadziej pod drogami
    pit = np.zeros((h, w), np.uint8); rub = pit.copy(); r2 = np.random.default_rng(P["ziarno"] + 2); Z = P["zuzycie"]
    for _ in range(Z["ile"]):
        X, Y = r2.uniform(20, 1420), r2.uniform(190, 1075); mid = 130 < X < 1300 and Y > 330; a, r, e, u = r2.uniform(0, 180), r2.uniform(1.6, 5.5), r2.uniform(.3, .55), r2.random()
        if mid and u > Z["srodek"]: continue
        C = (int(X * S * 8), int((Y * S - band[0]) * 8)); cv2.ellipse(pit if u % .2 < .13 else rub, C, (int(r * S * 8), int(r * e * S * 8)), a * .25 - 20, 0, 360, 255, -1, cv2.LINE_AA, 3)
    pit = pit.astype(np.float32) / 255 * fl; rub = rub.astype(np.float32) / 255 * fl; lo = np.roll(pit, int(1.5 * S), 0) * (1 - pit)
    img = img * (1 - .30 * pit - 0)[..., None] + (lo * .05 + rub * .030)[..., None]
    # lampy: ciepłe plamy w dwóch miękkich stopniach, liczone w przestrzeni (mur i posadzka naraz)
    glow = np.zeros_like(img); wn = nz(70 * S, 2)
    for L in M["lights"]:
        d = np.array(L["p"], np.float32) - pos; r = np.sqrt((d ** 2).sum(-1)); nl = np.clip((d * n).sum(-1) / r, 0, 1) * .65 + .35
        e = np.clip(1 - r / L["r"], 0, 1) * nl * (1 - .5 * np.clip(ao, 0, 1)) + .018 * wn * (r < L["r"])
        st = sum(ss(t - .05, t + .05, e) * k for t, k in P["swiatlo"]["stopnie"]); glow += ((st * .6 + np.clip(e, 0, 1) * .5) * L["k"])[..., None] * hx(L["hex"])
    img = img * (1 + P["swiatlo"]["mnoz"] * glow) + P["swiatlo"]["dodaj"] * glow
    # jasna krawędź u góry-z lewej na bryłach ściany
    # kontur: skok numeru bryły albo głębi; przy skoku głębi grubszy; posadzka cieńszy i słabszy
    K = P["kontur"]; e1 = np.zeros((h, w), np.float32); e2 = e1.copy()
    for dy, dx in ((0, 1), (1, 0)):
        o = np.roll(ids, (-dy, -dx), (0, 1)); oz = np.roll(z, (-dy, -dx), (0, 1)); os_ = np.roll(soft, (-dy, -dx), (0, 1))
        e1 = np.maximum(e1, ((o != ids) & ~(soft & os_)).astype(np.float32)); e2 = np.maximum(e2, (np.abs(oz - z) > K["skok"]).astype(np.float32))
    def line(e, r): k = max(1, int(round(r * S))); return bl(cv2.dilate(e, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (k, k))), .28 * S)
    k = np.where(fl | (mat == 0), K["sila_posadzka"], K["sila"])[..., None]
    img = img + (ink - img) * np.clip(np.maximum(line(e1, K["linia_px"]), line(e2, K["obrys_px"])), 0, 1)[..., None] * k
    G = P.get("glebia")  # przepaść: im niżej pod posadzką, tym ciemniej, a na dnie chłodna mgła w dwóch płaskich stopniach
    if G:
        t = ss(G["od"], G["do"], pos[..., 1] + G["szum"] * nz(150 * S, 3)); m = (ss(.30, .42, t) * .30 + ss(.62, .74, t) * .32 + t * .38)[..., None]
        img = img * (1 - G["ciemno"] * ss(0, .25, t))[..., None]; img = img * (1 - m * G["sila"]) + hx(G["barwa"]) * m * G["sila"]
    # świecące: żar i lampy na wierzch, z łuną
    for nm in ("zar", "lampa"):
        m = (mat == names.index(nm)).astype(np.float32); t = np.clip(.5 + .22 * br + (.25 if nm == "lampa" else 0), 0, 1)[..., None]; co = tab[names.index(nm)]
        img = np.where(m[..., None] > 0, np.where(t > .62, co[2], np.where(t > .36, co[1], co[0])) * (1 - .0 * ao[..., None]), img)
        img += (bl(m, 9 * S) * .30 + bl(m, 26 * S) * .30)[..., None] * co[1] * P["swiatlo"]["luna"]
    img = decals(img, M, S, P, band[0]) if band[0] < 260 * S else img
    # strefa gry: kontrast w dół pod drogami, brzegi ciemniej
    if P["spokoj"] > 0:
        zone = ss(215, 300, yy / S) * ss(20, 110, xx / S) * ss(1400, 1300, xx / S); low = np.stack([bl(img[..., i], 26 * S) for i in range(3)], -1)
        img += (low - img) * (P["spokoj"] * zone)[..., None]
    W0 = P["winieta"]; X, Y = xx / S, yy / S; e = np.minimum(np.minimum(X + 24, 1400 + 50 - X), np.minimum(Y + 130, 1080 + 36 - Y))
    dk = 1 - W0["sila"] * ss(W0["px"], 0, e + 16 * wob); img = img * dk[..., None]; img = img * P["jasnosc"]
    return (np.clip(img, 0, 1) * 255 + rng.normal(0, .5, (h, w, 1)).astype(np.float32)).clip(0, 255).astype(np.uint8)


def warp(img, art, quad, S, oy):
    h, w = img.shape[:2]; ah, aw = art.shape[:2]; m = cv2.getPerspectiveTransform(np.float32([[0, 0], [aw, 0], [aw, ah], [0, ah]]), np.float32(quad) * S - np.float32([0, oy]))
    o = cv2.warpPerspective(art, m, (w, h), flags=cv2.INTER_AREA); return img * (1 - o[..., 3:]) + o[..., :3] * o[..., 3:]


def decals(img, M, S, P, oy):
    def sheet(w, h, f):
        im = Image.new("RGBA", (w, h)); f(ImageDraw.Draw(im)); a = np.asarray(im).astype(np.float32) / 255; return a
    ink = tuple(int(x * 255) for x in hx(P["kontur"]["barwa"]))
    for q in M["marks"].get("napis", []):
        d = np.hypot(*np.subtract(q[1], q[0])) / np.hypot(*np.subtract(q[3], q[0])); W = int(200 * d)
        def f(g):
            ft = ImageFont.truetype(FONT, 400); x0, y0, x1, y1 = ft.getbbox(P["szyld"]); k = min((W - 210) / (x1 - x0), 118 / (y1 - y0)); ft = ImageFont.truetype(FONT, int(400 * k))
            g.rectangle((20, 20, W - 20, 180), outline=ink + (150,), width=6); g.text((W / 2 + 3, 108), P["szyld"], font=ft, fill=(190, 158, 104, 120), anchor="mm"); g.text((W / 2, 104), P["szyld"], font=ft, fill=ink + (235,), anchor="mm")
        img = warp(img, sheet(W, 200, f), q, S, oy)
    for i, q in enumerate(M["marks"].get("druk", [])):
        def f(g):
            g.rectangle((14, 14, 82, 26), fill=ink + (190,))
            for y in range(38, 96, 12): g.line((14, y, 82 - (y * 7 % 24), y), fill=ink + (150,), width=4)
            g.ellipse((58, 92, 84, 118), fill=(122, 32, 36, 220))
        img = warp(img, sheet(96, 128, f), q, S, oy)
    for q in M["marks"].get("zegar", []):
        (x, y), (x2, _) = q; r = abs(x2 - x); g = img.copy(); I = lambda a, b: (int(a * S * 8), int((b * S - oy) * 8))
        for t in np.linspace(-2.2, 2.2, 7): cv2.line(g, I(x + np.sin(t) * r * .62, y - np.cos(t) * r * .55), I(x + np.sin(t) * r * .86, y - np.cos(t) * r * .76), [float(v) for v in hx(P["kontur"]["barwa"])], int(S), cv2.LINE_AA, 3)
        cv2.line(g, I(x, y), I(x + r * .5, y - r * .45), [.50, .13, .14], int(1.5 * S), cv2.LINE_AA, 3); img = g
    return img


if __name__ == "__main__":
    main(*[a for a in sys.argv[1:] if a[:2] != "--"], **dict(a[2:].split("=", 1) for a in sys.argv[3:] if a[:2] == "--"))
