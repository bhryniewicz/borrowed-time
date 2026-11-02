"""Generator grafik M3 (Drzewo Blizn, Koniec życia) z makiet systemu designu (D56).

Źródło wyglądu: kod rysujący makiet `ScreenScarTree.html` / `ScreenLifeSummary.html` (system designu,
kopia 1:1 w docs/grafika/makiety_html/) wykonywany przez node (export_mockup.js). Ten skrypt zapisuje:

- art/src/icon_perk_<id>.json + assets/sprites/scar_tree/icons/icon_perk_<id>.png – 41 ikon `ICON24`
  (24×24 + obrys 1 px `void` = 26×26; ×2 w węźle = 52 px, ×3 w tooltipie) + nowa `deeper_pockets` (D18),
- assets/sprites/scar_tree/icons/icon_branch_<gałąź>.png – 6 emblematów kierunków (26×26),
- assets/sprites/scar_tree/scar_tree_bg.png – świat drzewa 720×700 (×3 = 2160×2100): skóra, kręgi,
  tarcza zegara 60 kresek, 6 znaków kierunku przerywaną linią, dither do `ink`,
- assets/sprites/scar_tree/node_shapes.png + node_shapes.json – kształt każdego węzła × 5 stanów
  (owned / open / poor / locked / flash) w komórkach 56×56 (środek 27,27), ×3 w świecie,
- assets/sprites/life_summary/life_summary_bg.png – tło 640×360 (×3): `blood`, strupy ditherem do `ink`,
- assets/sprites/life_summary/hourglass_rain_{big,small}_{far,mid,near}.png – klepsydry deszczu, klatka 0
  (obroty 90° = animacja `hourglass_tumble` – Animator).

Kolory wyłącznie tokeny (art/palette.json); alfa 0/255. Użycie: python3 art/scar_tree/gen_scar_tree.py
"""
from __future__ import annotations

import json
import subprocess
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
PAL = json.loads((ROOT / "art/palette.json").read_text(encoding="utf-8"))
COL = {k: tuple(int(v[i:i + 2], 16) for i in (1, 3, 5)) for k, v in PAL["colors"].items()}
TOK2L = {v: k for k, v in PAL["letters"].items()}

