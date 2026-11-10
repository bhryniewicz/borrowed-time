"""Animacje pixel art „Borrowed Time”: źródło JSON (litery 17 tokenów) → taśma PNG, SpriteFrames .tres, podglądy.

Kanon: docs/grafika/05_animacje.md §12 (format), docs/STYL_GRAFICZNY.md §2 (paleta), DECYZJE D40 (hit_frame od 0).
Paleta: docs/grafika/tokens.json (17 tokenów; `bulb-glow` nie wchodzi do klatek). Python 3.9.

Źródło: art/anim/<rzecz>/<id>.json   (id = <rzecz>_<animacja>, <rzecz> = pole "character" = folder w assets/anim/)
{
  "id": "machine_gear_16_flesh", "character": "machine", "animation": "gear_16_flesh",
  "out": "assets/anim/machine/machine_gear_16_flesh.png",
  "fps": 6,                       # tik = 1/fps
  "loop": true,
  "durations": [1, 1, 1, 1],      # opcjonalnie: tiki na klatkę (Godot: duration); domyślnie 1
  "hit_frame": 4,                 # opcjonalnie: indeks klatki zdarzenia OD 0 (= klatka w Godocie)
  "gore": "full",                 # "full" | "reduced" | "none" (domyślnie "none")
  "split": {"idle": [0, 0], "work": [1, 8]},   # opcjonalnie: jedna taśma → kilka animacji (zakresy włącznie)
  "preview_scale": 6,             # opcjonalnie: powiększenie GIF/arkusza
  "frames": [["....", ".VB.", ...], ...],
  "title": "...", "note": "..."
}
Litery: V void, v void-2, A panel, w wall-seam, p pause-stripe, a ash-light, B bone, b bone-shade, F flesh,
f flesh-dark, R alarm, r blood, D scab, G grace, g grace-dark, K ink, "." przezroczyste.

Użycie:
  python3 tools/art/anim.py build <json>... [--no-tres]
      → taśma PNG (out), assets/anim/<rzecz>/<rzecz>.tres, art/previews/<id>.gif i <id>_sheet.png,
        wpis w data/assets.json (jeśli plik istnieje)
  python3 tools/art/anim.py tres <rzecz>
      → assets/anim/<rzecz>/<rzecz>.tres (SpriteFrames: wszystkie animacje rzeczy; speed = fps,
        duration = tiki, loop, metadata/hit_frame = {animacja: indeks od 0})
  python3 tools/art/anim.py import <taśma.png> --frame W H --id <rzecz>_<anim> --fps N
        [--character C] [--animation A] [--no-loop] [--durations 1,2,...] [--hit-frame N]
        [--gore full|reduced|none] [--split idle:0-0,work:1-8] [--title T] [--note N] [--force]
      → art/anim/<rzecz>/<id>.json (taśma PNG z systemu designu → litery)
  python3 tools/art/anim.py probe <rzecz>... [--scale 3] [--out scenes/game/anim_probe.tscn]
      → scena testowa z AnimatedSprite2D na każdą animację (tylko sprawdzenie pipeline'u)
  python3 tools/art/anim.py check
      → źródła (paleta, kadr, durations, hit_frame, krew/_reduced) + PNG w assets/anim/ tylko w palecie
        (alfa 0/255) + zgodność zbudowanych taśm ze źródłem
"""
from __future__ import annotations

import json
import os
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
if os.environ.get("CLAUDE_PROJECT_DIR"):
    ROOT = Path(os.environ["CLAUDE_PROJECT_DIR"])

TOKENS = "docs/grafika/tokens.json"
ASSETS_JSON = "data/assets.json"

# Litera → nazwa tokenu (konwencja animatora, skill animacja-pixel §3). Wartości kolorów zawsze z tokens.json.
LETTERS = {"V": "void", "v": "void-2", "A": "panel", "w": "wall-seam", "p": "pause-stripe", "a": "ash-light",
           "B": "bone", "b": "bone-shade", "F": "flesh", "f": "flesh-dark", "R": "alarm", "r": "blood",
           "D": "scab", "G": "grace", "g": "grace-dark", "K": "ink"}
