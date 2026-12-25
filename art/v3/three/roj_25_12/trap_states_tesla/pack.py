#!/usr/bin/env python3
"""python3 pack.py <surowe> <katalog podglądu> → assets/sprites/v3/roj/trap_states_tesla_<id>_{damaged,broken}.png

Malowanie bierze z ../trap_<id>/pack.py (tylko odczyt, podmiany w pamięci: siła żaru). Wynik = dzisiejszy sprite,
w który wchodzą WYŁĄCZNIE komórki: z inną częścią niż w spoczynku (+1 na kontur), ze zmienionym żarem oraz pęknięcia,
iskry i dym. Reszta jest kopią piksel w piksel.
"""
import sys
import types
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[4]
OUT = ROOT / "assets/sprites/v3/roj"
N = 120
IDS = ("fear_condenser", "sacred_light", "sigil_projector", "penance_clock")
yy, xx = np.mgrid[0:N, 0:N]

PATCH = {
    "fear_condenser": [
        ("(.62 if work else .05)", "HX['e']"),
        ("    c[em] = np.array(ramp)[lvl[em]]\n", "    c[em] = np.array(ramp)[lvl[em]]\n    if HX['off']:\n        c[em] = np.array([T['void-deep'], T['void'], T['void-2'], T['panel'], T['wall-seam'], T['ash-light']])[np.digitize(mid + fine, [-.3, -.1, .15, .3, .5])[em]]\n"),
        ("    k = 1.35 if work else 1\n", "    k = HX['g']\n"),
        ("hgt = int(hgt * (1.5 if work else 1))", "hgt = int(hgt * HX['f'])"),
        ("h = lum[\"hot\"] * (1.55 if work else 1.0)", "h = lum['hot'] * HX['r']"),
        ("base = yy[cr].max()", "base = 82"),
        ("depth = (base - yy)", "depth = np.where(yy > base, 99, base - yy)"),
        ("top = 24 if work else 12", "top = HX['c']"),
        ("ey = yy[em & (yy < 95)].min()", "ey = 89 if HX['off'] else yy[em & (yy < 95)].min()"),
        ("cy, cx = yy[top].mean(), xx[top].mean()", "cy, cx = (yy[top].mean(), xx[top].mean()) if top.any() else (60, 60)"),
    ],
    "sacred_light": [
        ("* (1.0 if work else .45)", "* HX['w']"),
        ("(0 if work else np.clip(1 - dc / 15, 0, 1) * .32)", "np.clip(1 - dc / 15, 0, 1) * .32 * HX['w'] / .45"),
        ("1.0 if work else .72)", "HX['core'])"),
        ("img[m == 10] = C[\"blood\"]", "img[m == 10] = C[HX['red'][0]]"),
        ("] = C[\"alarm\"]", "] = C[HX['red'][1]]"),
        ("[..., None] * .5 * np.isin(m, [1, 2])", "[..., None] * HX['n'] * np.isin(m, [1, 2])"),
    ],
    "sigil_projector": [
        ("(9, \"scab-dark\"), (1.1", "(999, HX['base']), (1.1"),
        (".12 if work else 0)", "HX['l'])"), (".1 if work else -.1)", "HX['em'])"),
        ("24, .75 if work else .6)", "24, HX['gl'])"), ("\"alarm\", 11, .5)", "\"alarm\", 11, HX['ge'])"),
        ("C[\"grace\"] * .82", "HX['s'](C)"),
        ("FLAT = {", "RAMP['lens2'] = ['void-2', 'panel', 'ash-light', 'flesh-dark', 'flesh-dark', 'flesh', 'bone-shade']\nFLAT = {"),
        ("px, py = D[\"lens\"]", "px, py = D[\"lens\"] if HX['gl'] == .6 and HX['l'] == 0 else (xx[le].mean(), yy[le].mean())"),
    ],
    "penance_clock": [
        ("glow * 1.15", "glow * HX['g']"),
        ("[(f * 5).astype(int)", "[(f * 5).astype(int)"),
        ("(f * 5).astype(int), 0, 4)", "(f * 5 - HX['f']).astype(int), 0, 4)"),
        ("7: [C[\"scab\"], C[\"blood\"], C[\"alarm\"], C[\"alarm\"]]", "7: HX['j'](C)"),
    ],
}
PATCH["penance_clock"].pop(1)
HOT = {   # base, damaged, broken
    "fear_condenser": [dict(e=.05, g=1, f=1, r=1, c=12, off=False), dict(e=-.72, g=.7, f=.5, r=1, c=8, off=False), dict(e=-9, g=1e-6, f=0, r=0, c=-99, off=True)],
    "sacred_light": [dict(w=.45, core=.72, red=("blood", "alarm"), n=.5), dict(w=.45, core=.45, red=("scab", "blood"), n=.5), dict(w=0, core=.12, red=("scab-deep", "scab-dark"), n=0)],
    "sigil_projector": [dict(base="scab-dark", l=0, em=-.1, gl=.6, ge=.5, s=lambda C: C["grace"] * .82), dict(base="scab-dark", l=-.42, em=-.5, gl=.6, ge=.5, s=lambda C: C["grace-dark"] * .85),
                        dict(base="void", l=-99, em=-99, gl=0, ge=0, s=lambda C: C["panel"])],
    "penance_clock": [dict(g=1.15, f=0, j=lambda C: [C["scab"], C["blood"], C["alarm"], C["alarm"]]), dict(g=1.15, f=1.3, j=lambda C: [C["scab"], C["blood"], C["alarm"], C["alarm"]]),
                      dict(g=0, f=9, j=lambda C: [C["scab-dark"], C["scab"], C["scab"], C["blood"]])],
}


