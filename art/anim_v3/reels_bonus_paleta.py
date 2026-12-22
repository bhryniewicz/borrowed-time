#!/usr/bin/env python3
"""Paleta, pikselowe napisy i bez monet w taśmach automatu (17.12.2026, Animator, uwagi autora).

Przebieg na gotowych taśmach PNG w assets/anim/ (generatory grup nie mają już swoich PNG). Kontrakty bez zmian:
te same pliki, rozmiary, siatki klatek, id i czasy – zmienia się tylko treść pikseli.

1. Wszystko (reels_shouts, reels_bigshot2, reels_banner, reels_bonus, reels_morph, reels, coin_spin z v1)
   → tylko 21 tokenów z assets/palette/tokens.json (+ przezroczystość). Kolor obcy przemalowany świadomie według
   odcienia: czerwień/pomarańcz → bordo (scab-deep…blood), złoto/żółć → kość (flesh-dark…bone), zieleń → grace
   tylko w taśmach dusz, chłodne → szarości piwnicy. alarm tylko w klatkach uderzenia (impact, uderzenie, seed).
2. Napisy (okrzyki, WIELKI STRZAŁ v2, SĄD CZASZEK) → okrzyki na siatce 2×2 lp (×2 → 4 px ekranu), napisy ×3
   na siatce 1 lp (3 px; 6 px zlewało litery), alfa 0/1
   (wspólna alfa klatki dla zaników), mroczna rampa (void/scab-deep/scab-dark/scab/blood), bone tylko na górnej
   krawędzi liter, obrys 1 lp-siatki void.
3. Monety → krople krwi (reel_win_jackpot[_big]_coins), coin_spin → kropla krwi kołysząca się (6 klatek).

Oryginały: art/anim_v3/reels_bonus_src/_kolor_oryginal/<grupa>/… (kopia przy pierwszym przebiegu; skrypt zawsze
czyta z niej, więc ponowne uruchomienie daje ten sam wynik).

4. Alfa tylko 0/255 (18.12.2026, autor): krawędzie próg 0,5, zaniki i poświaty raster Bayera 4×4 (pal_quant.solid_alpha_arr;
   napisy okrzyków na siatce 2×2). Także v1 WIELKIEGO STRZAŁU (banner_*, glint) i symbole UI assets/ui/reels.

Użycie: python3 art/anim_v3/reels_bonus_paleta.py [--check]
"""
import glob
import json
import os
import shutil
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", ".."))
ANIM = os.path.join(REPO, "assets", "anim")
ORIG = os.path.join(HERE, "reels_bonus_src", "_kolor_oryginal")
GROUPS = ["reels_shouts", "reels_bigshot2", "reels_banner", "reels_bonus", "reels_morph", "reels", "reels_prize", "reels_plaque", "reels_scrolls", "reels_prize_v2"]
EXTRA = ["reels_bigshot/coin_spin.png"] + ["reels_bigshot/%s.png" % n for n in (
    "spire_sheaf", "window_burst", "cell_burst", "rays_loop", "floor_wave", "blood_drop", "blood_splat", "frame_glow")]
# WIELKI STRZAŁ v1 (zapas – fallback scripts/ui/j4/reel_bigshot.gd), 18.12.2026: też do tokenów i alfy 0/255
EXTRA += ["reels_bigshot/%s.png" % n for n in (
    "banner_en_intro", "banner_en_loop", "banner_en_outro", "banner_pl_intro", "banner_pl_loop", "banner_pl_outro",
    "banner_hit", "glint", "static/banner_en_static", "static/banner_pl_static")]
# symbole bębnów w UI (generatory Grafika art/v3/gen_reel_symbols.py, gen_reel_bonus_assets.py – już w tokenach):
# tylko alfa 0/255 w miejscu (bez kopii w _kolor_oryginal) i --check; ścieżki względem repo
UI_SYMBOLS = ["assets/ui/reels/sym_%s.png" % n for n in (
    "blood", "soul", "skull", "key", "crown", "hourglass", "seal", "survivor")] + \
    ["assets/ui/reels/bonus/sym_%s.png" % n for n in ("big_blood", "big_sand", "big_souls", "jackpot", "scar", "schematic")]

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "v3"))
from pal_quant import solid_alpha_arr  # noqa: E402  alfa 0/255: krawędź próg 0,5, zanik raster Bayera 4×4

TOK = {t["name"]: t["value"] for t in json.load(open(os.path.join(REPO, "assets", "palette", "tokens.json")))["color"]["tokens"] if t["value"].startswith("#")}
RGB = {k: np.array([int(v[1:3], 16), int(v[3:5], 16), int(v[5:7], 16)], float) for k, v in TOK.items()}

