#!/usr/bin/env python3
"""Rendery klatek -> taśmy idle (6) i work (8), klatka 240x240. python3 pack.py <surowe> <katalog wyjściowy> <katalog podglądu>"""
import json, sys
from pathlib import Path
import numpy as np
from PIL import Image
HERE = Path(__file__).resolve().parent
REPO = HERE.parents[4]
TOK = {t["name"]: np.array([int(t["value"][i:i + 2], 16) for i in (1, 3, 5)], float)
       for t in json.load(open(REPO / "assets/palette/tokens.json"))["color"]["tokens"] if t["value"][0] == "#"}
N, S, PX = 120, 8, 2
STONE, IRON, RUNE, BRASS, EMBER, DARK, FLAME, SOUL, EYE, RUNEBIG, TRIM, BACK = range(1, 13)
T = lambda *n: np.array([TOK[k] if isinstance(k, str) else TOK[k[0]] * (1 - k[2]) + TOK[k[1]] * k[2] for k in n])
RAMP = {
    STONE: T("iron-shadow", "void", "void-2", "wall-seam", "panel", ("panel", "ash-light", .55), "ash-light", ("ash-light", "flesh", .25)),
    TRIM: T("void", "void-2", "wall-seam", "panel", ("panel", "ash-light", .5), "ash-light", ("ash-light", "flesh", .3), ("ash-light", "flesh", .6)),
    IRON: T("void-deep", "iron-shadow", "void", "void-2", "panel", "ash-light", ("ash-light", "flesh", .3), ("ash-light", "bone-shade", .5)),
    BACK: T("void-deep", "iron-shadow", "void", "void-2", "wall-seam", "panel"),
    DARK: T("void-deep", "iron-shadow", "void", "void-2", "wall-seam", "panel", "ash-light"),
    BRASS: T("iron-shadow", ("void", "gold-dark", .3), ("void", "gold-dark", .6), "gold-dark", ("gold-dark", "gold", .35), ("gold-dark", "gold", .8)),
    SOUL: T(("void", "grace-dark", .7), "grace-dark", ("grace-dark", "grace", .5), "grace", "grace", ("grace", "bone", .3), ("grace", "bone", .6)),
}
BAYER = np.array([[0, 2], [3, 1]]) / 4 - .375


def load(d, n):
    a = np.asarray(Image.open(Path(d) / f"{n}.png").convert("RGBA")).astype(float)
    return a.reshape(N, S, N, S, 4).swapaxes(1, 2).reshape(N, N, S * S, 4)


def mix(a, b, t):
    return TOK[a] * (1 - t) + TOK[b] * t


# kolory run w klatkach: (cień, światło); None = rysunek zgaszony (kolor żelaza)
RED = (mix("scab", "blood", .3), TOK["blood"])
RED2, RED3 = (mix("scab", "blood", .1), mix("scab", "blood", .55)), (TOK["scab-dark"], mix("scab-dark", "scab", .6))
OFF = (TOK["void"], TOK["void-2"])
GR1 = (mix("void", "grace-dark", .6), TOK["grace-dark"]); GR2 = (TOK["grace-dark"], TOK["grace"]); GR3 = (TOK["grace"], mix("grace", "bone", .2)); GR4 = (mix("grace", "bone", .35), mix("grace", "bone", .7))
RUNES = {"idle": [(RED, RED), (RED2, RED2), (RED3, RED3), (OFF, OFF), (RED3, RED3), (RED2, RED2)],          # (mały, duży)
         "work": [(RED, RED), (GR1, RED3), (GR2, GR1), (GR3, GR2), (GR4, GR4), (GR3, GR3), (GR1, GR2), (RED3, GR1)]}
GLOW = {"idle": [0, .12, .2, .05, -.1, -.15], "work": [.1, .2, .28, .34, -.35, -.3, -.15, 0]}                # jasność żaru w latarni


