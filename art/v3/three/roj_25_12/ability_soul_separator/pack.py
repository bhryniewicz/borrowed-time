#!/usr/bin/env python3
"""Rendery -> taśmy ability_soul_separator_{rip,soul,splash}.png + podgląd. python3 pack.py <surowe> <katalog wyjściowy> <katalog podglądu>"""
import json, sys
from pathlib import Path
import numpy as np
from PIL import Image
REPO = Path(__file__).resolve().parents[5]
TOK = {t["name"]: np.array([int(t["value"][i:i + 2], 16) for i in (1, 3, 5)], float)
       for t in json.load(open(REPO / "assets/palette/tokens.json"))["color"]["tokens"] if t["value"][0] == "#"}
S, PX = 6, 2
SOUL, SMOKE, THREAD, EYE, CORE, TEAR = range(1, 7)
# w, h, kotwica (komórki), klatki, kl./s, hit_frame, pętla
TAPES = {"rip": (80, 64, 26, 40, 10, 14, 3, False), "soul": (52, 32, 36, 16, 6, 12, 0, True), "splash": (64, 64, 32, 34, 8, 14, 1, False)}
T = lambda *n: np.array([TOK[k] if isinstance(k, str) else TOK[k[0]] * (1 - k[2]) + TOK[k[1]] * k[2] for k in n])
RAMP = {
    SOUL: T(("void", "grace-dark", .45), ("void", "grace-dark", .8), "grace-dark", ("grace-dark", "grace", .55), "grace", "grace", ("grace", "bone", .3), ("grace", "bone", .65)),
    SMOKE: T(("void", "grace-dark", .45), ("void", "grace-dark", .8), "grace-dark", ("grace-dark", "grace", .5), "grace", ("grace", "bone", .25)),
    THREAD: T("grace", ("grace", "bone", .5)), EYE: T("void-deep"), TEAR: T("grace-dark", "grace", "grace"), CORE: T(("grace", "bone", .6), ("grace", "bone", .85), "bone"),
}
LIGHT = np.array([-.5, .68, .54]); LIGHT /= np.linalg.norm(LIGHT)


def frame(raw, name, w, h):
    g = lambda k: np.asarray(Image.open(Path(raw) / f"{name}_{k}.png").convert("RGBA")).astype(float).reshape(h, S, w, S, 4).swapaxes(1, 2).reshape(h, w, S * S, 4)
    ids, nor = g("id"), g("nor")
    pid = np.where(ids[..., 3] > 0, np.rint(ids[..., 0] / 255 * 16), 0).astype(int)
    cnt = np.stack([(pid == i).sum(-1) for i in range(7)], -1).astype(float)
    cnt[..., THREAD] *= 3; cnt[..., EYE] *= 1.3; cnt[..., TEAR] *= 1.6
    P = cnt.argmax(-1); m = pid == P[..., None]; n = np.maximum(m.sum(-1), 1)
    N = (((nor[..., :3] / 127.5 - 1) * m[..., None]).sum(2) / n[..., None])
    glow = (ids[..., 1] / 255 * m).sum(-1) / n
    v = np.clip(.5 + .5 * (N @ LIGHT), 0, 1) ** 1.25 + (glow - .5) * .7
    out = np.zeros((h, w, 4))
    for i, ramp in RAMP.items():
        k = P == i
        out[k, :3] = ramp[np.clip((v * len(ramp)).astype(int), 0, len(ramp) - 1)][k]
    P[[0, -1]] = 0; P[:, [0, -1]] = 0
    body = P > 0; out[body, 3] = 255
    # kontur 1 komórka: ciemna zieleń, żeby zjawa nie zlewała się ani ze stworem, ani z posadzką; nić i iskry bez konturu
    near = np.zeros_like(body); thick = body & ~np.isin(P, (THREAD, CORE))
    for d in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        near |= np.roll(thick, d, (0, 1))
    out[near & ~body] = (*(TOK["void-deep"] * .75 + TOK["grace-dark"] * .25), 255)
    return Image.fromarray(np.rint(out).clip(0, 255).astype(np.uint8), "RGBA").resize((w * PX, h * PX), 0)


SHOT = "/tmp/claude-0/s/944135267093/scratchpad/poprawki/pulapki_v2/01_plansza_spoczynek.png"