ALARM_OK = ("impact_", "uderzenie", "seed")

# 5. WYJĄTEK (18.12.2026, autor: „jak wygrywamy – można odejść od pikselozy, nowocześnie, ale mrocznie”):
#    taśmy WYGRANYCH symboli bębnów (reels/reel_win_*, reels_bonus/reel_win_*) mają miękkie krawędzie, poświaty,
#    smugi i dym – kolor KAŻDEGO piksela nadal = token, ale alfa ciągła (przejścia między tokenami tylko przez
#    przezroczystość przy filtrze liniowym). Spoczynek (reel_idle_*) i symbole UI zostają ściśle 0/255.
SOFT = ("reels/reel_win_", "reels_bonus/reel_win_")
NATIVE = ("reels/", "reels_banner/", "reels_prize/", "reels_plaque/", "reels_scrolls/", "reels_prize_v2/")   # reels: reels_symbole.py zapisuje taśmy w tokenach (22.12.2026)   # reels_prize_v2: gen_v2.py v3 (18.12.2026) – tokenize() w generatorze   # reels_prize: nagroda/gen.py rysuje w 21 tokenach   # komunikat v2 (gen_v2.py, 17.12.2026): taśmy już pikselowe i w 21 tokenach
DARK = ["ink", "void-deep", "iron-shadow", "void"]
RED = DARK + ["scab-deep", "scab-dark", "scab", "blood"]
BONE = ["void", "scab-deep", "scab-dark", "flesh-dark", "flesh", "bone-shade", "bone"]
COOL = DARK + ["pause-stripe", "void-2", "wall-seam", "panel", "ash-light", "bone-shade", "bone"]
GREEN = DARK + ["void-2", "grace-dark", "grace", "bone"]
NEUTRAL = [k for k in TOK if k not in ("alarm", "grace", "grace-dark")]

# rampy napisów: pasma jasności 0..4 + światło krawędzi
RAMP = {
    "red": (["void", "scab-deep", "scab-dark", "scab", "blood"], "bone"),
    "souls": (["void", "iron-shadow", "void-2", "grace-dark", "grace-dark"], "grace"),
    "sand": (["void", "scab-deep", "scab-dark", "flesh-dark", "flesh"], "bone-shade"),
    "survivor": (["void", "void-2", "grace-dark", "bone-shade", "bone"], "grace"),   # „OCALONY!/SAVED!” (17.12.2026)
}
LUMA_CUT = [0.10, 0.16, 0.24, 0.40]     # granice pasm 0..4; >= LIGHT = światło (tylko górna krawędź)
LIGHT = 0.75
BLOCK = 2


# ------------------------------------------------------------------ kolory
def lab(c):
    c = np.asarray(c, float) / 255.0
    c = np.where(c > 0.04045, ((c + 0.055) / 1.055) ** 2.4, c / 12.92)
    m = np.array([[0.4124, 0.3576, 0.1805], [0.2126, 0.7152, 0.0722], [0.0193, 0.1192, 0.9505]])
    xyz = c @ m.T / np.array([0.9505, 1.0, 1.089])
    f = np.where(xyz > 0.008856, np.cbrt(xyz), 7.787 * xyz + 16 / 116)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1)


def hsv(c):
    c = np.asarray(c, float) / 255.0
    mx, mn = c.max(-1), c.min(-1)
    d = mx - mn
    s = np.where(mx > 0, d / np.maximum(mx, 1e-9), 0)
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    dd = np.maximum(d, 1e-9)
    h = np.where(mx == r, ((g - b) / dd) % 6, np.where(mx == g, (b - r) / dd + 2, (r - g) / dd + 4)) * 60
    return np.where(d > 0, h, 0), s, mx


def nearest(cols, names):
    pal = np.stack([RGB[n] for n in names])
    d = ((lab(cols)[:, None, :] - lab(pal)[None, :, :]) ** 2).sum(-1)
    return pal[d.argmin(1)]


def map_generic(cols, alarm=False, grace=False):
    """cols (N,3) → (N,3) tokeny; podzbiór palety zależny od odcienia."""
    h, s, v = hsv(cols)
    out = np.zeros_like(cols, float)
    red_set = RED + (["alarm"] if alarm else []) + ["bone"]
    cls = [
        ((s >= 0.28) & ((h < 40) | (h >= 330)), red_set),
        ((s >= 0.28) & (h >= 40) & (h < 75), BONE),
        ((s >= 0.28) & (h >= 75) & (h < 170), GREEN if grace else COOL),
        ((s >= 0.28) & (h >= 170) & (h < 330), COOL),
    ]
    done = np.zeros(len(cols), bool)
    for m, names in cls:
        m = m & ~done
        if m.any():
            out[m] = nearest(cols[m], names)
        done |= m
    rest = ~done
    if rest.any():
        out[rest] = nearest(cols[rest], NEUTRAL + (["alarm"] if alarm else []))
    return out


