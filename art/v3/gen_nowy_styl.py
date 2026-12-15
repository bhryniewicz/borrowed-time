#!/usr/bin/env python3
"""Nowy styl graficzny (decyzja autora 22.11.2026) – podmiana 7 kolekcji z paczki ~/Downloads/borrowed-time-nowy-styl.

Użycie:  python3 art/v3/gen_nowy_styl.py [ścieżka_paczki]

Nadpisuje pliki w miejscu (zostają `.import`/UID), aktualizuje `size`/`source` w data/assets.json.
Pułapki robi osobno `tools/art/machines_v6.py build` (wariant „nowy”). Ruch zamiast starych taśm – w kodzie UI.
Demon: jeden wygląd dla faz p1/p2/p3 (decyzja autora 22.11.2026).
"""
from __future__ import annotations

import json
import shutil
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
PACK = Path(sys.argv[1]) if len(sys.argv) > 1 else Path.home() / "Downloads/borrowed-time-nowy-styl"
G = PACK / "grafiki"
TAG = "nowy styl (22.11.2026): paczka autora borrowed-time-nowy-styl ·"
CHARS = ["condemned", "butcher", "penitent", "gambler", "clockmaker"]
RARE = ["innocent", "priest", "smith", "usurer", "gambler", "clockmaker"]
# id w paczce perków → id perka (art/scar_tree/gen_scar_tree.py PERK); pK = scar-pG
SCAR = {
    "root": "root",
    "h1": "sand_reserve", "h2": "slow_grains", "h3": "borrowed_minute", "h4": "deep_reserve",
    "m1": "fifth_slot", "m2": "scrap_stash", "m3": "quartz_seed", "m4": "careful_hands",
    "d1": "chalk_outline", "d2": "torn_corner", "d3": "remembered_drawing", "d4": "cheaper_ink",
    "v1": "longer_queue", "v2": "ripe_sinners", "v3": "richer_damned", "v4": "open_door",
    "e1": "quick_recruit", "e2": "steady_hand", "e3": "one_stays", "e4": "third_hand",
    "g1": "cheap_envelopes", "g2": "deeper_pockets", "g3": "free_reroll", "g4": "wax_seal",
    "jHM": "clockwork_heart", "jMD": "masters_workshop", "jDV": "chapel_key", "jVE": "mercy_ledger",
    "jEG": "prayer_bones", "jGH": "turned_glass",
    "pH": "pact_of_hours", "pF": "pact_of_flesh", "pG": "pact_of_the_flock", "lc": "one_more_chance",
}
# perk-machine-<n> → icon_cog_* (tylko pewne pozycje tabeli z instrukcji §8; 1, 15–18 niepewne – raport)
COG = {2: "oilcan", 3: "crank", 4: "flywheel", 5: "iron_heart", 6: "lever", 7: "keenedge", 8: "weight",
       9: "coil", 10: "iron_jaws", 11: "chain", 12: "meathook", 13: "lurelamp", 14: "dragnet"}
FULL_BOX = (13, 54, 579, 951)  # obrys starej całej postaci Demona na płótnie 600×960

changed: dict[str, tuple[str, list]] = {}  # plik w projekcie → (źródło, rozmiar)


def _save(im: Image.Image, dst: str, src: str) -> None:
    p = ROOT / dst
    p.parent.mkdir(parents=True, exist_ok=True)
    if p.suffix == ".webp":
        im.save(p, lossless=True)
    else:
        im.save(p)
    changed[dst] = (src, list(im.size))


def copy(src: str, dst: str) -> None:
    _save(Image.open(G / src).convert("RGBA"), dst, src)


def resized(src: str, dst: str, size: tuple) -> None:
    _save(Image.open(G / src).convert("RGBA").resize(size, Image.LANCZOS), dst, src)


