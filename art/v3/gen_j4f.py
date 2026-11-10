"""Pakiet J4-F (Piwnica v3 J4 – pole, rama, dolny pas): grafiki z paczki v3 (~/Downloads/borrowed-time-v3-game).
Użycie: python3 art/v3/gen_j4f.py <katalog paczki v3> <katalog repo>
Ilustracje v3 (D175): RGBA, antyaliasing, filtr liniowy w grze (manifest_J4F.json)."""
import sys
from collections import deque
from pathlib import Path
from PIL import Image, ImageDraw

V3 = Path(sys.argv[1])
OUT = Path(sys.argv[2]) / "assets/sprites/v3/j4f"
OUT.mkdir(parents=True, exist_ok=True)
UI = V3 / "assets/UI"

INK = (0, 0, 0, 255)
FLESH_DARK = (138, 106, 108, 255)


def disc():
    """Tarcza przycisku Ręki 288×288 (2×): obrys ink, pierścień flesh-dark, ink, wnętrze z winietą scab."""
    ss = 4
    n = 288 * ss
    img = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = n / 2

    def circ(r, col):
        d.ellipse((c - r * ss, c - r * ss, c + r * ss, c + r * ss), fill=col)

    circ(144, INK)
    circ(136, FLESH_DARK)
    circ(128, INK)
    steps = 40
    for i in range(steps):  # winieta: krawędź (58,33,38) → środek void-2 (36,35,42)
        t = i / (steps - 1)
        r = 122 * (1 - t) + 2
        col = tuple(int(a * (1 - t) + b * t) for a, b in zip((58, 33, 38), (36, 35, 42))) + (255,)
        circ(r, col)
    img.resize((288, 288), Image.LANCZOS).save(OUT / "hand_disc.png")


def card_back():
    """Rewers karty z wachlarza (środkowa karta hand-fan-button.png): 104×156 + cień 4 px."""
    im = Image.open(UI / "hand-fan-button.png").convert("RGBA").crop((92, 40, 200, 200))
    px = im.load()
    for x in range(108):
        for y in range(160):
            if (x >= 104 and y < 4) or (y >= 156 and x < 4):
                px[x, y] = (0, 0, 0, 0)
    im.save(OUT / "hand_card_back.png")


def flood_cut(src, dst, is_bg):
    """Wycina tło (flood fill od krawędzi po pikselach `is_bg`) → alfa 0."""
    im = Image.open(src).convert("RGBA")
    w, h = im.size
    px = im.load()
    seen = set()
    q = deque([(x, 0) for x in range(w)] + [(x, h - 1) for x in range(w)] + [(0, y) for y in range(h)]
              + [(w - 1, y) for y in range(h)])
    while q:
        x, y = q.popleft()
        if (x, y) in seen or not (0 <= x < w and 0 <= y < h):
            continue
        seen.add((x, y))
        if not is_bg(px[x, y]):
            continue
        px[x, y] = (0, 0, 0, 0)
        q.extend([(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)])
    im.save(dst)


def close_card():
    """Karta zamknięcia Ręki (czerwona karta z X, close-x.png 128×172) – tło-poświata wycięte."""
    flood_cut(UI / "close-x.png", OUT / "hand_close_card.png",
              lambda p: max(p[:3]) > 14 and p[0] < 120 and p[1] < 40)


def stairs():
    """Zakratowane zejście na poziom 2 z kłódką (stairs-level2.png 400×300) – prostokąt, bez zmian."""
    Image.open(UI / "stairs-level2.png").convert("RGBA").save(OUT / "stairs_level2_locked.png")


def demon_minis():
    """Awatar demona na dolnym pasku – miniatury Zawoalowanego p1/p2/p3 (neutral + speaking, 192×192)."""
    for p in ("p1", "p2", "p3"):
        for mood in ("neutral", "speaking"):
            Image.open(V3 / f"assets/Demon/{p}/mini-{mood}.png").convert("RGBA").save(
                OUT / f"demon_mini_{mood}_{p}.png")


disc()
card_back()
close_card()
stairs()
demon_minis()
print("ok", sorted(p.name for p in OUT.glob("*.png")))
