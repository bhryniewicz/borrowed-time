"""Przemalowanie symboli bębnów w stylu ikon zakładek panelu (18.12.2026, Animator; wzór: art/v3/gen_panel_tab_icons.py).

Autor polubił ikony zakładek (bryły ze światłem z lewej-góry zrzucone do siatki „malarskich” pikseli jak ofiary:
ciemne krawędzie, rampy materiałów z 21 tokenów, lekki skupiony dither) i chce tak samo malowane symbole bębnów.
Ten moduł jest wspólnym krokiem malowania wszystkich generatorów symboli (zwykłe: kits/*/sym.py przez reels_win.py
i art/v3/gen_reel_symbols.py; bonusowe: reels_bonus_src/sym_*/gen.py) – rysunek i ruch zestawów zostają, zmienia się
FARBA: każdy sprite symbolu (px źródła, siatka 3 px = 1 piksel logiczny) przechodzi przez restyle():

1. wykrycie siatki piksela logicznego (blok 3/4 px, faza) i zejście do niej (próbka ze środka bloku),
2. materiał piksela: krew (nasycona czerwień), łaska (zieleń – tylko dusze/Ocalony), czerń (kontury, oczodoły),
   żelazo (chłodna szarość, gdy symbol ma żelazo), reszta = materiał główny symbolu (MAIN),
3. walor: luminancja oryginału wpisana w rampę tokenów materiału (rampy jak ikony zakładek), + globalne światło
   z lewej-góry, + skupiony dither 2×2 (szum zakotwiczony w środku sprite'a = w środku pola, więc nie pływa),
4. kontur wewnętrzny: krawędź materiału stykająca się od strony cienia (prawo/dół) z innym materiałem – stopień
   ciemniej; najjaśniejsze punkty oryginału (połysk) zostają szczytem rampy,
5. obrys 1 px `void` w 8-sąsiedztwie (jak ikony zakładek), półprzezroczysty cień zestawu bez zmian,
6. powrót do px źródła blokami (bez rozmycia – krawędzie miękną dopiero przy skalowaniu do gry).

Wynik ŚCIŚLE w tokenach (poza cieniem 0d0c0f/110, który i tak przechodzi przez reels_bonus_paleta / solid_alpha).
"""
import colorsys
import json
import os

import numpy as np

REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
TOK = {t["name"]: t["value"] for t in json.load(open(os.path.join(REPO, "assets/palette/tokens.json")))["color"]["tokens"]
       if t["value"].startswith("#")}


def rgb(n):
    v = TOK[n].lstrip("#")
    return np.array([int(v[i:i + 2], 16) for i in (0, 2, 4)], np.float32)


def lum(c):
    c = np.asarray(c, np.float32)
    return c[..., 0] * 0.299 + c[..., 1] * 0.587 + c[..., 2] * 0.114


# rampy materiałów (ciemny → jasny) – jak art/v3/gen_panel_tab_icons.py, rozszerzone o połysk
RAMPS = {
    "iron": ["iron-shadow", "void-2", "panel", "ash-light", "flesh-dark", "bone-shade"],
    "blood": ["scab-deep", "scab-dark", "scab", "blood"],
    "wax": ["scab-deep", "scab-dark", "scab", "blood", "flesh-dark", "flesh"],
    "bone": ["scab-deep", "flesh-dark", "flesh", "bone-shade", "bone"],
    "skin": ["scab-deep", "scab-dark", "flesh-dark", "flesh", "bone-shade", "bone"],
    "grace": ["panel", "grace-dark", "grace", "bone-shade"],
    "dark": ["void-deep", "iron-shadow", "void", "void-2"],
}
RAMP_RGB = {k: np.array([rgb(n) for n in v]) for k, v in RAMPS.items()}
RAMP_L = {k: lum(v) for k, v in RAMP_RGB.items()}
MATS = list(RAMPS)
# połysk (najjaśniejsze punkty oryginału) – jeden token ponad rampą
GLOSS = {"iron": "bone-shade", "blood": "bone-shade", "wax": "bone-shade", "bone": "bone", "skin": "bone",
         "grace": "bone-shade", "dark": "void-2"}

# materiał główny symbolu (piksele neutralne) i czy chłodna szarość to żelazo
MAIN = {
    "blood": ("blood", False), "soul": ("grace", False), "skull": ("bone", False), "key": ("iron", True),
    "crown": ("blood", False), "hourglass": ("skin", False), "seal": ("wax", False), "survivor": ("skin", True),
    "big_blood": ("bone", True), "big_souls": ("iron", True), "big_sand": ("bone", True),
    "schematic": ("bone", True), "jackpot": ("bone", False), "scar": ("skin", False),
}
# symbole, w których zieleń łaski jest właściwa
GRACE_OK = {"soul", "survivor", "big_souls"}

_NOISE = None