GORE_LETTERS = {"R", "r", "D"}
GORE_VALUES = ("full", "reduced", "none")
# Powiększenie podglądu wg rzeczy (05_animacje.md §1 p.8): Maszyny ×3, postacie i karty ×2, zębatki ×5–×9.
PREVIEW_SCALE = {"machine": 6, "machines": 3, "executioner": 2, "confessor": 2, "cards": 2}


def _hex(h: str) -> tuple:
    h = h.strip().lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


def palette() -> dict:
    """Litera → RGBA z docs/grafika/tokens.json. Kończy program, gdy brakuje tokenu."""
    data = json.loads((ROOT / TOKENS).read_text(encoding="utf-8"))
    tokens = {t["name"]: t["value"] for t in data["color"]["tokens"]}
    out = {}
    missing = []
    for ch, name in LETTERS.items():
        v = tokens.get(name)
        if not v or not v.strip().startswith("#"):
            missing.append(name)
            continue
        out[ch] = _hex(v)
    opaque = {n for n, v in tokens.items() if v.strip().startswith("#")}
    unmapped = opaque - set(LETTERS.values())
    if missing or unmapped:
        sys.exit(f"anim.py: paleta {TOKENS} nie zgadza się z literami: brak {missing}, bez litery {sorted(unmapped)}")
    return out


def rel(p: Path) -> str:
    try:
        return str(p.resolve().relative_to(ROOT.resolve()))
    except ValueError:
        return str(p)


def load(p: Path) -> dict:
    return json.loads(p.read_text(encoding="utf-8"))


def size_of(src: dict) -> tuple:
    fr = src["frames"][0]
    return len(fr[0]), len(fr)


def durations(src: dict) -> list:
    return list(src.get("durations") or [1] * len(src["frames"]))


def anims_of(src: dict) -> list:
    """[(nazwa, pierwsza, ostatnia)] – animacje Godota z jednego źródła (split albo całość)."""
    if src.get("split"):
        return [(name, int(r[0]), int(r[1])) for name, r in src["split"].items()]
    return [(src.get("animation", src["id"]), 0, len(src["frames"]) - 1)]


# ---------------------------------------------------------------- walidacja

def validate(src: dict, pal: dict) -> list:
    errs = []
    for k in ("id", "character", "animation", "out", "fps", "frames"):
        if k not in src:
            errs.append(f"brak pola '{k}'")
    frames = src.get("frames") or []
    if not frames:
        return errs + ["brak klatek"]
    w, h = len(frames[0][0]), len(frames[0])
    for i, fr in enumerate(frames):
        if len(fr) != h or any(len(r) != w for r in fr):
            errs.append(f"klatka {i}: inny kadr niż klatka 0 ({w}×{h}) – jeden kadr na rzecz")
        bad = {c for r in fr for c in r if c != "." and c not in pal}
        if bad:
            errs.append(f"klatka {i}: znaki spoza 17 tokenów: {''.join(sorted(bad))}")
    fps = src.get("fps")
    if not isinstance(fps, (int, float)) or fps <= 0:
        errs.append("fps musi być liczbą > 0")
    d = src.get("durations")
    if d is not None and (len(d) != len(frames) or any(not isinstance(x, int) or x <= 0 for x in d)):
        errs.append("durations: tyle liczb całkowitych > 0 (tiki), ile klatek")
    hf = src.get("hit_frame")
    if hf is not None and not (isinstance(hf, int) and 0 <= hf < len(frames)):
        errs.append(f"hit_frame {hf} poza zakresem 0..{len(frames) - 1} (liczony od 0 – D40)")
    gore = src.get("gore", "none")
    if gore not in GORE_VALUES:
        errs.append(f"gore: jedno z {GORE_VALUES}")
    if gore == "reduced":
        for i, fr in enumerate(frames):
            n = sum(r.count("R") for r in fr)
            if n > 4:
                errs.append(f"klatka {i}: wariant reduced ma {n} pikseli 'R' (alarm) – usuń rozprysk")
    sp = src.get("split")
    if sp is not None:
        if not isinstance(sp, dict) or not sp:
            errs.append("split: słownik {animacja: [od, do]}")
        else:
            for name, r in sp.items():
                if not (isinstance(r, list) and len(r) == 2 and all(isinstance(x, int) for x in r)
                        and 0 <= r[0] <= r[1] < len(frames)):
                    errs.append(f"split.{name}: zakres [od, do] w 0..{len(frames) - 1}")
    exp = f"{src.get('character')}_{src.get('animation')}"
    if src.get("id") and src.get("character") and src.get("id") != exp:
        errs.append(f"id '{src.get('id')}' ≠ '<character>_<animation>' ('{exp}')")
    return errs


