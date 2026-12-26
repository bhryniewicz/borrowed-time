#!/usr/bin/env python3
"""python3 pack.py <surowe> <katalog podglądu> → assets/sprites/v3/roj/ability_fear_condenser_{cast,arc,hit}.png + podgląd"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
S = 6
TAPES = {"cast": 10, "arc": 8, "hit": 8}
HIT = {"cast": 3, "arc": 0, "hit": 1}
STILL = {"cast": 3, "arc": 0, "hit": 2}
FPS = {"cast": 12, "arc": 16, "hit": 14}
ANCHOR = {"cast": (112, 144), "arc": (0, 32), "hit": (64, 72)}
LAYER = {"cast": "mid", "arc": "over", "hit": "over"}
WHITE = np.array([226, 238, 252], float)                                # rdzeń prądu: chłodna biel


def mix(a, b, t):
    a, b = (C[k] if isinstance(k, str) else k for k in (a, b))
    return a * (1 - t) + b * t


IRON = [C["void-deep"], C["void"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light", .55), C["ash-light"]]
STEEL = [C["void"], C["wall-seam"], C["panel"], C["ash-light"], mix("ash-light", "steel", .3), mix("ash-light", "steel", .7), mix("steel", WHITE, .35)]
WIND = [C["void"], C["void-2"], mix("panel", "volt-dark", .4), mix("panel", "volt-dark", .7), C["volt-dark"], mix("volt-dark", "ash-light", .5), mix("volt-dark", "steel", .5)]
HOT = [C["volt-dark"], mix("volt-dark", "volt", .5), C["volt"], C["volt"], mix("volt", WHITE, .4), mix("volt", WHITE, .7), WHITE]
HTOP = [C["volt-dark"], mix("volt-dark", "volt", .35), mix("volt-dark", "volt", .7), C["volt"], mix("volt", "steel", .5), mix("volt", WHITE, .5), WHITE]
RAMP = {1: IRON, 2: STEEL, 3: WIND, 4: HOT, 5: STEEL, 6: HTOP}
BOLT = {10: WHITE, 11: C["volt"], 12: mix("volt-dark", "volt", .35)}
HALO = {10: C["volt"], 11: C["volt-dark"], 12: None}
BEAM = {"cast": 72 - 17}                                                # wiersz belki: cewka nie wychodzi pod nią


def shift(a, dx, dy, fill=0):
    h, w = a.shape
    o = np.full_like(a, fill)
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def grow(m):
    return m | shift(m, 1, 0, False) | shift(m, -1, 0, False) | shift(m, 0, 1, False) | shift(m, 0, -1, False)


def load(raw, name):
    a = np.asarray(Image.open(raw / f"{name}.png").convert("RGBA")).astype(float)
    h, w = a.shape[0] // S, a.shape[1] // S
    return a.reshape(h, S, w, S, 4).swapaxes(1, 2).reshape(h, w, S * S, 4)


def frame(raw, tape, f):
    ids, lit = load(raw, f"{tape}{f}_id"), load(raw, f"{tape}{f}_lit")
    h, w = ids.shape[:2]
    part, mat, lum, volt = np.zeros((h, w), int), np.zeros((h, w), int), np.zeros((h, w)), np.zeros((h, w), int)
    on = ids[..., 3] > 128
    m = np.where(on, ids[..., 1], 0)
    for k in (12, 11, 10):                                             # prąd: cienki, więc niższy próg i osobna warstwa
        volt[(m == k).mean(-1) > .3] = k
    solid = on & (m < 10)
    for y, x in np.argwhere(solid.mean(-1) >= .4):
        if y >= BEAM.get(tape, 999) and abs(x - w / 2) < 14:
            continue
        c = solid[y, x]
        v, n = np.unique(ids[y, x, c, 0], return_counts=True)
        p = v[n.argmax()]
        q = c & (ids[y, x, :, 0] == p)
        part[y, x], mat[y, x], lum[y, x] = p, ids[y, x, q, 1][0], lit[y, x][q, 0].mean() / 255
    body = part > 0
    line = body & (shift(part, 0, 1) != part) & (shift(part, 0, 1) > 0)
    rim = body & ((shift(part, 1, 0) == 0) | (shift(part, 0, 1) == 0))
    t = np.clip(lum, 0, 1) ** .9 * 5.4 + rim * 1. - (line & (mat < 3)) * 1.6
    idx = np.clip(np.round(t), 0, 6).astype(int)
    rgb, a = np.zeros((h, w, 3)), body.copy()
    for k, ramp in RAMP.items():
        rgb[mat == k] = np.array(ramp)[idx[mat == k]]
    if tape == "cast" and 2 <= f <= 4:                                 # odblask prądu na stali
        near = grow(grow(volt == 10)) & np.isin(mat, (1, 2))
        rgb[near] = rgb[near] * .5 + C["volt"] * .5
    for k in (12, 11, 10):
        if HALO[k] is not None:
            e = grow(volt == k)
            rgb[e], a = HALO[k], a | e
    for k in (12, 11, 10):
        rgb[volt == k] = BOLT[k]
    a |= volt > 0
    out = np.zeros((h, w, 4))
    out[a, :3], out[a, 3] = rgb[a], 255
    ring = grow(a) & ~a
    if tape == "cast":                                                 # nie obrysowuj linii cięcia przy belce
        cut = np.zeros_like(ring)
        cut[BEAM["cast"]] = shift(np.isin(mat, (1, 2, 3)), 0, 1)[BEAM["cast"]]
        ring &= ~cut
    out[ring] = (*C["void-deep"], 255)
    return Image.fromarray(np.round(out).astype(np.uint8), "RGBA").resize((w * 2, h * 2), Image.NEAREST)


def preview(st, dst):
    board = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/pulapki_v2/01_plansza_spoczynek.png").convert("RGB")
    tile = board.crop((150, 700, 440, 950))
    W, H, cx, cy = 720, 420, 360, 330
    bg = Image.new("RGB", (W, H))
    for x in range(0, W, tile.width):
        for y in range(0, H, tile.height):
            bg.paste(tile, (x, y))
    work = Image.open(OUT / "trap_v3_fear_condenser_work.png").convert("RGBA")
    foes = [Image.open(OUT / f"mob_{n}_idle.png").convert("RGBA").crop((0, 0, 160, 160)) for n in ("brute", "imp", "shieldbearer", "hexer")]

    def put(im, src, at, k):
        im.paste(src, (int(at[0]) - ANCHOR[k][0], int(at[1]) - ANCHOR[k][1]), src)

    def span(im, src, p, q):                                           # jak ctx.span: obrót + rozciągnięcie w poziomie
        p, q = np.array(p, float), np.array(q, float)
        d = q - p
        L = np.hypot(*d)
        ux, k = d / L, 140 / L
        M = (ux[0] * k, ux[1] * k, -(p @ ux) * k, -ux[1], ux[0], 32 + p[0] * ux[1] - p[1] * ux[0])
        s = src.transform((W, H), Image.AFFINE, M, Image.NEAREST)
        im.paste(s, (0, 0), s)

    def scene(t, n):
        im = bg.copy()
        xs = [cx + (i - (n - 1) / 2) * 140 for i in range(n)]
        tr = work.crop((240 * (t % 8), 0, 240 * (t % 8) + 240, 240)).resize((120, 120), Image.LANCZOS)
        im.paste(tr, (cx - 60, cy - 60), tr)
        if t < 10:
            put(im, st["cast"][t], (cx, cy), "cast")
        for i, x in enumerate(xs):
            im.paste(foes[i], (int(x) - 80, cy - 72 - 160), foes[i])
        w = t - HIT["cast"]
        ch = [(x, cy - 72 - 58) for x in xs]
        if 0 <= w < 6:
            for i in range(n):
                for j in range(i + 1, n):
                    s = st["arc"][(w + i * 3 + j * 2) % 8]
                    if j == i + 1:
                        span(im, s, ch[i], ch[j])
                    else:                                              # dalsza para: przez wierzchołek nad głowami
                        apex = ((ch[i][0] + ch[j][0]) / 2, ch[i][1] - 45 * (j - i - .2))
                        span(im, s, ch[i], apex)
                        span(im, st["arc"][(w + j * 5) % 8], apex, ch[j])
        for i in range(n):
            if 0 <= w < 8:
                put(im, st["hit"][w], ch[i], "hit")
        return im
    sc = [scene(t, 4) for t in range(18)]
    sc2 = [scene(t, 2) for t in range(18)]
    gif = [s.quantize(96, dither=Image.Dither.NONE) for s in sc + sc2]
    gif[0].save(dst / "podglad.gif", save_all=True, append_images=gif[1:], duration=83, loop=0)
    sheet = Image.new("RGB", (2260, 2110), "#1b1a1d")

    def cell(im, x, y, k=1):
        b = im.resize((im.width * k, im.height * k), Image.NEAREST)
        sheet.paste(bg.crop((0, 0, *im.size)).resize(b.size, Image.NEAREST), (x, y))
        sheet.paste(b, (x, y), b)
    for i, im in enumerate(st["cast"]):
        cell(im, i * 226, 0)
    for i in range(8):
        cell(st["arc"][i], i * 143, 205)
        cell(st["hit"][i], 1150 + i * 131, 205)
    for i, (s, t) in enumerate(((sc, 1), (sc, 3), (sc, 5))):
        sheet.paste(s[t], (i * 725, 355))
    for i, (s, t) in enumerate(((sc2, 3), (sc, 7), (sc, 9))):
        sheet.paste(s[t], (i * 725, 780))
    cell(st["cast"][2], 0, 1205, 3)
    cell(st["cast"][3], 677, 1205, 3)
    cell(st["hit"][1], 1354, 1205, 3)
    cell(st["hit"][4], 1745, 1205, 3)
    cell(st["arc"][0], 0, 1810, 3)
    cell(st["arc"][1], 425, 1810, 3)
    cell(st["arc"][4], 850, 1810, 3)
    sheet.save(dst / "podglad.png")


if __name__ == "__main__":
    raw, dst = Path(sys.argv[1]), Path(sys.argv[2])
    st, tapes = {}, {}
    for k, n in TAPES.items():
        ims = [frame(raw, k, i) for i in range(n)]
        w, h = ims[0].size
        s = Image.new("RGBA", (w * n, h))
        for i, im in enumerate(ims):
            s.paste(im, (w * i, 0))
        s.save(OUT / f"ability_fear_condenser_{k}.png", optimize=True)
        a = np.asarray(s).astype(int)
        gold = int(((a[..., 3] > 0) & (a[..., 1] - a[..., 2] > 12) & (a[..., 0] >= a[..., 1])).sum())
        cut = [i for i, im in enumerate(ims) if (lambda b: b and (b[0] == 0 or b[1] == 0 or b[2] == w or b[3] == h))(im.getbbox())]
        print(k, s.size, "złote px:", gold, "| dotyka krawędzi:", cut, "| puste:", [i for i, im in enumerate(ims) if not im.getbbox()])
        if k == "cast":                                                # wysunięta cewka (kl. 5–7): nieruchome żelazo trzonu i czapy
            z = np.stack([np.asarray(im).astype(int)[2 * 29:2 * 31, 2 * 50:2 * 62] for im in ims[5:8]])
            print("cast 5–7, różne px w nieruchomej części toroidu:", int((z != z[:1]).any((0, 3)).sum()))
        st[k] = ims
        tapes[k] = {"texture": f"res://assets/sprites/v3/roj/ability_fear_condenser_{k}.png", "frame_w": w, "frame_h": h, "frames": n,
                    "fps": FPS[k], "anchor": list(ANCHOR[k]), "hit_frame": HIT[k], "still": STILL[k], "scale": 1, "layer": LAYER[k],
                    "loop": k == "arc", "filter": "nearest"}
    (dst / "fx_fragment.json").write_text(json.dumps({"_note": "Efekt umiejętności WYŁADOWANIE TŁUMU (Kondensator Strachu) · ROBOCZE",
                                                      "tapes": tapes, "params": {"net_s": 0.4}}, ensure_ascii=False, indent=2) + "\n")
    preview(st, dst)