# id w makiecie → id perka (docs/perki/01_drzewo_blizn.md, kamień M3 §6). Ikona = `icon_perk_<id>`.
# Wolne węzły (D17/D2 → D17b) mają zamienniki Projektanta (Q-063): chalk_outline, ripe_sinners, prayer_bones,
# turned_glass – ikony dorysowane w export_mockup.js (co/rs/pb/tg) i w makiecie systemu (ICON24).
PERK = {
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
# g2 w makiecie = kość Loaded Help (wycofana, D18) → ikona `dp` dorysowana w export_mockup.js
ICON_SRC = {**{k: k for k in PERK}, "g2": "dp", "d1": "co", "v2": "rs", "jEG": "pb", "jGH": "tg"}
SLOT_NOTE: dict = {}  # Q-063: wolne węzły mają już zamienniki (D17b)
NEW_ICON = {"d1", "v2", "jEG", "jGH"}
BRANCH = {"embH": "hourglass", "embM": "machines", "embD": "draftsman", "embV": "victims", "embE": "helpers",
          "embG": "gamble"}


def export() -> dict:
    res = subprocess.run(["node", str(ROOT / "art/scar_tree/export_mockup.js")], capture_output=True, text=True)
    if res.returncode:
        sys.exit(res.stderr)
    return json.loads(res.stdout)


def save_png(rows: list, out: str) -> None:
    h, w = len(rows), len(rows[0])
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = im.load()
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            if c:
                px[x, y] = COL[c] + (255,)
    p = ROOT / out
    p.parent.mkdir(parents=True, exist_ok=True)
    im.save(p)


def write_icon(iid: str, grid: list, letters: dict, out: str, note: str) -> Path:
    toks = [[letters.get(ch) if ch != "." else None for ch in row] for row in grid]
    used = sorted({t for r in toks for t in r if t})
    legend = {".": None, **{TOK2L[t]: t for t in used}}
    rows = ["".join("." if t is None else TOK2L[t] for t in r) for r in toks]
    src = {"id": iid, "out": out, "note": note, "legend": legend, "frames": [rows]}
    p = ROOT / f"art/src/{iid}.json"
    p.write_text(json.dumps(src, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    return p


def main() -> int:
    d = export()
    st, ls, letters = d["scar_tree"], d["life_summary"], d["letters"]
    srcs, manifest = [], []
    base = "system designu: views/ScreenScarTree.html ICON24"
    for mid, pid in PERK.items():
        iid = f"icon_perk_{pid}"
        out = f"assets/sprites/scar_tree/icons/{iid}.png"
        note = base + f" '{ICON_SRC[mid]}'" + (" (nowa, D18)" if mid == "g2" else "")
        note += " (nowa, Q-063 D17b)" if mid in NEW_ICON else ""
        if pid in SLOT_NOTE:
            note += " · " + SLOT_NOTE[pid]
        srcs.append(write_icon(iid, st["icons"][ICON_SRC[mid]], letters, out, note))
        manifest.append((iid, out, pid))
    for emb, br in BRANCH.items():
        iid = f"icon_branch_{br}"
        out = f"assets/sprites/scar_tree/icons/{iid}.png"
        srcs.append(write_icon(iid, st["icons"][emb], letters, out, base + f" '{emb}' (emblemat kierunku)"))
        manifest.append((iid, out, None))
    for p in srcs:
        r = subprocess.run([sys.executable, str(ROOT / "tools/art/grid_to_png.py"), str(p), "--preview", "8"],
                           capture_output=True, text=True)
        if r.returncode:
            sys.exit(r.stdout + r.stderr)

    save_png(st["bg"], "assets/sprites/scar_tree/scar_tree_bg.png")
    # atlas kształtów węzłów: wiersz = węzeł (kolejność makiety), kolumna = stan
    cell, states = st["cell"], st["states"]
    order = list(st["nodes"])
    atlas = [[None] * (cell * len(states)) for _ in range(cell * len(order))]
    for ri, mid in enumerate(order):
        for ci, fr in enumerate(st["nodes"][mid]["frames"]):
            for y in range(cell):
                for x in range(cell):
                    atlas[ri * cell + y][ci * cell + x] = fr[y][x]
    save_png(atlas, "assets/sprites/scar_tree/node_shapes.png")
    meta = {
        "_note": "GENEROWANY przez art/scar_tree/gen_scar_tree.py z makiety ScreenScarTree.html (drawNode). "
                 "Komórka cell×cell, środek węzła (center) w komórce; wiersz = węzeł, kolumna = stan. "
                 "flash = wyryty + błysk `bone` (0,7 s po wyryciu). Pozycje x,y = makieta (px świata 720×700) – "
                 "tylko referencja, w grze PerkDef.pos.",
        "cell": cell, "center": [27, 27], "scale": 3, "states": states,
        "nodes": {PERK[m]: {"row": i, "kind": st["nodes"][m]["kind"], "shape": st["nodes"][m]["shape"],
                            "r": st["nodes"][m]["r"], "mockup_pos": [st["nodes"][m]["x"], st["nodes"][m]["y"]]}
                  for i, m in enumerate(order)},
        "branches": {BRANCH[b["emb"]]: {"angle": b["a"], "color": b["col"], "tint": b["tint"]}
                     for b in st["branches"]},
    }
    (ROOT / "assets/sprites/scar_tree/node_shapes.json").write_text(
        json.dumps(meta, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")

    save_png(ls["bg"], "assets/sprites/life_summary/life_summary_bg.png")
    for k, g in ls["rain"].items():
        save_png(g, f"assets/sprites/life_summary/hourglass_rain_{k}.png")

    # podglądy do obejrzenia (gitignore): arkusz ikon ×4, atlas węzłów ×2
    icons = [Image.open(ROOT / o) for _, o, _ in manifest]
    sheet = Image.new("RGBA", (8 * 30 * 4, ((len(icons) + 7) // 8) * 30 * 4), COL["void-2"] + (255,))
    for i, im in enumerate(icons):
        sheet.paste(im.resize((104, 104), Image.NEAREST), ((i % 8) * 120 + 8, (i // 8) * 120 + 8),
                    im.resize((104, 104), Image.NEAREST))
    (ROOT / "art/previews").mkdir(exist_ok=True)
    sheet.save(ROOT / "art/previews/scar_tree_icons_sheet_x4.png")
    print(f"M3: {len(manifest)} ikon, scar_tree_bg 720×700, node_shapes {len(order)}×{len(states)}, "
          f"life_summary_bg 640×360, {len(ls['rain'])} klepsydr deszczu")
    json.dump([m[:2] for m in manifest], open(ROOT / "art/previews/_m3_icons.json", "w"))
    return 0


if __name__ == "__main__":
    sys.exit(main())
