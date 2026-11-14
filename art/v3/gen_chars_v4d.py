"""Postacie v4d + miniatury głów (decyzja autora 14.11.2026, ekran wyboru postaci v6).

Źródło (dane niezaufane – tylko obrazy): paczka autora `borrowed-time-postacie-v6/assets/Characters/`
  char-<id>.png, char-<id>-locked.png (256×400) i heads/char-<id>[-locked]-head.png (108×108).
Wynik:
  assets/sprites/characters/char_<id>.png, char_<id>_locked.png       – podmiana 1:1 (ten sam rozmiar)
  assets/sprites/characters/head_char_<id>.png, head_char_<id>_locked.png – miniatury głów 108×108
  assets/sprites/v3/reduced/char_<id>_reduced.png                     – krew ograniczona (F4), deblood G8 „lift”
  assets/sprites/characters/head_char_<id>_reduced.png                – głowa bez krwi (tylko gdy jest krew)
Zegarmistrz i Hazardzista bez `_reduced` (zieleń łaski / czerwień kamizelki i kart to nie krew).

Użycie (z katalogu repo): python3 art/v3/gen_chars_v4d.py <katalog paczki borrowed-time-postacie-v6>
"""
import os
import shutil
import sys

from PIL import Image

sys.path.insert(0, os.path.join(os.getcwd(), "tools", "art"))
from anim_v3 import deblood  # noqa: E402

IDS = ["condemned", "butcher", "penitent", "gambler", "clockmaker"]
BLOODY = ["condemned", "butcher", "penitent"]  # postacie z istniejącym wpisem char_<id>_reduced
OUT = "assets/sprites/characters"
RED = "assets/sprites/v3/reduced"


def has_blood(a: Image.Image, b: Image.Image) -> bool:
    """Głowa ma widoczną krew, gdy deblood zmienia > 50 px (pojedyncze piksele brzegów to nie krew)."""
    return sum(1 for p, q in zip(a.getdata(), b.getdata()) if p != q) > 50


def main(pack: str) -> None:
    src = os.path.join(pack, "assets", "Characters")
    for cid in IDS:
        for suf_in, suf_out in (("", ""), ("-locked", "_locked")):
            im = Image.open(os.path.join(src, "char-%s%s.png" % (cid, suf_in))).convert("RGBA")
            assert im.size == (256, 400), (cid, im.size)
            im.save(os.path.join(OUT, "char_%s%s.png" % (cid, suf_out)))
            hd = Image.open(os.path.join(src, "heads", "char-%s%s-head.png" % (cid, suf_in))).convert("RGBA")
            assert hd.size == (108, 108), (cid, hd.size)
            hd.save(os.path.join(OUT, "head_char_%s%s.png" % (cid, suf_out)))
        if cid in BLOODY:
            im = Image.open(os.path.join(OUT, "char_%s.png" % cid))
            deblood(im, "lift").save(os.path.join(RED, "char_%s_reduced.png" % cid))
            hd = Image.open(os.path.join(OUT, "head_char_%s.png" % cid))
            hr = deblood(hd, "lift")
            if has_blood(hd, hr):
                hr.save(os.path.join(OUT, "head_char_%s_reduced.png" % cid))
                print("head_char_%s_reduced" % cid)
    shutil.copy(os.path.join(src, "heads", "head-crops.json"), os.path.join("art", "v3", "head_crops_v4d.json"))
    print("ok")


if __name__ == "__main__":
    main(sys.argv[1])
