#!/usr/bin/env python3
"""Pułapki z roju three.js (assets/sprites/v3/roj/) → gra: obrysy celu, SpriteFrames idle/work, rysunki schematów
tuszem i wpisy w data/assets.json. Po każdej zmianie taśm roju: ten skrypt, potem `godot --headless --import`.
Bez taśm `anim_trap_<id>_{idle,work}.png` praca składa się z dwóch sprite'ów statycznych.

python3 art/v3/roj_traps_wire.py

Pliki roju tylko czytamy. Wersje wycięte z arkuszy (art/v3/cut_traps_25_12.py) zostają pod `<id wpisu>_sheet`.
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
ROJ = "assets/sprites/v3/roj"
OUT = "assets/sprites/v3/roj_gra"      # pliki pochodne: obrysy, spoczynek z taśmy, tusz
ANIM = "assets/anim/roj_traps"
PX = 240                                # klatka; kratka 120, piksel ×2
UNIT = 128 / PX                         # MachineView liczy w płótnie 128
FLOOR = 120 / 128                       # 120 px w Piwnicy = 1 piksel kratki na 1 px ekranu
FILTER = "nearest"
OUTLINE = 4                             # px pliku = 2 px ekranu
WORK_FPS = 10.0
# id → (rodzina, fps spoczynku, hit_frame) z README anim_trap_<id>
TRAPS = {
    "horn_crusher": ("mech", 5, 5), "salt_pump": ("mech", 5, 4), "exorcism_bell": ("mech", 5, 2),
    "relic_mill": ("mech", 6, 5), "fear_condenser": ("tesla", 5, 5), "sacred_light": ("tesla", 5, 5),
    "sigil_projector": ("tesla", 5, 4), "penance_clock": ("tesla", 6, 6), "resonance_cage": ("ecto", 5, 4),
    "mist_compressor": ("ecto", 5, 5), "soul_separator": ("ecto", 5, 4), "ecto_still": ("ecto", 5, 6),
    "seal_generator": ("seal", 5, 5), "cleansing_furnace": ("seal", 5, 3),
    "curse_splitter": ("seal", 5, 5), "sin_archive": ("seal", 5, 5),
}
# niebieski prąd: taśma pracy `_work_volt.png` (art/v3/three/roj_25_12/_volt/recolor.py)
VOLT = {"fear_condenser", "sacred_light", "sigil_projector", "penance_clock"}
# skąd wychodzi efekt (px klatki 240; TrapFx) – dysza, soczewka, iskra; bez wpisu: środek bryły
MUZZLE = {"fear_condenser": (120, 120), "sacred_light": (156, 58), "salt_pump": (54, 188), "exorcism_bell": (120, 214)}
TURNS = {"sacred_light"}  # rysunek patrzy w prawo; cel z lewej – MachineView odbija bryłę
# efekty na celu (TrapFx): id → (plik, klatka, klatek, kl./s, kotwica w klatce, skala, klatka przy „Ogranicz ruch”)
FX = {
    "bolt": ("fx_chain_lightning_volt", (256, 96), 6, 18, (0, 48), 1, 1),
    "bolt_hit": ("fx_chain_lightning_hit_volt", (64, 64), 6, 18, (32, 32), 1, 1),
    "beam": ("fx_light_beam_volt", (256, 48), 6, 12, (0, 24), 1, 0),
    "beam_hit": ("fx_light_beam_hit_volt", (64, 64), 6, 12, (32, 32), 1, 0),
    "salt": ("fx_salt_splash", (192, 128), 8, 12, (96, 100), 1, 2),
    "bell": ("fx_bell_wave", (256, 128), 8, 12, (128, 64), 3, 3),
    "weak": ("fx_bell_wave_mark", (24, 24), 1, 1, (12, 24), 1, 0),
    "slow": ("fx_slow_mark", (24, 24), 1, 1, (12, 24), 1, 0),
    "cage_back": ("fx_cage_hold_back", (128, 160), 8, 10, (64, 138), 1, 0),
    "cage_front": ("fx_cage_hold_front", (128, 160), 8, 10, (64, 138), 1, 0),
    "soul": ("fx_soul_pull", (96, 128), 8, 12, (48, 120), 1, 3),
    "shield": ("fx_sigil_shield", (160, 160), 8, 7, (80, 80), 1, 0),
    "immune": ("fx_sigil_shield_immune", (160, 160), 8, 7, (80, 80), 1, 0),
}
REST_WORK = [5, 3]                      # praca bez taśmy: spoczynek, uderzenie (czas w klatkach WORK_FPS)
# papier karty Maszyny – rodziny pułapek nie mają jeszcze własnych druków
SHEETS = {"mech": "trial", "tesla": "trial", "ecto": "penance", "seal": "verdict"}


def bone():
    raw = (ROOT / "assets/palette/palette.json").read_text()
    d = json.loads(raw)

    def find(o):
        if isinstance(o, dict):
            if isinstance(o.get("bone"), str):
                return o["bone"]
            if o.get("name") == "bone":
                return o.get("value") or o.get("hex")
            o = list(o.values())
        if isinstance(o, list):
            for v in o:
                r = find(v)
                if r:
                    return r
        return None
    h = find(d).lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def outline(im):
    a = np.pad(np.array(im.convert("RGBA"))[..., 3] > 0, OUTLINE)
    big = a.copy()
    for dx in range(-OUTLINE, OUTLINE + 1, 2):
        for dy in range(-OUTLINE, OUTLINE + 1, 2):
            if abs(dx) + abs(dy) <= OUTLINE:
                big |= np.roll(a, (dy, dx), (0, 1))
    out = np.zeros((*big.shape, 4), np.uint8)
    out[..., :3] = bone()
    out[..., 3] = big * 255
    return Image.fromarray(out, "RGBA")


def ink(card):
    """Sama kreska z karty 200×260 (bez papieru): jasny druk rastra i papier → przezroczyste."""
    im = np.array(card.convert("RGBA").crop((26, 55, 184, 192)))
    dark = im[..., :3].astype(float) @ (0.299, 0.587, 0.114) < 150
    im[..., 3] = np.where(dark, im[..., 3], 0)
    ys, xs = np.where(im[..., 3] > 0)
    return Image.fromarray(im[ys.min():ys.max() + 1, xs.min():xs.max() + 1], "RGBA")


def tres(path, anims):
    """anims: nazwa → (plik, liczba klatek | None = cały plik ×1, fps, [czasy]); hit w metadanych."""
    ext, sub, lines, ids = [], [], [], {}

    def tex(f):
        if f not in ids:
            ids[f] = str(len(ids) + 1)
            ext.append(f'[ext_resource type="Texture2D" path="res://{f}" id="{ids[f]}"]')
        return ids[f]
    n = 0
    hits = {}
    for name, (frames, fps, hit) in anims.items():
        fr = []
        for f, i, dur in frames:
            t = tex(f)
            if i is None:
                ref = f'ExtResource("{t}")'
            else:
                n += 1
                sub.append(f'[sub_resource type="AtlasTexture" id="A{n}"]\natlas = ExtResource("{t}")\n'
                           f'region = Rect2({i * PX}, 0, {PX}, {PX})\nfilter_clip = true\n')
                ref = f'SubResource("A{n}")'
            fr.append(f'{{"duration": {float(dur)}, "texture": {ref}}}')
        lines.append(f'{{"frames": [{", ".join(fr)}], "loop": true, "name": &"{name}", "speed": {float(fps)}}}')
        if hit is not None:
            hits[name] = hit
    meta = ", ".join(f'"{k}": {v}' for k, v in hits.items())
    path.write_text(f'[gd_resource type="SpriteFrames" load_steps={len(ext) + n + 1} format=3]\n\n' + "\n".join(ext)
                    + "\n\n" + "\n".join(sub) + f'\n[resource]\nanimations = [{", ".join(lines)}]\n'
                    f'metadata/hit_frame = {{{meta}}}\n')


def main():
    for d in (OUT, ANIM):
        (ROOT / d).mkdir(parents=True, exist_ok=True)
    new = []
    for tid, (fam, idle_fps, hit) in TRAPS.items():
        strips = {k: f"{ROJ}/anim_trap_{tid}_{k}.png" for k in ("idle", "work")}
        if tid in VOLT:
            strips["work"] = strips["work"].replace("_work.png", "_work_volt.png")
        full = all((ROOT / f).exists() for f in strips.values())
        still = f"{ROJ}/trap_{tid}.png"
        if full:
            count = {k: Image.open(ROOT / f).width // PX for k, f in strips.items()}
            first = Image.open(ROOT / strips["idle"]).convert("RGBA").crop((0, 0, PX, PX))
            if first.tobytes() != Image.open(ROOT / still).convert("RGBA").tobytes():  # Zegar Pokuty: inna tarcza
                still = f"{OUT}/trap_{tid}.png"
                first.save(ROOT / still, optimize=True)
            anims = {"idle": ([(strips["idle"], i, 1) for i in range(count["idle"])], idle_fps, None),
                     "work": ([(strips["work"], i, 1) for i in range(count["work"])], WORK_FPS, hit)}
        else:
            strips = {"idle": still, "work": f"{ROJ}/trap_{tid}_work.png"}
            anims = {"idle": ([(still, None, 1)], idle_fps, None),
                     "work": ([(still, None, REST_WORK[0]), (strips["work"], None, REST_WORK[1])], WORK_FPS, 1)}
        sf = f"{ANIM}/trap_{tid}.tres"
        tres(ROOT / sf, anims)
        outline(Image.open(ROOT / still)).save(ROOT / f"{OUT}/trap_{tid}_outline.png", optimize=True)
        im = ink(Image.open(ROOT / f"{ROJ}/cards_schematics_all_{tid}.png"))
        im.save(ROOT / f"{OUT}/schem_ink_{tid}.png", optimize=True)

        src = "three.js: art/v3/three/roj_25_12/"
        base = {"scale": 1, "frames": 1, "category": "Maszyny", "filter": FILTER}
        body = {"style": "v6", "display_scale": round(UNIT, 6), "floor_scale": FLOOR, "floor_filter": FILTER}
        note = f"pułapka, rodzina {fam}"
        new += [
            {"id": f"machine_{tid}", "file": still, "size": [PX, PX], **base, **body, "spriteframes": sf,
             "animations": ["idle", "work"], "fps": WORK_FPS, "hit_frame": anims["work"][2], "status": "ok",
             "source": f"{src}trap_{tid}", "note": note + ("" if full else "; praca z dwóch sprite'ów – taśmy w drodze"),
             **({"muzzle": list(MUZZLE[tid])} if tid in MUZZLE else {}),
             **({"turns": True} if tid in TURNS else {})},
            {"id": f"machine_{tid}_outline", "file": f"{OUT}/trap_{tid}_outline.png", "size": [PX + 2 * OUTLINE] * 2,
             **base, **body, "status": "ok", "source": "art/v3/roj_traps_wire.py", "note": "obrys celu"},
            {"id": f"machine_hd_{tid}", "file": still, "size": [PX, PX], **base, "display_scale": 1.0, "status": "ok",
             "source": f"{src}trap_{tid}", "note": note + "; duży kadr"},
            {"id": f"icon_machine_{tid}", "file": f"{ROJ}/icons_traps_{tid}.png", "size": [48, 48], **base,
             "display_scale": 1.0, "status": "ok", "source": f"{src}icons_traps", "note": note + "; miniatura"},
            {"id": f"schem_card_{tid}", "file": f"{ROJ}/cards_schematics_all_{tid}.png", "size": [200, 260], **base,
             "display_scale": 1.0, "category": "Drzewka", "status": "ok", "source": f"{src}cards_schematics_all",
             "note": "karta schematu; miejsca na teksty: README źródła"},
            {"id": f"schem_ink_{tid}", "file": f"{OUT}/schem_ink_{tid}.png", "size": list(im.size), **base,
             "display_scale": 1.0, "category": "Drzewka", "status": "ok", "source": "art/v3/roj_traps_wire.py",
             "note": "sama kreska z karty schematu – pokaz wygranej w wielkim bębnie (ReelBonusPrize)"},
        ]
        for k, (frames, fps, h) in anims.items():
            e = {"id": f"machine_{tid}_{k}", "file": strips[k], "category": "Animacje", "size": [PX, PX],
                 "frames": len(frames), "fps": fps, "loop": True, "durations": [f[2] for f in frames]}
            if h is not None:
                e["hit_frame"] = h
            new.append({**e, "gore": "full", "spriteframes": sf, "animations": [k], "filter": FILTER,
                        "display_scale": round(UNIT, 6), "status": "ok" if full else "placeholder",
                        "source": f"{src}anim_trap_{tid}" if full else f"{src}trap_{tid}",
                        "note": f"taśma {k}" if full else f"{k} z dwóch sprite'ów statycznych, do podmiany na taśmę"})
    for fid, (f, size, frames, fps, anchor, scale, still_at) in FX.items():
        im = Image.open(ROOT / f"{ROJ}/{f}.png")
        assert im.size == (size[0] * frames, size[1]), f
        new.append({"id": f"fx_trap_{fid}", "file": f"{ROJ}/{f}.png", "size": list(size), "scale": scale,
                    "frames": frames, "fps": fps, "anchor": list(anchor), "still": still_at, "category": "Maszyny",
                    "filter": FILTER, "display_scale": 1.0, "status": "ok", "source": "three.js: art/v3/three/roj_25_12/",
                    "note": "efekt pułapki (scripts/ui/trap_fx.gd)"})
    p = ROOT / "data/assets.json"
    d = json.loads(p.read_text())
    at = {a["id"]: i for i, a in enumerate(d["assets"])}
    for fam, old in SHEETS.items():
        e = dict(d["assets"][at[f"machine_sheet_{old}"]])
        new.append({**e, "id": f"machine_sheet_{fam}", "status": "placeholder",
                    "note": f"pożyczony druk machine_sheet_{old}; własny papier rodziny do narysowania"})
    for e in new:
        i = at.get(e["id"])
        if i is None:
            d["assets"].append(e)
            continue
        old = d["assets"][i]
        if "cut_traps_25_12" in old.get("source", "") and e["id"] + "_sheet" not in at:
            d["assets"].append({**old, "id": e["id"] + "_sheet", "note": old["note"] + "; wariant z arkusza, nieużywany"})
        d["assets"][i] = e
    p.write_text(json.dumps(d, ensure_ascii=False, indent=2) + "\n")
    print(len(new), "wpisów")


if __name__ == "__main__":
    main()
