#!/usr/bin/env python3
"""Wspólny arkusz kulminacji wariantów v6: proba_warianty.png (PL u góry, EN niżej) + klatki ruchu (proba_warianty_ruch.png)."""
import os
import subprocess

from PIL import Image, ImageDraw, ImageFont

from common import OUTDIR, F_SUB

NAMES = {"A": "A · KARTA WYROKU", "B": "B · EMBLEMAT + PUNCH", "C": "C · CUT-IN + KARTA"}
CROP = (80, 40, 1340, 860)
SC = 0.6
f = ImageFont.truetype(F_SUB, 30)
cw, ch = int((CROP[2] - CROP[0]) * SC), int((CROP[3] - CROP[1]) * SC)
S = Image.new("RGB", (cw * 3 + 40, (ch + 50) * 2 + 10), (13, 12, 15))
d = ImageDraw.Draw(S)
for i, v in enumerate("ABC"):
    for r, suf in enumerate(("", "_en")):
        im = Image.open(os.path.join(OUTDIR, f"proba_wariant_{v}{suf}.png")).crop(CROP).resize((cw, ch), Image.LANCZOS)
        x, y = 10 + i * (cw + 10), r * (ch + 50) + 50
        S.paste(im, (x, y))
        d.text((x + 6, y - 42), NAMES[v] + (" (EN)" if suf else " (PL)"), font=f, fill=(243, 216, 216))
S.save(os.path.join(OUTDIR, "proba_warianty.png"))

# klatki ruchu z filmów
TS = [0.3, 0.5, 0.7, 0.85, 1.0, 1.2, 2.2, 3.05, 3.2]
fw, fh = 420, 272
R = Image.new("RGB", (fw * len(TS), (fh + 30) * 3), (13, 12, 15))
dr = ImageDraw.Draw(R)
fs = ImageFont.truetype(F_SUB, 20)
tmp = os.path.join(OUTDIR, "v6tmp", "_fr.png")
for i, v in enumerate("ABC"):
    for j, t in enumerate(TS):
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-ss", str(t), "-i", os.path.join(OUTDIR, f"proba_wariant_{v}.mp4"),
                        "-frames:v", "1", tmp], check=True)
        im = Image.open(tmp).crop(CROP).resize((fw, fh), Image.LANCZOS)
        R.paste(im, (j * fw, i * (fh + 30) + 30))
        dr.text((j * fw + 6, i * (fh + 30) + 4), f"{v}  t={t:.2f}s", font=fs, fill=(243, 216, 216))
R.save(os.path.join(OUTDIR, "proba_warianty_ruch.png"))
print("ok")