def _noise():
    """Szum 256×256 lp: 60 % plamy 2×2 + 40 % drobny (jak ikony zakładek), deterministyczny."""
    global _NOISE
    if _NOISE is None:
        rng = np.random.default_rng(7)
        n = rng.uniform(-0.5, 0.5, (129, 129)).repeat(2, 0).repeat(2, 1)[:256, :256]
        _NOISE = 0.6 * n + 0.4 * rng.uniform(-0.5, 0.5, (256, 256))
    return _NOISE


def _grid(a):
    """(p, ox, oy): rozmiar bloku i faza siatki pikseli logicznych w sprite (px źródła)."""
    c = a[..., :3].astype(np.float32) * (a[..., 3:4].astype(np.float32) / 255.0)
    gx = np.abs(np.diff(c, axis=1)).sum((0, 2))
    gy = np.abs(np.diff(c, axis=0)).sum((1, 2))
    best = None
    for p in (3, 4):
        for prof, ax in ((gx, "x"), (gy, "y")):
            pass
        sx = np.array([gx[o::p].sum() for o in range(p)])
        sy = np.array([gy[o::p].sum() for o in range(p)])
        if sx.sum() <= 0 or sy.sum() <= 0:
            continue
        score = (sx.max() / sx.sum() + sy.max() / sy.sum()) * p   # p·(udział faz granicznych)
        if best is None or score > best[0]:
            best = (score, p, (int(np.argmax(sx)) + 1) % p, (int(np.argmax(sy)) + 1) % p)
    if best is None:
        return 3, 0, 0
    return best[1], best[2], best[3]


def _classify(col, main, cool_iron, grace_ok):
    r, g, b = col[..., 0] / 255.0, col[..., 1] / 255.0, col[..., 2] / 255.0
    mx = np.maximum(np.maximum(r, g), b)
    mn = np.minimum(np.minimum(r, g), b)
    sat = np.where(mx > 1e-3, (mx - mn) / np.maximum(mx, 1e-3), 0.0)
    L = lum(col) / 255.0
    d = np.maximum(mx - mn, 1e-4)
    hue = np.where(mx == r, ((g - b) / d) % 6.0, np.where(mx == g, (b - r) / d + 2.0, (r - g) / d + 4.0)) * 60.0
    mat = np.full(col.shape[:2], MATS.index(main), np.int32)
    red = ((hue <= 16) | (hue >= 330)) & (sat > 0.45) & (mx > 0.25)
    green = (hue > 75) & (hue < 170) & (sat > 0.16)
    cool = (b > r + 0.02) & (sat < 0.35)
    if cool_iron:
        mat[cool] = MATS.index("iron")
    if main != "wax":
        mat[red] = MATS.index("blood")
    if grace_ok:
        mat[green] = MATS.index("grace")
    else:
        mat[green] = MATS.index(main)
    if main in ("blood", "wax"):                     # perły, kość, refleksy na czerwonym symbolu
        mat[(sat < 0.3) & (L > 0.55)] = MATS.index("bone")
    dark = (L < 0.11)
    mat[dark] = MATS.index("dark")
    return mat, L


