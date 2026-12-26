#!/usr/bin/env python3
"""Render → taśmy: python3 pack.py <katalog renderu> <katalog podglądu>. Komórka = 2 px pliku i 2 px świata gry.

Komórka bierze część, która zajmuje w niej najwięcej miejsca, i ton z rampy materiału; kontur void-deep dookoła,
ciemna linia między łuskami, iskry i błysk stali domalowane na siatce.
"""
import json, sys
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
TOK["volt-dark"] = "#275290"
S = 6
def C(s):
    v = [np.array([int(TOK[k][i:i + 2], 16) for i in (1, 3, 5)], float) for k in s.split("+")]
    return sum(v) / len(v)
mix = lambda **w: "+".join("+".join([k.replace("_", "-")] * n) for k, n in w.items())
ST0, ST1, ST2, ST3 = mix(ash_light=5, panel=2, volt_dark=1), mix(ash_light=6, bone=1, flesh=1, volt_dark=1), mix(ash_light=4, bone=3, volt_dark=1), mix(ash_light=2, bone=4, volt_dark=1)
RAMP = {k: np.array([C(c) for c in v.split()]) for k, v in {
    "steel": f"void-2 wall-seam panel panel+ash-light {ST0} {ST0} {ST1} {ST1} {ST2}",
    "fresh": f"panel panel+ash-light {ST0} {ST1} {ST2} {ST3} bone-shade+bone bone",
    "spike": f"void-2 panel {ST0} {ST1} {ST2} {ST3} bone-shade+bone",
    "chip": f"panel {ST0} {ST1} {ST2} {ST3} bone-shade+bone",
    "hot": "scab blood alarm alarm", "streak": f"{ST0} {ST1} {ST2}", "streak_r": "scab blood"}.items()}
FPS = {"cast": 14, "fly": 12, "armor": 14, "shed": 12}
HITF = {"cast": 3, "fly": 0, "armor": 6, "shed": 1}


def cells(raw, tape, k, w, h):
    get = lambda n: np.asarray(Image.open(raw / f"{n}_{tape}_{k}.png").convert("RGBA")).reshape(h, S, w, S, 4).swapaxes(1, 2).reshape(h, w, S * S, 4).astype(int)
    i, l = get("id"), get("lit")
    parts = {int(a): b for a, b in json.loads((raw / f"info_{tape}_{k}.json").read_text()).items()}
    ids = np.where(i[..., 3] > 128, i[..., 0] + 256 * i[..., 1], 0)
    mask = [a for a, b in parts.items() if b == "mask"]
    ids[np.isin(ids, mask)] = 0
    part, lum = np.zeros((h, w), int), np.zeros((h, w))
    thin = {a for a, b in parts.items() if b not in ("steel", "fresh")}
    for y, x in zip(*np.nonzero(ids.any(-1))):
        v, c = np.unique(ids[y, x][ids[y, x] > 0], return_counts=True)
        p = v[c.argmax()]
        if c.sum() < S * S * (.3 if p in thin else .5): continue
        part[y, x], lum[y, x] = p, l[y, x, ids[y, x] == p, 0].mean() / 255
    return part, lum, parts


def nb(a, dx, dy):
    o = np.zeros_like(a); h, w = a.shape[:2]
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def frame(raw, tape, k, c):
    part, lum, parts = cells(raw, tape, k, c["w"], c["h"])
    im = np.zeros((c["h"], c["w"], 4))
    armor = tape in ("armor", "shed")
    for p in np.unique(part[part > 0]):
        m, r = part == p, RAMP[parts[p]]
        t = np.clip((lum[m] - .16) / .74, 0, .999) * len(r)
        im[m] = np.c_[r[t.astype(int)], np.full(m.sum(), 255)]
    if armor:                                                  # linia między łuskami: ciemna komórka pod dolnym brzegiem
        up = nb(part, 0, 1)
        plate = np.isin(part, [a for a, b in parts.items() if b in ("steel", "fresh")])
        im[plate & (up != part) & (up > 0)] = [*C("void"), 255]
    solid = np.isin(part, [a for a, b in parts.items() if not b.startswith("streak")]) & (part > 0)
    ring = np.zeros_like(solid)
    for d in ((1, 0), (-1, 0), (0, 1), (0, -1)): ring |= nb(solid, *d)
    im[ring & (part == 0)] = [*C("void-deep"), 255]
    def dot(x, y, col):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < c["w"] and 0 <= y < c["h"]: im[y, x] = [*C(col), 255]
    rng = np.random.default_rng(11)
    if tape == "cast":                                         # iskry ze szczeliny kamienia
        for i in range(40):
            a, born, vx, vy = rng.uniform(-1, 1), int(rng.integers(0, 6)), rng.uniform(1, 3.4), rng.uniform(-3, -.6)
            age = k - born
            if not 0 <= age <= 3: continue
            s = 1 if a > 0 else -1
            dot(48 + a * 16 + s * vx * age, 48 + 5 * (1 - a * a) ** .5 + vy * age + .7 * age * age, ["bone", "bone-shade", "alarm", "blood"][age])
    if tape == "armor":                                        # iskry tam, gdzie łuska siada; potem błysk idzie po stali
        fresh = np.argwhere(np.isin(part, [a for a, b in parts.items() if b == "fresh"]))
        for i in range(16 if len(fresh) else 0):
            y, x = fresh[rng.integers(len(fresh))]
            dx = (1 if x > 40 else -1) * int(rng.integers(1, 4)); dot(x + dx, y - int(rng.integers(1, 4)), ["alarm", "bone", "blood"][i % 3])
        if k in (7, 8):
            y, x = np.mgrid[0:c["h"], 0:c["w"]]
            d = x + y * .6 - (52 if k == 7 else 84)
            st = np.isin(part, [a for a, b in parts.items() if b == "steel"]) & (np.abs(d) < 2.6) & (im[..., :3].sum(-1) > 180)
            im[st] = [*C(ST3), 255]
    return np.repeat(np.repeat(im.round().astype(np.uint8), 2, 0), 2, 1)


