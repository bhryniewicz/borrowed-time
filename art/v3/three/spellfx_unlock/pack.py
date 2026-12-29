#!/usr/bin/env python3
"""pack.py <rendery> [podgląd.png] [taśma,taśma…] – podmalówki z render.mjs → taśmy gry assets/sprites/v3/roj/spellfx_<taśma>.png.
Malowanie jak ikony (../../gen_icons_painted.py): tokeny w rampie materiału, lekki dither między tonami, kreska tuszu między częściami
i obrys `void`; piksel logiczny ×2. Świecące taśmy mają poświatę w trzech stopniach krycia, `fade` = ile ostatnich klatek się rozsypuje.
Uwaga: `at` w tapes.json jest w pikselach logicznych (kotwica w grze = at × 2)."""
import json
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1]))
from gen_icons_painted import NAMES, RAMPS, TOK, color  # noqa: E402

RAW = Path(sys.argv[1])
OUT = HERE.parents[3] / "assets/sprites/v3/roj"
SS = 4
BAYER = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + .5) / 16
SWAP = {"rat": {"cloth": "hide"}, "blame": {}, "storm": {"cloth": "brain", "red": "volt", "wood": "hide"},
        "bomb": {"cloth": "fire"}}
# żar wybuchu: smoła → krew → alarm → złoto → kość (barwa płaska, bez światła)
RAMPS["fire"] = [(0, "scab-deep"), (.22, "scab-dark"), (.34, "scab"), (.46, "blood"), (.58, "alarm"), (.70, "alarm+gold"), (.79, "gold"),
                 (.88, "gold+bone"), (.95, "bone")]
GLOW = {"rat_slash": "red", "rat_claw_a": "red", "rat_claw_b": "red", "blame_seal": "red", "blame_jolt": "red", "storm_charge": "red",
        "storm_brain_a": "red", "storm_brain_b": "red", "storm_brain_c": "red",
        "bomb_body": "red", "bomb_fall": "red", "bomb_warn": "red", "bomb_boom": "cloth", "bomb_scorch": "cloth", "bomb_jolt": "cloth"}
BARE = {"storm_charge", "rat_claw_a", "rat_claw_b", "rat_slash", "bomb_warn", "bomb_scorch", "bomb_jolt"}  # samo światło i rysy: bez obrysu
SOFT = {"rat_claw_a", "rat_claw_b", "blame_seal", "bomb_scorch", "bomb_warn"}  # leżą na posadzce: słabsza poświata


def frame(name, i, t):
    w, h = t["w"], t["h"]
    lum = np.asarray(Image.open(RAW / f"{name}_{i}_lum.png").convert("RGBA")).astype(np.float32)[..., 0] / 255
    ids = np.asarray(Image.open(RAW / f"{name}_{i}_id.png").convert("RGBA")).astype(int)
    on = ids[..., 3] > 127
    ramp, part = np.round(ids[..., 0] / 8).astype(int), np.round(ids[..., 1] / 8).astype(int)
    pool = lambda a: a.astype(np.float32).reshape(h, SS, w, SS).mean((1, 3))  # noqa: E731
    line = np.zeros(on.shape, bool)
    line[:, 1:] |= (part[:, 1:] != part[:, :-1]) & on[:, 1:] & on[:, :-1]
    line[1:] |= (part[1:] != part[:-1]) & on[1:] & on[:-1]
    line &= cv2.dilate((part == 29).astype(np.uint8), np.ones((5, 5), np.uint8)) == 0  # prąd bez kreski
    line = cv2.dilate(line.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0
    solid = pool(on) > .45
    cover = np.stack([pool(on & (ramp == j)) for j in range(len(NAMES))])
    pick, px = cover.argmax(0), np.zeros((h, w, 3), np.uint8)
    yy, xx = np.mgrid[:h, :w]
    d = (BAYER[yy % 4, xx % 4] - .5) * .07
    swap = SWAP[name.split("_")[0]]
    for j in np.unique(pick[solid]):
        v = pool(np.where(ramp == j, lum, 0) * on) / np.maximum(cover[j], 1e-3) * 1.04 + d
        for start, tok in RAMPS[swap.get(NAMES[j], NAMES[j])]:
            px[(pick == j) & (v >= start)] = color(tok)
    if name not in BARE:
        px[solid & (pool(line & on) > .5)] = TOK["void"]
    if t.get("fade") and i >= t["frames"] - t["fade"]:  # rozsypuje się ditherem, od brzegu do środka
        k = (i - (t["frames"] - t["fade"]) + 1) / (t["fade"] + 1)
        solid &= BAYER[yy % 4, xx % 4] > k
    img = np.dstack([px, solid.astype(np.uint8) * 255])
    if name not in BARE:
        ring = (cv2.dilate(solid.astype(np.uint8), np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]], np.uint8)) > 0) & ~solid
        img[ring] = (*TOK["void"], 255)
    if name == "bomb_scorch":  # sadza przepuszcza kamień: słabiej na obrzeżu, brzeg strzępi dither
        soot = solid & (pick != NAMES.index("cloth"))
        inner = cv2.distanceTransform(solid.astype(np.uint8), cv2.DIST_L2, 5)
        img[soot & (inner < 14 * BAYER[yy % 4, xx % 4]), 3] = 0
        img[soot & (img[..., 3] > 0), 3] = 150
        img[soot & (pick == NAMES.index("ink")) & (img[..., 3] > 0), 3] = 205
    if name in GLOW:
        lit = (pick == NAMES.index(GLOW[name])) & solid
        g = cv2.GaussianBlur(lit.astype(np.float32), (0, 0), 3.2) * 2 + (BAYER[yy % 4, xx % 4] - .5) * .05
        edge = np.minimum(np.minimum(yy, h - 1 - yy), np.minimum(xx, w - 1 - xx))
        g *= np.clip(edge / 5, 0, 1)
        tok = TOK["volt-dark" if swap.get("red") == "volt" else "scab" if name in SOFT else "blood"]
        for lo, a in ((.10, 45), (.24, 85), (.42, 130)):
            img[(g > lo) & (img[..., 3] == 0)] = (*tok, a)
            img[(g > lo) & (img[..., 3] < a)] = (*tok, a)
    return Image.fromarray(img, "RGBA").resize((w * 2, h * 2), Image.NEAREST)


def main():
    tapes = json.loads((HERE / "tapes.json").read_text())
    only = sys.argv[3].split(",") if len(sys.argv) > 3 else list(tapes)
    rows = []
    for name in only:
        t = tapes[name]
        fr = [frame(name, i, t) for i in range(t["frames"])]
        w, h, cols = t["w"] * 2, t["h"] * 2, t["cols"]
        sheet = Image.new("RGBA", (w * cols, h * -(-len(fr) // cols)))
        for i, f in enumerate(fr):
            sheet.paste(f, (i % cols * w, i // cols * h))
        sheet.save(OUT / f"spellfx_{name}.png", optimize=True)
        print(name, sheet.size)
        rows.append(sheet)
    if len(sys.argv) > 2 and sys.argv[2] != "-":
        s = Image.new("RGB", (max(r.width for r in rows), sum(r.height + 6 for r in rows)), TOK["panel"])
        y = 0
        for r in rows:
            s.paste(r, (0, y), r)
            y += r.height + 6
        s.save(sys.argv[2])


if __name__ == "__main__":
    main()
