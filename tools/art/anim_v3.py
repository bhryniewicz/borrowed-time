#!/usr/bin/env python3
"""Animacje v3 „Borrowed Time” – taśmy PNG + SpriteFrames .tres z klatek paczki v3 (ilustracje, filtr liniowy).

Zastępuje stare narzędzie pixel art (tools/archiwum/anim_pixel.py, nieaktualne od v3, 09.11.2026).
Logika jak skrypty A1/A2/A3 (09.11.2026), ale opis każdej rzeczy jest danymi:

  art/anim_v3/<rzecz>.json   (<rzecz> = folder assets/anim/<rzecz>/ = plik <rzecz>.tres)

Użycie (zawsze `python3 -I`):
  python3 -I tools/art/anim_v3.py build [rzecz…] [--force]   # taśmy + .png.import (fix_alpha_border) + .tres
  python3 -I tools/art/anim_v3.py check [rzecz…] [--deep]    # .json ↔ .tres ↔ taśma ↔ manifest, pary _reduced
  python3 -I tools/art/anim_v3.py preview <rzecz> [anim…]    # art/previews/<rzecz>_<anim>_sheet.png + .gif
  python3 -I tools/art/anim_v3.py manifest <rzecz>…          # wpisy do manifestu (JSON na stdout)

Paczka v3: ścieżka "v3:<rel>" = $BT_V3_ROOT/<rel> (domyślnie ../borrowed-time-v3-game obok repo);
inne ścieżki są względem repo (np. art/anim_v3/src/<plik>.png).
`build` zapisuje taśmę tylko, gdy zmieniły się piksele (bez --force), i .tres tylko, gdy zmienił się tekst.
Paleta 17 tokenów NIE jest sprawdzana (ilustracje v3).

Format opisu rzeczy (pełny opis: .claude/skills/animacja-pixel/SKILL.md §4):
{
  "thing": "machine_rack",
  "filter_clip": true,            # AtlasTexture.filter_clip (filtr liniowy nie łapie sąsiedniej klatki)
  "sub_order": "anims",           # numeracja AtlasTexture: "anims" (kolejność animacji) | "strips"
  "strips": [                     # kolejność = ExtResource id 1…n w .tres
    {"id": "machine_rack_work",   # plik assets/anim/<rzecz>/<id>.png
     "frames": [segment, …],      # klatki taśmy = sklejone segmenty
     "source": "assets/Animations/…",   # opis do manifestu ("v3: " + source)
     "display_scale": 0.5, "gore": "full", "note": "…"}   # opcjonalne
  ],
  "animations": [                 # kolejność = kolejność w SpriteFrames
    {"name": "work", "strip": "machine_rack_work", "frames": [1, 2, 3], "durations": [1, 1, 1],
     "fps": 6, "loop": true, "hit_frame": 2}   # hit_frame od 0, indeks w animacji (nie w taśmie)
  ]
}
Segmenty klatek:
  {"split": <png>, "n": 8, "crop_w": 170}   taśma v3 → n klatek (szer. = W // n; crop_w = lewa część klatki,
                                            reszta musi być pusta)
  {"image": <png>} | {"images": [<png>, …]} pojedyncze klatki
  {"remap": {"image": <spoczynek>, "work": <taśma>, "reduced": <taśma _reduced>, "n": 8}}
                                            spoczynek bez krwi z mapy kolorów pary v3 (jak A1)
  {"deblood": <segment>, "mode": "lift"|"luma", "protect": [[x0,y0,x1,y1]], "feather": 0}
                                            _reduced przemalowaniem czerwieni (jak G8 deblood.py)
  + opcjonalnie w każdym segmencie: "crop": [x0,y0,x1,y1], "resize": [w,h] (LANCZOS), "pad": [px,py],
    "same_as": <png> (klatka 0 segmentu musi być identyczna z plikiem)
  + "tween": "crossfade", "steps": k, "wrap": true   klatki pośrednie przez przenikanie (alfa premultiplied):
    po każdej klatce segmentu k klatek mieszanki z następną (t = 1/(k+1)…k/(k+1)); wrap = ostatnia → pierwsza
    klatka segmentu (pętla), bez wrap ostatnia klatka bez mieszanki. Wynik: n·(k+1) klatek (bez wrap: −k).
    Placeholder płynności Maszyn (decyzja autora 09.11, wariant B); w animacji fps × (k+1), klatki oryginalne
    na indeksach i·(k+1), hit_frame na klatce oryginalnej. Pole animacji "base": {"fps", "durations",
    "hit_frame"} = animacja przed przenikaniem – check pilnuje tego samego czasu cyklu i czasu do uderzenia.
"""
from __future__ import annotations

