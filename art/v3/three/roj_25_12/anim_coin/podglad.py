"""python3 podglad.py <katalog>  – podglad.png i podglad.gif (taśmy z gry na `void` i na posadzce, 1:1 i ×3)."""
import sys
from pathlib import Path

from PIL import Image

import pack as K

FLOOR = "/tmp/claude-0/s/944135267093/scratchpad/poprawki/walka_v3/maszyny_zycie.png"
BG = tuple(K.LUT[1])


def load(k, w, h, cols):
    im = Image.open(K.OUT / f"anim_coin_{k}.png").convert("RGBA")
    return [im.crop((i % cols * w, i // cols * h, i % cols * w + w, i // cols * h + h)) for i in range(len(K.SPEC[k][4]))]


def main():
    d = Path(sys.argv[1])
    I, W, P = load("idle", 84, 84, 17), load("win", 144, 144, 10), load("pile", 220, 160, 8)
    print("wygrana: ostatnia klatka = pierwsza:", I[0].tobytes() == W[0].crop((30, 30, 114, 114)).tobytes(),
          W[0].tobytes() == W[58].tobytes())
    fl = Image.open(FLOOR).convert("RGBA")
    cx, cy = fl.width // 3, fl.height // 2
    g = Image.new("RGBA", (1900, 1400), BG)
    g.paste(fl.crop((cx, cy - 170, cx + 760, cy + 170)).resize((1900, 850)), (0, 550))
    for y in (10, 560):
        for i, f in enumerate([I[0], I[4], I[11], I[13]]):
            g.alpha_composite(f, (10 + i * 90, y))
        for i, f in enumerate([W[9], W[14], W[22], W[36]]):
            g.alpha_composite(f, (380 + i * 150, y))
        for i, f in enumerate([P[0], P[21], P[38]]):
            g.alpha_composite(f, (1000 + i * 230, y))
        g.alpha_composite(I[12].resize((252, 252), 0), (10, y + 180))
        g.alpha_composite(W[13].resize((432, 432), 0), (280, y + 110))
        g.alpha_composite(P[38].resize((660, 480), 0), (1150, y + 90))
        g.alpha_composite(W[40].resize((432, 432), 0), (720, y + 110))
    g.convert("RGB").save(d / "podglad.png")
    seq, ms = [], []
    n = 90                                               # 3 s, 30 kl./s co drugą klatkę
    ends = [sum(K.IDLE_T[:i + 1]) / 100 for i in range(17)]
    for t in range(0, n, 2):
        s = Image.new("RGBA", (1000, 480), BG)
        ti = (3.6 + t / 30) % ends[-1]
        i = next(j for j, e in enumerate(ends) if ti < e)
        s.alpha_composite(I[i].resize((168, 168), 0), (20, 0))
        s.alpha_composite(W[min(t, 58)].resize((288, 288), 0), (10, 180))
        p = t if t < 38 else 38 if t < 70 else min(44, t - 70 + 38)
        s.alpha_composite(P[p].resize((660, 480), 0), (330, 0))
        seq.append(s.convert("RGB")); ms.append(60 if t % 6 else 70)
    seq[0].save(d / "podglad.gif", save_all=True, append_images=seq[1:], duration=ms, loop=0)


main()
