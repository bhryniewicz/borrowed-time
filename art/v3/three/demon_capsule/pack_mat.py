"""Matowe wersje pokazu złapanego demona: klatki z `render.mjs --mat=mat_bN` → taśmy OBOK obecnych (nie są podpięte w grze).
python3 -B pack_mat.py b1 DIR ; python3 -B pack_mat.py b2 DIR ; potem import Godota.
Wyjście: assets/anim/reels_drum_prize/survivor_bN[_glow].webp + .tres, wpisy `reel_drum_prize_survivor_bN[_glow]` w manifeście.
Cięcie klatek, układ arkusza i zdarzenia – z pack.py; postproces – mat_post.py z presetu."""
import json
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

import mat_post
import pack


def straight(a):
    """RGBA przemnożone przez alfę → barwa prosta; pod przezroczystością barwa sąsiadów (bez obwódek przy filtrze liniowym)."""
    al = a[..., 3].copy()
    al[al < 1.5 / 255] = 0
    c, w = a[..., :3] / np.maximum(al, 1e-4)[..., None], (al > 0).astype(np.float32)
    soft = cv2.GaussianBlur(c * w[..., None], (0, 0), 3) / np.maximum(cv2.GaussianBlur(w, (0, 0), 3), 1e-3)[..., None]
    return (np.dstack([np.where(w[..., None] > 0, c, soft), al]) * 255).round().clip(0, 255).astype(np.uint8)


def body(path, size, preset):
    a = np.asarray(Image.open(path).convert("RGBA")).astype(np.float32) / 255
    a[..., :3] *= a[..., 3:]
    return straight(mat_post.finish(a, size, preset))


def main():
    v, raw = sys.argv[1], Path(sys.argv[2])
    name, preset = f"mat_{v}", mat_post.preset(f"mat_{v}")
    ev = json.loads((raw / "events.json").read_text())
    keep = [i for i in range(ev.pop("end")) if i not in pack.CUT]
    base = {e["id"]: e for e in json.loads((pack.ROOT / "data/assets.json").read_text())["assets"]}
    for src, t in pack.TAPES.items():
        k, size = src.replace("survivor", f"survivor_{v}"), t["size"]
        p = {"body": lambda i: body(raw / f"{i:03d}_body.png", size, preset), "glow": lambda i: pack.load(raw / f"{i:03d}_glow.png", size, 0)}[t["src"]]
        fr = [p(i) for i in keep]
        regs, high = pack.layout(fr)
        sheet = np.zeros((high, pack.WIDE, 4), np.uint8)
        for f, (x, y, x0, y0, w, h) in zip(fr, regs):
            sheet[y:y + h, x:x + w] = f[y0:y0 + h, x0:x0 + w]
        out = pack.ROOT / pack.DIR / f"{k}.webp"
        Image.fromarray(sheet).save(out, quality=t["q"], alpha_quality=95, method=5, exact=True)
        pack.tres(k, regs, size)
        imp = pack.ROOT / pack.DIR / f"{k}.webp.import"
        if not imp.exists():  # te same ustawienia importu (BC7), bez cudzego uid
            s = (pack.ROOT / pack.DIR / f"{src}.webp.import").read_text()
            imp.write_text("[remap]\n\nimporter=\"texture\"\ntype=\"CompressedTexture2D\"\n\n[params]\n" + s.split("[params]\n", 1)[1])
        e = dict(base[f"reel_drum_prize_{src}"])
        e.update({"id": f"reel_drum_prize_{k}", "file": f"{pack.DIR}/{k}.webp", "frames": len(keep), "spriteframes": f"{pack.DIR}/{k}.tres", "animations": [k],
                  "status": "placeholder", "source": f"three.js: art/v3/three/demon_capsule/ (preset {name})",
                  "note": f"PRÓBA do wyboru autora, nie podpięta w grze: `reel_drum_prize_{src}` w wersji matowej – {preset['opis']}"})
        pack.manifest(e)
        print(k, sheet.shape[1::-1], len(keep), "kl.", f"{out.stat().st_size / 1e6:.2f} MB, BC7 {sheet.size / 4 / 1e6:.1f} MB")


main()