def main():
    raw, prev = Path(sys.argv[1]), Path(sys.argv[2])
    T = json.loads((raw / "tapes.json").read_text()); tapes = {}; fx = {}
    for t, c in T.items():
        fr = tapes[t] = [frame(raw, t, k, c) for k in range(c["n"])]
        name = f"ability_relic_mill_{t}.png"
        Image.fromarray(np.concatenate(fr, 1)).save(OUT / name, optimize=True)
        fx[t] = {"texture": f"res://assets/sprites/v3/roj/{name}", "frame_w": c["w"] * 2, "frame_h": c["h"] * 2, "frames": c["n"], "fps": FPS[t],
                 "anchor": [c["fx"] * 2, c["fy"] * 2], "hit_frame": HITF[t], "still": {"cast": 3, "fly": 0, "armor": 9, "shed": 8}[t], "scale": 1,
                 "layer": "mid" if t in ("armor", "shed") else "over", "loop": t == "fly", "filter": "nearest"}
    a, s = tapes["armor"], tapes["shed"]
    print("armor[9]==shed[0]:", (a[9] == s[0]).all(), "| zmiana 6→9 poza błyskiem (7,8):", int((a[6] != a[9]).any(-1).sum()))
    rgb = np.concatenate([f.reshape(-1, 4) for v in tapes.values() for f in v]); rgb = rgb[rgb[:, 3] > 0][:, :3].astype(int)
    print("złoto px:", int(((rgb[:, 0] > 110) & (rgb[:, 0] - rgb[:, 2] > 45) & (rgb[:, 1] - rgb[:, 2] > 18)).sum()))
    (prev / "fx_fragment.json").write_text(json.dumps({"_note": "Efekt umiejętności pułapki · ROBOCZE. armor: hold na przyklejonej pułapce przez czas buffa, potem shed; fly: flip dla lotu w lewo.",
        "tapes": fx, "params": {"fly_s": 0.35, "fly_arc": 60, "fly_delay_s": 0.2, "armor_overlap_s": 0.1}}, ensure_ascii=False, indent=2) + "\n")
    preview(tapes, T, prev)


FLOOR = (160, 750, 400, 990)
def preview(tapes, T, prev):
    fl = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/walka_v3/maszyny_zycie.png").convert("RGBA").crop(FLOOR)
    trap = lambda n: Image.open(OUT / f"{n}.png").convert("RGBA")
    X, Y = (90, 290, 490), 186                                 # stopy trzech pułapek
    names = ("trap_v3_horn_crusher", "trap_v3_relic_mill", "trap_v3_salt_pump")
    spr = [trap(n).resize((120, 120), 0) for n in names]
    work = trap("trap_v3_relic_mill_work")
    base = Image.new("RGBA", (580, 220))
    for x in range(0, 580, 240): base.paste(fl.crop((0, 0, 240, 220)), (x, 0))
    def put(im, t, k, x, y, flip=False):
        f = Image.fromarray(tapes[t][k]); ax, ay = T[t]["fx"] * 2, T[t]["fy"] * 2
        if flip: f = f.transpose(0); ax = f.width - ax
        im.alpha_composite(f, (0, 0)) if False else im.paste(f, (int(x - ax) // 2 * 2, int(y - ay) // 2 * 2), f)
    def shot(n):                                               # n = klatka 14/s od odpalenia
        im = base.copy()
        for j, x in enumerate(X):
            s = work.crop((240 * (n % 8), 0, 240 * (n % 8) + 240, 240)).resize((120, 120), 0) if j == 1 and n < 14 else spr[j]
            im.alpha_composite(s, (x - 60, Y - 113))
        for j, x in enumerate(X):
            st = 3 if j == 1 else 8
            if st <= n < 26: put(im, "armor", min(n - st, 9), x, Y)
            elif 26 <= n < 35: put(im, "shed", n - 26, x, Y)
        if n < 10: put(im, "cast", n, X[1], Y)
        if 3 <= n < 9:
            u = (n - 3) / 5
            for j, sg in ((0, -1), (2, 1)): put(im, "fly", n % 6, X[1] + sg * 200 * u, Y - 50 - 4 * 50 * u * (1 - u), sg < 0)
        return im.convert("RGB")
    gif = [shot(n).resize((1160, 440), 0) for n in range(38)]
    gif[0].save(prev / "podglad.gif", save_all=True, append_images=gif[1:], duration=70, loop=0)
    W = Image.new("RGB", (1740, 220 * 4 + 660 * 2 + 20), (27, 26, 29))
    for i, n in enumerate((1, 3, 5, 7, 9, 11, 13, 16, 27, 29, 31, 33)): W.paste(shot(n), (i % 3 * 580, i // 3 * 220))
    for i, n in enumerate((6, 20)): W.paste(shot(n).resize((1740, 660), 0), (0, 890 + i * 660))
    W.save(prev / "podglad.png")
    H = sum(v[0].shape[0] + 6 for v in tapes.values())
    A = Image.new("RGB", (1920, H), (44, 43, 55)); y = 0
    for v in tapes.values():
        f = Image.fromarray(np.concatenate(v, 1)); A.paste(f, (0, y), f); y += f.height + 6
    A.save(prev / "arkusz.png")


main()
