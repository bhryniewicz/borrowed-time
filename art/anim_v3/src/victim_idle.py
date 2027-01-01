#!/usr/bin/env python3
"""Pętle stania (idle) postaci Piwnicy ze statycznego sprite'a – opis art/anim_v3/victim_idle.json.

Uruchom:  python3 art/anim_v3/src/victim_idle.py [--only victim_x ...] [--manifest] [--preview DIR]
  → assets/anim/victim/<id>_idle.png (taśma pozioma, kadr = kadr sprite'a) + assets/anim/victim/victim.tres
    (SpriteFrames, animacja `<id bez victim_>_idle` na postać, czas w tikach: duration × 1/fps)
  --manifest  wpisy `<id>_idle` w data/assets.json (wstawiane/podmieniane tekstowo, reszta pliku nietknięta)
  --preview   arkusz ×3 i GIF każdej pętli do DIR

Ruch tylko przesunięciem całych pikseli: pole przesunięć całkowitych (dx, dy) na klatkę, próbkowanie najbliższe
(bez interpolacji i rozmycia, krawędzie i miękkość sprite'a zostają). Oddech: powyżej linii barków całość
(z głową) jedzie w górę o `amp × profile[k]`, pod linią bioder nic się nie rusza (stopy stoją), między – wiersze
się powielają. `regions` dokładają ruchy lokalne (karta, worek, szata, skrzydła/ogon przez maskę i kotwicę).
Klatka 0 = spoczynek = sprite statyczny („Ogranicz ruch”).
"""
from __future__ import annotations

import argparse
import json
import math
import re
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
DESC = ROOT / "art/anim_v3/victim_idle.json"
MANIFEST = ROOT / "data/assets.json"


def _line(v: float, top: int, h: int) -> float:
    return top + v * h if v <= 1.0 else v


def _ramp(d: np.ndarray, falloff: float) -> np.ndarray:
    """Waga 1 wewnątrz, liniowo do 0 w odległości `falloff` od prostokąta (d = odległość)."""
    if falloff <= 0:
        return (d <= 0).astype(float)
    return np.clip(1.0 - d / falloff, 0.0, 1.0)


def region_weight(reg: dict, w: int, h: int) -> np.ndarray:
    yy, xx = np.mgrid[0:h, 0:w].astype(float)
    if "mask" in reg:
        m = np.asarray(Image.open(ROOT / reg["mask"]).convert("RGBA"), dtype=float)[..., 3] / 255.0
    else:
        rects = reg["rects"] if "rects" in reg else [reg["rect"]]
        dist = np.full((h, w), np.inf)
        for x0, y0, x1, y1 in rects:
            dx = np.maximum(np.maximum(x0 - xx, xx - (x1 - 1)), 0)
            dy = np.maximum(np.maximum(y0 - yy, yy - (y1 - 1)), 0)
            dist = np.minimum(dist, np.hypot(dx, dy))
        m = _ramp(dist, float(reg.get("falloff", 0)))
    if "anchor" in reg:  # skrzydła/ogon: nasada stoi, końcówka rusza się najmocniej
        ax, ay = reg["anchor"]
        m = m * np.clip(np.hypot(xx - ax, yy - ay) / float(reg.get("reach", 40)), 0.0, 1.0)
    return m


def frame_value(spec, k: int, n: int) -> float:
    """Wartość na klatkę k: lista albo {"cos": a} (a·(1−cos)/2 – 0 w kl. 0, szczyt w połowie) / {"sin": a};
    `cycles` – ile okresów w pętli (skrzydła 1 = wolno, oddech zwykle 2)."""
    if isinstance(spec, list):
        return float(spec[k])
    t = 2 * math.pi * float(spec.get("cycles", 1)) * k / n
    if "cos" in spec:
        return float(spec["cos"]) * (1 - math.cos(t)) * 0.5
    return float(spec["sin"]) * math.sin(t)


_MAN: dict = {}


def man_entry(i: str) -> dict:
    if not _MAN:
        raw = json.loads(MANIFEST.read_text(encoding="utf-8"))
        lst = raw if isinstance(raw, list) else next(v for v in raw.values() if isinstance(v, list))
        _MAN.update({e["id"]: e for e in lst})
    return _MAN.get(i, {})