def check_pairs(srcs: dict) -> list:
    """Krew: animacja 'full' ma _reduced z tymi samymi klatkami (liczbą), czasami i hit_frame."""
    errs = []
    by = {(s["character"], s["animation"]): (p, s) for p, s in srcs.items()}
    for (ch, an), (p, s) in by.items():
        if s.get("gore") != "full":
            continue
        red = by.get((ch, an + "_reduced"))
        if not red:
            errs.append(f"{rel(p)}: gore=full bez wariantu '{an}_reduced'")
            continue
        r = red[1]
        if len(r["frames"]) != len(s["frames"]) or durations(r) != durations(s) or r.get("hit_frame") != s.get("hit_frame") \
                or r.get("fps") != s.get("fps") or size_of(r) != size_of(s):
            errs.append(f"{rel(red[0])}: _reduced musi mieć te same klatki, kadr, fps, durations i hit_frame co '{an}'")
    return errs


# ---------------------------------------------------------------- obrazy

def frame_img(fr, pal):
    from PIL import Image
    h, w = len(fr), len(fr[0])
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    for y, r in enumerate(fr):
        for x, c in enumerate(r):
            if c != ".":
                px[x, y] = pal[c]
    return img


def strip_img(src: dict, pal: dict):
    from PIL import Image
    frames = [frame_img(f, pal) for f in src["frames"]]
    w, h = frames[0].size
    strip = Image.new("RGBA", (w * len(frames), h), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        strip.paste(f, (i * w, 0))
    return strip, frames


def png_palette_errors(path: Path, pal: dict) -> list:
    from PIL import Image
    im = Image.open(path).convert("RGBA")
    allowed = set(pal.values())
    bad_c, bad_a = set(), 0
    for n, px in im.getcolors(1 << 24) or []:
        if px[3] == 0:
            continue
        if px[3] != 255:
            bad_a += n
        elif px not in allowed:
            bad_c.add("#%02x%02x%02x" % px[:3])
    out = []
    if bad_a:
        out.append(f"{bad_a} pikseli z alfą ≠ 0/255")
    if bad_c:
        out.append(f"kolory spoza 17 tokenów: {', '.join(sorted(bad_c)[:8])}")
    return out


def previews(src: dict, frames: list, pal: dict) -> None:
    from PIL import Image, ImageDraw
    w, h = frames[0].size
    scale = int(src.get("preview_scale") or PREVIEW_SCALE.get(src["character"], 4))
    prev = ROOT / "art/previews"
    prev.mkdir(parents=True, exist_ok=True)
    bg = pal["A"]  # tło panel
    dur = durations(src)
    ms = [max(20, round(1000 * d / src["fps"])) for d in dur]
    seq = list(range(len(frames)))
    # Start od spoczynku 0,5 s: akcje i taśmy ze spoczynkiem w klatce 0 (split idle).
    if not src.get("loop") or (src.get("split") or {}).get("idle"):
        seq = [0] + seq
        ms = [500] + ms
    gif = []
    for i in seq:
        canvas = Image.new("RGBA", (w * scale, h * scale), bg)
        canvas.alpha_composite(frames[i].resize((w * scale, h * scale), Image.NEAREST))
        gif.append(canvas.convert("RGB").convert("P", palette=Image.ADAPTIVE, colors=32))
    gif[0].save(prev / f"{src['id']}.gif", save_all=True, append_images=gif[1:], duration=ms,
                loop=0 if src.get("loop") else 1, disposal=1)
    gap = 2
    sheet = Image.new("RGBA", ((w + gap) * len(frames) * scale, h * scale), bg)
    for i, f in enumerate(frames):
        sheet.alpha_composite(f.resize((w * scale, h * scale), Image.NEAREST), (i * (w + gap) * scale, 0))
    hf = src.get("hit_frame")
    if hf is not None:
        x = hf * (w + gap) * scale
        ImageDraw.Draw(sheet).rectangle([x, 0, x + w * scale - 1, h * scale - 1], outline=pal["R"], width=2)
    sheet.save(prev / f"{src['id']}_sheet.png")


# ---------------------------------------------------------------- data/assets.json

def assets_entry(src: dict) -> dict:
    w, h = size_of(src)
    e = {"id": src["id"], "file": src["out"], "category": "Animacje", "size": [w, h],
         "frames": len(src["frames"]), "fps": src["fps"], "loop": bool(src.get("loop")),
         "durations": durations(src), "hit_frame": src.get("hit_frame"), "gore": src.get("gore", "none"),
         "spriteframes": f"assets/anim/{src['character']}/{src['character']}.tres",
         "animations": [a[0] for a in anims_of(src)],
         "status": "placeholder", "source": f"art/anim/{src['character']}/{src['id']}.json"}
    return e


def upsert_assets(src: dict) -> str:
    """Dopisuje/aktualizuje tylko wpis o tym id; status 'ok' (akceptacja autora) zostaje. Nie tworzy pliku."""
    p = ROOT / ASSETS_JSON
    if not p.exists():
        return f"{ASSETS_JSON} nie istnieje – wpis '{src['id']}' do zgłoszenia grafikowi"
    data = json.loads(p.read_text(encoding="utf-8"))
    entry = assets_entry(src)
    if isinstance(data, dict) and isinstance(data.get("assets"), list):
        lst = data["assets"]
    elif isinstance(data, list):
        lst = data
    elif isinstance(data, dict) and isinstance(data.get("assets"), dict):
        old = data["assets"].get(src["id"]) or {}
        if old.get("status") == "ok":
            entry["status"] = "ok"
        data["assets"][src["id"]] = {k: v for k, v in entry.items() if k != "id"}
        lst = None
    else:
        return f"{ASSETS_JSON}: nieznany układ – wpis '{src['id']}' pominięty"
    if lst is not None:
        for i, e in enumerate(lst):
            if isinstance(e, dict) and e.get("id") == src["id"]:
                if e.get("status") == "ok":
                    entry["status"] = "ok"
                lst[i] = {**e, **entry}
                break
        else:
            lst.append(entry)
    p.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return f"{ASSETS_JSON}: wpis '{src['id']}'"


# ---------------------------------------------------------------- komendy

def build(paths: list, with_tres: bool = True) -> int:
    pal = palette()
    chars = []
    rc = 0
    for path in paths:
        src = load(path)
        errs = validate(src, pal)
        if errs:
            print(f"{rel(path)}: błędy:\n  " + "\n  ".join(errs), file=sys.stderr)
            rc = 1
            continue
        strip, frames = strip_img(src, pal)
        out = ROOT / src["out"]
        out.parent.mkdir(parents=True, exist_ok=True)
        strip.save(out, optimize=True)
        previews(src, frames, pal)
        w, h = frames[0].size
        msg = upsert_assets(src)
        print(f"{src['id']}: {len(frames)} kl. {w}×{h}, {src['fps']} fps → {src['out']}; "
              f"podgląd art/previews/{src['id']}.gif, _sheet.png; {msg}")
        if src["character"] not in chars:
            chars.append(src["character"])
    if with_tres:
        for ch in chars:
            rc |= tres(ch)
    return rc


def tres(character: str) -> int:
    """SpriteFrames (Godot 4) z wszystkich źródeł rzeczy: speed = fps, duration = tiki, loop, metadata/hit_frame."""
    srcs = sorted((ROOT / "art/anim" / character).glob("*.json"))
    if not srcs:
        print(f"brak źródeł w art/anim/{character}/", file=sys.stderr)
        return 1
    ext, subs, anims, hits = [], [], [], {}
    sid = 0
    for i, p in enumerate(srcs, start=1):
        s = load(p)
        w, h = size_of(s)
        dur = durations(s)
        ext.append(f'[ext_resource type="Texture2D" path="res://{s["out"]}" id="{i}"]')
        regions = {}
        for k in range(len(s["frames"])):
            sid += 1
            regions[k] = sid
            subs.append(f'[sub_resource type="AtlasTexture" id="AtlasTexture_{sid}"]\natlas = ExtResource("{i}")\n'
                        f"region = Rect2({k * w}, 0, {w}, {h})\n")
        for name, a, b in anims_of(s):
            fr = [f'{{\n"duration": {float(dur[k])},\n"texture": SubResource("AtlasTexture_{regions[k]}")\n}}'
                  for k in range(a, b + 1)]
            loop = bool(s.get("loop")) if not s.get("split") else (bool(s.get("loop")) and b > a)
            anims.append(f'{{\n"frames": [{", ".join(fr)}],\n"loop": {str(loop).lower()},\n'
                         f'"name": &"{name}",\n"speed": {float(s["fps"])}\n}}')
            hf = s.get("hit_frame")
            if hf is not None and a <= hf <= b:
                hits[name] = hf - a
    meta = ""
    if hits:
        meta = "metadata/hit_frame = {\n" + ",\n".join(f'"{k}": {v}' for k, v in sorted(hits.items())) + "\n}\n"
    body = (f"[gd_resource type=\"SpriteFrames\" load_steps={len(ext) + sid + 1} format=3]\n\n"
            + "\n".join(ext) + "\n\n" + "\n".join(subs) + "\n[resource]\nanimations = [" + ", ".join(anims) + "]\n"
            + meta)
    out = ROOT / "assets/anim" / character / f"{character}.tres"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(body, encoding="utf-8")
    print(f"Zapisano {rel(out)} ({len(anims)} animacji{', hit_frame: ' + str(hits) if hits else ''})")
    return 0


def import_strip(png: Path, opts: dict) -> int:
    from PIL import Image
    pal = palette()
    rev = {v: k for k, v in pal.items()}
    im = Image.open(png).convert("RGBA")
    fw, fh = opts["frame"]
    if im.width % fw or im.height != fh:
        print(f"{png}: {im.width}×{im.height} nie dzieli się na klatki {fw}×{fh}", file=sys.stderr)
        return 1
    px = im.load()
    bad = set()
    frames = []
    for n in range(im.width // fw):
        rows = []
        for y in range(fh):
            row = []
            for x in range(n * fw, (n + 1) * fw):
                c = px[x, y]
                if c[3] == 0:
                    row.append(".")
                elif c[3] == 255 and c in rev:
                    row.append(rev[c])
                else:
                    bad.add("#%02x%02x%02x/%d" % c)
                    row.append("?")
            rows.append("".join(row))
        frames.append(rows)
    if bad:
        print(f"{png}: kolory spoza 17 tokenów lub półprzezroczyste: {', '.join(sorted(bad)[:10])}", file=sys.stderr)
        return 1
    sid = opts["id"]
    character = opts.get("character") or sid.split("_", 1)[0]
    animation = opts.get("animation") or (sid[len(character) + 1:] if sid.startswith(character + "_") else sid)
    src = {"id": sid, "character": character, "animation": animation,
           "out": f"assets/anim/{character}/{sid}.png", "fps": opts["fps"], "loop": opts.get("loop", True),
           "durations": opts.get("durations") or [1] * len(frames)}
    for k in ("hit_frame", "split", "preview_scale"):
        if opts.get(k) is not None:
            src[k] = opts[k]
    src["gore"] = opts.get("gore") or "none"
    if opts.get("title"):
        src["title"] = opts["title"]
    src["note"] = opts.get("note") or f"Import z {rel(png)}."
    src["frames"] = frames
    errs = validate(src, pal)
    if errs:
        print("\n".join(errs), file=sys.stderr)
        return 1
    out = ROOT / "art/anim" / character / f"{sid}.json"
    if out.exists() and not opts.get("force"):
        print(f"{rel(out)} istnieje – użyj --force, żeby nadpisać", file=sys.stderr)
        return 1
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(dump_src(src), encoding="utf-8")
    print(f"Zaimportowano {rel(png)} → {rel(out)} ({len(frames)} kl. {fw}×{fh})")
    return 0


def dump_src(src: dict) -> str:
    """JSON z klatkami wiersz po wierszu (czytelny diff)."""
    head = {k: v for k, v in src.items() if k != "frames"}
    s = json.dumps(head, ensure_ascii=False, indent=2)[:-2]
    fr = ",\n".join("    [\n" + ",\n".join(f'      "{r}"' for r in f) + "\n    ]" for f in src["frames"])
    return s + ',\n  "frames": [\n' + fr + "\n  ]\n}\n"


def probe(characters: list, scale: int, out: str) -> int:
    """Scena testowa: AnimatedSprite2D na każdą animację, w siatce, autoplay. Nie do gry."""
    nodes, ext = [], []
    x, y, row_h, gap, max_w = 64, 64, 0, 48, 1920 - 64
    for i, ch in enumerate(characters, start=1):
        tres_p = ROOT / "assets/anim" / ch / f"{ch}.tres"
        if not tres_p.exists():
            print(f"brak {rel(tres_p)} – najpierw anim.py tres {ch}", file=sys.stderr)
            return 1
        ext.append(f'[ext_resource type="SpriteFrames" path="res://{rel(tres_p)}" id="{i}"]')
        for p in sorted((ROOT / "art/anim" / ch).glob("*.json")):
            s = load(p)
            w, h = size_of(s)
            for name, _a, _b in anims_of(s):
                if x + w * scale > max_w:
                    x, y, row_h = 64, y + row_h + gap, 0
                nodes.append(f'[node name="{ch}_{name}" type="AnimatedSprite2D" parent="."]\n'
                             f"position = Vector2({x}, {y})\nscale = Vector2({scale}, {scale})\n"
                             f'sprite_frames = ExtResource("{i}")\nanimation = &"{name}"\nautoplay = "{name}"\n'
                             f"centered = false\n")
                x += w * scale + gap
                row_h = max(row_h, h * scale)
    body = (f"[gd_scene load_steps={len(ext) + 1} format=3]\n\n" + "\n".join(ext)
            + '\n\n[node name="AnimProbe" type="Node2D"]\n'
            + "editor_description = \"Sprawdzenie pipeline'u animacji: " + ", ".join(characters)
            + f" ×{scale}. Generowane: tools/art/anim.py probe. Nie w grze.\"\n\n" + "\n".join(nodes))
    o = ROOT / out
    o.parent.mkdir(parents=True, exist_ok=True)
    o.write_text(body, encoding="utf-8")
    print(f"Zapisano {rel(o)} ({len(nodes)} animacji ×{scale})")
    return 0


def check() -> int:
    pal = palette()
    errs, warns = [], []
    srcs = {}
    base = ROOT / "art/anim"
    for p in sorted(base.rglob("*.json")) if base.exists() else []:
        if p.name.startswith("_"):
            continue
        try:
            s = load(p)
        except Exception as e:  # noqa: BLE001
            errs.append(f"{rel(p)}: zły JSON ({e})")
            continue
        e = validate(s, pal)
        if e:
            errs.append(f"{rel(p)}:\n    " + "\n    ".join(e))
            continue
        srcs[p] = s
        if p.parent.name != s["character"]:
            errs.append(f"{rel(p)}: folder ≠ character '{s['character']}'")
        out = ROOT / s["out"]
        if not out.exists():
            warns.append(f"{rel(p)}: taśma {s['out']} nie zbudowana (anim.py build)")
            continue
        from PIL import Image
        strip, _ = strip_img(s, pal)
        if list(Image.open(out).convert("RGBA").getdata()) != list(strip.getdata()):
            errs.append(f"{s['out']}: różni się od źródła {rel(p)} – przebuduj (anim.py build)")
        if not (ROOT / "assets/anim" / s["character"] / f"{s['character']}.tres").exists():
            errs.append(f"{rel(p)}: brak assets/anim/{s['character']}/{s['character']}.tres (anim.py tres)")
    errs += check_pairs(srcs)
    adir = ROOT / "assets/anim"
    for png in sorted(adir.rglob("*.png")) if adir.exists() else []:
        e = png_palette_errors(png, pal)
        if e:
            errs.append(f"{rel(png)}: " + "; ".join(e))
    for w in warns:
        print("uwaga: " + w)
    for e in errs:
        print(e)
    print(f"Animacje: OK ({len(srcs)} źródeł)" if not errs else f"Animacje: {len(errs)} błędów")
    return 1 if errs else 0


def _opt(a: list, name: str, n: int = 1):
    if name not in a:
        return None
    i = a.index(name)
    v = a[i + 1:i + 1 + n]
    del a[i:i + 1 + n]
    return v if n > 1 else (v[0] if v else None)


def main() -> int:
    for s in (sys.stdout, sys.stderr):
        try:
            s.reconfigure(encoding="utf-8")
        except Exception:  # noqa: BLE001
            pass
    a = sys.argv[1:]
    if not a:
        print(__doc__)
        return 2
    cmd, rest = a[0], a[1:]
    if cmd == "build" and rest:
        no_tres = "--no-tres" in rest
        rest = [r for r in rest if r != "--no-tres"]
        return build([Path(r) if Path(r).is_absolute() else ROOT / r for r in rest], not no_tres)
    if cmd == "tres" and rest:
        rc = 0
        for ch in rest:
            rc |= tres(ch)
        return rc
    if cmd == "check":
        return check()
    if cmd == "import" and rest:
        png = Path(rest.pop(0))
        png = png if png.is_absolute() else ROOT / png
        fr = _opt(rest, "--frame", 2)
        opts = {"frame": (int(fr[0]), int(fr[1])) if fr else None, "id": _opt(rest, "--id"),
                "character": _opt(rest, "--character"), "animation": _opt(rest, "--animation"),
                "title": _opt(rest, "--title"), "note": _opt(rest, "--note"), "gore": _opt(rest, "--gore")}
        fps = _opt(rest, "--fps")
        opts["fps"] = int(fps) if fps and float(fps).is_integer() else (float(fps) if fps else None)
        d = _opt(rest, "--durations")
        opts["durations"] = [int(x) for x in d.split(",")] if d else None
        hf = _opt(rest, "--hit-frame")
        opts["hit_frame"] = int(hf) if hf is not None else None
        ps = _opt(rest, "--preview-scale")
        opts["preview_scale"] = int(ps) if ps else None
        sp = _opt(rest, "--split")
        if sp:
            opts["split"] = {k: [int(x) for x in r.split("-")] for k, r in (part.split(":") for part in sp.split(","))}
        if "--no-loop" in rest:
            opts["loop"] = False
        opts["force"] = "--force" in rest
        if not (opts["frame"] and opts["id"] and opts["fps"]):
            print("import: wymagane --frame W H --id <rzecz>_<anim> --fps N", file=sys.stderr)
            return 2
        return import_strip(png, opts)
    if cmd == "probe" and rest:
        scale = int(_opt(rest, "--scale") or 3)
        out = _opt(rest, "--out") or "scenes/game/anim_probe.tscn"
        return probe(rest, scale, out)
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main())
