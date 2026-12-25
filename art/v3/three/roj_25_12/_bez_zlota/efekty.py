#!/usr/bin/env python3
"""python3 efekty.py <kopie przed> → fx_slow_mark, fx_cage_hold_*, fx_sigil_shield_immune, fx_hits_mech_*, trap_sheets_stage_tesla, trap_sheets_tesla"""
import sys
sys.dont_write_bytecode = True
import numpy as np
from scipy import ndimage as ndi
from wspolne import C, SRC, Path, gold, hsv, load, old_blue, save, steel

BEF = Path(sys.argv[1])
is_ = lambda a, c: (np.abs(a[..., :3] - c).max(-1) < 1.5) & (a[..., 3] > 0)
HOT = C["alarm"]


def ramp(a, m, keys, cols):
    l = a[m][:, :3] @ (.3, .59, .11); cols = np.array(cols)
    a[m, :3] = np.stack([np.interp(l, keys, cols[:, i]) for i in range(3)], -1)


def slow(a):                                                              # zegarek: koperta srebrna, jaśniejszy blik
    o = a.copy(); o[is_(a, C["gold"]), :3] = steel(.8); o[is_(a, C["gold-dark"]), :3] = steel(.32); return o


def cage(a):                                                              # nity obręczy – jasny blik na żelazie
    ramp(a, gold(a), [20, 60, 100, 165], [C["void"], C["ash-light"], steel(.32), steel(.75)]); return a


def shield(a):                                                            # tarcza odporności: prąd z rdzeniem bone
    m = (a[..., 3] > 0) & (hsv(a)[1] > .2)
    mid = C["volt-dark"] * .35 + C["volt"] * .65
    ramp(a, m, [25, 67, 96, 131, 165, 197, 222], [C["void"], C["volt-dark"] * .7 + C["void"] * .3, C["volt-dark"], mid, C["volt"], (C["volt"] + C["bone"]) / 2, C["bone"]])
    return a


def mech(name):
    def f(a):
        o, g, d = a.copy(), is_(a, C["gold"]), is_(a, C["gold-dark"])
        w = 160; x = np.arange(a.shape[1]) % w
        if name == "crush":                                               # trzpienie szczęk = stal, promienie zderzenia = żar
            f = np.arange(a.shape[1]) // w; hot = np.zeros(g.shape, bool)
            for k in range(1, a.shape[1] // w):                          # promienie = największa plama złota po odcięciu trzpieni
                m = (g | d) & (f == k)[None] & ~((x < 40) | (x > 118))[None]; lab, n = ndi.label(m, np.ones((3, 3)))
                if n: hot |= lab == 1 + np.argmax(ndi.sum(m, lab, range(1, n + 1)))
            o[g, :3] = steel(.5); o[d, :3] = steel(.12); o[hot, :3] = HOT
        elif name == "grind":
            o[g, :3] = HOT; o[d, :3] = C["blood"]
        else:                                                             # gwiazdki ogłuszenia: srebro
            o[g, :3] = steel(.8); o[d, :3] = steel(.32)
        return o
    return f


def tesla(a, metal=True):                                                             # mosiężne okucia i kable → szarość, błękit → volt
    g, b = gold(a, .12, 14), old_blue(a)
    l = (a[g][:, :3] @ (.3, .59, .11))[:, None]
    if metal: a[g, :3] = l * np.array([.98, .97, 1.13])
    ex = b & (hsv(a)[2] > 60)
    ramp(a, ex, [27, 77, 155, 220], [C["void"], C["volt-dark"], C["volt"], C["bone"]])
    return a


JOB = {"fx_slow_mark": slow, "fx_cage_hold_front": cage, "fx_cage_hold_back": cage, "fx_sigil_shield_immune": shield,
       "fx_hits_mech_crush": mech("crush"), "fx_hits_mech_grind": mech("grind"), "fx_hits_mech_stun": mech("stun"),
       "trap_sheets_stage_tesla": tesla, "trap_sheets_tesla": lambda a: tesla(a, False)}
if __name__ == "__main__":
    for n, f in JOB.items():
        a = load(BEF / f"{n}.png"); o = f(a.copy()); o[..., 3] = a[..., 3]; save(o, SRC / f"{n}.png")
        print(n, "zmienione piksele", int((np.rint(o) != a).any(-1).sum()))