def build_frames(ch: dict, d: dict) -> tuple[list[Image.Image], dict]:
    c = {**d, **ch}
    base = man_entry(c["id"])
    src = Image.open(ROOT / c.get("src", base.get("file", f"assets/sprites/v3/cellar/{c['id']}.png"))).convert("RGBA")
    a = np.asarray(src)
    h, w = a.shape[:2]
    bb = src.getbbox()
    top, bot = bb[1], bb[3]
    fh = bot - top
    chest = _line(float(c["chest"]), top, fh)
    hip = _line(float(c["hip"]), top, fh)
    prof = list(c["profile"])
    n = len(prof)
    durs = list(c["durations"])
    assert len(durs) == n, f"{c['id']}: durations ≠ profile"
    yy, xx = np.mgrid[0:h, 0:w].astype(float)
    breath_w = np.clip((hip - yy) / max(1.0, hip - chest), 0.0, 1.0)
    regs = [(r, region_weight(r, w, h) if "wave" not in r else None) for r in c.get("regions", [])]
    frames = []
    for k in range(n):
        dx = np.zeros((h, w))
        dy = -float(c["amp"]) * prof[k] * breath_w
        for r, m in regs:
            if "wave" in r:
                wv = r["wave"]
                y0, y1, yb = float(wv["y0"]), float(wv["y1"]), float(wv.get("fade_bottom", wv["y1"]))
                wy = np.clip((yy - y0) / max(1.0, y1 - y0), 0.0, 1.0)
                wy = np.where(yy > y1, np.clip((yb - yy) / max(1.0, yb - y1), 0.0, 1.0), wy)
                ph = 2 * math.pi * yy / float(wv["wavelength"])
                t = 2 * math.pi * k / n
                dx += float(wv["amp"]) * wy * (np.sin(t + ph) - np.sin(ph)) * 0.5
            else:
                if "dx" in r:
                    dx += frame_value(r["dx"], k, n) * m
                if "dy" in r:
                    dy += frame_value(r["dy"], k, n) * m
        sx = np.clip(np.rint(xx - dx), 0, w - 1).astype(int)
        sy = np.clip(np.rint(yy - dy), 0, h - 1).astype(int)
        frames.append(Image.fromarray(a[sy, sx], "RGBA"))
    assert np.array_equal(np.asarray(frames[0]), a), f"{c['id']}: klatka 0 ≠ sprite statyczny"
    meta = {"fps": int(c["fps"]), "durations": durs, "size": [w, h], "n": n,
            "display_scale": base.get("display_scale", c.get("display_scale", 0.4)), "note": c.get("note", "")}
    return frames, meta


def write_tres(path: Path, items: list[tuple[str, str, dict]]) -> None:
    ext, sub, anims = [], [], []
    sid = 0
    for i, (cid, png, m) in enumerate(items, 1):
        ext.append(f'[ext_resource type="Texture2D" path="res://{png}" id="{i}"]')
        fr = []
        for k in range(m["n"]):
            sid += 1
            w, h = m["size"]
            sub.append(f'[sub_resource type="AtlasTexture" id="AtlasTexture_{sid}"]\natlas = ExtResource("{i}")\n'
                       f"region = Rect2({k * w}, 0, {w}, {h})\nfilter_clip = true\n")
            fr.append('{\n"duration": %.1f,\n"texture": SubResource("AtlasTexture_%d")\n}' % (m["durations"][k], sid))
        name = anim_name(cid)
        anims.append('{\n"frames": [%s],\n"loop": true,\n"name": &"%s",\n"speed": %.1f\n}'
                     % (", ".join(fr), name, m["fps"]))
    txt = (f"[gd_resource type=\"SpriteFrames\" load_steps={len(ext) + sid + 1} format=3]\n\n" + "\n".join(ext)
           + "\n\n" + "\n".join(sub) + "\n[resource]\nanimations = [" + ", ".join(anims) + "]\n")
    path.write_text(txt, encoding="utf-8")


def anim_name(cid: str) -> str:
    """Nazwa animacji w .tres grupy: id bez prefiksu grupy (victim_light → light_idle, fiend_imp_1 → imp_1_idle)."""
    return cid.split("_", 1)[1] + "_idle"


def manifest_entry(cid: str, png: str, tres: str, m: dict) -> dict:
    secs = sum(m["durations"]) / m["fps"]
    return {
        "id": f"{cid}_idle", "file": png, "category": "Animacje", "size": m["size"], "scale": 1,
        "display_scale": m["display_scale"], "filter": "linear", "frames": m["n"], "fps": m["fps"],
        "loop": True, "durations": m["durations"], "hit_frame": None, "gore": "none", "spriteframes": tres,
        "animations": [anim_name(cid)], "status": "placeholder",
        "source": f"generator art/anim_v3/src/victim_idle.py z {cid} (opis art/anim_v3/victim_idle.json)",
        "note": (f"pętla stania {m['n']} kl. · {m['fps']} fps · {secs:.2f} s; oddech przesunięciem pikseli, stopy "
                 f"nieruchome, kadr 1:1 ze sprite'em (poświaty _glow_1/2 pasują); klatka 0 = sprite statyczny "
                 f"(„Ogranicz ruch”). {m['note']}").strip(),
    }


