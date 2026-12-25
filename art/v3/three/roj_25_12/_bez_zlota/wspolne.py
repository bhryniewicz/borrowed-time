"""Wspólne: tokeny, odczyt, wykrywanie złota i starego błękitu, kopia „przed” do kontroli."""
import json
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
SRC = ROOT / "assets/sprites/v3/roj"
C = {t["name"]: np.array([int(t["value"][i:i + 2], 16) for i in (1, 3, 5)], float)
     for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}


def steel(t):
    """Jasna szarość metalu między `ash-light` a `bone`, schłodzona – ten sam wzór co w pack.py pułapek v3."""
    c = C["ash-light"] + (C["bone"] - C["ash-light"]) * t
    return c.mean() + (c - c.mean()) * .35 + np.array([-2, -1, 3]) * (t < .95)


def load(p):
    return np.asarray(Image.open(p).convert("RGBA")).astype(float)


def hsv(a):
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    mx, mn = a[..., :3].max(-1), a[..., :3].min(-1)
    return np.degrees(np.arctan2(np.sqrt(3) * (g - b), 2 * r - g - b)) % 360, (mx - mn) / np.maximum(mx, 1), mx


def gold(a, smin=.2, vmin=30):
    """Złoto, ciemne złoto i mieszanki (odcień 20–62°); czerwień, ciało i kość mają odcień ~0°."""
    h, s, v = hsv(a)
    return (a[..., 3] > 0) & (h > 20) & (h < 62) & (s > smin) & (v > vmin)


def old_blue(a):
    """Stary błękit #6aa9d8 / #325a82 i mieszanki (odcień 188–208,5°; nowy volt ma 211°, volt-dark 215°)."""
    h, s, v = hsv(a)
    ex = np.zeros(h.shape, bool)
    for c in ((106, 169, 216), (50, 90, 130)):
        ex |= np.abs(a[..., :3] - c).max(-1) <= 3
    return (a[..., 3] > 0) & (ex | ((h > 188) & (h < 208.5) & (s > .3) & (v > 60)))


def save(a, p):
    Image.fromarray(np.rint(a).clip(0, 255).astype(np.uint8), "RGBA").save(p, optimize=True)