def restyle(spr, sym, light=True, grid=None):
    """Sprite symbolu RGBA uint8 (px źródła) → ten sam rozmiar, przemalowany. Puste/małe sprite'y bez zmian.
    grid: rozmiar piksela logicznego, gdy znany (1 = sprite już na siatce lp, generatory bonusu); None = wykryj.
    Klatki błysku (symbol prawie cały biały) zostają bez zmian – błysk uderzenia ma być błyskiem."""
    a = np.asarray(spr)
    if a.ndim != 3 or a.shape[2] != 4 or a.shape[0] < 6 or a.shape[1] < 6 or not (a[..., 3] > 0).any():
        return a
    a = a.astype(np.uint8)
    main, cool_iron = MAIN[sym]
    p, ox, oy = (grid, 0, 0) if grid else _grid(a)
    H, W = a.shape[:2]
    sol0 = a[..., 3] >= 200
    if sol0.any() and np.median(lum(a[sol0][:, :3].astype(np.float32))) > 0.78 * 255:
        return a
    # siatka lp: komórka (j, i) obejmuje px [oy + (j-1)·p, oy + j·p) – pierwsza niepełna komórka od -1
    x0 = ox - p if ox > 0 else 0
    y0 = oy - p if oy > 0 else 0
    lw = (W - x0 + p - 1) // p
    lh = (H - y0 + p - 1) // p
    cx = np.clip(x0 + np.arange(lw) * p + p // 2, 0, W - 1)
    cy = np.clip(y0 + np.arange(lh) * p + p // 2, 0, H - 1)
    lo = a[cy][:, cx].astype(np.float32)          # lh × lw × 4 (próbka ze środka bloku)
    al = lo[..., 3]
    solid = al >= 200
    shadow = (al > 0) & ~solid
    col = lo[..., :3]
    mat, L = _classify(col, main, cool_iron, sym in GRACE_OK)
    # walor ułamkowy w rampie materiału (interpolacja po luminancji tokenów)
    pos = np.zeros(L.shape, np.float32)
    for mi, m in enumerate(MATS):
        sel = solid & (mat == mi)
        if not sel.any():
            continue
        rl = RAMP_L[m] / 255.0
        # rozciągnięcie: oryginalny zakres materiału → zakres rampy (zachowuje strukturę walorów)
        lv = L[sel]
        if lv.size >= 40:
            lo_q, hi_q = np.percentile(lv, 3), np.percentile(lv, 97)
            t = np.clip((lv - lo_q) / max(hi_q - lo_q, 0.05), 0.0, 1.0)
            t = (0.3 + 0.62 * t if m == "grace" else 0.04 + 0.92 * t ** 1.08)
        else:                                               # mała grupa: walor wprost z luminancji
            t = np.clip((lv - rl[0]) / max(rl[-1] - rl[0], 0.05), 0.0, 1.0)
            if m == "grace":                                # drobna łaska (aureola, ogniki) ma czytać się zielenią
                t = np.maximum(t, 0.4)
        pos[sel] = t * (len(rl) - 1)
    # globalne światło z lewej-góry i dither zakotwiczony w środku sprite'a
    yy, xx = np.mgrid[0:lh, 0:lw].astype(np.float32)
    ccx, ccy = (W / 2.0 - x0) / p, (H / 2.0 - y0) / p
    if light:
        pos += 0.55 * (-(xx - ccx) / max(lw, 1) - (yy - ccy) / max(lh, 1))
    nz = _noise()
    nx = (np.round(xx - ccx).astype(int) + 128) % 256
    ny = (np.round(yy - ccy).astype(int) + 128) % 256
    pos += nz[ny, nx] * 0.75
    idx = np.floor(pos + 0.5).astype(np.int32)
    # połysk oryginału: najjaśniejsze punkty materiału (≤ 1,5 %) → token ponad rampą
    gloss = np.zeros(L.shape, bool)
    for mi, m in enumerate(MATS):
        sel = solid & (mat == mi)
        if m == "dark" or sel.sum() < 20:
            continue
        thr = max(np.percentile(L[sel], 98.5), 0.55)
        gloss |= sel & (L >= thr) & (L > np.percentile(L[sel], 90) + 0.08)
    # kontur wewnętrzny od strony cienia (prawo, dół): sąsiad z innego materiału (nie czerń) → stopień ciemniej
    for dx, dy in ((1, 0), (0, 1)):
        nb_mat = np.full_like(mat, -1)
        nb_ok = np.zeros_like(solid)
        nb_mat[:lh - dy, :lw - dx] = mat[dy:, dx:]
        nb_ok[:lh - dy, :lw - dx] = solid[dy:, dx:]
        edge = solid & nb_ok & (nb_mat != mat) & (nb_mat != MATS.index("dark")) & (mat != MATS.index("dark"))
        idx[edge] -= 1
    out = np.zeros((lh, lw, 4), np.uint8)
    for mi, m in enumerate(MATS):
        sel = solid & (mat == mi)
        if not sel.any():
            continue
        if m == "dark":   # kontury, oczodoły: najbliższa czerń rampy (bez szumu)
            k = np.argmin(np.abs(RAMP_L[m][None, :] / 255.0 - L[sel][:, None]), 1)
        else:
            k = np.clip(idx[sel], 0, len(RAMPS[m]) - 1)
        out[sel, :3] = RAMP_RGB[m][k].astype(np.uint8)
        out[sel, 3] = 255
        g = sel & gloss
        out[g, :3] = rgb(GLOSS[m]).astype(np.uint8)
    out[shadow] = lo[shadow].astype(np.uint8)
    # obrys 1 lp `void` w 8-sąsiedztwie
    sp = np.pad(solid, 1)
    ring = np.zeros_like(solid)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            ring |= sp[1 + dy:1 + dy + lh, 1 + dx:1 + dx + lw]
    ring &= ~solid
    out[ring, :3] = rgb("void").astype(np.uint8)
    out[ring, 3] = 255
    # powrót do px źródła
    up = out.repeat(p, 0).repeat(p, 1)
    res = up[-y0:-y0 + H, -x0:-x0 + W] if (x0 or y0) else up[:H, :W]
    if res.shape[:2] != (H, W):
        r2 = np.zeros((H, W, 4), np.uint8)
        r2[:res.shape[0], :res.shape[1]] = res
        res = r2
    return res


def wrap(fn, sym, grid=1):
    """Funkcja rysująca sprite symbolu → ta sama funkcja z przemalowaniem (cache po treści sprite'a)."""
    cache = {}

    def w(*a, **k):
        spr = np.asarray(fn(*a, **k))
        key = (spr.shape, hash(spr.tobytes()))
        if key not in cache:
            cache[key] = restyle(spr, sym, grid=grid)
        return cache[key]
    w.__wrapped__ = fn
    return w
