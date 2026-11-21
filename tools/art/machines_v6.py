#!/usr/bin/env python3
"""Maszyny v6 (pixel art z animacją pracy, decyzja autora 19.11.2026, D266) – zastępuje v5 (wszystkie 12 Maszyn).

Użycie:
  python3 tools/art/machines_v6.py build [3]   # kopia idle/work, `-reduced`, obrysy, SpriteFrames .tres
  python3 tools/art/machines_v6.py apply [3]   # wpisy manifestu → v6 (kopia v3 – art/v5_machines/…backup.json)
  python3 tools/art/machines_v6.py revert      # wpisy manifestu → v3 (tools/art/machines_v5.py revert)
  python3 tools/art/machines_v6.py status

Wariant 3 – paczka `borrowed-time-pulapki-i-tla 3` (zastępuje warianty 1 i 2 z paczek 1–2; ich pliki usunięte):
płótno 128×128 (bryła ~92 px, zmiękczona, półprzezroczyste krawędzie ruchu, podstawa (64, 127)), work 16 kl. 13 fps,
w taśmie `work` jest ofiara (MachineView ukrywa wtedy ofiarę dochodzącą do Maszyny), nowa Glass Path.
W Piwnicy płótno ×`floor_scale` (autor 19.11: +10% → 1,1, potem 1,29 = 165 px, 20.11 −5% → 1,225 ≈ 157 px) z filtrem `floor_filter`; w UI idle w skali całkowitej
(`ui_max_scale`). SpriteFrames: idle (1 kl.), work (pętla) + `_reduced`.
Krew ograniczona: paczka nie ma wersji bez krwi – placeholder jak w v5 (piksele krwi → neutralne tokeny).
"""
from __future__ import annotations

import json
import shutil
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import machines_v5 as v5  # noqa: E402  (edycja manifestu, kopia v3, paleta, REDUCE)

ROOT = v5.ROOT
# wariant → paczka, płótno, klatki pracy, fps, skala pliku, obrys (px pliku), maks. skala w UI, foldery,
# skala i filtr w Piwnicy (MachineView – tylko posadzka; inne ekrany bez zmian)
VARIANTS = {
    "3": {"pack": Path.home() / "Downloads/borrowed-time-pulapki-i-tla 3/pulapki", "frame": 128, "frames": 16,
          "fps": 13.0, "scale": 1, "pad": 2, "ui_max": 2, "dir": "assets/sprites/v6_3/machines",
          "anim": "assets/anim/v6_3_machines", "src": "borrowed-time-pulapki-i-tla 3",
          "floor_scale": 1.225, "floor_filter": "linear"},
}
VAR = VARIANTS["3"]
V6 = VAR["dir"]
ANIM = VAR["anim"]
FRAME = VAR["frame"]
FRAMES = VAR["frames"]
FPS = VAR["fps"]
OUTLINE_PAD = VAR["pad"]


def _use(argv: list) -> None:
    """Ustawia wariant z argv[2] (domyślnie 3) – globalne stałe ścieżek i formatu."""
    global VAR, V6, ANIM, FRAME, FRAMES, FPS, OUTLINE_PAD
    VAR = VARIANTS[argv[2] if len(argv) > 2 else "3"]
    V6, ANIM, FRAME, FRAMES, FPS, OUTLINE_PAD = (VAR["dir"], VAR["anim"], VAR["frame"], VAR["frames"], VAR["fps"],
                                                 VAR["pad"])

# machine id → art slug, icon id, plik paczki (trap-<name>) – dopasowanie jak v5 (D263): po id/nazwie; Cage of Shame
# → gibbet (klatka w ramie), Great Wheel → rack (po wyglądzie), Coil of Fate → tesla-coil, Glass Walk → glass-path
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
    ("glass_walk", "glass_path", "icon_machine_glass_walk", "glass-path"),
]


def idle(t: str, reduced: bool = False) -> str:
    return f"{V6}/idle/trap-{t}{'-reduced' if reduced else ''}.png"


def work(t: str, reduced: bool = False) -> str:
    return f"{V6}/work/trap-{t}-work{'-reduced' if reduced else ''}.png"


def outline(t: str) -> str:
    return f"{V6}/outline/trap-{t}-outline.png"


def frames(t: str) -> str:
    return f"{ANIM}/trap-{t}.tres"


# --- build -----------------------------------------------------------------------------------------------------

