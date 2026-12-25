#!/usr/bin/env python3
"""Pompa Solna v3 (kolory z 25.12): python3 pack.py <surowe> [katalog podglądu] → assets/sprites/v3/roj/trap_v3_salt_pump{,_idle,_work}.png

Kopia `anim_trap_salt_pump/pack.py` – ta sama bryła i klatki, inne rampy: mosiądz → cyna, proporzec → bordo, bez złota.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
N, S, PX = 120, 8, 2


def mix(a, b, t=.5):
    return C[a] * (1 - t) + C[b] * t


IRON = [C["iron-shadow"], C["void"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light"), C["ash-light"], mix("ash-light", "flesh-dark", .45)]
RAMP = {
    "iron": IRON, "dark": [C["void-deep"]] + IRON[:6],
    "tank": IRON[1:] + [mix("ash-light", "flesh-dark", .75)],
    "stone": [C["iron-shadow"], C["pause-stripe"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light", .6)],
    "wood": [C["iron-shadow"], C["void"], mix("void-2", "scab-deep"), mix("wall-seam", "scab-dark", .4), mix("panel", "scab-dark", .35), mix("ash-light", "scab-dark", .3)],
    "tin": [C["void"], C["panel"], C["ash-light"], mix("ash-light", "bone", .12), mix("ash-light", "bone", .25), mix("ash-light", "bone", .36)],
    "salt": [C["ash-light"], C["flesh-dark"], C["flesh"], C["bone-shade"], mix("bone-shade", "bone"), C["bone"]],
    "cross": [C["flesh-dark"], C["flesh"], C["bone-shade"], C["bone"]],
    "cloth": [C["scab-deep"], C["scab-dark"], mix("scab-dark", "scab"), mix("scab-dark", "scab", .8), C["scab"]],
    "glow": [C["blood"], C["alarm"], C["alarm"]], "needle": [C["iron-shadow"]], "sigil": [C["scab-deep"]],
    "smear": [C["ash-light"], mix("ash-light", "bone", .25)],
}
PARTS = {1: "stone", 2: "stone", 3: "wood", 4: "iron", 5: "tank", 6: "tank", 7: "iron", 8: "cross", 9: "iron", 10: "iron", 11: "tin",
         12: "iron", 13: "iron", 14: "glow", 15: "iron", 16: "cloth", 17: "sigil", 18: "salt", 19: "salt", 20: "cross", 21: "needle",
         22: "iron", 23: "iron", 24: "needle", 25: "tin", 26: "smear"}
# części zlane z podłożem: bez linii między nimi
FUSED = {(5, 24), (8, 24), (5, 8), (18, 19), (16, 17), (20, 21), (7, 23), (14, 15), (12, 13), (13, 26), (25, 26)}


def shift(a, dx, dy, fill=0):
    o = np.full_like(a, fill)
    h, w = a.shape[:2]
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def blocks(a):
    return a.reshape(N, S, N, S, -1).swapaxes(1, 2).reshape(N, N, S * S, -1)


def noise(cx, cy, seed):
    """Gładki szum o oczku cx×cy komórek, -1..1."""
    g = np.random.default_rng(seed).random((N // cy + 3, N // cx + 3)).astype(np.float32)
    im = Image.fromarray(g).resize((g.shape[1] * cx, g.shape[0] * cy), Image.BICUBIC)
    return np.asarray(im)[:N, :N] * 2 - 1


def load(raw, i):
    f = lambda k: blocks(np.asarray(Image.open(raw / f"{k}_{i:03d}.png").convert("RGBA")).astype(float))
    idm, nrm, lit = f("id"), f("nrm"), f("lit")
    ids = np.where(idm[..., 3] > 128, idm[..., 0], 0).astype(int)
    cnt = np.stack([(ids == p).sum(2) for p in range(27)], -1).astype(float)
    cnt[..., 1:] *= 1.0
    for p in (13, 17, 21, 22, 23, 24, 26):                          # drobiazgi nie giną w głosowaniu
        cnt[..., p] *= 1.7
    cnt[..., 0] *= .9
    part = cnt.argmax(-1)
    m = (ids == part[..., None]).astype(float)
    k = np.maximum(m.sum(2), 1)
    avg = lambda a: (a * m).sum(2) / k
    return part, avg(idm[..., 1]) / 255 * 120, avg(lit[..., 0]) / 255, np.stack([avg(nrm[..., c]) / 127.5 - 1 for c in range(3)], -1)


MOVING = [13, 14, 16, 17, 18, 19, 21, 25, 26]
# żar: rozmiar rdzenia, promień i siła odblasku (schodkami; w spoczynku pulsuje samo okienko)
GLOW = [(3, 1.2, 14, .45), (3.4, 1.4, 14, .45), (4, 1.8, 14, .45), (4.5, 2.2, 14, .45), (4, 1.8, 14, .45), (3.4, 1.4, 14, .45),
        (3, 1.2, 14, .45), (3.4, 1.4, 14, .45), (4, 1.8, 16, .5), (4.5, 2.2, 18, .55), (5.5, 3, 21, .65), (5, 2.6, 19, .6), (4.5, 2.2, 18, .55), (3.6, 1.6, 16, .5)]
JET = (9, 10, 11, 12)
FLOW = [0, 4, 8, 12, 16, 20, 0, 3, 6, 6, 12, 18, 24, 27]      # przesuw ziarna strumienia (okres 24 = 0)


def cells(raw):
    """Klatki po głosowaniu; nieruchome komórki dostają światło/głębokość/normalną z klatki 0."""
    fs = [load(raw, i) for i in range(14)]
    p0, z0, l0, n0 = fs[0]
    for k, (p, z, l, n) in enumerate(fs):
        same = (p == p0) & ~np.isin(p, MOVING)
        fs[k] = (p, np.where(same, z0, z), np.where(same, l0, l), np.where(same[..., None], n0, n))
    return fs


def paint(fs, i):
    part, z, lit, n = fs[i]
    rest = fs[0][0]
    core_r, hot_r, rad, power = GLOW[i]
    on = part > 0
    y, x = np.mgrid[0:N, 0:N]
    metal = np.isin(part, [4, 5, 6, 7, 9, 10, 12, 13, 15])
    v = np.clip(lit * .78 + .30 * np.clip(n @ np.array([-.55, .6, .58]), 0, 1) - .05, 0, 1)
    # zacieki na płaszczu (pionowe), kucie na żelazie, wyszczerbienia kamienia
    v += np.where(part == 5, .10 * noise(3, 22, 5) + .05 * noise(4, 4, 6), 0)
    v += np.where(metal & (part != 5), .07 * noise(4, 3, 7), 0)
    v += np.where(np.isin(part, [1, 2]), .11 * noise(6, 4, 8), 0) + np.where(part == 3, .10 * noise(2, 9, 9), 0)
    v += np.where(np.isin(part, [18]), .22 * np.random.default_rng(3).random((N, N)) - .11, 0)
    grain = np.random.default_rng(4).random((N, N))
    s0 = np.where((rest == 19).any(1))[0].min()
    if FLOW[i] % 24:
        grain = np.roll(grain[s0 - 2:s0 + 22], FLOW[i], 0)[np.clip(np.arange(N) - s0 + 2, 0, None) % 24]
    if i in JET:                                                # pod ciśnieniem ziarno rozciąga się w smugi
        grain = np.random.default_rng(40).random((1, N)) * .65 + .35 * grain
    v += np.where(part == 19, (.5 if i in JET else .28) * (grain - .5) + .2, 0)
    ph = 2 * np.pi * (i / 6 if i < 6 else (i - 6) / 8)
    v += np.where((part == 16) & (x > 88), .10 * (np.sin(ph - y * .28) - np.sin(-y * .28)), 0)
    v = np.where(part == 5, v - .16 * np.clip((y - 62) / 30, 0, 1), v)          # dół zbiornika tonie w cieniu
    v = np.where(part == 6, v * .74, np.where(part == 8, np.maximum(v, .62), v))   # kopuła ciemniejsza, krzyż czysty
    # okap: cień tuż pod częścią wyraźnie bliższą
    for d in (1, 2, 3):
        zq, pq = shift(z, 0, d), shift(part, 0, d)
        v -= np.where((pq > 0) & (pq != part) & (zq - z > 1.2) & ~np.isin(part, [18, 19, 14]) & ~np.isin(pq, [8, 18, 19]), .07, 0)
    rgb = np.zeros((N, N, 3))
    for p in np.unique(part[on]):
        r, m = np.array(RAMP[PARTS[p]]), part == p
        rgb[m] = r[np.clip((v[m] * len(r)).astype(int), 0, len(r) - 1)]
    # fugi bloków podestu
    front = (part == 1)
    y0 = np.where(front.any(1))[0].min() if front.any() else 0
    row = (y - y0) // 7
    seam = front & (((y - y0) % 7 == 6) | ((x + row * 6) % 13 == 0))
    rgb[seam] = C["iron-shadow"]
    # linie między częściami (na dalszej) i jasny brzeg od światła
    ln = np.zeros((N, N), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q, zq = shift(part, dx, dy), shift(z, dx, dy)
        d = on & (q > 0) & ((q != part) & (zq > z + .3) | (zq > z + 5))
        for a, b in FUSED:
            d &= ~(np.isin(part, [a, b]) & np.isin(q, [a, b])) | (zq > z + 5)
        ln |= d
    ln &= ~np.isin(part, [18, 19])
    solid = on & ~ln
    edge = ~solid
    rim = metal & solid & (shift(edge, 1, 0, True) | shift(edge, 0, 1, True)) & (v > .42)
    rgb[rim] = np.maximum(rgb[rim], mix("ash-light", "flesh-dark", .5))
    tin = np.isin(part, [11, 25]) & solid & (shift(edge, 1, 0, True) | shift(edge, 0, 1, True)) & (v > .5)
    rgb[tin] = mix("ash-light", "bone", .62)                    # blik cyny: jaśniejszy niż brzeg żelaza
    riv = (part == 23) & solid & (v > .4)
    rgb[riv] = C["flesh-dark"]
    # żar okienka i odbite światło soli
    g = part == 14
    if g.any():
        gy, gx = y[g].mean(), x[g].mean()
        d = np.hypot(x - gx, (y - gy) * 1.1)
        core = np.clip(1 - d / 5, 0, 1)
        rgb[g] = (C["blood"] + (C["alarm"] - C["blood"]) * (d[g] < core_r)[:, None])
        hot = g & (d < hot_r)
        rgb[hot] = C["alarm"] * .7 + C["bone"] * .3
        k = np.floor(np.clip(1 - d / rad, 0, 1) * 5) / 5 * power
        k = np.where(solid & ~g & ~np.isin(part, [8, 16]), k, 0)[..., None]
        rgb = rgb * (1 - k) + (C["scab"] * .75 + C["blood"] * .25) * k
    s = rest == 19                                              # odblask soli stały: bez migotania podestu
    if s.any():
        d = np.abs(x - x[s].mean()) + np.clip(y[s].min() - y, 0, None) * 1.5
        k = np.floor(np.clip(1 - d / 22, 0, 1) * 4) / 4 * .22
        k = np.where(solid & np.isin(part, [2, 3, 5, 9]) & (y > y[s].min() - 6), k, 0)[..., None]
        rgb = rgb * (1 - k) + C["flesh-dark"] * k
    rgb[ln] = C["void-deep"]
    out = np.zeros((N, N, 4), np.uint8)
    out[..., :3] = np.clip(np.round(rgb), 0, 255)
    out[..., 3] = on * 255
    ring = np.zeros_like(on)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ring |= shift(on, dx, dy, False)
    out[ring & ~on] = (*C["void-deep"], 255)
    return Image.fromarray(out).resize((N * PX, N * PX), Image.NEAREST)


def preview(idle, work, to):
    """Góra: stara i nowa 240 px i 120 px na posadzce; dół: klatki pracy stara / nowa; spoczynek nowa."""
    board = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/pulapki_v2/01_plansza_spoczynek.png").convert("RGBA")
    floor = board.crop((30, 570, 440, 830))
    old = {n: Image.open(OUT / f"anim_trap_salt_pump_{n}.png").convert("RGBA") for n in ("idle", "work")}
    out = Image.new("RGBA", (1920, 1300), "#1b1a1d")
    for k, im in enumerate((old["idle"].crop((0, 0, 240, 240)), idle[0])):
        bg = floor.copy()
        bg.alpha_composite(im, (10, 10))
        bg.alpha_composite(im.convert("RGBa").resize((120, 120), Image.LANCZOS).convert("RGBA"), (270, 130))
        out.paste(bg.resize((820, 520), Image.NEAREST), (k * 840, 0))
    out.alpha_composite(old["work"], (0, 540))
    for f, im in enumerate(work):
        out.alpha_composite(im, (f * 240, 790))
    for f, im in enumerate(idle):
        out.alpha_composite(im, (f * 240, 1040))
    out.convert("RGB").save(to / "podglad.png")


def check(sheets):
    """(a) brak złota, (b) alfa jak w pierwszej wersji, (c) licznik niebieskich/zielonych, + co się zmieniło."""
    golds = [tuple(int(TOK[t][i:i + 2], 16) for i in (1, 3, 5)) for t in ("gold", "gold-dark")]
    for name, im in sheets.items():
        a = np.asarray(im).astype(int)
        o = np.asarray(Image.open(OUT / {"": "trap_salt_pump.png"}.get(name, f"anim_trap_salt_pump{name}.png")).convert("RGBA")).astype(int)
        vis = a[..., 3] > 0
        cnt = lambda q: int((q & vis).sum())
        rr, gg, bb = a[..., 0], a[..., 1], a[..., 2]
        exact = sum(cnt((a[..., :3] == g).all(-1)) for g in golds)
        near = cnt((gg > bb + 6) & (rr > bb + 15))              # odcień żółto-brązowy, także mieszanki
        onear = int(((o[..., 1] > o[..., 2] + 6) & (o[..., 0] > o[..., 2] + 15) & (o[..., 3] > 0)).sum())
        diff = (a != o).any(-1)
        print(name or "spoczynek", im.size, "| złoto", exact, "| odcień złoty", near, f"(było {onear})", "| alfa identyczna",
              np.array_equal(a[..., 3], o[..., 3]), "| niebieskie", cnt(bb > np.maximum(rr, gg) + 40),
              "zielone", cnt(gg > np.maximum(rr, bb) + 15), "| zmienione px", int(diff.sum()), "z", cnt(vis))


if __name__ == "__main__":
    fs = cells(Path(sys.argv[1]))
    ims = [paint(fs, i) for i in range(14)]
    idle, work = ims[:6], ims[6:]
    sheets = {"": idle[0]}
    for name, st in (("_idle", idle), ("_work", work)):
        sheets[name] = Image.new("RGBA", (240 * len(st), 240))
        for f, im in enumerate(st):
            sheets[name].paste(im, (240 * f, 0))
    for name, im in sheets.items():
        im.save(OUT / f"trap_v3_salt_pump{name}.png", optimize=True)
    check(sheets)
    if len(sys.argv) > 2:
        preview(idle, work, Path(sys.argv[2]))