def module(tid, hot):
    f = HERE.parent / f"trap_{tid}/pack.py"
    s = f.read_text()
    for a, b in PATCH[tid]:
        assert s.count(a) >= 1, (tid, a)
        s = s.replace(a, b)
    m = types.ModuleType(tid)
    m.__file__, m.HX = str(f), hot
    exec(compile(s, str(f), "exec"), m.__dict__)
    return m


def paint(tid, raw, hot):
    """→ (RGBA 120×120, część, materiał)"""
    m = module(tid, hot)
    if tid == "fear_condenser":
        c = m.cells(raw)
        im, part, mat = m.draw(*c, False), c[0], c[1]
    elif tid == "sacred_light":
        mat, part, _, _ = m.cells(raw)
        im = m.paint(raw, False)
    elif tid == "sigil_projector":
        import json
        part = m.read(raw)[0]
        mat = np.array(json.loads((raw / "data.json").read_text())["mats"])[part]
        im = Image.fromarray(m.draw(raw, False))
    else:
        mat, part = (a.astype(int) for a in m.cells(raw, "idle")[:2])
        im = m.paint(raw, "idle")
    a = np.asarray(im)
    return (a[::2, ::2] if a.shape[0] == 240 else a).copy(), part, mat


C = {k: np.array(v) for k, v in module("sacred_light", HOT["sacred_light"][0]).C.items()}


def grow(m):
    o = m.copy()
    o[1:] |= m[:-1]; o[:-1] |= m[1:]; o[:, 1:] |= m[:, :-1]; o[:, :-1] |= m[:, 1:]
    return o


def line(pts):
    m = np.zeros((N, N), bool)
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        for t in np.linspace(0, 1, 40):
            x, y = round(x0 + (x1 - x0) * t), round(y0 + (y1 - y0) * t)
            if 0 <= x < N and 0 <= y < N:
                m[y, x] = True
    return m