def sprite(raw, name, base=None, plate=None):
    kind, fr = name[:-1], int(name[-1]) if name != "plate" else 0
    if name == "plate":
        kind = "idle"
    ids = load(raw, name + "_id")
    pid = np.rint(ids[..., 0] / 16).astype(int)
    lit, red, grn = (load(raw, f"{name}_{k}")[..., 0] / 255 for k in ("lit", "red", "green"))
    cnt = np.stack([(pid == i).sum(-1) for i in range(13)], -1).astype(float)
    cnt[..., RUNE] *= 1.35; cnt[..., RUNEBIG] *= 1.35; cnt[..., EYE] *= 1.6; cnt[..., 0] *= 1.15
    P = cnt.argmax(-1)
    m = pid == P[..., None]
    w = np.maximum(m.sum(-1), 1)
    L, Rd, G = ((v * m).sum(-1) / w for v in (lit, red, grn))
    mov = ((ids[..., 1] > 128) & m).sum(-1) * 2 > w
    if kind == "work" and fr:             # odwrócony od światła mały pierścień: dolna granica jasności, żeby runy nie wisiały w czerni
        lo = {STONE: .36, TRIM: .36, IRON: .5}
        for i, v in lo.items():
            k = mov & (P == i); L[k] = np.maximum(L[k], v * .75 + L[k] * .35)
    rng = np.random.default_rng(3)
    grain = rng.normal(0, 1, (N, N)); patch = np.kron(rng.normal(0, 1, (N // 3, N // 4)), np.ones((3, 4)))
    out = np.zeros((N, N, 4))
    yy, xx = np.mgrid[:N, :N]
    for i, ramp in RAMP.items():
        k = P == i
        if not k.any():
            continue
        v = np.clip(L / .96, 0, 1) ** .95
        if i in (STONE, TRIM, IRON, BACK):
            v = v + .035 * patch + .02 * grain
        q = np.clip(np.floor(v * len(ramp) + (BAYER[yy % 2, xx % 2] * .35 if i != SOUL else 0)), 0, len(ramp) - 1).astype(int)
        out[k, :3] = ramp[q[k]]
    # żar odbity na żelazie i kamieniu: skokowo, bez mgły
    solid = np.isin(P, (STONE, TRIM, IRON, BACK, DARK, BRASS))
    for f, col in ((np.clip(Rd * 1.25, 0, .72), TOK["blood"]), (np.clip(G * .8, 0, .5), TOK["grace-dark"])):
        f = np.floor(f * 6 + BAYER[yy % 2, xx % 2] * .5) / 6
        f = np.clip(f, 0, 1) * solid
        out[..., :3] = out[..., :3] * (1 - f[..., None]) + (col * (.45 + .75 * np.clip(L, 0, 1))[..., None]) * f[..., None]
    # szkło z żarem: jądro jasne u dołu, płomień w środku
    k = P == EMBER
    ys, xs = np.where(k) if k.any() else (np.array([0]), np.array([0]))
    cx, y0, y1 = xs.mean(), ys.min(), ys.max()
    h = (yy - y0) / max(1, y1 - y0)
    ph = fr * 2 * np.pi / (6 if kind == "idle" else 4)       # żar płynie w górę, pełny okres na pętlę
    core = 1.25 + GLOW[kind][fr] - np.abs(xx - cx - np.sin(yy * .9 + ph) * .8) / 3.4 - (1 - h) * (.75 if kind == "idle" else .5) + .1 * grain
    er = T("scab-dark", "scab", "blood", "alarm", ("alarm", "gold", .45), ("gold", "bone", .5))
    out[k, :3] = er[np.clip(np.floor(core * 5), 0, 5).astype(int)][k]
    k = P == FLAME                      # płomyk znicza
    for s in (slice(0, N // 2), slice(N // 2, N)):
        kk = np.zeros_like(k); kk[:, s] = k[:, s]
        if not kk.any():
            continue
        ys, xs = np.where(kk); c = xs.mean(); b = ys.max()
        d = 1 - np.hypot((xx - c) / 3.4, (yy - b + 2.5) / 7)
        out[kk, :3] = T("scab", "blood", "alarm", ("alarm", "gold", .5), ("gold", "bone", .5))[np.clip(np.floor(d * 5.2), 0, 4).astype(int)][kk]
    for r, on in zip((RUNE, RUNEBIG), RUNES[kind][fr]):
        k = P == r
        out[k, :3] = np.array(on)[(L > .5).astype(int)][k]
    out[P == EYE, :3] = TOK["void-deep"]
    if name == "plate":
        return out, P, mov
    # części nieruchome: kolor zawsze z klatki spoczynku 0, a tam, gdzie była zasłonięta - z tła bez części ruchomych
    st = (P > 0) & ~mov
    if base is None:
        base = (out.copy(), P, mov)
    same = st & (base[1] == P) & ~base[2]
    out[same] = base[0][same]
    if plate is not None:
        k = st & ~same & (plate[1] > 0)
        P = np.where(k, plate[1], P); out[k] = plate[0][k]
    # krawędzie wewnętrzne: ciemna rysa tam, gdzie kończy się bryła bliższa innego rodzaju
    glow = np.isin(P, (EMBER, FLAME, RUNE, RUNEBIG, EYE, SOUL))
    for dy, dx in ((-1, 0), (0, -1)):
        Q = np.roll(P, (-dy, -dx), (0, 1))
        e = (P != Q) & (P > 0) & (Q > 0) & ~glow & ~np.isin(Q, (RUNE, RUNEBIG, EYE))
        out[e, :3] *= .72
    body = P > 0
    body[[0, -1]] = False; body[:, [0, -1]] = False
    out[body, 3] = 255
    # kontur na zewnątrz (void-deep), duszek ma kontur ciemnozielony
    ring = np.zeros_like(body); near = np.zeros_like(body)
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ring |= np.roll(body, (dy, dx), (0, 1)); near |= np.roll(P == SOUL, (dy, dx), (0, 1))
    out[ring & ~body] = (*TOK["void-deep"], 255)
    g = near & (P != SOUL) & (P != EYE)
    out[g] = (*(TOK["void"] * .55 + TOK["grace-dark"] * .45), 255)
    img = Image.fromarray(np.rint(out).clip(0, 255).astype(np.uint8), "RGBA")
    return img.resize((N * PX, N * PX), 0), base, st


FLOOR = "/tmp/claude-0/s/944135267093/scratchpad/poprawki/walka_v3/maszyny_zycie.png"


def previews(sets, dst):
    F = 240
    bgs = [Image.open(FLOOR).convert("RGB").crop((560, 640, 800, 880))]
    o = Image.new("RGB", (8 * F, 4 * F + 150), (27, 26, 29))
    for r, (ims, _) in enumerate(sets):
        A = [np.asarray(i).astype(int) for i in ims]
        for i, im in enumerate(ims):
            o.paste(im, (i * F, r * 2 * F), im)
            d = np.abs(A[i] - A[(i + 1) % len(A)]).max(-1) > 0      # maska zmian: ta -> następna
            mk = np.zeros((F, F, 3), np.uint8); mk[A[i][..., 3] > 0] = (57, 54, 62); mk[d] = (214, 60, 50)
            o.paste(Image.fromarray(mk), (i * F, (r * 2 + 1) * F))
    x = 0
    for ims, k in ((sets[0][0], 0), (sets[1][0], 0), (sets[1][0], 3), (sets[1][0], 4)):   # 50 %: Nearest | Lanczos
        for f in (Image.NEAREST, Image.LANCZOS):
            c = bgs[0].crop((0, 0, 120, 120)); t = ims[k].resize((120, 120), f); c.paste(t, (0, 0), t); o.paste(c, (x, 4 * F + 15)); x += 125
    o.save(dst / "podglad.png")
    fr = []
    for i in range(24):
        c = Image.new("RGB", (2 * F, F))
        for j, (ims, _) in enumerate(sets):
            c.paste(bgs[0], (j * F, 0)); im = ims[i % len(ims)]; c.paste(im, (j * F, 0), im)
        fr.append(c.resize((4 * F, 2 * F), 0))
    pal = fr[4].quantize(128, dither=0)
    fr = [f.quantize(palette=pal, dither=0) for f in fr]
    fr[0].save(dst / "podglad.gif", save_all=True, append_images=fr[1:], duration=100, loop=0)


if __name__ == "__main__":
    raw, out, dst = sys.argv[1], Path(sys.argv[2]), Path(sys.argv[3])
    plate = sprite(raw, "plate")
    i0, base, _ = sprite(raw, "idle0")
    old = np.asarray(Image.open(out / "trap_soul_separator.png"))
    print("idle0 == sprite spoczynku, różnych px:", int((np.asarray(i0) != old).any(-1).sum()))
    sets = []
    for kind, n in (("idle", 6), ("work", 8)):
        ims, sts = [], []
        for k in range(n):
            im, _, st = sprite(raw, f"{kind}{k}", base, plate); ims.append(im); sts.append(st)
        sheet = Image.new("RGBA", (240 * n, 240))
        for k, im in enumerate(ims):
            sheet.paste(im, (240 * k, 0))
        sheet.save(out / f"anim_trap_soul_separator_{kind}.png")
        # kontrola: komórka nieruchoma we wszystkich klatkach i bez ruchomego sąsiada nie może zmienić ani piksela
        still = np.all(sts, 0); far = still.copy()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            far &= np.roll(still, (dy, dx), (0, 1))
        A = np.stack([np.asarray(i)[::2, ::2].astype(int) for i in ims]); ch = (A != A[0]).any((0, -1))
        print(kind, sheet.size, "komórek stałych:", int(far.sum()), "z tego zmienionych:", int((ch & far).sum()), "| zmian na klatkę:",
              [int((A[k] != A[(k + 1) % n]).any(-1).sum()) for k in range(n)])
        sets.append((ims, sts))
    previews(sets, dst)