def grace_ok(name):
    """Zieleń łaski tylko w taśmach dusz i Ocalonego (survivor – uratowana ofiara, 17.12.2026)."""
    return "soul" in name or "survivor" in name


def quantize_image(a, alarm=False, grace=False):
    """a: uint8 (H,W,4) → kopia z RGB w palecie; alfa < 10 → 0."""
    a = a.copy()
    alpha = a[..., 3]
    alpha[alpha < 10] = 0
    a[alpha == 0] = 0
    vis = alpha > 0
    cols, inv = np.unique(a[vis][:, :3], axis=0, return_inverse=True)
    if len(cols):
        a[..., :3][vis] = map_generic(cols.astype(float), alarm, grace).astype(np.uint8)[inv.ravel()]
    return a


# ------------------------------------------------------------------ napisy
def ramp_for(path):
    b = os.path.basename(path)
    if "survivor" in b:
        return "survivor"
    if "souls" in b:
        return "souls"
    if "sand" in b:
        return "sand"
    return "red"


def text_frame(f, ramp, BLOCK=2):
    """f: float (h,w,4) 0..1, h,w parzyste → pikselowa klatka na siatce BLOCK, ta sama wielkość."""
    h, w = f.shape[:2]
    bh, bw = h // BLOCK, w // BLOCK
    blk = f[:bh * BLOCK, :bw * BLOCK].reshape(bh, BLOCK, bw, BLOCK, 4)
    al = blk[..., 3].mean((1, 3))
    m = al.max() if al.size else 0
    out = np.zeros_like(f)
    if m < 0.15:
        return out
    pre = (blk[..., :3] * blk[..., 3:4]).sum((1, 3)) / np.maximum(blk[..., 3].sum((1, 3)), 1e-6)[..., None]
    # ciemne kreski (obrys, przerwy między literami) wygrywają z uśrednieniem – inaczej litery się zlewają
    lum_px = (blk[..., :3] * np.array([0.299, 0.587, 0.114])).sum(-1)
    dark_px = (blk[..., 3] >= 0.5 * m) & (lum_px < 0.115)
    has_dark = dark_px.any((1, 3))
    dark_col = (np.where(dark_px[..., None], blk[..., :3], 0).sum((1, 3))
                / np.maximum(dark_px.sum((1, 3)), 1)[..., None])
    pre = np.where(has_dark[..., None], dark_col, pre)
    mask = (al >= 0.55 * m) | has_dark
    luma = (pre * np.array([0.299, 0.587, 0.114])).sum(-1)
    hh, ss, _ = hsv(pre * 255)
    names, light = RAMP[ramp]
    band = np.digitize(luma, LUMA_CUT)
    cols = np.stack([RGB[n] for n in names])[band] / 255.0
    fill = mask & (luma >= LUMA_CUT[1])
    top = fill & ~np.pad(fill, ((1, 0), (0, 0)))[:-1]
    lit = mask & (luma >= LIGHT) & top
    cols[lit] = RGB[light] / 255.0
    flash = mask & (luma >= 0.92) & (ss < 0.12)           # biały błysk uderzenia zostaje światłem
    cols[flash] = RGB["bone"] / 255.0
    ring = ndimage.binary_dilation(mask, np.ones((3, 3), bool)) & ~mask
    cols[ring] = RGB["void"] / 255.0
    full = mask | ring
    a_out = min(1.0, round(m * 4) / 4)
    small = np.zeros((bh, bw, 4))
    small[..., :3] = cols
    small[..., 3] = np.where(full, a_out, 0)
    small[~full, :3] = 0
    out[:bh * BLOCK, :bw * BLOCK] = small.repeat(BLOCK, 0).repeat(BLOCK, 1)
    return out


def process_text(src, frame, dst):
    a = np.asarray(Image.open(src).convert("RGBA"), float) / 255.0
    fw, fh = frame
    out = np.zeros_like(a)
    ramp = ramp_for(src)
    block = BLOCK if "reels_shouts" in src else 1     # ×2 → 4 px; ×3 zostaje 1 lp = 3 px (czytelność)
    for y in range(0, a.shape[0] - fh + 1, fh):
        for x in range(0, a.shape[1] - fw + 1, fw):
            out[y:y + fh, x:x + fw] = text_frame(a[y:y + fh, x:x + fw], ramp, block)
    Image.fromarray((out * 255 + 0.5).astype(np.uint8), "RGBA").save(dst)