class Canvas:
    def __init__(self, a):
        self.a = a.astype(float)

    def cell(self, m, tone, al=255):
        self.a[m] = (*C[tone], al)

    def crack(self, *pts, on=None, light="flesh", dark="void-deep"):
        """Pęknięcie: ciemna kreska, jasna krawędź od prawej-dołu."""
        body = (self.a[..., 3] > 200) if on is None else on
        k = line(pts) & body
        e = np.zeros_like(k)
        e[:, 1:] = k[:, :-1]
        e &= body & ~k
        if light:
            self.a[e, :3] = self.a[e, :3] * .45 + C[light] * .55
        self.a[k, :3] = C[dark]

    def spark(self, *pts, dots=()):
        """Zwarcie: rdzeń `bone`, prąd `volt`, rant `volt-dark`."""
        k = line(pts)
        h = grow(k)
        self.cell(grow(h) & ~h & (self.a[..., 3] < 5) & ((xx + yy) % 2 == 0), "volt-dark", 150)
        self.cell(h & ~k, "volt-dark"); self.cell(k, "volt")
        for x, y in pts[::2]:
            self.cell((xx == round(x)) & (yy == round(y)), "bone")
        for x, y in dots:
            self.cell((xx == x) & (yy == y), "volt")

    def smoke(self, *puffs, seed=3, tone=("panel", "ash-light", "flesh-dark")):
        """Smuga (x, y, r) od źródła w górę: jeden ciągły kłąb z poszarpanym brzegiem, u góry rozrzedza się szachownicą."""
        g = np.random.default_rng(seed)
        rag = g.random((N // 2, N // 2)).repeat(2, 0).repeat(2, 1)
        q = np.array(puffs, float)
        f = np.zeros((N, N))
        for a, b in zip(q, q[1:]):
            for t in np.linspace(0, 1, 5, endpoint=False):
                x, y, r = a * (1 - t) + b * t
                x += np.sin(y * .55) * r * .3
                f = np.maximum(f, 1 - np.hypot((xx - x) / r, (yy - y) / (r * .8)))
        f = f + (rag - .5) * .42 * (f > 0)
        h = (yy - q[-1, 1]) / max(1., q[0, 1] - q[-1, 1])            # 1 = źródło, 0 = góra smugi
        m = (f > .12) & ((h > .3) | ((xx // 1 + yy) % 2 == 0) | (f > .5))
        up = np.zeros_like(f)
        up[1:, 1:] = f[:-1, :-1]
        t = np.where(up < .14, 2, np.where(f > .45, 1, 0))            # jaśniejszy brzeg od światła
        for i, name in enumerate(tone):
            k = m & (t == i)
            al = np.where(h[k] > .3, .82, .55)[:, None]
            a0 = self.a[k, 3:4] / 255
            na = al + a0 * (1 - al)
            self.a[k, :3] = (C[name] * al + self.a[k, :3] * a0 * (1 - al)) / na
            self.a[k, 3:4] = na * 255


from effects import EFFECTS  # noqa: E402


def build(raw, tid):
    base = np.asarray(Image.open(OUT / f"trap_{tid}.png").convert("RGBA"))[::2, ::2]
    b0, p0, _ = paint(tid, raw / f"{tid}_base", HOT[tid][0])
    print(tid, "render spoczynku != sprite:", int((np.abs(b0.astype(int) - base).max(-1) > 0).sum()), "komórek")
    res = [base]
    for i, st in ((1, "damaged"), (2, "broken")):
        dim, _, _ = paint(tid, raw / f"{tid}_base", HOT[tid][i])
        light = (dim != b0).any(-1)
        new, p, mat = paint(tid, raw / f"{tid}_{st}", HOT[tid][i])
        moved = grow(p != p0)
        diag = p != p0                                          # narożniki starego konturu (kondensator ma obrys po skosie)
        for dx in (-1, 1):
            for dy in (-1, 1):
                diag = diag | np.roll(p != p0, (dy, dx), (0, 1))
        moved |= diag & (p0 == 0)
        take = moved | light
        cv = Canvas(np.where(take[..., None], new, base))
        before = cv.a.copy()
        EFFECTS[tid][st](cv, p, mat)
        fx = (cv.a != before).any(-1)
        a = cv.a.round().clip(0, 255).astype(np.uint8)
        a[a[..., 3] == 0] = 0
        out = np.where((take | fx)[..., None], a, base)
        solid = out[..., 3] > 0
        same = (out == base).all(-1) & (base[..., 3] > 0)
        assert (out[~(take | fx)] == base[~(take | fx)]).all()
        ys, xs = np.where(solid)
        print(f"  {st}: części ruszone {int(moved.sum())}, światło {int((light & ~moved).sum())}, efekty {int((fx & ~take).sum())}; bez zmian "
              f"{same.sum() / (base[..., 3] > 0).sum():.0%} bryły; x {xs.min()}-{xs.max()} y {ys.min()}-{ys.max()} (spoczynek y do {np.where(base[..., 3] > 0)[0].max()})")
        Image.fromarray(out).resize((240, 240), Image.NEAREST).save(OUT / f"trap_states_tesla_{tid}_{st}.png", optimize=True)
        res.append(out)
    return res


def preview(rows, dst):
    shot = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/walka_v3/maszyny_zycie.png").convert("RGBA")
    fl = shot.crop((440, 590, 680, 830))
    sheet = Image.new("RGBA", (4 * 740, 240 + 20 + 120 + 10), "#1b1a1d")
    big = Image.new("RGBA", (3 * 480, 4 * 480), "#1b1a1d")
    for r, res in enumerate(rows):
        for c, a in enumerate(res):
            im = Image.fromarray(a).resize((240, 240), Image.NEAREST)
            t = fl.copy(); t.alpha_composite(im)
            sheet.paste(t, (r * 740 + c * 240, 0))
            t = fl.resize((120, 120), Image.LANCZOS); t.alpha_composite(im.resize((120, 120), Image.LANCZOS))
            sheet.paste(t, (r * 740 + c * 240 + 60, 260))
            big.alpha_composite(im.resize((480, 480), Image.NEAREST), (c * 480, r * 480))
    # 2 × 2 zestawy, żeby podgląd dało się oglądać w skali 1:1
    o = Image.new("RGB", (1480, 800), "#1b1a1d")
    for r in range(4):
        o.paste(sheet.crop((r * 740, 0, r * 740 + 720, 390)).convert("RGB"), ((r % 2) * 750, (r // 2) * 405))
    o.save(dst / "podglad.png")
    big.convert("RGB").save(dst / "zblizenie.png")


if __name__ == "__main__":
    raw, dst = Path(sys.argv[1]), Path(sys.argv[2])
    preview([build(raw, t) for t in IDS], dst)