import colorsys
import glob
import io
import json
import os
import re
import sys
from pathlib import Path

try:
    from PIL import Image, ImageDraw
except ImportError:  # `python3 -I` wyłącza site-packages użytkownika – tam zwykle jest Pillow (pip --user)
    import site
    sys.path.append(site.getusersitepackages())
    from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art/anim_v3"
OUT = ROOT / "assets/anim"
PREV = ROOT / "art/previews"
V3 = Path(os.environ.get("BT_V3_ROOT") or ROOT.parent / "borrowed-time-v3-game")


# ------------------------------------------------------------------ pliki
def resolve(p: str) -> Path:
    return V3 / p[3:] if p.startswith("v3:") else ROOT / p


def load(thing: str) -> dict:
    p = SRC / f"{thing}.json"
    if not p.is_file():
        raise SystemExit(f"brak opisu {p.relative_to(ROOT)}")
    spec = json.loads(p.read_text(encoding="utf-8"))
    if spec.get("thing") != thing:
        raise SystemExit(f"{p.relative_to(ROOT)}: pole thing = {spec.get('thing')!r}, oczekiwano {thing!r}")
    return spec


def all_things() -> list[str]:
    return sorted(Path(f).stem for f in glob.glob(str(SRC / "*.json")))


def rgba(p: str) -> Image.Image:
    return Image.open(resolve(p)).convert("RGBA")


# ------------------------------------------------------------------ klatki
def split(p: str, n: int, crop_w: int | None = None) -> list[Image.Image]:
    im = rgba(p)
    fw = im.width // n
    w = crop_w or fw
    out = []
    for i in range(n):
        out.append(im.crop((i * fw, 0, i * fw + w, im.height)))
        if crop_w and crop_w < fw and im.crop((i * fw + w, 0, (i + 1) * fw, im.height)).getbbox() is not None:
            raise SystemExit(f"{p}: crop_w {crop_w} ucina niepustą część klatki {i}")
    return out


def reduce_idle(idle, work_f0, red_f0, work_all, red_all):
    """Spoczynek bez krwi (A1): piksel jak w klatce 0 pracy → piksel z work_reduced; reszta przez mapę kolorów
    work → work_reduced (deterministyczna w v3), brakujące kolory – najbliższy znany (< 40)."""
    cmap = {}
    for a, b in zip(work_all.getdata(), red_all.getdata()):
        if a[3] or b[3]:
            cmap.setdefault(a, b)
    keys = [k for k in cmap if k[3] > 0]
    changed = [k for k in keys if cmap[k] != k]
    out = idle.copy()
    px, w0, r0 = out.load(), work_f0.load(), red_f0.load()
    cache = {}
    W, H = out.size
    for y in range(H):
        for x in range(W):
            p = px[x, y]
            if p[3] == 0:
                continue
            if p == w0[x, y]:
                px[x, y] = r0[x, y]
                continue
            if p in cmap:
                px[x, y] = cmap[p]
                continue
            if p not in cache:
                best, bd = None, 10 ** 9
                for k in keys:
                    d = (k[0] - p[0]) ** 2 + (k[1] - p[1]) ** 2 + (k[2] - p[2]) ** 2
                    if d < bd:
                        best, bd = k, d
                if best in changed and bd < 40 ** 2:
                    q = cmap[best]
                    cache[p] = (q[0], q[1], q[2], p[3])
                else:
                    cache[p] = p
            px[x, y] = cache[p]
    return out


def _smooth(x, a, b):
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3 - 2 * t)


def _deblood_color(p, mode):
    """G8: czerwień krwi → ten sam odcień, s 0,24, jaśniej (lift) albo ta sama luma (luma, ciemne tła)."""
    if p[3] == 0:
        return p
    h, s, v = colorsys.rgb_to_hsv(p[0] / 255, p[1] / 255, p[2] / 255)
    hd = min(h, 1 - h)
    lo = 0.17 - 0.11 * _smooth(s, 0.5, 0.7)
    w = (1 - _smooth(hd, 0.045, 0.075)) * _smooth(s, 0.30, 0.42) * _smooth(v, lo, lo + 0.10)
    wd = (1 - _smooth(hd, 0.045, 0.075)) * _smooth(s, 0.5, 0.7) * (1 - w)
    if w <= 0 and wd <= 0:
        return p
    if mode == "lift":
        vt = min(0.25 + 0.33 * v, v + 0.08)
    else:
        luma = 0.299 * p[0] / 255 + 0.587 * p[1] / 255 + 0.114 * p[2] / 255
        vt = min(luma * 1.25 + 0.02, v)
    t = colorsys.hsv_to_rgb(h, 0.24, vt)
    d = colorsys.hsv_to_rgb(h, 0.24, v)
    return tuple(int(round(p[i] * (1 - w - wd) + t[i] * 255 * w + d[i] * 255 * wd)) for i in range(3)) + (p[3],)