def previews(tp, dst):
    fl = Image.open(SHOT).convert("RGB")
    roj = REPO / "assets/sprites/v3/roj"
    brute, imp = (Image.open(roj / f"mob_{n}_idle.png").convert("RGBA").crop((0, 0, 160, 160)) for n in ("brute", "imp"))
    trap = Image.open(roj / "trap_v3_soul_separator_work.png").convert("RGBA")
    # inscenizacja 1:1: dwa stwory co 140 px, pułapka pod spodem; lot jak w ctx.fly
    seq = [("rip", k) for k in range(10)] + [("fly", k) for k in range(4)] + [("splash", k) for k in range(8)] + [(None, 0)] * 4
    A, B = (90, 130), (230, 130)        # klatka piersiowa stwora 1 i 2
    shots = []
    for i, (t, k) in enumerate(seq):
        im = fl.crop((560, 560, 900, 900)).copy()
        im.paste(fl.crop((560, 960, 900, 1080)).resize((340, 340), 0), (0, 0))
        for mob, (x, y) in ((brute, A), (imp, B)):
            im.paste(mob, (x - 80, y - 95), mob)
        tr = trap.crop((240 * (i % 8), 0, 240 * (i % 8) + 240, 240)).resize((120, 120), Image.LANCZOS); im.paste(tr, (100, 215), tr)
        if t == "rip":
            f, a = tp["rip"][k], (A[0] - 52, A[1] - 80)
        elif t == "fly":
            u = (k + 1) / 5; x0, y0 = A[0] + 70, A[1] - 36
            f, a = tp["soul"][k], (int(x0 + (B[0] - 8 - x0) * u) - 72, int(y0 + (B[1] - y0) * u) - 32)
        elif t == "splash":
            f, a = tp["splash"][k], (B[0] - 64, B[1] - 68)
        else:
            f = None
        if f:
            im.paste(f, a, f)
        shots.append(im)
    big = [s.resize((680, 680), 0) for s in shots]
    big[0].save(dst / "podglad.gif", save_all=True, append_images=big[1:], duration=71, loop=0)
    W = 340
    o = Image.new("RGB", (W * 6, W * 4 + 3 * 400), (27, 26, 29))
    for i, s in enumerate(shots[:24]):
        o.paste(s, (i % 6 * W, i // 6 * W))
    y = W * 4
    for i in (3, 6, 15):                # x3
        o.paste(shots[i].crop((20, 20, 340, 153)).resize((960, 399), 0), (0, y)); y += 400
    y = W * 4
    for t in TAPES:
        x = 980
        for f in tp[t][:: 2 if t != "soul" else 1]:
            if x + f.width * 1 > W * 6: break
            o.paste(f, (x, y), f); x += f.width + 4
        y += 140
    o.save(dst / "podglad.png")


if __name__ == "__main__":
    raw, out, dst = sys.argv[1], Path(sys.argv[2]), Path(sys.argv[3])
    tp, frag = {}, {}
    for t, (w, h, ax, ay, n, fps, hit, loop) in TAPES.items():
        tp[t] = [frame(raw, f"{t}{k}", w, h) for k in range(n)]
        sh = Image.new("RGBA", (w * PX * n, h * PX))
        for k, f in enumerate(tp[t]):
            sh.paste(f, (k * w * PX, 0))
        sh.save(out / f"ability_soul_separator_{t}.png", optimize=True)
        a = np.asarray(sh).astype(int); c = a[a[..., 3] > 0][:, :3]; r, g, b = c.T
        edge = [bool(np.asarray(f)[[2, -3], :, 3].any() or np.asarray(f)[:, [2, -3], 3].any()) for f in tp[t]]
        print(t, sh.size, "złoto:", int(((r > b + 35) & (g > b + 15)).sum()), "kolory:", len(np.unique(c, axis=0)), "półprzezroczyste:", int(((a[..., 3] > 0) & (a[..., 3] < 255)).sum()), "ucięte klatki:", [i for i, e in enumerate(edge) if e])
        frag[t] = {"texture": f"res://assets/sprites/v3/roj/ability_soul_separator_{t}.png", "frame_w": w * PX, "frame_h": h * PX, "frames": n, "fps": fps,
                   "anchor": [ax * PX, ay * PX], "hit_frame": hit, "still": 5 if t == "rip" else hit + (1 if t == "splash" else 0), "scale": 1, "layer": "over", "loop": loop, "filter": "nearest"}
    json.dump({"_note": "Efekt umiejętności ROZDARCIE (soul_separator) · ROBOCZE", "tapes": frag,
               "params": {"handoff": [70, -36], "fly_s": 0.22}}, open(dst / "fx_fragment.json", "w"), ensure_ascii=False, indent=2)
    previews(tp, dst)
