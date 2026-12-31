"""Malarski postproces: python3 -B post.py RAW/A OUT.png [--stages=KAT]  (czyta RAW/A_raw.png i RAW/A_depth.png)
Kolejność: skala → rozmycie wg mgły → plamy pędzla (komórki) i falowane krawędzie → Kuwahara → bloom → tony, winieta, ziarno.
Wszystkie wielkości w px kadru 1920×1080."""
import sys, os
import numpy as np, cv2

W, H = 1920, 1080
P = dict(dof=3.6, wave=16, amp=2.6, cell=9, daub=0.4, ring=6, ringk=0.42, brush=.009, kuw=5, bloom=0.38, vign=0.34, grain=1.3)

def noise(rng, cell, w=W, h=H):
    n = rng.random((int(h / cell) + 3, int(w / cell) + 3)).astype(np.float32)
    n = cv2.resize(n, None, fx=cell, fy=cell, interpolation=cv2.INTER_CUBIC)[:h, :w]
    return (n - n.mean()) / (n.std() + 1e-6)

def warp(img, dx, dy):
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    return cv2.remap(img, x + dx.astype(np.float32), y + dy.astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)

def daub(img, rng, cell):
    """Plamy: każdy piksel bierze kolor z najbliższego, losowo przesuniętego punktu siatki – kanciaste „odciski gąbki”."""
    gw, gh = int(W / cell) + 3, int(H / cell) + 3
    px = (np.arange(gw)[None] + rng.random((gh, gw)) - 1) * cell; py = (np.arange(gh)[:, None] + rng.random((gh, gw)) - 1) * cell
    y, x = np.mgrid[0:H, 0:W].astype(np.float32); gx = (x / cell).astype(int) + 1; gy = (y / cell).astype(int) + 1
    best = np.full((H, W), 1e9, np.float32); sx = np.zeros((H, W), np.float32); sy = sx.copy()
    for j in (-1, 0, 1):
        for i in (-1, 0, 1):
            a, b = np.clip(gy + j, 0, gh - 1), np.clip(gx + i, 0, gw - 1); qx, qy = px[a, b], py[a, b]
            d = (x - qx) ** 2 + (y - qy) ** 2; m = d < best; best[m] = d[m]; sx[m] = qx[m]; sy[m] = qy[m]
    return cv2.remap(img, sx, sy, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)

def kuwahara(img, r, q=6.0):
    """Uogólniony Kuwahara: 8 wycinków koła ważonych odwrotnością wariancji."""
    y, x = np.mgrid[-r:r + 1, -r:r + 1].astype(np.float32); g = np.exp(-(x * x + y * y) / (2 * (r * 0.55) ** 2)) * (x * x + y * y <= r * r + 1); a = np.arctan2(y, x)
    num = np.zeros_like(img); den = np.zeros((H, W, 1), np.float32)
    for k in range(8):
        d = np.abs((a - k * np.pi / 4 + np.pi) % (2 * np.pi) - np.pi); w = g * np.clip(1.35 - d / (np.pi / 8), 0, 1); w[r, r] = g[r, r] * .5; w /= w.sum()
        m = cv2.filter2D(img, -1, w); s = np.maximum(cv2.filter2D(img * img, -1, w) - m * m, 0).sum(2, keepdims=True)
        c = 1 / (1 + (np.sqrt(s) * 1.2) ** q); num += m * c; den += c
    return num / den

def main(src, out, **kw):
    p = {**P, **kw}; rng = np.random.default_rng(5)
    img = cv2.resize(cv2.imread(src + "_raw.png"), (W, H), interpolation=cv2.INTER_AREA).astype(np.float32)
    f = cv2.resize(cv2.imread(src + "_depth.png", 0), (W, H), interpolation=cv2.INTER_AREA).astype(np.float32)[..., None] / 255
    # 1. rozmycie rośnie z mgłą (plan dalszy bardziej miękki)
    soft = [img] + [cv2.GaussianBlur(img, (0, 0), s) for s in (p["dof"] * .35, p["dof"])]
    t = np.clip(cv2.GaussianBlur(f, (0, 0), 4)[..., None] * 2.6 - .35, 0, 2); a = np.clip(t, 0, 1); b = np.clip(t - 1, 0, 1)
    img = soft[0] * (1 - a) + soft[1] * a; img = img * (1 - b) + soft[2] * b
    # 2. falowany brzeg + plamy; druga kopia z „rozlanym” tuszem daje półprzezroczysty podwójny kontur z wypukłych kleksów
    def wavy(am):
        dx, dy = (noise(rng, p["wave"]) * p["amp"] * am + noise(rng, 60) * 1.2 for _ in range(2)); return warp(img, dx, dy)
    a = wavy(1.0); a = a * (1 - p["daub"]) + daub(a, rng, p["cell"]) * p["daub"]
    r = p["ring"]; disc = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))
    b = cv2.erode(wavy(1.5), disc); r2 = max(2, r // 2); b2 = cv2.erode(wavy(1.2), cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r2 + 1,) * 2))
    acc = a * (1 - p["ringk"]) + (b * .5 + b2 * .5) * p["ringk"]
    img = kuwahara(acc.astype(np.float32), p["kuw"]); img = kuwahara(img, max(2, p["kuw"] // 2))
    # 3. pociągnięcia pędzla: pionowe i poziome smugi jasności
    st = cv2.GaussianBlur(noise(rng, 3), (0, 0), sigmaX=2.2, sigmaY=22); st2 = cv2.GaussianBlur(noise(rng, 3), (0, 0), sigmaX=14, sigmaY=2)
    img *= (1 + p["brush"] * st / st.std() + p["brush"] * .7 * st2 / st2.std() + .03 * noise(rng, 34) * .6)[..., None]
    # 4. bloom i mgiełka wchodząca na sylwetki
    hi = np.maximum(img - 70, 0); img = img + p["bloom"] * (cv2.GaussianBlur(hi, (0, 0), 18) * .6 + cv2.GaussianBlur(hi, (0, 0), 70) * .7)
    # 5. winieta, czerń podniesiona do granatu, ziarno
    y, x = np.mgrid[0:H, 0:W]; r = np.sqrt(((x / W - .5) * 1.25) ** 2 + ((y / H - .47) * 1.1) ** 2); v = 1 - p["vign"] * np.clip((r - .32) / .45, 0, 1) ** 1.5
    lift = np.array([30, 21, 22], np.float32); img = lift + (img - lift) * v[..., None]
    img = img + rng.normal(0, p["grain"], (H, W, 1)) + (rng.normal(0, p["grain"], (H // 2, W // 2, 1)).repeat(2, 0).repeat(2, 1)) * .5
    img = np.clip(img, 0, 255).astype(np.uint8); cv2.imwrite(out, img)
    if out.endswith(".png"): cv2.imwrite(out[:-4] + ".webp", img, [cv2.IMWRITE_WEBP_QUALITY, 92])

if __name__ == "__main__":
    kw = dict(a[2:].split("=") for a in sys.argv[3:]); main(sys.argv[1], sys.argv[2], **{k: (int(v) if k in ("kuw", "cell", "wave", "ring") else float(v)) for k, v in kw.items()})