def _entry_text(e: dict) -> str:
    body = json.dumps(e, ensure_ascii=False, indent=2)
    return "\n".join("    " + ln for ln in body.splitlines())


def _blocks(lines: list[str]) -> dict[str, tuple[int, int]]:
    """Wpisy manifestu jako bloki wierszy "    {" … "    }" / "    }," → {id: (start, koniec)}."""
    ids, start = {}, None
    for i, ln in enumerate(lines):
        if ln == "    {":
            start = i
        elif start is not None and ln in ("    }", "    },"):
            mm = re.search(r'^      "id": "([^"]+)"', "\n".join(lines[start:i]), re.M)
            if mm:
                ids[mm.group(1)] = (start, i)
            start = None
    return ids


def update_manifest(entries: list[dict]) -> None:
    """Wpisy `<id>_idle` wstawiane tekstowo zaraz za wpisem sprite'a bazowego `<id>` (istniejące – podmieniane);
    reszta pliku bez zmian (bez przeformatowania)."""
    lines = MANIFEST.read_text(encoding="utf-8").split("\n")
    for ent in entries:
        ids = _blocks(lines)
        if ent["id"] in ids:
            s, e = ids[ent["id"]]
            comma = lines[e].endswith(",")
            lines[s:e + 1] = (_entry_text(ent) + ("," if comma else "")).split("\n")
            continue
        base = ent["id"].removesuffix("_idle")
        s, e = ids[base]
        if lines[e] == "    },":
            lines[e + 1:e + 1] = (_entry_text(ent) + ",").split("\n")
        else:  # bazowy wpis był ostatni na liście
            lines[e] = "    },"
            lines[e + 1:e + 1] = _entry_text(ent).split("\n")
    MANIFEST.write_text("\n".join(lines), encoding="utf-8")
    json.loads(MANIFEST.read_text(encoding="utf-8"))  # kontrola składni


def preview(out: Path, cid: str, frames: list[Image.Image], m: dict, zoom: int = 3) -> None:
    out.mkdir(parents=True, exist_ok=True)
    w, h = m["size"]
    bg = (38, 34, 40, 255)
    big = []
    for f in frames:
        c = Image.new("RGBA", (w, h), bg)
        c.alpha_composite(f)
        big.append(c.resize((w * zoom, h * zoom), Image.NEAREST).convert("P", palette=Image.ADAPTIVE))
    big[0].save(out / f"{cid}_idle.gif", save_all=True, append_images=big[1:], loop=0,
                duration=[int(1000 * t / m["fps"]) for t in m["durations"]], disposal=2)
    sheet = Image.new("RGBA", (w * zoom * len(frames), h * zoom), bg)
    for k, f in enumerate(frames):
        sheet.alpha_composite(f.resize((w * zoom, h * zoom), Image.NEAREST), (k * w * zoom, 0))
    sheet.save(out / f"{cid}_idle_sheet.png")


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", nargs="*")
    ap.add_argument("--manifest", action="store_true")
    ap.add_argument("--preview")
    args = ap.parse_args()
    desc = json.loads(DESC.read_text(encoding="utf-8"))
    groups: dict[str, list] = {}
    entries = []
    for ch in desc["chars"]:
        cid = ch["id"]
        gname = ch.get("group", cid.split("_", 1)[0])
        grp = desc["groups"][gname]
        dflt = {**desc["defaults"], **grp.get("defaults", {})}
        (ROOT / grp["out_dir"]).mkdir(parents=True, exist_ok=True)
        png = f"{grp['out_dir']}/{cid}_idle.png"
        items = groups.setdefault(gname, [])
        if (args.only and cid not in args.only) or "creatures_mat" in man_entry(cid).get("source", ""):  # wygląd matowy: pliki prowadzi art/v3/three/creatures_mat/
            if (ROOT / png).exists():  # .tres zawsze z kompletem taśm grupy
                _, m = build_frames(ch, dflt)
                items.append((cid, png, m))
            continue
        frames, m = build_frames(ch, dflt)
        w, h = m["size"]
        strip = Image.new("RGBA", (w * m["n"], h), (0, 0, 0, 0))
        for k, f in enumerate(frames):
            strip.paste(f, (k * w, 0))
        strip.save(ROOT / png)
        items.append((cid, png, m))
        entries.append(manifest_entry(cid, png, grp["tres"], m))
        if args.preview:
            preview(Path(args.preview), cid, frames, m)
        print(f"{cid}_idle: {m['n']} kl. · {m['fps']} fps · {sum(m['durations']) / m['fps']:.2f} s")
    for gname, items in groups.items():
        if items:
            write_tres(ROOT / desc["groups"][gname]["tres"], items)
    if args.manifest:
        update_manifest(entries)
        print(f"manifest: {len(entries)} wpisów")


if __name__ == "__main__":
    main()