def deblood(im, mode="lift", protect=(), feather=0):
    W = im.width
    cache, out = {}, []
    for i, p in enumerate(im.getdata()):
        keep = 0.0
        if protect:
            x, y = i % W, i // W
            for a, b, c, d in protect:
                dist = max(max(a - x, 0, x - (c - 1)), max(b - y, 0, y - (d - 1)))
                k = 1.0 if dist == 0 else (1.0 - dist / feather if feather and dist < feather else 0.0)
                keep = max(keep, k)
            if keep >= 1.0:
                out.append(p)
                continue
        q = cache.get(p)
        if q is None:
            q = cache[p] = _deblood_color(p, mode)
        if keep > 0:
            q = tuple(int(round(p[j] * keep + q[j] * (1 - keep))) for j in range(3)) + (p[3],)
        out.append(q)
    r = Image.new("RGBA", im.size)
    r.putdata(out)
    return r


def crossfade(a: Image.Image, b: Image.Image, t: float) -> Image.Image:
    """Mieszanka a→b (0 < t < 1) w alfie premultiplied – miękkie krawędzie v3 bez ciemnych obwódek."""
    out, u = [], 1.0 - t
    for p, q in zip(a.getdata(), b.getdata()):
        if p == q:
            out.append(p)
            continue
        wa, wb = p[3] * u, q[3] * t
        al = wa + wb
        if al <= 0:
            out.append((0, 0, 0, 0))
            continue
        out.append(tuple(min(255, int(round((p[i] * wa + q[i] * wb) / al))) for i in range(3)) + (int(round(al)),))
    r = Image.new("RGBA", a.size)
    r.putdata(out)
    return r


def tween(fr: list[Image.Image], seg: dict) -> list[Image.Image]:
    mode = seg["tween"]
    if mode != "crossfade":
        raise SystemExit(f"nieznany tween {mode!r} (jest: crossfade)")
    k, wrap = int(seg.get("steps", 1)), bool(seg.get("wrap", True))
    out = []
    for i, f in enumerate(fr):
        out.append(f)
        if i + 1 < len(fr) or wrap:
            g = fr[(i + 1) % len(fr)]
            out += [crossfade(f, g, j / (k + 1)) for j in range(1, k + 1)]
    return out


def segment(seg: dict) -> list[Image.Image]:
    if "split" in seg:
        fr = split(seg["split"], seg["n"], seg.get("crop_w"))
    elif "image" in seg:
        fr = [rgba(seg["image"])]
    elif "images" in seg:
        fr = [rgba(p) for p in seg["images"]]
    elif "remap" in seg:
        r = seg["remap"]
        work, red = split(r["work"], r["n"]), split(r["reduced"], r["n"])
        fr = [reduce_idle(rgba(r["image"]), work[0], red[0], rgba(r["work"]), rgba(r["reduced"]))]
    elif "deblood" in seg:
        fr = [deblood(f, seg.get("mode", "lift"), [tuple(x) for x in seg.get("protect", [])], seg.get("feather", 0))
              for f in segment(seg["deblood"])]
    else:
        raise SystemExit(f"nieznany segment: {seg}")
    if "crop" in seg:
        fr = [f.crop(tuple(seg["crop"])) for f in fr]
    if "resize" in seg:
        fr = [f.resize(tuple(seg["resize"]), Image.LANCZOS) for f in fr]
    if "pad" in seg:
        px, py = seg["pad"]
        out = []
        for f in fr:
            c = Image.new("RGBA", (f.width + 2 * px, f.height + 2 * py), (0, 0, 0, 0))
            c.paste(f, (px, py))
            out.append(c)
        fr = out
    if "tween" in seg:
        fr = tween(fr, seg)
    if "same_as" in seg and fr[0].tobytes() != rgba(seg["same_as"]).tobytes():
        raise SystemExit(f"klatka 0 segmentu ≠ {seg['same_as']}")
    return fr


