"""Tnie arkusz ikon perków z generatora (art/v3/src/perk_icons_wzorzec.png, tło-klucz magenta, siatka 4×8)
na ikony 128×128 (ilustracje, filtr liniowy – bez kwantyzacji do palety). Stare pliki: art/v3/src/perk_icons_stare/.
Użycie: python3 art/v3/cut_perk_icons.py [katalog_wyjścia]"""
import sys

import numpy as np
from PIL import Image

SHEET = "art/v3/src/perk_icons_wzorzec.png"
OUT = "assets/sprites/scar_tree/icons"
SIZE, PAD = 128, 10
CELLS = [
    None, "borrowed_minute", "careful_hands", "chalk_outline", "chapel_key", "cheap_envelopes", "clockwork_heart",
    "deep_reserve", "deeper_pockets", "fifth_slot", "free_reroll", "longer_queue", "masters_workshop", "mercy_ledger",
    "one_more_chance", "one_stays", "open_door", "pact_of_flesh", "pact_of_hours", "pact_of_the_flock",
    "prayer_bones", "quartz_seed", "quick_recruit", "richer_damned", "ripe_sinners", "sand_reserve", "scrap_stash",
    "slow_grains", "steady_hand", "third_hand", "turned_glass", None,
]


def main(out: str) -> None:
    a = np.asarray(Image.open(SHEET).convert("RGB")).astype(float)
    dist = np.sqrt(((a - a[2, 2]) ** 2).sum(axis=2))
    alpha = np.clip((dist - 70.0) / 90.0, 0.0, 1.0)
    edge = (alpha < 1.0)[..., None]
    rgb = np.where(edge, a * 0.25 + np.array([27.0, 26.0, 29.0]) * 0.75, a)  # brzeg bez poświaty klucza
    h, w = alpha.shape
    for i, name in enumerate(CELLS):
        if name is None:
            continue
        y0, y1, x0, x1 = (i // 8) * h // 4, (i // 8 + 1) * h // 4, (i % 8) * w // 8, (i % 8 + 1) * w // 8
        ys, xs = np.where(alpha[y0:y1, x0:x1] > 0.5)
        box = (x0 + xs.min(), y0 + ys.min(), x0 + xs.max() + 1, y0 + ys.max() + 1)
        cell = np.dstack([rgb[box[1]:box[3], box[0]:box[2]], alpha[box[1]:box[3], box[0]:box[2]] * 255.0])
        t = Image.fromarray(cell.astype(np.uint8), "RGBA")
        k = (SIZE - 2 * PAD) / max(t.size)
        t = t.resize((max(1, round(t.width * k)), max(1, round(t.height * k))), Image.LANCZOS)
        im = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
        im.alpha_composite(t, ((SIZE - t.width) // 2, (SIZE - t.height) // 2))
        im.save(f"{out}/icon_perk_{name}.png")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else OUT)