def _reduce(src: Path, dst: Path, swap: dict) -> None:
    from PIL import Image

    im = Image.open(src).convert("RGBA")
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            p = px[x, y]
            if p[3] and p[:3] in swap:
                px[x, y] = swap[p[:3]] + (p[3],)  # alfa zostaje (wariant 2: półprzezroczyste krawędzie)
    im.save(dst)


def _outline(src: Path, dst: Path, bone: tuple) -> None:
    from PIL import Image

    base = Image.open(src).convert("RGBA")
    r = OUTLINE_PAD
    w, h = base.width + 2 * r, base.height + 2 * r
    bp = base.load()
    a = [[False] * w for _ in range(h)]
    for y in range(base.height):
        for x in range(base.width):
            if bp[x, y][3] >= 128:  # obrys po bryle, nie po półprzezroczystych smugach
                a[y + r][x + r] = True
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    op = out.load()
    for y in range(h):
        for x in range(w):
            if any(0 <= x + dx < w and 0 <= y + dy < h and a[y + dy][x + dx]
                   for dy in range(-r, r + 1) for dx in range(-r, r + 1)):
                op[x, y] = bone + (255,)
    out.save(dst)


def _tres(t: str) -> str:
    ext = [idle(t), idle(t, True), work(t), work(t, True)]
    lines = [f"[gd_resource type=\"SpriteFrames\" load_steps={len(ext) + 2 * FRAMES + 1} format=3]", ""]
    for i, p in enumerate(ext, 1):
        lines.append(f"[ext_resource type=\"Texture2D\" path=\"res://{p}\" id=\"{i}\"]")
    lines.append("")
    sub = 0
    work_ids = {}
    for ext_id in (3, 4):
        ids = []
        for f in range(FRAMES):
            sub += 1
            ids.append(sub)
            lines += [f"[sub_resource type=\"AtlasTexture\" id=\"AtlasTexture_{sub}\"]", f"atlas = ExtResource(\"{ext_id}\")",
                      f"region = Rect2({f * FRAME}, 0, {FRAME}, {FRAME})", "filter_clip = true", ""]
        work_ids[ext_id] = ids

    def anim(name: str, texs: list, loop: bool) -> str:
        fr = ", ".join(f"{{\"duration\": 1.0, \"texture\": {x}}}" for x in texs)
        return f"{{\"frames\": [{fr}], \"loop\": {'true' if loop else 'false'}, \"name\": &\"{name}\", \"speed\": {FPS}}}"

    anims = [anim("idle", ["ExtResource(\"1\")"], False), anim("idle_reduced", ["ExtResource(\"2\")"], False),
             anim("work", [f"SubResource(\"AtlasTexture_{i}\")" for i in work_ids[3]], True),
             anim("work_reduced", [f"SubResource(\"AtlasTexture_{i}\")" for i in work_ids[4]], True)]
    lines += ["[resource]", f"animations = [{', '.join(anims)}]", ""]
    return "\n".join(lines)


def build(argv: list) -> int:
    _use(argv)
    pack = VAR["pack"]
    pal = v5._palette()
    swap = {pal[a]: pal[b] for a, b in v5.REDUCE.items()}
    for d in ("idle", "work", "outline"):
        (ROOT / V6 / d).mkdir(parents=True, exist_ok=True)
    (ROOT / ANIM).mkdir(parents=True, exist_ok=True)
    for _mid, _slug, _icon, t in MACHINES:
        si, sw = pack / f"grafiki/idle/trap-{t}.png", pack / f"grafiki/work/trap-{t}-work.png"
        if not si.exists() or not sw.exists():
            print(f"build: brak {si.name} / {sw.name} w {pack}")
            return 1
        shutil.copyfile(si, ROOT / idle(t))
        shutil.copyfile(sw, ROOT / work(t))
        _reduce(si, ROOT / idle(t, True), swap)
        _reduce(sw, ROOT / work(t, True), swap)
        _outline(si, ROOT / outline(t), pal["bone"])
        (ROOT / frames(t)).write_text(_tres(t), encoding="utf-8")
        print(f"build: {t}: idle/work + reduced, obrys, {frames(t)}")
    return 0


# --- manifest ---------------------------------------------------------------------------------------------------

