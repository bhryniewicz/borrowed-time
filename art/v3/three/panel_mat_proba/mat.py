"""Farba mat_b2 dla panelu: bufory z render.mjs → PNG 1:1 (px panelu). python3 -B mat.py BUFORY WYNIK.png"""
import json, os, sys
import numpy as np, cv2
from PIL import Image
P = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "mat.json")))
hx = lambda h: np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], np.float32) / 255
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
bl = lambda a, s: cv2.GaussianBlur(a, (0, 0), s)

def paint(src):
    M = json.load(open(f"{src}/meta.json")); rd = lambda n: np.asarray(Image.open(f"{src}/{n}.png").convert("RGB"))
    n, idm, dep = rd("nrm").astype(np.float32) / 127.5 - 1, rd("idm").astype(np.int32), rd("dep").astype(np.float32)
    h, w = idm.shape[:2]; S = w / M["w"]; mat = idm[..., 1] & 31; ids = idm[..., 0] + ((idm[..., 1] >> 5) << 8); v = idm[..., 2] / 127.5 - 1
    z = (dep[..., 0] * 256 + dep[..., 1]) / 65535 * 300 - 100; z[mat == 0] = -40
    n[n[..., 2] < 0] *= -1; n /= np.linalg.norm(n, axis=-1, keepdims=True) + 1e-6; li = np.array(P["swiatlo"], np.float32); li /= np.linalg.norm(li)
    # cień rzucany: marsz po mapie wysokości w stronę lampy (lewa góra)
    sh = np.zeros((h, w), np.float32); kx, ky, kz = li[0] / -li[0], li[1] / -li[0], li[2] / -li[0]
    for d in np.arange(1.5, P["cien_px"], 1.5):
        q = cv2.warpAffine(z, np.float32([[1, 0, -kx * d * -S * -1], [0, 1, ky * d * S]]), (w, h), borderMode=cv2.BORDER_REPLICATE); sh = np.maximum(sh, np.clip((q - z - kz * d) / 2.5, 0, 1))
    sh = bl(sh, 1.2 * S); ao = np.zeros((h, w), np.float32)
    for r, k in P["ao_px"]: ao += k * np.clip((bl(np.minimum(z, z.min() + 200), r * S) - z) / (r * .9 + 2), 0, 1)
    rng = np.random.default_rng(3); c = P["pedzel_px"] * S; g = rng.normal(0, 1, (int(h / c) + 4, int(w / c) + 4)).astype(np.float32); br = cv2.resize(g, None, fx=c, fy=c, interpolation=cv2.INTER_CUBIC)[:h, :w]
    val = P["podstawa"] + P["lampa"] * np.clip((n * li).sum(-1), 0, 1) - P["cien"] * sh - P["ao"] * ao + P["odcien"] * v + P["pedzel"] * br
    val = bl(val.astype(np.float32), .5 * S); a = ss(P["progi"][0] - P["miekko"], P["progi"][0] + P["miekko"], val)[..., None]; b = ss(P["progi"][1] - P["miekko"], P["progi"][1] + P["miekko"], val)[..., None]
    tab = np.zeros((32, 3, 3), np.float32)
    for i, m in enumerate(M["mats"]): tab[i] = [hx(x) for x in P["barwy"][m]]
    img = tab[mat, 0] * (1 - a) + tab[mat, 1] * a; img = img * (1 - b) + tab[mat, 2] * b
    img *= (1 + .07 * v * (1 - b[..., 0]))[..., None]
    t = np.array([hx(x) for x in P["odmiany"]]); t /= t.mean(1, keepdims=True); st = np.isin(mat, [M["mats"].index(x) for x in ("mur", "kamien")])
    img = np.where(st[..., None], img * (1 + P["odmiana"] * (t[(ids * 7919 % 97) % len(t)] - 1)), img)
    # kontur: zmiana bryły = linia, skok głębi = grubszy obrys; znaki (kosc) i wnętrza bez własnej linii
    free = np.isin(mat, [M["mats"].index(x) for x in ("kosc",)]); inner = np.isin(mat, [M["mats"].index(x) for x in ("fuga", "ciemnia")])
    e1, e2 = np.zeros((h, w), np.float32), np.zeros((h, w), np.float32)
    for dy, dx in ((0, 1), (1, 0)):
        o = lambda q: np.roll(q, (-dy, -dx), (0, 1)); d = (o(ids) != ids) & ~(free | o(free)) & ~(inner & o(inner)); d[-1 if dy else slice(None), slice(None) if dy else -1] = False
        e1 = np.maximum(e1, d); e2 = np.maximum(e2, d & (np.abs(o(z) - z) > P["skok"]))
    ln = lambda e, r: bl(cv2.dilate(e, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (max(1, int(round(r * S))),) * 2)), .3 * S)
    k = np.clip(np.maximum(ln(e1, P["linia_px"]), ln(e2, P["obrys_px"])), 0, 1)[..., None]; k = np.where((mat == M["mats"].index("mur"))[..., None], k * .8, k)
    rim = ss(.1, .6, np.roll(k[..., 0], (int(1.6 * S), int(1.0 * S)), (0, 1))) * (1 - k[..., 0]) * (val > P["progi"][0]) * ~inner * (mat != M["mats"].index("czern")); img += (rim * P["krawedz"])[..., None] * img / .3 * .8
    img += (hx(P["kontur"]) - img) * k; al = (mat > 0).astype(np.float32); al = cv2.dilate(al, np.ones((int(S),) * 2)) if (mat == 0).any() else al
    out = np.dstack([img * al[..., None], al]).astype(np.float32); out = cv2.resize(out, (M["w"], M["h"]), interpolation=cv2.INTER_AREA); out[..., :3] /= np.maximum(out[..., 3:], 1e-3)
    return (np.clip(out, 0, 1) * 255 + .5).astype(np.uint8)

if __name__ == "__main__": Image.fromarray(paint(sys.argv[1])).save(sys.argv[2])