# ------------------------------------------------------------------ monety → krople krwi
def drop_mask(w, h):
    yy, xx = np.mgrid[0:h, 0:w]
    cx = (w - 1) / 2
    r = w / 2
    cy = h - r
    body = ((xx - cx) ** 2 + (yy - cy) ** 2) <= r * r + 0.3
    tip = (yy < cy) & (np.abs(xx - cx) <= (yy + 1) / max(cy, 1) * r * 0.95)
    return body | tip


def paint_drop(a, cx, cy, h):
    h = int(max(3, min(8, h)))
    w = max(2, min(5, int(round(h * 0.65))))
    m = drop_mask(w, h)
    x0, y0 = int(round(cx - w / 2)), int(round(cy - h / 2))
    for yy in range(h):
        for xx in range(w):
            if not m[yy, xx]:
                continue
            X, Y = x0 + xx, y0 + yy
            if 0 <= X < a.shape[1] and 0 <= Y < a.shape[0]:
                c = "blood"
                if yy >= h - 1 or xx >= w - 1:
                    c = "scab"
                if xx == 0 and yy == h - 2 and h >= 5:
                    c = "bone-shade"
                a[Y, X, :3] = RGB[c]
                a[Y, X, 3] = 255


def coins_to_blood(a):
    """Złote składowe (monety) → krople krwi w ich miejscu; czerwone klejnoty i iskry zostają."""
    a = a.copy()
    vis = a[..., 3] > 10
    lab_, n = ndimage.label(vis, np.ones((3, 3), bool))
    if not n:
        return a
    h, s, v = hsv(a[..., :3])
    gold = vis & (s > 0.3) & (h >= 28) & (h < 75)
    objs = ndimage.find_objects(lab_)
    gcount = ndimage.sum(gold, lab_, range(1, n + 1))
    tot = ndimage.sum(vis, lab_, range(1, n + 1))
    for i, sl in enumerate(objs):
        if gcount[i] < 0.4 * tot[i]:
            continue
        reg = lab_[sl] == i + 1
        a[sl][reg] = 0
        hgt = sl[0].stop - sl[0].start
        cy = (sl[0].start + sl[0].stop - 1) / 2
        cx = (sl[1].start + sl[1].stop - 1) / 2
        if tot[i] <= 3:          # okruch – jeden piksel krwi
            a[int(cy), int(cx)] = [*RGB["blood"], 255]
        else:
            paint_drop(a, cx + 0.5, cy + 0.5, hgt + 1)
    return a


def coin_spin(dst):
    """6 klatek 11×11: kropla krwi kołysze się (zgniot w poziomie zamiast obrotu monety), zaczep (5.5, 5.5)."""
    widths = [5, 4, 3, 2, 3, 4]
    a = np.zeros((11, 66, 4), np.uint8)
    for i, w in enumerate(widths):
        f = np.zeros((11, 11, 4), np.uint8)
        h = 8
        m = drop_mask(w, h)
        x0, y0 = (11 - w) // 2, 2
        ring = ndimage.binary_dilation(np.pad(m, 1), np.ones((3, 3), bool)) & ~np.pad(m, 1)
        for yy, xx in zip(*np.nonzero(ring)):
            f[y0 + yy - 1, x0 + xx - 1] = [*RGB["void"], 255]
        for yy, xx in zip(*np.nonzero(m)):
            c = "scab" if (yy >= h - 1 or xx >= w - 1) else "blood"
            if xx == 0 and yy == h - 3 and w >= 3:
                c = "bone-shade"
            f[y0 + yy, x0 + xx] = [*RGB[c], 255]
        a[:, i * 11:(i + 1) * 11] = f
    Image.fromarray(a, "RGBA").save(dst)


# ------------------------------------------------------------------ plan
def text_frames():
    """plik (względem assets/anim) → rozmiar klatki, dla taśm-napisów."""
    sys_argv = sys.argv
    sys.argv = ["x"]
    sys.path.insert(0, HERE)
    import reels_bonus_wnies as w
    sys.argv = sys_argv
    for f in (w.load_banner, w.load_bigshot2, w.load_shouts):
        f()
    out = {}
    for t in w.TAPES:
        rel = "%s/%s" % (t.file_group, t.dst_file)
        if t.group == "reels_shouts" or (t.group == "reels_bigshot2" and t.anim.split("_")[0] in ("slam", "logo", "melt")) \
                or (t.group == "reels_banner" and t.anim.startswith("napis")):
            out[rel] = tuple(t.size)
    for s in w.STATICS:
        rel = "%s/%s" % (s["group"], s["dst"])
        if s["group"] == "reels_shouts" or "logo_" in s["aid"] or "static_napis" in s["aid"]:
            out[rel] = tuple(s["size"]) if s["size"] else Image.open(os.path.join(ANIM, rel)).size
    return out