def _v6_entries(entries: dict) -> dict:
    new = {}
    for mid, slug, icon, t in MACHINES:
        src = f"v6: {VAR['src']}/pulapki/grafiki/idle+work/trap-{t} (19.11.2026)"
        common = {"size": [FRAME, FRAME], "scale": VAR["scale"], "frames": 1, "category": "Maszyny", "filter": "nearest",
                  "style": "v6", "_old_size": [48, 48], "_old_scale": 2,
                  "floor_scale": VAR["floor_scale"], "floor_filter": VAR["floor_filter"]}
        base = {"id": f"machine_{slug}", "file": idle(t), **common, "spriteframes": frames(t),
                "animations": ["idle", "work"], "fps": FPS, "ui_max_scale": VAR["ui_max"], "status": "ok", "source": src,
                "note": f"v6 pixel art: płótno {FRAME}×{FRAME} ×{VAR['scale']}, w Piwnicy ×floor_scale (filtr "
                        f"floor_filter), praca = taśma work {FRAMES} kl. {FPS:g} fps z ofiarą (SpriteFrames); UI – "
                        "idle w skali całkowitej; powrót do v3: tools/art/machines_v6.py revert"}
        new[base["id"]] = base
        new[f"machine_{slug}_reduced"] = {**base, "id": f"machine_{slug}_reduced", "file": idle(t, True),
                                          "status": "placeholder",
                                          "source": f"v6: machines_v6.py build – {src}, krew → tokeny neutralne",
                                          "note": "placeholder _reduced (idle + work_reduced w SpriteFrames): piksele "
                                                  "krwi podmienione na neutralne tokeny; paczka nie ma wersji bez "
                                                  "krwi – do dorysowania"}
        new[f"machine_{slug}_outline"] = {"id": f"machine_{slug}_outline", "file": outline(t), **common,
                                          "size": [FRAME + 2 * OUTLINE_PAD] * 2, "status": "ok",
                                          "source": f"v6: machines_v6.py build – alfa idle/trap-{t}.png +{OUTLINE_PAD} px bone",
                                          "note": "obrys celu – płótno + obrys, w (−pad,−pad) px pliku od płótna (×floor_scale w Piwnicy)"}
        if icon in entries:
            new[icon] = {**{k: v for k, v in base.items() if k != "note"}, "id": icon, "alias_of": f"machine_{slug}"}
        if f"machine_hd_{mid}" in entries:
            new[f"machine_hd_{mid}"] = {**base, "id": f"machine_hd_{mid}",
                                        "note": "Maszyna w podglądzie Warsztatu – v6: idle w skali całkowitej"}
    return {k: v for k, v in new.items() if k in entries}


def _ids(entries: dict) -> list:
    out = []
    for mid, slug, icon, _t in MACHINES:
        for eid in (f"machine_{slug}", f"machine_{slug}_reduced", f"machine_{slug}_outline", icon,
                    f"machine_hd_{mid}"):
            if eid in entries:
                out.append(eid)
    return out


def apply(argv: list) -> int:
    _use(argv)
    for _m, _s, _i, t in MACHINES:
        for p in (idle(t), idle(t, True), work(t), work(t, True), outline(t), frames(t)):
            if not (ROOT / p).exists():
                print(f"apply: brak {p} – najpierw `build`")
                return 1
    if not v5.BACKUP.exists():
        print(f"apply: brak kopii v3 ({v5.BACKUP.relative_to(ROOT)}) – przerwane")
        return 1
    _, entries = v5._spans(v5.MANIFEST.read_text(encoding="utf-8"))
    new = _v6_entries(entries)
    v5._replace(new)
    print(f"apply: {len(new)} wpisów → v6")
    return 0


def revert(_argv: list) -> int:
    return v5.revert()


def status(_argv: list) -> int:
    _, entries = v5._spans(v5.MANIFEST.read_text(encoding="utf-8"))
    ids = _ids(entries)
    n = sum(1 for i in ids if entries[i].get("style") == "v6")
    print(f"Maszyny v6: {n}/{len(ids)} wpisów")
    for i in ids:
        print(f"  {entries[i].get('style', 'v3'):3s} {i:36s} {entries[i].get('file')}")
    return 0


def main(argv: list) -> int:
    cmd = argv[1] if len(argv) > 1 else "status"
    fn = {"build": build, "apply": apply, "revert": revert, "status": status}.get(cmd)
    if fn is None:
        print(__doc__)
        return 2
    return fn(argv)


if __name__ == "__main__":
    sys.exit(main(sys.argv))
