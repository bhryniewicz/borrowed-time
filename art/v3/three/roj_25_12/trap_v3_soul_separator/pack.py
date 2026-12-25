#!/usr/bin/env python3
"""Kolory v3 (bez złota): kopia ../anim_trap_soul_separator/pack.py ze zmienionymi rampami. Rendery -> sprite, idle (6), work (8), klatka 240x240. python3 pack.py <surowe> <katalog wyjściowy> <katalog podglądu>"""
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
    STONE: T("iron-shadow", "void", "void-2", "wall-seam", "panel", ("panel", "ash-light", .55), "ash-light", ("ash-light", "bone", .1)),
    TRIM: T("void", "void-2", "wall-seam", "panel", ("panel", "ash-light", .5), "ash-light", ("ash-light", "bone", .12), ("ash-light", "bone", .26)),
    IRON: T("void-deep", "iron-shadow", "void-2", "wall-seam", ("panel", "ash-light", .35), ("ash-light", "bone", .04), ("ash-light", "bone", .2), ("ash-light", "bone", .42)),
    BACK: T("void-deep", "iron-shadow", "void", "void-2", "wall-seam", "panel"),
    DARK: T("void-deep", "iron-shadow", "void", "void-2", "wall-seam", "panel", "ash-light"),
    # okucia (dawny mosiądz) = jasna cyna: ciemny spód, blik prawie w kości
    BRASS: T("void", ("ash-light", "bone", .06), ("ash-light", "bone", .24), ("ash-light", "bone", .42), ("ash-light", "bone", .58), ("ash-light", "bone", .85)),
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
        f = np.clip(f, 0, 1) * solid * np.where(P == BRASS, .5, 1)      # cyna odbija żar słabiej, zostaje szara
        out[..., :3] = out[..., :3] * (1 - f[..., None]) + (col * (.45 + .75 * np.clip(L, 0, 1))[..., None]) * f[..., None]
    # szkło z żarem: jądro jasne u dołu, płomień w środku
    k = P == EMBER
    ys, xs = np.where(k) if k.any() else (np.array([0]), np.array([0]))
    cx, y0, y1 = xs.mean(), ys.min(), ys.max()
    h = (yy - y0) / max(1, y1 - y0)
    ph = fr * 2 * np.pi / (6 if kind == "idle" else 4)       # żar płynie w górę, pełny okres na pętlę
    core = 1.25 + GLOW[kind][fr] - np.abs(xx - cx - np.sin(yy * .9 + ph) * .8) / 3.4 - (1 - h) * (.75 if kind == "idle" else .5) + .1 * grain
    er = T("scab-dark", "scab", "blood", "alarm", ("alarm", "bone", .2), ("alarm", "bone", .88))
    out[k, :3] = er[np.clip(np.floor(core * 5), 0, 5).astype(int)][k]
    k = P == FLAME                      # płomyk znicza
    for s in (slice(0, N // 2), slice(N // 2, N)):
        kk = np.zeros_like(k); kk[:, s] = k[:, s]
        if not kk.any():
            continue
        ys, xs = np.where(kk); c = xs.mean(); b = ys.max()
        d = 1 - np.hypot((xx - c) / 3.4, (yy - b + 2.5) / 7)
        out[kk, :3] = T("scab", "blood", "alarm", ("alarm", "bone", .2), ("alarm", "bone", .85))[np.clip(np.floor(d * 5.2), 0, 4).astype(int)][kk]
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


ID = "trap_v3_soul_separator"
FLOOR = "/tmp/claude-0/s/944135267093/scratchpad/poprawki/pulapki_v2/01_plansza_spoczynek.png"


def frames(p):
    a = Image.open(p).convert("RGBA")
    return [a.crop((x, 0, x + 240, 240)) for x in range(0, a.width, 240)]


def check(out):
    """(a) zero złota, (b) maska alfa jak w pierwszej wersji, (c) licznik niebieskich i zielonych."""
    for new, old in ((ID, "trap_soul_separator"), (ID + "_idle", "anim_trap_soul_separator_idle"), (ID + "_work", "anim_trap_soul_separator_work")):
        A, B = (np.asarray(Image.open(out / f"{n}.png").convert("RGBA")).astype(int) for n in (new, old))
        c = A[A[..., 3] > 0][:, :3]; r, g, b = c.T
        exact = sum(int((c == TOK[k]).all(-1).sum()) for k in ("gold", "gold-dark"))
        near = sum(int((np.abs(c - TOK[k]).max(-1) < 14).sum()) for k in ("gold", "gold-dark"))
        print(new, A.shape[1::-1], "| złoto:", exact, "zbliżone:", near, "| różnic alfa:", int((A[..., 3] != B[..., 3]).sum()),
              "| niebieskie:", int(((b > g + 25) & (b > r + 25)).sum()), "zielone:", int(((g > r + 15) & (g > b + 15)).sum()))


def previews(out, dst):
    bg = Image.open(FLOOR).convert("RGB").crop((150, 700, 440, 950)).resize((240, 240), 0) if Path(FLOOR).exists() else Image.new("RGB", (240, 240), (27, 26, 29))
    old, new = frames(out / "anim_trap_soul_separator_work.png"), frames(out / f"{ID}_work.png")
    o = Image.new("RGB", (8 * 240, 4 * 240), (27, 26, 29))
    def put(im, x, y, s):
        t = im.resize((s, s), Image.LANCZOS) if s != 240 else im
        o.paste(bg.crop((0, 0, s, s)), (x, y)); o.paste(t, (x, y), t)
    pair = [Image.open(out / f"{n}.png").convert("RGBA") for n in ("trap_soul_separator", ID)]
    for i, im in enumerate(pair):
        put(im, i * 240, 0, 240); put(im, 480 + i * 120, 0, 120)
        big = im.crop((60, 60, 180, 200)).resize((360, 420), 0); o.paste(bg.resize((360, 420)), (760 + i * 380, 0)); o.paste(big, (760 + i * 380, 0), big)
    for i, im in enumerate((old[4], new[4])):
        put(im, 480 + i * 120, 120, 120)
    for k in range(8):
        put(old[k], k * 240, 480, 240); put(new[k], k * 240, 720, 240)
    o.save(dst / "podglad.png")


if __name__ == "__main__":
    raw, out, dst = sys.argv[1], Path(sys.argv[2]), Path(sys.argv[3])
    plate = sprite(raw, "plate")
    i0, base, _ = sprite(raw, "idle0")
    i0.save(out / f"{ID}.png")
    for kind, n in (("idle", 6), ("work", 8)):
        sheet = Image.new("RGBA", (240 * n, 240))
        for k in range(n):
            sheet.paste(sprite(raw, f"{kind}{k}", base, plate)[0], (240 * k, 0))
        sheet.save(out / f"{ID}_{kind}.png")
    check(out)
    previews(out, dst)