def fit_box(src: str, dst: str, canvas: tuple, box: tuple) -> None:
    """Wpisuje grafikę w obrys starej (stopy na dole obrysu, środek w poziomie)."""
    im = Image.open(G / src).convert("RGBA")
    im = im.crop(im.getchannel("A").getbbox())
    bw, bh = box[2] - box[0], box[3] - box[1]
    k = min(bw / im.width, bh / im.height)
    im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
    out = Image.new("RGBA", canvas, (0, 0, 0, 0))
    out.alpha_composite(im, ((box[0] + box[2] - im.width) // 2, box[3] - im.height))
    _save(out, dst, src)


def head(char_png: str, dst: str, out: int, src: str) -> None:
    """Kwadrat od czubka głowy → out×out. Środek = średnia środków wierszy głowy (górne 40 px alfy),
    bok kwadratu jak w art/v3/head_crops_v4d.json (ta sama skala postaci)."""
    im = Image.open(ROOT / char_png).convert("RGBA")
    a = im.getchannel("A")
    top = a.point(lambda v: 255 if v > 128 else 0).getbbox()[1]
    mids = []
    for y in range(top + 4, top + 40, 2):
        xs = [x for x in range(im.width) if a.getpixel((x, y)) > 128]
        if xs:
            mids.append((min(xs) + max(xs)) / 2)
    cx = sum(mids) / len(mids)
    cid = Path(char_png).stem.removeprefix("char_").removesuffix("_locked")
    size = json.loads((ROOT / "art/v3/head_crops_v4d.json").read_text())[cid]["crop_size"]
    y0 = max(0, top - 6)
    crop = im.crop((round(cx - size / 2), y0, round(cx + size / 2), y0 + size))
    _save(crop.resize((out, out), Image.LANCZOS), dst, src)


def main() -> int:
    if not G.exists():
        print(f"brak paczki: {G}")
        return 1
    # 1. Postacie + głowy (108) i miniatury (80)
    d = "assets/sprites/characters"
    for c in CHARS:
        for suf, fs in (("", ""), ("_locked", "-locked")):
            copy(f"postacie/char-{c}{fs}.png", f"{d}/char_{c}{suf}.png")
            head(f"{d}/char_{c}{suf}.png", f"{d}/head_char_{c}{suf}.png", 108, f"postacie/char-{c}{fs}.png (głowa)")
            head(f"{d}/char_{c}{suf}.png", f"{d}/thumb_char_{c}{suf}.png", 80, f"postacie/char-{c}{fs}.png (głowa)")
    # 2. Demon – lada, portret, cała postać (fazy p1–p3 jednym wyglądem)
    for dst in ("assets/sprites/v3/workshop/counter/demon-p1-bust-c.png", "assets/sprites/v3/e6/demon_counter_left.png",
                "assets/sprites/v3/e6/demon_counter_right.png", "assets/sprites/v3/e6/demon_counter_angry.png",
                "assets/sprites/v3/years/demon/demon_veiled_bust_p1.png",
                "assets/sprites/v3/years/demon/demon_veiled_bust_p2.png",
                "assets/sprites/v3/years/demon/demon_veiled_bust_p3.webp"):
        copy("demon/demon-counter-centre.png", dst)
    minis = ["assets/sprites/v3/cellar/demon_portrait.png", "assets/sprites/v3/demon/demon_portrait_angry.png",
             "assets/sprites/v3/menu/menu_demon_mini.png"]
    minis += [f"assets/sprites/v3/j4f/demon_mini_{s}_p{p}.png" for s in ("neutral", "speaking") for p in (1, 2, 3)]
    minis += [f"assets/sprites/v3/years/demon/demon_veiled_mini_angry_p{p}.png" for p in (1, 2, 3)]
    for dst in minis:
        resized("demon/demon-portrait.png", dst, (192, 192))
    for dst in ("assets/sprites/v3/menu/menu_demon_full.png", "assets/sprites/v3/demon/demon_full_p2.png",
                "assets/sprites/v3/demon/demon_full_p3.png", "assets/sprites/v3/years/demon/demon_veiled_full_p3.png"):
        fit_box("demon/demon-full-hd.png", dst, (600, 960), FULL_BOX)
    # 3. Pomocnicy
    h = "assets/sprites/v3/helpers"
    for p in ("confessor", "executioner"):
        for fs in ("", "-small", "-icon"):
            copy(f"pomocnicy/helper-{p}{fs}.png", f"{h}/helper-{p}{fs}.png")
        for fs in ("-hd", "-icon-hd"):
            copy(f"pomocnicy/hd/helper-{p}{fs}.png", f"{h}/hd/helper-{p}{fs}.png")
    # 4. Ofiary (+ stare 24×36 victim_contrite/hardened)
    v = "assets/sprites/v3/cellar"
    for t in ["light", "medium", "heavy"] + RARE:
        copy(f"ofiary/victim-{t}.png", f"{v}/victim_{t}.png")
    for t in RARE:
        for n in (1, 2):
            copy(f"ofiary/victim-{t}-glow-{n}.png", f"{v}/victim_{t}_glow_{n}.png")
    resized("ofiary/victim-light.png", "assets/sprites/victims/victim_light.png", (24, 36))
    resized("ofiary/victim-heavy.png", "assets/sprites/victims/victim_heavy.png", (24, 36))
    # 6. Perki Drzewa Blizn
    for k, pid in SCAR.items():
        copy(f"perki-blizn/hi/scar-{k}.png", f"assets/sprites/scar_tree/icons/icon_perk_{pid}.png")
    # 7. Ikony drzewka Maszyny (pewne)
    for n, cog in COG.items():
        copy(f"perki-maszyny/hi/perk-machine-{n}.png", f"assets/sprites/v3/upgrade_tree/icon_cog_{cog}.png")

    # manifest: size + source dla wpisów wskazujących na podmienione pliki
    mpath = ROOT / "data/assets.json"
    man = json.loads(mpath.read_text(encoding="utf-8"))
    n = 0
    for a in man["assets"]:
        if a.get("file") in changed and a.get("frames", 1) == 1:
            src, size = changed[a["file"]]
            a["size"] = size
            a["source"] = f"{TAG} {src}"
            n += 1
    mpath.write_text(json.dumps(man, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"pliki: {len(changed)}, wpisy manifestu: {n}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
