#!/usr/bin/env python3
"""Render → taśmy: python3 pack.py <katalog renderu> <katalog podglądu>. Komórka = 2 px pliku i 2 px świata gry.

Prąd: rdzeń w jednym tonie + poświata z twardych komórek volt-dark; żelazo i szkło: ton z rampy wg światła i ciemny kontur.
"""
import json, sys
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
S = 6
def C(s):
    v = [np.array([int(TOK[k][i:i + 2], 16) for i in (1, 3, 5)], float) for k in s.split("+")]
    return sum(v) / len(v)
VLT, PALE, WHITE = C("volt"), C("volt") * .5 + 255 * .5, C("volt") * .14 + 255 * .86
EL = {"low": C("volt+volt-dark+volt-dark"), "mid": VLT, "core": PALE, "white": WHITE}
RAMP = {"iron": [C(c) for c in "iron-shadow panel ash-light steel-dark steel".split()],
        "glass": [C("volt-dark"), C("volt+volt-dark"), VLT, VLT, PALE, WHITE], "glasshot": [VLT, PALE, PALE, WHITE, WHITE, WHITE]}
FPS = {"cast": 14, "line": 18, "lamp": 14}
HITF = {"cast": 3, "line": 3, "lamp": 2}
STILL = {"cast": 4, "line": 6, "lamp": 7}
TRAP = Image.open(OUT / "trap_v3_sigil_projector.png").convert("RGBA")
T_CELL = np.asarray(TRAP.resize((60, 60), Image.BOX))[..., 3] > 128          # sylwetka pułapki w komórkach (stopy 30,56.5)


def nb(a, dx, dy):
    o = np.zeros_like(a); h, w = a.shape[:2]
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o
def grow(m): return m | nb(m, 1, 0) | nb(m, -1, 0) | nb(m, 0, 1) | nb(m, 0, -1)


def frame(raw, tape, k, c):
    w, h = c["w"], c["h"]
    get = lambda n: np.asarray(Image.open(raw / f"{n}_{tape}_{k}.png").convert("RGBA")).reshape(h, S, w, S, 4).swapaxes(1, 2).reshape(h, w, S * S, 4).astype(int)
    i, l = get("id"), get("lit")
    parts = {int(a): b for a, b in json.loads((raw / f"info_{tape}_{k}.json").read_text()).items()}
    ids = np.where(i[..., 3] > 128, i[..., 0], 0)
    behind = np.zeros((h, w), bool)
    if tape == "cast": behind[c["fy"] - 56:c["fy"] + 4, c["fx"] - 30:c["fx"] + 30] = T_CELL
    name = np.full((h, w), "", object); lum = np.zeros((h, w))
    for y, x in zip(*np.nonzero(ids.any(-1))):
        v, n = np.unique(ids[y, x][ids[y, x] > 0], return_counts=True); p = v[n.argmax()]; m = parts[p]
        solid = m in RAMP
        if n.sum() < S * S * (.5 if solid else .34): continue
        if m.endswith("_back"):
            if behind[y, x]: continue
            m = m[:-5]
        name[y, x], lum[y, x] = m, l[y, x, ids[y, x] == p, 0].mean() / 255
    im = np.zeros((h, w, 4))
    solid = np.isin(name, list(RAMP)); el = np.isin(name, list(EL)); hot = np.isin(name, ["core", "white", "glasshot"])
    halo = grow(el & (name != "low"))
    if tape != "line": halo |= grow(grow(hot)) if tape == "lamp" and k < 5 else grow(hot)
    halo &= ~el & ~solid
    if tape == "cast": halo &= ~(behind & (np.indices((h, w))[0] > c["fy"] + 20))
    im[halo] = [*C("volt-dark"), 150]
    ring = grow(solid) & ~solid & ~el
    im[ring] = [*C("void-deep"), 255]
    for y, x in zip(*np.nonzero(solid | el)):
        n = name[y, x]
        col = EL[n] if n in EL else RAMP[n][int(np.clip((lum[y, x] - .16) / .74, 0, .999) * len(RAMP[n]))]
        im[y, x] = [*col, 255]
    return np.repeat(np.repeat(im.round().astype(np.uint8), 2, 0), 2, 1)