def seg_count(seg: dict) -> int:
    if "tween" in seg:
        n, k = seg_count({x: v for x, v in seg.items() if x != "tween"}), int(seg.get("steps", 1))
        return n * (k + 1) - (0 if seg.get("wrap", True) else k)
    if "split" in seg:
        return seg["n"]
    if "images" in seg:
        return len(seg["images"])
    if "deblood" in seg:
        return seg_count(seg["deblood"])
    return 1


def strip_frames(st: dict) -> list[Image.Image]:
    fr = [f for s in st["frames"] for f in segment(s)]
    w, h = fr[0].size
    for i, f in enumerate(fr):
        if f.size != (w, h):
            raise SystemExit(f"{st['id']}: klatka {i} ma {f.size}, kadr {w}×{h}")
    return fr


def strip_count(st: dict) -> int:
    return sum(seg_count(s) for s in st["frames"])


def hstrip(frames: list[Image.Image]) -> Image.Image:
    w, h = frames[0].size
    s = Image.new("RGBA", (w * len(frames), h), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        s.paste(f, (i * w, 0))
    return s


# ------------------------------------------------------------------ .tres
def num(x) -> str:
    return str(float(x))


def tres_text(spec: dict, sizes: dict[str, tuple[int, int]]) -> str:
    thing = spec["thing"]
    used = {a["strip"] for a in spec["animations"]}
    strips = [s["id"] for s in spec["strips"] if s["id"] in used]
    ext = {s: i + 1 for i, s in enumerate(strips)}
    clip = "\nfilter_clip = true" if spec.get("filter_clip", True) else ""
    order = list(range(len(spec["animations"])))
    if spec.get("sub_order", "anims") == "strips":
        order.sort(key=lambda k: strips.index(spec["animations"][k]["strip"]))
    sid, subs, ids = 0, [], {}
    for k in order:
        a = spec["animations"][k]
        w, h = sizes[a["strip"]]
        for j, i in enumerate(a["frames"]):
            sid += 1
            ids[(k, j)] = sid
            subs.append(f'[sub_resource type="AtlasTexture" id="AtlasTexture_{sid}"]\natlas = ExtResource("{ext[a["strip"]]}")\n'
                        f'region = Rect2({i * w}, 0, {w}, {h}){clip}')
    anims = []
    for k, a in enumerate(spec["animations"]):
        fr = ['{\n"duration": %s,\n"texture": SubResource("AtlasTexture_%d")\n}' % (num(d), ids[(k, j)])
              for j, d in enumerate(a["durations"])]
        anims.append('{\n"frames": [%s],\n"loop": %s,\n"name": &"%s",\n"speed": %s\n}'
                     % (", ".join(fr), "true" if a["loop"] else "false", a["name"], num(a["fps"])))
    t = f'[gd_resource type="SpriteFrames" load_steps={len(strips) + sid + 1} format=3]\n\n'
    t += "\n".join(f'[ext_resource type="Texture2D" path="res://assets/anim/{thing}/{s}.png" id="{ext[s]}"]' for s in strips)
    t += "\n\n" + "\n\n".join(subs) + "\n\n[resource]\nanimations = [" + ", ".join(anims) + "]\n"
    hits = {a["name"]: a["hit_frame"] for a in spec["animations"] if a.get("hit_frame") is not None}
    if hits:
        t += "metadata/hit_frame = {\n" + ",\n".join(f'"{k}": {v}' for k, v in sorted(hits.items())) + "\n}\n"
    return t


def parse_tres(path: Path) -> dict:
    """-> {"ext": {id: strip}, "anims": [{name, strip, frames, durations, fps, loop, size, clip}], "hits": {}}"""
    t = path.read_text(encoding="utf-8")
    ext = {i: re.search(r"/([^/]+)\.png$", p).group(1)
           for p, i in re.findall(r'\[ext_resource type="Texture2D" path="([^"]+)" id="([^"]+)"\]', t)}
    subs = {}
    for sid, body in re.findall(r'\[sub_resource type="AtlasTexture" id="([^"]+)"\]\n(.*?)(?=\n\[|\Z)', t, re.S):
        m = re.search(r'atlas = ExtResource\("([^"]+)"\)\nregion = Rect2\((\d+), (\d+), (\d+), (\d+)\)', body)
        subs[sid] = (ext[m.group(1)], *map(int, m.groups()[1:]), "filter_clip = true" in body)
    res = t[t.index("[resource]"):]
    anims = []
    for frames, loop, name, speed in re.findall(
            r'\{\n"frames": \[(.*?)\],\n"loop": (true|false),\n"name": &"([^"]+)",\n"speed": ([0-9.]+)\n\}', res, re.S):
        fr = re.findall(r'"duration": ([0-9.]+),\n"texture": SubResource\("([^"]+)"\)', frames)
        ss = [subs[s] for _, s in fr]
        anims.append({"name": name, "strip": ss[0][0], "strips": {s[0] for s in ss},
                      "frames": [s[1] // s[3] if s[3] else 0 for s in ss], "x": [s[1] for s in ss], "y": [s[2] for s in ss],
                      "sizes": {(s[3], s[4]) for s in ss}, "clip": {s[5] for s in ss},
                      "durations": [float(d) for d, _ in fr], "fps": float(speed), "loop": loop == "true",
                      "sub_ids": [int(s.split("_")[-1]) for _, s in fr]})
    hits = {}
    if "metadata/hit_frame" in res:
        blk = res[res.index("metadata/hit_frame"):]
        blk = blk[:blk.index("}") + 1]
        hits = {k: int(v) for k, v in re.findall(r'"([^"]+)": (\d+)', blk)}
    return {"ext": ext, "anims": anims, "hits": hits, "text": t}


# ------------------------------------------------------------------ build
def fix_import(png: Path) -> bool:
    imp = Path(str(png) + ".import")
    if not imp.exists():
        return False
    t = imp.read_text(encoding="utf-8")
    t2 = t.replace("process/fix_alpha_border=false", "process/fix_alpha_border=true")
    if t2 != t:
        imp.write_text(t2, encoding="utf-8")
        return True
    return False


def build(thing: str, force: bool = False) -> dict:
    spec = load(thing)
    d = OUT / thing
    d.mkdir(parents=True, exist_ok=True)
    sizes, rep = {}, {"strips_changed": [], "strips_same": [], "import_fixed": [], "tres": "bez zmian"}
    for st in spec["strips"]:
        fr = strip_frames(st)
        sizes[st["id"]] = fr[0].size
        img = hstrip(fr)
        png = d / f"{st['id']}.png"
        same = False
        if png.exists() and not force:
            old = Image.open(png).convert("RGBA")
            same = old.size == img.size and old.tobytes() == img.tobytes()
        if same:
            rep["strips_same"].append(st["id"])
        else:
            img.save(png, optimize=True)
            rep["strips_changed"].append(st["id"])
        if fix_import(png):
            rep["import_fixed"].append(st["id"])
    t = tres_text(spec, sizes)
    tp = d / f"{thing}.tres"
    old = tp.read_text(encoding="utf-8") if tp.exists() else None
    if old != t:
        tp.write_text(t, encoding="utf-8")
        rep["tres"] = "nowy" if old is None else "zmieniony"
    return rep


# ------------------------------------------------------------------ manifest
def merged_manifest() -> dict[str, dict]:
    """data/assets.json + art/v3/manifest_*.json (update/add, kolejno – późniejszy wygrywa)."""
    base = {e["id"]: dict(e) for e in json.loads((ROOT / "data/assets.json").read_text(encoding="utf-8"))["assets"]}
    for f in sorted(glob.glob(str(ROOT / "art/v3/manifest_*.json"))):
        m = json.loads(Path(f).read_text(encoding="utf-8"))
        for k, u in m.get("update", {}).items():
            base.setdefault(k, {"id": k}).update(u)
        for a in m.get("add", []):
            base.setdefault(a["id"], {}).update(a)
    return base


def strip_entry(spec: dict, st: dict, size: tuple[int, int] | None = None) -> dict:
    """Wpis manifestu dla taśmy: główna animacja = work/work_reduced albo pierwsza na tej taśmie;
    durations i hit_frame liczone w taśmie (klatka spoczynku Maszyny = 1 tik), jak w A1."""
    thing = spec["thing"]
    an = [a for a in spec["animations"] if a["strip"] == st["id"]]
    main = next((a for a in an if a["name"] in ("work", "work_reduced")), an[0] if an else None)
    n = strip_count(st)
    if size is None:
        im = Image.open(OUT / thing / f"{st['id']}.png")
        size = (im.width // n, im.height)
    e = {"id": st["id"], "file": f"assets/anim/{thing}/{st['id']}.png", "category": "Animacje",
         "size": list(size), "scale": 1}
    if st.get("display_scale") is not None:
        e["display_scale"] = st["display_scale"]
    e["filter"] = "linear"
    e["frames"] = n
    if main:
        fps = main["fps"]
        e["fps"] = int(fps) if fps == int(fps) else fps
        e["loop"] = main["loop"]
        if main["frames"] == list(range(n)):
            e["durations"] = list(main["durations"])
        else:
            dur = [1] * n
            for i, dd in zip(main["frames"], main["durations"]):
                dur[i] = dd
            e["durations"] = dur
        h = main.get("hit_frame")
        e["hit_frame"] = None if h is None else main["frames"][h]
    e["gore"] = st.get("gore") or ("reduced" if st["id"].endswith("_reduced") else "none")
    e["spriteframes"] = f"assets/anim/{thing}/{thing}.tres"
    e["animations"] = [a["name"] for a in an]
    e["status"] = "ok"
    e["source"] = "v3: " + st.get("source", "")
    if st.get("note"):
        e["note"] = st["note"]
    return e


# ------------------------------------------------------------------ check
def check(things: list[str], deep: bool = False) -> int:
    man = merged_manifest()
    errs, warns = [], []
    for thing in things:
        spec = load(thing)
        P = f"{thing}:"
        tp = OUT / thing / f"{thing}.tres"
        if not tp.exists():
            errs.append(f"{P} brak {tp.relative_to(ROOT)} (build)")
            continue
        tr = parse_tres(tp)
        sids = {s["id"] for s in spec["strips"]}
        sizes = {}
        for st in spec["strips"]:
            png = OUT / thing / f"{st['id']}.png"
            if not png.exists():
                errs.append(f"{P} brak taśmy {st['id']}.png (build)")
                continue
            im = Image.open(png)
            n = strip_count(st)
            if im.width % n:
                errs.append(f"{P} {st['id']}.png szer. {im.width} nie dzieli się na {n} klatek")
            sizes[st["id"]] = (im.width // n, im.height)
            imp = Path(str(png) + ".import")
            if imp.exists() and "process/fix_alpha_border=true" not in imp.read_text(encoding="utf-8"):
                warns.append(f"{P} {st['id']}.png.import bez fix_alpha_border=true (build)")
            if deep:
                fr = strip_frames(st)
                if hstrip(fr).tobytes() != im.convert("RGBA").tobytes() or fr[0].size != sizes[st["id"]]:
                    errs.append(f"{P} {st['id']}.png różni się od źródeł v3 (build)")
            e = man.get(st["id"])
            if e is None:
                errs.append(f"{P} {st['id']}: brak wpisu w data/assets.json / art/v3/manifest_*.json")
                continue
            want = strip_entry(spec, st, sizes[st["id"]])
            for k in ("file", "size", "frames", "fps", "loop", "durations", "hit_frame", "spriteframes"):
                if k in want and k in e and e[k] != want[k]:
                    errs.append(f"{P} {st['id']}: manifest {k} = {e[k]}, taśma/.tres = {want[k]}")
            for a in e.get("animations", []):
                if a not in {x["name"] for x in spec["animations"]}:
                    errs.append(f"{P} {st['id']}: manifest zna animację {a!r}, której nie ma w .tres")
        # pliki w folderze bez opisu
        for png in sorted((OUT / thing).glob("*.png")):
            if png.stem not in sids:
                warns.append(f"{P} {png.name} nie jest opisany w art/anim_v3/{thing}.json")
        # .json ↔ .tres
        if len(sizes) == len(sids) and tr["text"] != tres_text(spec, sizes):
            got = [a["name"] for a in tr["anims"]]
            want = [a["name"] for a in spec["animations"]]
            if got != want:
                errs.append(f"{P} kolejność/nazwy animacji w .tres {got} ≠ opis {want}")
            else:
                errs.append(f"{P} .tres różni się od opisu (build)")
        names = {a["name"]: a for a in spec["animations"]}
        for a in spec["animations"]:
            if a["strip"] not in sids:
                errs.append(f"{P} {a['name']}: taśma {a['strip']} nie jest w strips")
                continue
            n = strip_count(next(s for s in spec["strips"] if s["id"] == a["strip"]))
            if len(a["frames"]) != len(a["durations"]):
                errs.append(f"{P} {a['name']}: {len(a['frames'])} klatek, {len(a['durations'])} durations")
            if any(not 0 <= i < n for i in a["frames"]):
                errs.append(f"{P} {a['name']}: indeks klatki poza taśmą ({n})")
            h = a.get("hit_frame")
            if h is not None and not 0 <= h < len(a["frames"]):
                errs.append(f"{P} {a['name']}: hit_frame {h} poza animacją")
            b0 = a.get("base")
            if b0:  # przenikanie: ten sam czas cyklu i czas do uderzenia co animacja bazowa
                if abs(sum(a["durations"]) / a["fps"] - sum(b0["durations"]) / b0["fps"]) > 1e-9:
                    errs.append(f"{P} {a['name']}: czas cyklu {sum(a['durations']) / a['fps']:.3f} s ≠ bazowy "
                                f"{sum(b0['durations']) / b0['fps']:.3f} s")
                bh = b0.get("hit_frame")
                if (h is None) != (bh is None):
                    errs.append(f"{P} {a['name']}: hit_frame {h} przy bazowym {bh}")
                elif h is not None and abs(sum(a["durations"][:h]) / a["fps"] - sum(b0["durations"][:bh]) / b0["fps"]) > 1e-9:
                    errs.append(f"{P} {a['name']}: czas do uderzenia ≠ bazowy")
            if a["name"].endswith("_reduced"):
                b = names.get(a["name"][:-len("_reduced")])
                if b is None:
                    warns.append(f"{P} {a['name']} bez pary pełnej")
                    continue
                for k in ("frames", "durations", "fps", "loop", "hit_frame"):
                    if a.get(k) != b.get(k):
                        errs.append(f"{P} para {b['name']}/{a['name']}: różne {k} ({b.get(k)} / {a.get(k)})")
                if sizes.get(a["strip"]) != sizes.get(b["strip"]):
                    errs.append(f"{P} para {b['name']}/{a['name']}: różny kadr {sizes.get(b['strip'])} / {sizes.get(a['strip'])}")
            elif (a["name"] + "_reduced") not in names and any(
                    s["id"] == a["strip"] and s.get("gore") == "full" for s in spec["strips"]):
                errs.append(f"{P} {a['name']}: taśma z krwią (gore full) bez {a['name']}_reduced")
    for d in sorted(OUT.iterdir()):
        if d.is_dir() and d.name not in all_things():
            warns.append(f"assets/anim/{d.name}/ bez opisu art/anim_v3/{d.name}.json")
    for w in warns:
        print("UWAGA", w)
    for e in errs:
        print("BŁĄD ", e)
    print(f"check: {len(things)} rzeczy, {len(errs)} błędów, {len(warns)} uwag")
    return 1 if errs else 0


# ------------------------------------------------------------------ preview
def token(name: str) -> tuple[int, int, int]:
    pal = dict(json.loads((ROOT / "art/palette.json").read_text(encoding="utf-8"))["colors"])
    h = pal[name].lstrip("#")
    return int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)


GLYPHS = {
    "0": ["###", "#.#", "#.#", "#.#", "###"], "1": [".#.", "##.", ".#.", ".#.", "###"],
    "2": ["###", "..#", "###", "#..", "###"], "3": ["###", "..#", ".##", "..#", "###"],
    "4": ["#.#", "#.#", "###", "..#", "..#"], "5": ["###", "#..", "###", "..#", "###"],
    "6": ["###", "#..", "###", "#.#", "###"], "7": ["###", "..#", ".#.", ".#.", ".#."],
    "8": ["###", "#.#", "###", "#.#", "###"], "9": ["###", "#.#", "###", "..#", "###"],
    "·": ["...", "...", ".#.", "...", "..."], "×": ["...", "#.#", ".#.", "#.#", "..."], " ": ["...", "...", "...", "...", "..."],
}


def text(img, x: int, y: int, s: str, color, k: int = 2) -> None:
    px = img.load()
    for ch in s:
        for gy, row in enumerate(GLYPHS.get(ch, GLYPHS[" "])):
            for gx, c in enumerate(row):
                if c == "#":
                    for dy in range(k):
                        for dx in range(k):
                            tx, ty = x + gx * k + dx, y + gy * k + dy
                            if 0 <= tx < img.width and 0 <= ty < img.height:
                                px[tx, ty] = color
        x += 4 * k


def fit(img: Image.Image, target: int) -> Image.Image:
    """Do podglądu: małe kadry całkowicie w górę (NEAREST), ilustracje v3 w dół (LANCZOS)."""
    m = max(img.size)
    if m * 2 <= target:
        k = target // m
        return img.resize((img.width * k, img.height * k), Image.NEAREST)
    if m <= target:
        return img
    k = target / m
    return img.resize((max(1, round(img.width * k)), max(1, round(img.height * k))), Image.LANCZOS)


def anim_frames(spec: dict, a: dict) -> list[Image.Image]:
    im = Image.open(OUT / spec["thing"] / f"{a['strip']}.png").convert("RGBA")
    st = next(s for s in spec["strips"] if s["id"] == a["strip"])
    n = strip_count(st)
    w, h = im.width // n, im.height
    return [im.crop((i * w, 0, (i + 1) * w, h)) for i in a["frames"]]


def gif_bytes(frames, durations, fps, loop, target=240, hold_ms=900, colors=255) -> bytes:
    bg = token("panel")
    fr = [fit(f, target) for f in frames]
    w, h = fr[0].size
    pad = 12
    ms = [max(20, round(1000 * d / fps)) for d in durations]
    if not loop:
        ms[-1] += hold_ms
    out = []
    for f in fr:
        c = Image.new("RGBA", (w + 2 * pad, h + 2 * pad), bg + (255,))
        c.alpha_composite(f, (pad, pad))
        out.append(c.convert("RGB").quantize(colors=colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE))
    buf = io.BytesIO()
    out[0].save(buf, "GIF", save_all=True, append_images=out[1:], duration=ms, loop=0, disposal=1)
    return buf.getvalue()


def sheet_image(frames, durations, hit, target=200) -> Image.Image:
    """Arkusz: komórki void-2, numer · ×tiki, klatka uderzenia w ramce alarm."""
    fr = [fit(f, target) for f in frames]
    w, h = fr[0].size
    labels = [f"{i + 1} · ×{d:g}" for i, d in enumerate(durations)]
    cw, ch = max(w + 12, max(len(t) * 8 - 2 for t in labels) + 8), h + 12 + 14
    gap, edge = 6, 8
    img = Image.new("RGB", (edge * 2 + len(fr) * cw + (len(fr) - 1) * gap, edge * 2 + ch), token("void"))
    d = ImageDraw.Draw(img)
    for i, f in enumerate(fr):
        x0 = edge + i * (cw + gap)
        d.rectangle([x0, edge, x0 + cw - 1, edge + ch - 1], fill=token("void-2"), outline=token("ink"), width=2)
        d.rectangle([x0 + 2, edge + 2, x0 + cw - 3, edge + ch - 3], outline=token("alarm") if i == hit else token("panel"), width=2)
        cell = Image.new("RGBA", f.size, token("panel") + (255,))
        cell.alpha_composite(f)
        img.paste(cell.convert("RGB"), (x0 + (cw - w) // 2, edge + 6))
        tw = len(labels[i]) * 8 - 2
        text(img, x0 + (cw - tw) // 2, edge + ch - 15, labels[i], token("alarm") if i == hit else token("flesh"))
    return img


def preview(thing: str, names: list[str]) -> None:
    spec = load(thing)
    PREV.mkdir(parents=True, exist_ok=True)
    for a in spec["animations"]:
        if names and a["name"] not in names:
            continue
        fr = anim_frames(spec, a)
        base = PREV / f"{thing}_{a['name']}"
        sheet_image(fr, a["durations"], a.get("hit_frame")).save(f"{base}_sheet.png", optimize=True)
        Path(f"{base}.gif").write_bytes(gif_bytes(fr, a["durations"], a["fps"], a["loop"]))
        print(f"{thing}/{a['name']}: {base.relative_to(ROOT)}_sheet.png · {base.relative_to(ROOT)}.gif")


# ------------------------------------------------------------------ main
def main() -> int:
    for s in (sys.stdout, sys.stderr):
        try:
            s.reconfigure(encoding="utf-8")
        except Exception:
            pass
    a = sys.argv[1:]
    if not a:
        print(__doc__)
        return 2
    cmd, rest = a[0], [x for x in a[1:] if not x.startswith("--")]
    flags = {x for x in a[1:] if x.startswith("--")}
    if cmd == "build":
        for t in rest or all_things():
            r = build(t, "--force" in flags)
            ch = r["strips_changed"]
            print(f"{t}: taśmy {len(r['strips_same'])} bez zmian, {len(ch)} zapisane{(' ' + ', '.join(ch)) if ch else ''}"
                  f"; .tres {r['tres']}" + (f"; .import poprawione {len(r['import_fixed'])}" if r["import_fixed"] else ""))
        return 0
    if cmd == "check":
        return check(rest or all_things(), "--deep" in flags)
    if cmd == "preview" and rest:
        preview(rest[0], rest[1:])
        return 0
    if cmd == "manifest" and rest:
        out = {}
        for t in rest:
            spec = load(t)
            for st in spec["strips"]:
                e = strip_entry(spec, st)
                out[e.pop("id")] = e
        print(json.dumps({"update": out}, ensure_ascii=False, indent=1))
        return 0
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main())
