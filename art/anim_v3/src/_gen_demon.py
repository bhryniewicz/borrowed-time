#!/usr/bin/env python3
"""Klatki demona v7 „Zawoalowany” (decyzja autora 10.11.2026) – fazy 1–3 za Ladą i w awatarze.

Uruchom: python3 -I art/anim_v3/src/_gen_demon.py   (zapisuje taśmy źródłowe do art/anim_v3/src/)
Potem:   python3 -I tools/art/anim_v3.py build demon_counter demon_avatar

Źródło: paczka „borrowed-time-v3-demon” ($BT_DEMON_V7_ROOT, domyślnie ../borrowed-time-v3-demon obok repo):
  assets/Animations/demon_counter|demon_avatar/*.png – taśmy fazy 1 (kopiowane bez zmian),
  assets/Demon/p2|p3/bust-{c,l,r,p}.* i mini-*.png – popiersia i miniatury faz 2–3.

Ruch jak w taśmach v7 fazy 1 (odczytany z pikseli paczki):
  kadr Lady 237×256, popiersie 888×960 → 222×240 wklejone w (8, dy); spoczynek dy = 16, 14, 12, 12, 14, 16;
  spojrzenie l/r = bust-c (dy 16) → bust-l/r (dy 16) ×3; zadowolony = bust-c 16 → bust-p 14, 14, 16;
  faza 1 (decyzja autora 10.11, Q-252c): mówi z czarną pustką – bust-c, podskok 1 px (dy 16, 15, 16, 15),
  zdenerwowany mówi – mocniejszy podskok 3 px (dy 16, 13, 16, 13); taśmy v7 talk/angry_talk fazy 1 NIE są używane wprost.
  Fazy 2–3: mówi = paszcza zamknięta ↔ otwarta (dy 16), zdenerwowany mówi = to samo z podskokiem 2 px (otwarta dy 14).
  Otwarta paszcza faz 2 i 3 = klatka 1 taśm v7 `talk` (faza 2) i `angry_talk` (faza 3, przesunięta o 2 px).
  Awatar 199×199 = miniatura 192 w (3, 3).
"""
from __future__ import annotations

import glob
import os
import site
import sys
from pathlib import Path

try:
    from PIL import Image
except ImportError:  # python3 -I – Pillow w site-packages użytkownika
    sys.path.append(site.getusersitepackages())
    from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
V7 = Path(os.environ.get("BT_DEMON_V7_ROOT") or ROOT.parent / "borrowed-time-v3-demon")
OUT = Path(__file__).resolve().parent

FW, FH = 237, 256  # kadr Lady
BW, BH, BX = 222, 240, 8  # popiersie w kadrze
IDLE_DY = (16, 14, 12, 12, 14, 16)
COUNTER = ("idle", "look_left", "look_right", "pleased", "talk", "angry_talk")
AVATAR = ("talk", "angry_talk")


def bust(p: int, b: str) -> Image.Image:
    f = sorted(glob.glob(str(V7 / f"assets/Demon/p{p}/bust-{b}.*")))[0]
    return Image.open(f).convert("RGBA")


def split(p: Path, n: int) -> list[Image.Image]:
    im = Image.open(p).convert("RGBA")
    w = im.width // n
    return [im.crop((i * w, 0, (i + 1) * w, im.height)) for i in range(n)]


def place(b: Image.Image, dy: int) -> Image.Image:
    c = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    r = b.resize((BW, BH), Image.LANCZOS)
    c.alpha_composite(r.crop((0, 0, BW, min(BH, FH - dy))), (BX, dy))
    return c


def shift(f: Image.Image, dy: int) -> Image.Image:
    """Przesunięcie klatki w pionie o dy px (bez utraty – kadr ma zapas)."""
    c = Image.new("RGBA", f.size, (0, 0, 0, 0))
    if dy >= 0:
        part = f.crop((0, 0, f.width, f.height - dy))
        if f.crop((0, f.height - dy, f.width, f.height)).getbbox():
            raise SystemExit("shift: ucięty dół klatki")
    else:
        part = f.crop((0, -dy, f.width, f.height))
        if f.crop((0, 0, f.width, -dy)).getbbox():
            raise SystemExit("shift: ucięta góra klatki")
    c.alpha_composite(part, (0, max(dy, 0)))
    return c


