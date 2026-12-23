"""Klatki „Burzy” → taśmy gry: python3 pack.py <katalog z render.mjs> (z katalogu repo). Jeden kanał (L8, gamma 2) –
gra czyta z nich samą jasność, więc karta trzyma 1 bajt na piksel. Osmalenia: RGB (R sadza, G pęknięcia)."""
import sys
from pathlib import Path

from PIL import Image

RAW, OUT = Path(sys.argv[1]), Path("assets/sprites/v3/skill_bolt")
# taśma: (zestawy klatek, kolumny atlasu)
TAPES = {"bolt_%d" % i: ([f"bolt{i}"], 4) for i in range(4)}
TAPES |= {"hit": (["hit0", "hit1", "hit2"], 7), "arc": (["arc"], 4), "jump": (["jump"], 8),
    "crawl": (["crawl"], 2), "scorch": (["scorch"], 2)}

OUT.mkdir(parents=True, exist_ok=True)
total = 0
for name, (sets, cols) in TAPES.items():
    ims = [Image.open(f).convert("RGB" if name == "scorch" else "L") for s in sets for f in sorted((RAW / s).glob("*.png"))]
    w, h = ims[0].size
    sheet = Image.new(ims[0].mode, (w * cols, h * -(-len(ims) // cols)))
    for i, im in enumerate(ims):
        sheet.paste(im, (i % cols * w, i // cols * h))
    f = OUT / f"{name}.png"
    sheet.save(f, optimize=True)
    mem = sheet.width * sheet.height * len(sheet.getbands())
    total += mem
    print(f"{f} {sheet.size} klatek {len(ims)}, dysk {f.stat().st_size / 1e6:.2f} MB, karta {mem / 1e6:.1f} MB")
print(f"razem karta {total / 1e6:.1f} MB")
