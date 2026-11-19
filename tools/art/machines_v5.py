#!/usr/bin/env python3
"""Maszyny v5 (pixel art, decyzja autora 19.11.2026) – przełącznik v3 ↔ v5 w data/assets.json.

Użycie:
  python3 tools/art/machines_v5.py build    # z grafik paczki w assets/sprites/v5/machines/{gra,hd}: obrysy + `_reduced`
  python3 tools/art/machines_v5.py apply    # wpisy manifestu → v5 (kopia wpisów v3 w art/v5_machines/…backup.json)
  python3 tools/art/machines_v5.py revert   # wpisy manifestu → v3 1:1 z kopii (grafika i taśmy v3 jak przed v5)
  python3 tools/art/machines_v5.py status   # które wpisy są teraz v3 / v5

Zasady:
- Żaden plik v3 nie jest usuwany ani nadpisywany; zmieniają się tylko wpisy manifestu wymienione w MACHINES.
- Kod UI przełącza się wyłącznie po danych: wpis z `"style": "v5"` → grafika pixel art (Nearest, skala całkowita,
  `file_hd` dla UI), bez taśm v3 (`_work`, `_idle_pulse`, `_backfire`) – praca = efekt z kodu (MachineFx).
- Manifest edytowany tekstowo (podmiana bloku wpisu), żeby nie przeformatować reszty pliku.
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MANIFEST = ROOT / "data/assets.json"
BACKUP = ROOT / "art/v5_machines/manifest_v3_backup.json"
V5 = "assets/sprites/v5/machines"
PACK = "borrowed-time-pulapki-v5/grafiki"

# machine id (data/machines) → art slug (`machine_<slug>`), icon id, plik paczki (trap-<name>.png)
MACHINES = [
    ("key_chest", "key_box", "icon_machine_key_chest", "key-box"),
    ("sand_cage", "sand_cage", "icon_machine_sand_cage", "sand-cage"),
    ("acid_vat", "acid_vat", "icon_machine_acid_vat", "acid-vat"),
    ("blood_jar", "blood_jar", "icon_machine_blood_jar", "blood-jar"),
    ("breath_chamber", "breath_chamber", "icon_machine_breath_chamber", "breath-chamber"),
    ("clock_collar", "clock_collar", "icon_machine_clock_collar", "clock-collar"),
    ("iron_maiden", "iron_maiden", "icon_machine_iron_maiden", "iron-maiden"),
    ("needle_chair", "needle_chair", "icon_machine_needle_chair", "needle-chair"),
    ("cage_of_shame", "gibbet", "icon_machine_cage_of_shame", "gibbet"),
    ("coil_of_fate", "tesla_coil", "icon_machine_coil_of_fate", "tesla-coil"),
    ("great_wheel", "rack", "icon_machine_great_wheel", "rack"),
    # glass_walk – spoza paczki: wycięte z art/v5_machines/src/glass-path-source.png (autor 19.11.2026, paleta 21 tokenów)
    ("glass_walk", "glass_path", "icon_machine_glass_walk", "glass-path"),
]

# Krew ograniczona (placeholder): odcienie krwi → neutralne tokeny o podobnej jasności.
REDUCE = {
    "alarm": "ash-light",
    "blood": "panel",
    "scab": "wall-seam",
    "scab-dark": "void-2",
    "scab-deep": "void",
}
OUTLINE_PAD = 2  # px ekranu (= px grafiki gra/, display_scale 1,0) – jak obrys v3 4 px pliku × 0,5


def gra(t: str, reduced: bool = False) -> str:
    return f"{V5}/gra/trap-{t}{'-reduced' if reduced else ''}.png"


def hd(t: str, reduced: bool = False) -> str:
    return f"{V5}/hd/trap-{t}{'-reduced' if reduced else ''}.png"


def outline(t: str) -> str:
    return f"{V5}/outline/trap-{t}-outline.png"


def _palette() -> dict:
    cols = json.loads((ROOT / "art/palette.json").read_text(encoding="utf-8"))["colors"]
    return {k: tuple(int(v[i:i + 2], 16) for i in (1, 3, 5)) for k, v in cols.items()}


# --- build -----------------------------------------------------------------------------------------------------

def build() -> int:
    from PIL import Image

    pal = _palette()
    swap = {pal[a]: pal[b] for a, b in REDUCE.items()}
    (ROOT / V5 / "outline").mkdir(parents=True, exist_ok=True)
    for _mid, _slug, _icon, t in MACHINES:
        for src, dst in ((gra(t), gra(t, True)), (hd(t), hd(t, True))):
            im = Image.open(ROOT / src).convert("RGBA")
            px = im.load()
            for y in range(im.height):
                for x in range(im.width):
                    p = px[x, y]
                    if p[3] and p[:3] in swap:
                        px[x, y] = swap[p[:3]] + (255,)
            im.save(ROOT / dst)
        base = Image.open(ROOT / gra(t)).convert("RGBA")
        w, h = base.width + 2 * OUTLINE_PAD, base.height + 2 * OUTLINE_PAD
        a = [[False] * w for _ in range(h)]
        bp = base.load()
        for y in range(base.height):
            for x in range(base.width):
                if bp[x, y][3]:
                    a[y + OUTLINE_PAD][x + OUTLINE_PAD] = True
        out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        op = out.load()
        r = OUTLINE_PAD
        offs = [(dx, dy) for dy in range(-r, r + 1) for dx in range(-r, r + 1) if dx * dx + dy * dy <= r * r + 1]
        bone = pal["bone"] + (255,)
        for y in range(h):
            for x in range(w):
                for dx, dy in offs:
                    xx, yy = x + dx, y + dy
                    if 0 <= xx < w and 0 <= yy < h and a[yy][xx]:
                        op[x, y] = bone
                        break
        out.save(ROOT / outline(t))
        print(f"build: {t}: reduced gra/hd + obrys {w}×{h}")
    return 0


# --- manifest (edycja tekstowa) ---------------------------------------------------------------------------------

def _spans(text: str) -> tuple[dict, dict]:
    """id → (start, end) bloku wpisu w tablicy `assets` i id → wpis."""
    dec = json.JSONDecoder()
    i = text.index('"assets"')
    i = text.index("[", i) + 1
    spans, entries = {}, {}
    n = len(text)
    while i < n:
        while i < n and text[i] in " \t\r\n,":
            i += 1
        if i >= n or text[i] == "]":
            break
        obj, end = dec.raw_decode(text, i)
        if isinstance(obj, dict) and "id" in obj:
            spans[str(obj["id"])] = (i, end)
            entries[str(obj["id"])] = obj
        i = end
    return spans, entries


def _dump(entry: dict) -> str:
    s = json.dumps(entry, indent=2, ensure_ascii=False)
    return s.replace("\n", "\n    ")


def _replace(new: dict) -> None:
    text = MANIFEST.read_text(encoding="utf-8")
    spans, _ = _spans(text)
    for eid in sorted(new, key=lambda k: spans[k][0], reverse=True):
        a, b = spans[eid]
        text = text[:a] + _dump(new[eid]) + text[b:]
    json.loads(text)  # kontrola poprawności
    MANIFEST.write_text(text, encoding="utf-8")


def _ids(entries: dict) -> list:
    out = []
    for mid, slug, icon, _t in MACHINES:
        for eid in (f"machine_{slug}", f"machine_{slug}_reduced", f"machine_{slug}_outline", icon,
                    f"machine_hd_{mid}"):
            if eid in entries:
                out.append(eid)
    return out


def _v5_entries(entries: dict) -> dict:
    new = {}
    for mid, slug, icon, t in MACHINES:
        src = f"v5: {PACK}/gra/trap-{t}.png + hd/trap-{t}.png (19.11.2026)"
        common = {"scale": 1, "frames": 1, "category": "Maszyny", "display_scale": 1.0, "filter": "nearest",
                  "style": "v5", "_old_size": [48, 48], "_old_scale": 2}
        base = {"id": f"machine_{slug}", "file": gra(t), "file_hd": hd(t), "size": [96, 96], **common,
                "status": "ok", "source": src,
                "note": "v5 pixel art: Piwnica gra/ 96×96 ×1 (podstawa 2 px nad krawędzią), UI file_hd w skali "
                        "całkowitej; praca = efekt z kodu (MachineFx), taśmy v3 nieużywane; powrót: "
                        "tools/art/machines_v5.py revert"}
        new[base["id"]] = base
        new[f"machine_{slug}_reduced"] = {"id": f"machine_{slug}_reduced", "file": gra(t, True),
                                          "file_hd": hd(t, True), "size": [96, 96], **common,
                                          "status": "placeholder",
                                          "source": f"v5: machines_v5.py build – {src}, krew → tokeny neutralne",
                                          "note": "placeholder _reduced: piksele krwi podmienione na neutralne "
                                                  "tokeny; do dorysowania"}
        new[f"machine_{slug}_outline"] = {"id": f"machine_{slug}_outline", "file": outline(t), "size": [100, 100],
                                          **common, "status": "ok",
                                          "source": f"v5: machines_v5.py build – alfa gra/trap-{t}.png +2 px bone",
                                          "note": "obrys celu – 100×100 ×1 w (−2,−2)"}
        if icon in entries:
            e = dict(base)
            e["id"] = icon
            e["alias_of"] = f"machine_{slug}"
            e.pop("note", None)
            new[icon] = e
        if f"machine_hd_{mid}" in entries:
            e = dict(base)
            e["id"] = f"machine_hd_{mid}"
            e["note"] = "Maszyna HD w podglądzie Warsztatu – v5: file_hd w skali całkowitej"
            new[e["id"]] = e
    return {k: v for k, v in new.items() if k in entries}


def _is_v5(e: dict) -> bool:
    return e.get("style") == "v5"


def apply() -> int:
    for _m, _s, _i, t in MACHINES:
        for p in (gra(t), hd(t), gra(t, True), hd(t, True), outline(t)):
            if not (ROOT / p).exists():
                print(f"apply: brak {p} – najpierw `build`")
                return 1
    _, entries = _spans(MANIFEST.read_text(encoding="utf-8"))
    ids = _ids(entries)
    if not BACKUP.exists():
        if any(_is_v5(entries[i]) for i in ids):
            print("apply: manifest ma już wpisy v5, a brak kopii v3 – przerwane")
            return 1
        BACKUP.parent.mkdir(parents=True, exist_ok=True)
        BACKUP.write_text(json.dumps({"_note": "Oryginalne wpisy v3 Maszyn z data/assets.json sprzed v5 (19.11.2026)"
                                      " – przywraca je `tools/art/machines_v5.py revert`.",
                                      "assets": [entries[i] for i in ids]}, indent=2, ensure_ascii=False) + "\n",
                          encoding="utf-8")
        print(f"apply: kopia {len(ids)} wpisów v3 → {BACKUP.relative_to(ROOT)}")
    else:  # uzupełnij kopię o wpisy, które jeszcze są v3 i nie ma ich w kopii
        bk = json.loads(BACKUP.read_text(encoding="utf-8"))
        have = {e["id"] for e in bk["assets"]}
        add = [entries[i] for i in ids if i not in have and not _is_v5(entries[i])]
        if add:
            bk["assets"] += add
            BACKUP.write_text(json.dumps(bk, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    _replace(_v5_entries(entries))
    print(f"apply: {len(ids)} wpisów → v5")
    return 0


def revert() -> int:
    if not BACKUP.exists():
        print("revert: brak kopii v3 – nic do przywrócenia")
        return 1
    bk = {e["id"]: e for e in json.loads(BACKUP.read_text(encoding="utf-8"))["assets"]}
    _, entries = _spans(MANIFEST.read_text(encoding="utf-8"))
    new = {k: v for k, v in bk.items() if k in entries}
    _replace(new)
    print(f"revert: {len(new)} wpisów → v3")
    return 0


def status() -> int:
    _, entries = _spans(MANIFEST.read_text(encoding="utf-8"))
    ids = _ids(entries)
    v5 = [i for i in ids if _is_v5(entries[i])]
    print(f"Maszyny: {len(v5)}/{len(ids)} wpisów v5, kopia v3: {'jest' if BACKUP.exists() else 'brak'}")
    for i in ids:
        print(f"  {'v5' if _is_v5(entries[i]) else 'v3'}  {i:36s} {entries[i].get('file')}")
    return 0


def main(argv: list) -> int:
    cmd = argv[1] if len(argv) > 1 else "status"
    fn = {"build": build, "apply": apply, "revert": revert, "status": status}.get(cmd)
    if fn is None:
        print(__doc__)
        return 2
    return fn()


if __name__ == "__main__":
    sys.exit(main(sys.argv))
