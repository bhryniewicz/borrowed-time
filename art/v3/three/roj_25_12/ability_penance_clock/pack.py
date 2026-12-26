#!/usr/bin/env python3
"""python3 pack.py <surowe rendery> <katalog podglądu> → assets/sprites/v3/roj/ability_penance_clock_{cast,dial,wave}.png + podgląd"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
C["volt"], C["volt-dark"] = np.array([0x55, 0x9f, 0xe8], float), np.array([0x27, 0x52, 0x90], float)
S = 6
TAPES = {"cast": 8, "dial": 12, "wave": 8}
HIT = {"cast": 4, "dial": 0, "wave": 1}
FPS = {"cast": 14, "dial": 3, "wave": 12}
ANCHOR = {"cast": (80, 80), "dial": (80, 80), "wave": (256, 128)}


def mix(a, b, t):
    return C[a] * (1 - t) + C[b] * t


STEEL = [C["void"], C["wall-seam"], C["panel"], C["ash-light"], mix("ash-light", "bone", .2), mix("ash-light", "bone", .36), mix("ash-light", "bone", .6)]
FACE = [C["void-2"], C["panel"], mix("panel", "flesh", .35), mix("panel", "flesh", .6), mix("panel", "flesh", .8), C["flesh"], C["bone-shade"]]
GREY = [C["void-2"], C["panel"], C["ash-light"], mix("ash-light", "steel", .35), mix("ash-light", "steel", .55), mix("ash-light", "steel", .75), C["steel"]]
INK = [C["void-deep"], C["void-deep"], C["void"], C["void"], C["void-2"], C["void-2"], C["panel"]]
HAND = [C["scab-dark"], C["scab"], C["blood"], C["blood"], C["alarm"], C["alarm"], mix("alarm", "bone", .3)]
WAVE = [C["ash-light"], mix("ash-light", "steel-dark", .6), C["steel-dark"], mix("steel-dark", "steel", .5), C["steel"], mix("steel", "bone", .35), mix("steel", "bone", .75)]
RAMP = {1: STEEL, 2: FACE, 3: INK, 4: HAND, 6: WAVE, 7: WAVE, 8: WAVE, 9: [mix("volt", "bone", .35)] * 7, 11: [C["bone"]] * 7}
FADE = [1, 1, 1, 1, .9, .7, .45, .2]                                           # wave: krycie całej klatki (stopnie, bez rozmycia)
VEIL = [.62, .54, .46, .38, .3, .22, .16, .1, .05]                             # wave: krycie popielatego śladu za czołem
GHOST = [mix("blood", "flesh", .3), mix("scab", "flesh", .55), mix("scab", "flesh", .8)]


def shift(a, dx, dy, fill=0):
    h, w = a.shape
    o = np.full_like(a, fill)
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def load(raw, name):
    a = np.asarray(Image.open(raw / f"{name}.png").convert("RGBA")).astype(float)
    h, w = a.shape[0] // S, a.shape[1] // S
    return a.reshape(h, S, w, S, 4).swapaxes(1, 2).reshape(h, w, S * S, 4)


def frame(raw, tape, f):
    ids, lit = load(raw, f"{tape}{f}_id"), load(raw, f"{tape}{f}_lit")
    h, w = ids.shape[:2]
    part, mat, z, lum = np.zeros((h, w), int), np.zeros((h, w), int), np.full((h, w), 999.), np.zeros((h, w))
    for y, x in np.argwhere((ids[..., 3] > 128).mean(-1) >= .4):
        c = ids[y, x]
        on = c[:, 3] > 128
        v, k = np.unique(c[on, 0], return_counts=True)
        p = v[k.argmax()]
        for want in (4, 7, 6):                                          # cienkie, ważne rzeczy wygrywają komórkę
            s = on & (c[:, 1] == want)
            if s.mean() > .36:
                p = c[s, 0][0]
                break
        m = on & (c[:, 0] == p)
        part[y, x], mat[y, x], z[y, x], lum[y, x] = p, c[m, 1][0], c[m, 2].mean(), lit[y, x][m, 0].mean() / 255
    band = mat >= 20
    on = (part > 0) & ~band
    line, rim = np.zeros((h, w), bool), np.zeros((h, w), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q, zq = shift(part, dx, dy), shift(z, dx, dy, 999.)
        line |= on & (q > 0) & (q != part) & (z - zq > 1.6)
        if (dx, dy) in ((1, 0), (0, 1)):
            rim |= on & (q != part) & (zq - z > 1.2)
    t = np.clip(lum, 0, 1) ** .9 * 5.6 + np.where(rim & (mat == 1), 1, 0) - np.where(line & (mat < 3), 1.8, 0)
    t += {"cast": np.where(np.isin(mat, (1, 2)), [0, 0, 0, 0, 1.2, .4, 0, 0][f % 8], 0), "dial": 0, "wave": np.where(mat == 7, 1, .6) - f * .3}[tape]
    idx = np.clip(np.round(t), 0, 6).astype(int)
    rgb = np.zeros((h, w, 3))
    for k, ramp in RAMP.items():
        if k == 2 and (tape == "dial" or f >= 4):                       # czas stoi: tarcza traci barwę
            ramp = GREY
        rgb[mat == k] = np.array(ramp)[idx[mat == k]]
    for i in range(12):                                                 # łuk: odcinek i gaśnie w klatce i+1 (zgodnie z ruchem wskazówek)
        m = (mat == 5) & (part == 100 + i)
        lo, hi = ("void", "wall-seam") if tape == "cast" or i < f else ("alarm", "bone") if i == f else ("blood", "alarm")
        rgb[m] = np.where((idx[m] >= 4)[:, None], mix(lo, hi, .55 if i == f and tape == "dial" else 1), C[lo])
    for i in range(3):                                                  # powidoki pędzącej wskazówki
        rgb[(mat == 10) & (part == 201 + i)] = GHOST[i]
    out = np.zeros((h, w, 4))
    out[on, :3], out[on, 3] = rgb[on], 255
    out[band, :3], out[band, 3] = mix("ash-light", "steel-dark", .5), 255 * np.array(VEIL)[np.clip(mat[band] - 20, 0, 8)]
    ring = shift(on, 1, 0, False) | shift(on, -1, 0, False) | shift(on, 0, 1, False) | shift(on, 0, -1, False)
    out[ring & ~on] = (*C["void-deep"], 255)
    if tape == "wave":
        out[..., 3] *= FADE[f]
    return Image.fromarray(np.round(out).astype(np.uint8), "RGBA").resize((w * 2, h * 2), Image.NEAREST)


def preview(st, dst):
    board = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/pulapki_v2/01_plansza_spoczynek.png").convert("RGB")
    tile = board.crop((150, 700, 440, 950))
    W, H = 640, 400
    bg = Image.new("RGB", (W, H))
    for x in range(0, W, tile.width):
        for y in range(0, H, tile.height):
            bg.paste(tile, (x, y))
    work = Image.open(OUT / "trap_v3_penance_clock.png").convert("RGBA").resize((120, 120), Image.LANCZOS)
    foe = Image.open(OUT / "mob_brute_idle.png").convert("RGBA").crop((0, 0, 160, 160))
    cx, cy = W // 2, 270

    def put(im, src, at, anc):
        im.paste(src, (at[0] - anc[0], at[1] - anc[1]), src)

    def scene(kind, i, wv=None):
        im = bg.copy()
        if wv is not None and 0 <= wv < 8:
            q = st["wave"][wv]
            put(im, q.resize((q.width * 2, q.height * 2), Image.NEAREST), (cx, cy + 20), (q.width, q.height))
        for x in (-150, 0, 150):
            put(im, foe, (cx + x, cy - 72), (80, 160))
        put(im, work, (cx, cy), (60, 60))
        if kind:
            put(im, st[kind][i], (cx, cy - 10), ANCHOR[kind])
        return im
    seq = [(scene(None, 0), 500)] + [(scene("cast", i, i - 3), 75) for i in range(8)] + [(scene("dial", 0, w), 75) for w in range(5, 8)]
    seq += [(scene("dial", i), 300) for i in range(12)] + [(scene("cast", i), 60) for i in range(7, -1, -1)]
    fr = [s for s, _ in seq]
    fr[0].save(dst / "podglad.gif", save_all=True, append_images=fr[1:], duration=[d for _, d in seq], loop=0)
    sheet = Image.new("RGB", (2080, 1960), "#1b1a1d")
    y = 5
    for k in ("cast", "dial"):
        for i, im in enumerate(st[k]):
            p = (5 + i * 172, y)
            sheet.paste(bg.crop((0, 0, *im.size)), p)
            sheet.paste(im, p, im)
        y += 165
    for i, im in enumerate(st["wave"]):
        p = (5 + i % 4 * 517, y + i // 4 * 260)
        sheet.paste(bg.crop((0, 0, *im.size)), p)
        sheet.paste(im, p, im)
    y += 522
    for i, s in enumerate((scene("cast", 4, 1), scene("cast", 6, 3), scene("dial", 4, 5))):
        sheet.paste(s, (5 + i * 645, y))
    y += 405
    for i, im in enumerate((st["cast"][2], st["cast"][4], st["dial"][3], scene("dial", 7).crop((240, 180, 400, 340)))):
        b = im.resize((im.width * 3, im.height * 3), Image.NEAREST)
        sheet.paste(bg.crop((0, 0, *im.size)).resize(b.size, Image.NEAREST), (5 + i * 485, y))
        sheet.paste(b, (5 + i * 485, y), b if b.mode == "RGBA" else None)
    sheet.crop((0, 0, 2080, y + 485)).save(dst / "podglad.png")


if __name__ == "__main__":
    raw, dst = Path(sys.argv[1]), Path(sys.argv[2])
    st, tapes = {}, {}
    for k, n in TAPES.items():
        ims = [frame(raw, k, i) for i in range(n)]
        w, h = ims[0].size
        s = Image.new("RGBA", (w * n, h))
        for i, im in enumerate(ims):
            s.paste(im, (w * i, 0))
        s.save(OUT / f"ability_penance_clock_{k}.png", optimize=True)
        a = np.asarray(s).astype(int)
        gold = int(((a[..., 3] > 0) & (a[..., 1] - a[..., 2] > 12) & (a[..., 0] >= a[..., 1])).sum())
        cut = [i for i, im in enumerate(ims) if (lambda b: b and (b[0] == 0 or b[1] == 0 or b[2] == w or b[3] == h))(im.getbbox())]
        print(k, s.size, "złote px:", gold, "| dotyka krawędzi kadru:", cut, "| półprzezroczyste px:", int(((a[..., 3] > 0) & (a[..., 3] < 255)).sum()))
        st[k] = ims
        tapes[k] = {"texture": f"res://assets/sprites/v3/roj/ability_penance_clock_{k}.png", "frame_w": w, "frame_h": h, "frames": n, "fps": FPS[k],
                    "anchor": list(ANCHOR[k]), "hit_frame": HIT[k], "still": {"cast": 7, "dial": 0, "wave": 3}[k],
                    "scale": 3 if k == "wave" else 1, "layer": "under" if k == "wave" else "over", "loop": False, "filter": "nearest"}
    d = np.stack([np.asarray(im).astype(int) for im in st["dial"]])
    yy, xx = np.mgrid[0:160, 0:160]
    rr = np.hypot(xx - 80, yy - 80)
    ch = (d != d[:1]).any((0, 3))
    print("dial: zmienne px", int(ch.sum()), "| promień zmian", rr[ch].min().round(1), "–", rr[ch].max().round(1))
    x = (np.asarray(st["cast"][7]).astype(int) != d[0]).any(-1)
    print("cast[7] → dial[0]: różne px", int(x.sum()), "| poza łukiem", int((x & ~ch).sum()))
    (dst / "fx_fragment.json").write_text(json.dumps({"_note": "Efekt umiejętności ZATRZYMANA GODZINA (Zegar Pokuty) · ROBOCZE", "tapes": tapes}, ensure_ascii=False, indent=2) + "\n")
    preview(st, dst)