# ilustracje z filtrem liniowym (poza limitem 21 tokenów) – nie kwantyzujemy i nie sprawdzamy palety
ILLUSTRATION = ("reels_banner/v4/",    # komunikat v4 (gen_v4.py, 17.12.2026): kartusz-ilustracja
                "reels_banner/v6/",    # (komentarz wyżej)
                "reels_winfx/")        # wygrane v2 (wygrane_v2/gen.py, 18.12.2026) – WYJĄTEK, decyzja autora: gładkie efekty
#                                        wygranych (mniej pikselowo, mrocznie); tokeny + przejścia, miękka alfa, białe maski LA    # komunikat v6 „Karta Wyroku” (gen_v6.py, 18.12.2026) – WYJĄTEK, decyzja autora:
#                                        ilustracja gładka (antyaliasing, miękkie poświaty, półalfa) w GAMIE palety
#                                        (mieszaniny bordo/krew/kość/czerń), filtr liniowy; nie kwantyzujemy, nie sprawdzamy


def all_files():
    fs = []
    for g in GROUPS:
        fs += sorted(os.path.relpath(p, ANIM) for p in glob.glob(os.path.join(ANIM, g, "**", "*.png"), recursive=True))
    return [f for f in fs if not f.startswith(ILLUSTRATION)] + EXTRA


def check(files):
    """Kolory tylko z 21 tokenów i alfa tylko 0/255 (taśmy + symbole UI)."""
    pal = {tuple(int(x) for x in v) for v in RGB.values()}
    bad = 0
    paths = [os.path.join(ANIM, r) for r in files] + [os.path.join(REPO, r) for r in UI_SYMBOLS]
    for path in paths:
        rel = os.path.relpath(path, REPO)
        a = np.asarray(Image.open(path).convert("RGBA"))
        cols = {tuple(c) for c in np.unique(a[a[..., 3] > 0][:, :3], axis=0)}
        extra = cols - pal
        semi = 0 if rel.startswith(tuple("assets/anim/" + p for p in SOFT)) else \
            int(((a[..., 3] > 0) & (a[..., 3] < 255)).sum())
        if extra or semi:
            bad += 1
            print("POZA PALETĄ" if extra else "PÓŁALFA", rel, len(extra), list(extra)[:4], "półalfa px:", semi)
    print("sprawdzono %d plików, poza paletą/półalfa: %d (taśmy wygranych %s: półalfa dozwolona)" % (len(paths), bad, "/".join(SOFT)))
    return bad


def main():
    files = all_files()
    if "--check" in sys.argv:
        sys.exit(1 if check(files) else 0)
    texts = text_frames()
    for rel in files:
        src = os.path.join(ORIG, rel)
        dst = os.path.join(ANIM, rel)
        if rel.startswith(NATIVE):
            continue
        if not os.path.exists(src):
            os.makedirs(os.path.dirname(src), exist_ok=True)
            shutil.copy2(dst, src)
        name = os.path.basename(rel)
        if rel.startswith(NATIVE):              # generator rysuje już w palecie – bez przetwarzania i BEZ kopii
            continue                            # z _kolor_oryginal (18.12.2026: kopia cofała nowsze wyniki generatora)
        elif rel == "reels_bigshot/coin_spin.png":
            coin_spin(dst)
        elif rel in texts:
            process_text(src, texts[rel], dst)
            block = BLOCK if "reels_shouts" in rel else 1
            Image.fromarray(solid_alpha_arr(np.asarray(Image.open(dst).convert("RGBA")), block), "RGBA").save(dst)
        else:
            a = np.asarray(Image.open(src).convert("RGBA"))
            if name.endswith("_coins.png"):
                a = coins_to_blood(a)
            a = quantize_image(a, alarm=name.startswith(ALARM_OK), grace=grace_ok(name))
            Image.fromarray(a if rel.startswith(SOFT) else solid_alpha_arr(a), "RGBA").save(dst)
    for rel in UI_SYMBOLS:                      # idempotentne: alfa już 0/255 → bez zmian
        p = os.path.join(REPO, rel)
        Image.fromarray(solid_alpha_arr(np.asarray(Image.open(p).convert("RGBA"))), "RGBA").save(p)
    check(files)


if __name__ == "__main__":
    main()