def main():
    raw, prev = Path(sys.argv[1]), Path(sys.argv[2])
    T = json.loads((raw / "tapes.json").read_text()); tapes, fx = {}, {}
    for t, c in T.items():
        fr = tapes[t] = [frame(raw, t, k, c) for k in range(c["n"])]
        name = f"ability_sigil_projector_{t}.png"
        Image.fromarray(np.concatenate(fr, 1)).save(OUT / name, optimize=True)
        fx[t] = {"texture": f"res://assets/sprites/v3/roj/{name}", "frame_w": c["w"] * 2, "frame_h": c["h"] * 2, "frames": c["n"], "fps": FPS[t],
                 "anchor": [c["fx"] * 2, c["fy"] * 2], "hit_frame": HITF[t], "still": STILL[t], "scale": 1,
                 "layer": {"cast": "over", "line": "under", "lamp": "mid"}[t], "loop": False, "filter": "nearest"}
        edge = [k for k, f in enumerate(fr) if f[0, :, 3].any() or f[-1, :, 3].any() or (t != "line" and (f[:, 0, 3].any() or f[:, -1, 3].any()))]
        print(t, "ucięte przy krawędzi:", edge, "| puste:", [k for k, f in enumerate(fr) if not f.any()])
    print("lampka 5→7, zmienione px:", int((tapes["lamp"][5] != tapes["lamp"][7]).any(-1).sum()), int((tapes["lamp"][6] != tapes["lamp"][7]).any(-1).sum()))
    rgb = np.concatenate([f.reshape(-1, 4) for v in tapes.values() for f in v]); rgb = rgb[rgb[:, 3] > 0][:, :3].astype(int)
    print("złoto px:", int(((rgb[:, 0] > 110) & (rgb[:, 0] - rgb[:, 2] > 45) & (rgb[:, 1] - rgb[:, 2] > 18)).sum()))
    (prev / "fx_fragment.json").write_text(json.dumps({
        "_note": "Efekt umiejętności pułapki · ROBOCZE. line: ctx.span(feet projektora → feet sąsiada); lamp: hold, jedna na uderzenie, zgaszenie = ta sama taśma z backward.",
        "tapes": fx, "params": {"line_delay_s": 0.2, "lamp_delay_s": 0.25, "lamp_step_s": 0.1, "lamp_gap": 26, "lamp_y": -26}}, ensure_ascii=False, indent=2) + "\n")
    preview(tapes, T, prev)


def preview(tapes, T, prev):
    fl = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/walka_v3/maszyny_zycie.png").convert("RGBA").crop((560, 640, 1140, 860))
    X, Y = (90, 290, 490), 180
    spr = [Image.open(OUT / f"{n}.png").convert("RGBA").resize((120, 120), 0) for n in ("trap_v3_horn_crusher", "trap_v3_sigil_projector", "trap_v3_salt_pump")]
    def put(im, t, k, x, y, flip=False):
        if not 0 <= k < T[t]["n"]: return
        f = Image.fromarray(tapes[t][k]); ax = T[t]["fx"] * 2
        if flip: f = f.transpose(Image.ROTATE_180); ax = f.width - ax
        im.alpha_composite(f, (int(x - ax), int(y - T[t]["fy"] * 2)))
    def shot(n):                                               # n = klatka 18/s od odpalenia
        im = fl.copy(); g = lambda t, d: int((n / 18 - d) * FPS[t] + 1e-6) if n / 18 >= d - 1e-6 else -1
        put(im, "line", g("line", .2), X[1], Y - 6); put(im, "line", g("line", .2), X[1], Y - 6, True)
        for j, x in enumerate(X): im.alpha_composite(spr[j], (x - 60, Y - 113))
        for j in (0, 2):
            for i in (0, 1):
                on, off = g("lamp", .25 + i * .1), g("lamp", [1.7, 2.3][1 - i] + j * .1)
                if on >= 0: put(im, "lamp", 7 - off if off >= 0 else min(on, 7), X[j] - 13 + i * 26, Y - 26)
        put(im, "cast", g("cast", 0), X[1], Y)
        return im.convert("RGB")
    gif = [shot(n).resize((1160, 440), 0) for n in range(56)]
    gif[0].save(prev / "podglad.gif", save_all=True, append_images=gif[1:], duration=60, loop=0)
    W = Image.new("RGB", (1740, 220 * 4 + 660 * 2 + 20), (27, 26, 29))
    for i, n in enumerate((0, 2, 4, 5, 7, 8, 10, 13, 15, 25, 32, 50)): W.paste(shot(n), (i % 3 * 580, i // 3 * 220))
    for i, n in enumerate((6, 12)): W.paste(shot(n).resize((1740, 660), 0), (0, 890 + i * 660))
    W.save(prev / "podglad.png")
    H = 330 + 34 * 12 + 160
    A = Image.new("RGB", (1920, H), (44, 43, 55))
    f = Image.fromarray(np.concatenate(tapes["cast"], 1)); A.paste(f, (0, 0), f)
    for k, a in enumerate(tapes["line"]): g = Image.fromarray(a).resize((800, 128), 0); A.paste(g, (k % 2 * 850, 165 + k // 2 * 100), g)
    for k, a in enumerate(tapes["lamp"]): g = Image.fromarray(a).resize((144, 144), 0); A.paste(g, (k * 160, 760), g)
    A.save(prev / "arkusz.png")


main()