def mini(p: int, m: str) -> Image.Image:
    c = Image.new("RGBA", (199, 199), (0, 0, 0, 0))
    c.alpha_composite(Image.open(V7 / f"assets/Demon/p{p}/mini-{m}.png").convert("RGBA"), (3, 3))
    return c


def hstrip(frames):
    w, h = frames[0].size
    s = Image.new("RGBA", (w * len(frames), h), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        s.paste(f, (i * w, 0))
    return s


def save(name: str, frames) -> None:
    p = OUT / f"{name}.png"
    img = hstrip(frames)
    if p.exists():
        old = Image.open(p).convert("RGBA")
        if old.size == img.size and old.tobytes() == img.tobytes():
            print(f"{name}: bez zmian")
            return
    img.save(p, optimize=True)
    print(f"{name}: zapisano {len(frames)} kl. {frames[0].size}")


def v7_strip(kind: str, anim: str) -> Path:
    return V7 / f"assets/Animations/{kind}/{kind}_{anim}.png"


def maw_open(p: int) -> Image.Image:
    """Otwarta paszcza fazy p w dy 16 (z taśm v7 fazy 1: talk = faza 2, angry_talk = faza 3)."""
    if p == 2:
        return split(v7_strip("demon_counter", "talk"), 4)[1]
    return shift(split(v7_strip("demon_counter", "angry_talk"), 4)[1], 2)


def maw_closed(p: int) -> Image.Image:
    if p == 2:
        return split(v7_strip("demon_counter", "talk"), 4)[0]
    return split(v7_strip("demon_counter", "angry_talk"), 4)[0]


def counter_phase(p: int) -> None:
    c = bust(p, "c")
    save(f"demon_counter_idle_p{p}", [place(c, dy) for dy in IDLE_DY])
    for name, b in (("look_left", "l"), ("look_right", "r")):
        t = place(bust(p, b), 16)
        save(f"demon_counter_{name}_p{p}", [place(c, 16), t, t, t])
    pb = bust(p, "p")
    save(f"demon_counter_pleased_p{p}", [place(c, 16), place(pb, 14), place(pb, 14), place(pb, 16)])
    z, o = maw_closed(p), maw_open(p)
    save(f"demon_counter_talk_p{p}", [z, o, z, o])
    o14 = shift(o, -2)
    save(f"demon_counter_angry_talk_p{p}", [z, o14, z, o14])


def avatar_phase(p: int) -> None:
    save(f"demon_avatar_talk_p{p}", [mini(p, "speaking"), mini(p, "neutral")])
    # faza 1 v7: angry p1 ↔ angry p3; faza 2: angry p2 ↔ angry p3; faza 3: angry ↔ neutral p3
    save(f"demon_avatar_angry_talk_p{p}", [mini(p, "angry"), mini(3, "angry") if p < 3 else mini(3, "neutral")])


def phase1() -> None:
    """Taśmy fazy 1 z paczki v7 – kopia pikseli (repo nie zależy od paczki przy build)."""
    for a in ("idle", "look_left", "look_right", "pleased"):
        im = Image.open(v7_strip("demon_counter", a)).convert("RGBA")
        save(f"demon_counter_{a}", split(v7_strip("demon_counter", a), im.width // FW))
    c = bust(1, "c")
    save("demon_counter_talk", [place(c, dy) for dy in (16, 15, 16, 15)])
    save("demon_counter_angry_talk", [place(c, dy) for dy in (16, 13, 16, 13)])
    for a in AVATAR:
        save(f"demon_avatar_{a}", split(v7_strip("demon_avatar", a), 2))


def main() -> int:
    if not (V7 / "assets/Demon").is_dir():
        raise SystemExit(f"brak paczki v7: {V7}")
    phase1()
    for p in (2, 3):
        counter_phase(p)
        avatar_phase(p)
    return 0


if __name__ == "__main__":
    sys.exit(main())
