#!/usr/bin/env python3
"""python3 stany.py <kopie przed> → trap_states_<rodzina>_<id>_{damaged,broken}.png na bazie trap_v3_<id>.png

Komórki, których uszkodzenie nie ruszyło (stan == trap_<id>), to kopia piksel w piksel z trap_v3_<id>.
Reszta (przekrzywione bryły, gruz, dym, pęknięcia) dostaje barwę z tablicy barwa v1 → barwa v3 tej samej pułapki."""
import sys
sys.dont_write_bytecode = True
from collections import defaultdict
import numpy as np
from scipy import ndimage as ndi
from wspolne import C, ROOT, SRC, Path, gold, hsv, load, old_blue, save, steel

HERE = Path(__file__).resolve().parent
BEF = Path(sys.argv[1])
FAM = {"ecto": ["ecto_still", "mist_compressor", "resonance_cage", "soul_separator"],
       "mech": ["exorcism_bell", "horn_crusher", "relic_mill", "salt_pump"],
       "seal": ["cleansing_furnace", "curse_splitter", "seal_generator", "sin_archive"],
       "tesla": ["fear_condenser", "penance_clock", "sacred_light", "sigil_projector"]}
SEAL_SP = {"seal_generator": (98, 41, 9, 3), "cleansing_furnace": (106, 57, 8, 2, 5), "curse_splitter": (72, 42, 9, 4, 6), "sin_archive": (88, 76, 9, 5, 6)}
# rodzina Tesla: gdzie wolno zostać błękitowi, gdy część się przesunęła (komórki x0, y0, x1, y1); poza tym tylko przy błękicie z v3
BLUE = {("fear_condenser", "broken"): [(48, 50, 87, 97), (30, 88, 110, 97)], ("sacred_light", "broken"): [(50, 60, 90, 102)], ("penance_clock", "broken"): []}


def spark_cells(i, fam):
    """Komórki iskier policzone tymi samymi funkcjami (stałe ziarno), które je narysowały."""
    import ast
    src = (HERE.parent / f"trap_states_{fam}/pack.py").read_text(); fn = {"mech": "spark", "seal": "sparks"}[fam]
    d = next(ast.get_source_segment(src, n) for n in ast.parse(src).body if isinstance(n, ast.FunctionDef) and n.name == fn)
    ns = {"np": np, "N": 120, "C": (lambda k: C[k]) if fam == "mech" else C}; exec(d, ns); im = np.zeros((120, 120, 4))
    if fam == "mech":
        exec((HERE.parent / "trap_states_mech/marks.py").read_text(), ns)
        for p in ns["SPARK"].get((i, "damaged"), []): ns[fn](im, *p)
    else: ns[fn](im, *SEAL_SP[i])
    return im[..., 3] > 0


def blue(a):
    h, s, v = hsv(a); return (h > 190) & (h < 250) & (s > .28) & (v > 50)


HOT = C["alarm"]                                                # żar iskry zamiast złota
ECTO_HOT = C["alarm"] * .4 + C["gold"] * .6                                      # dawna barwa iskier w trap_states_ecto/fx.py
GREY = np.array([C["void-deep"], C["void"], C["wall-seam"], C["panel"], C["ash-light"], steel(.22), steel(.45), steel(.72), steel(1)])
GL = GREY @ (.3, .59, .11)


def grey(c, gain=1.12):
    l = (c[..., :3] @ (.3, .59, .11)) * gain
    return np.stack([np.interp(l, GL, GREY[:, i]) for i in range(3)], -1)


def tail(a):
    """Złoto → szarość metalu o tej samej jasności, stary błękit → volt."""
    g, b = gold(a), old_blue(a)
    a[g, :3] = grey(a[g])
    if b.any():
        l = a[b, :3] @ (.3, .59, .11)
        k = np.array([C["void"], C["volt-dark"], C["volt"], C["bone"]]); kl = [27, 77, 155, 220]
        a[b, :3] = np.stack([np.interp(l, kl, k[:, i]) for i in range(3)], -1)
    return a


def table(i):
    v, w = (load(SRC / f"{p}_{i}.png")[::2, ::2] for p in ("trap", "trap_v3"))
    m = v[..., 3] > 0; d = defaultdict(list)
    for o, n in zip(v[m][:, :3], w[m][:, :3]): d[tuple(o)].append(n)
    k = np.array(list(d)); return k, np.array([np.median(x, 0) for x in d.values()]), np.array([len(x) for x in d.values()])


if __name__ == "__main__":
    for fam, ids in FAM.items():
        for i in ids:
            v1, v3 = (load(SRC / f"{p}_{i}.png")[::2, ::2] for p in ("trap", "trap_v3"))
            K, V, W = table(i)
            for st in ("damaged", "broken"):
                n = f"trap_states_{fam}_{i}_{st}.png"
                a = load(BEF / n)[::2, ::2]; same = (a == v1).all(-1); o = a.copy()
                yy, xx = np.mgrid[0:120, 0:120]; far = ndi.distance_transform_edt(v3[..., 3] == 0)
                ok = np.ones((120, 120), bool)
                if fam == "tesla":
                    box = BLUE.get((i, st))
                    ok = ndi.distance_transform_edt(~blue(v3)) <= 3 if box is None else np.any([np.zeros_like(ok)] + [(xx >= p) & (yy >= q) & (xx <= r) & (yy <= t) for p, q, r, t in box], 0)
                VB = blue(V)
                for allow in (True, False):
                    k, vv, ww = (K, V, W) if allow else (K[~VB], V[~VB], W[~VB])
                    z = (a[..., 3] > 0) & ~same & (ok == allow)
                    for c in np.unique(a[z][:, :3], axis=0):
                        d = np.abs(k - c).sum(1); q = np.argsort(d)[:6]; q = q[d[q] <= d[q[0]] + 6]
                        if d[q[0]] > 24: continue                                   # barwa spoza maszyny (dym, iskra) zostaje
                        w = ww[q] / (1 + d[q])
                        o[(a[..., :3] == c).all(-1) & z, :3] = (vv[q] * w[:, None]).sum(0) / w.sum() if d[q[0]] else vv[q[0]]
                if st == "damaged":                                                 # dym poza sylwetką jaśniejszy – znak uszkodzenia w 120 px
                    dym = (far > 0) & (hsv(a)[1] < .3) & (hsv(a)[2] > 45)
                    o[dym, :3] *= (1 + .5 * np.clip((far - 1) / 4, 0, 1))[dym][:, None]
                o[same] = v3[same]
                sp = np.abs(a[..., :3] - ECTO_HOT).max(-1) < 1.5
                if st == "damaged" and fam in ("mech", "seal"):
                    sp |= spark_cells(i, fam) & (np.abs(a[..., :3] - C["gold"]).max(-1) < 1)
                o[sp & (a[..., 3] > 0), :3] = HOT
                o = tail(o)
                o[..., 3] = a[..., 3]
                save(np.kron(o, np.ones((2, 2, 1))), SRC / n)
                print(n, "kopia v3 %.0f%%" % (100 * same[a[..., 3] > 0].mean()))
