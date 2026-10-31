"""Animacje pixel art: siatki klatek (JSON) → taśma PNG, podgląd GIF, arkusz kontrolny i SpriteFrames dla Godota 4.

Źródło animacji: art/anim/<postać>/<id>.json
{
  "id": "executioner_idle", "character": "executioner", "animation": "idle",
  "out": "assets/anim/executioner/executioner_idle.png",
  "fps": 6, "loop": true,
  "durations": [3, 2, 2, 3, 1],          # opcjonalnie: ile „tików” trwa każda klatka (Godot: duration)
  "hit_frame": 4,                         # opcjonalnie: klatka uderzenia (zdarzenie w grze)
  "gore": "full" | "reduced",             # opcjonalnie: wariant krwi
  "frames": [[ "....", ".VB.", ... ], ...] # litery palety systemu designu
}

Użycie:
  python3 tools/art/anim.py build art/anim/executioner/executioner_idle.json [--scale 6]
      → PNG (taśma klatek w poziomie), art/previews/<id>.gif (powiększony podgląd ruchu),
        art/previews/<id>_sheet.png (wszystkie klatki obok siebie, do obejrzenia narzędziem Read)
  python3 tools/art/anim.py tres executioner      # SpriteFrames: assets/anim/executioner/executioner.tres (wszystkie animacje postaci)
  python3 tools/art/anim.py check                 # kontrola wszystkich źródeł w art/anim/
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
import os
if os.environ.get("CLAUDE_PROJECT_DIR"):
    ROOT = Path(os.environ["CLAUDE_PROJECT_DIR"])

# Paleta systemu designu „Borrowed Time” (litera → kolor). Nadpisywana przez art/palette.json → "letters", jeśli jest.
DEFAULT = {"V": "#1b1a1d", "v": "#24232a", "A": "#353441", "a": "#4b4a5a", "B": "#f3d8d8", "b": "#d8b5b5",
           "F": "#b18b8b", "f": "#8a6a6c", "R": "#ef1a1a", "r": "#ac1717", "D": "#6e1719"}
GORE_LETTERS = {"R", "r", "D"}


def palette() -> dict[str, tuple[int, int, int, int]]:
    letters = dict(DEFAULT)
    p = ROOT / "art/palette.json"
    if p.exists():
        try:
            pal = json.loads(p.read_text(encoding="utf-8"))
            colors = {**pal.get("colors", {}), **pal.get("extended", {})}
            for ch, name in pal.get("letters", {}).items():
                if name in colors:
                    letters[ch] = colors[name]
        except Exception:
            pass
    out = {}
    for ch, h in letters.items():
        h = h.lstrip("#")
        out[ch] = (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)
    return out


def validate(src: dict, pal: dict) -> list[str]:
    errs = []
    for k in ("id", "out", "fps", "frames"):
        if k not in src:
            errs.append(f"brak pola '{k}'")
    frames = src.get("frames") or []
    if not frames:
        return errs + ["brak klatek"]
    h, w = len(frames[0]), len(frames[0][0])
    for i, fr in enumerate(frames):
        if len(fr) != h or any(len(r) != w for r in fr):
            errs.append(f"klatka {i}: inny rozmiar niż klatka 0 ({w}×{h}) – wszystkie klatki muszą mieć ten sam kadr")
        for r in fr:
            bad = {c for c in r if c != "." and c not in pal}
            if bad:
                errs.append(f"klatka {i}: znaki spoza palety: {''.join(sorted(bad))}")
                break
    d = src.get("durations")
    if d is not None and (len(d) != len(frames) or any((not isinstance(x, (int, float))) or x <= 0 for x in d)):
        errs.append("durations: musi mieć tyle liczb > 0, ile jest klatek")
    hf = src.get("hit_frame")
    if hf is not None and not (isinstance(hf, int) and 0 <= hf < len(frames)):
        errs.append("hit_frame poza zakresem klatek")
    if src.get("gore") == "reduced":
        for i, fr in enumerate(frames):
            n = sum(r.count("R") for r in fr)
            if n > 4:
                errs.append(f"klatka {i}: wariant reduced ma {n} pikseli jasnej krwi 'R' – usuń rozpryski")
    return errs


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


def build(path: Path, scale: int = 6) -> int:
    from PIL import Image
    src = json.loads(path.read_text(encoding="utf-8"))
    pal = palette()
    errs = validate(src, pal)
    if errs:
        print(f"{path}: błędy:\n  " + "\n  ".join(errs), file=sys.stderr)
        return 1
    frames = [frame_img(f, pal) for f in src["frames"]]
    w, h = frames[0].size
    strip = Image.new("RGBA", (w * len(frames), h), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        strip.alpha_composite(f, (i * w, 0))
    out = ROOT / src["out"]
    out.parent.mkdir(parents=True, exist_ok=True)
    strip.save(out)
    prev = ROOT / "art/previews"
    prev.mkdir(parents=True, exist_ok=True)
    bg = pal["A"][:3]
    dur = src.get("durations") or [1] * len(frames)
    ms = [max(20, round(1000 * d / src["fps"])) for d in dur]
    gif = []
    for f in frames:
        big = f.resize((w * scale, h * scale), Image.NEAREST)
        canvas = Image.new("RGBA", big.size, bg + (255,))
        canvas.alpha_composite(big)
        gif.append(canvas.convert("P", palette=Image.ADAPTIVE, colors=32))
    gif[0].save(prev / f"{src['id']}.gif", save_all=True, append_images=gif[1:], duration=ms,
                loop=0 if src.get("loop") else 1, disposal=2)
    gap = 2
    sheet = Image.new("RGBA", ((w + gap) * len(frames) * scale, h * scale), bg + (255,))
    for i, f in enumerate(frames):
        sheet.alpha_composite(f.resize((w * scale, h * scale), Image.NEAREST), (i * (w + gap) * scale, 0))
    hf = src.get("hit_frame")
    if hf is not None:
        from PIL import ImageDraw
        d = ImageDraw.Draw(sheet)
        x = hf * (w + gap) * scale
        d.rectangle([x, 0, x + w * scale - 1, h * scale - 1], outline=pal["R"][:3] + (255,), width=2)
    sheet.save(prev / f"{src['id']}_sheet.png")
    print(f"{src['id']}: {len(frames)} klatek {w}×{h}, {src['fps']} fps → {src['out']}, "
          f"podgląd art/previews/{src['id']}.gif i _sheet.png")
    return 0


def tres(character: str) -> int:
    """SpriteFrames (Godot 4) z wszystkich animacji postaci; per-frame duration z 'durations'."""
    srcs = sorted((ROOT / "art/anim" / character).glob("*.json"))
    if not srcs:
        print(f"brak źródeł w art/anim/{character}/", file=sys.stderr)
        return 1
    ext, subs, anims = [], [], []
    sid = 0
    for i, p in enumerate(srcs, start=1):
        s = json.loads(p.read_text(encoding="utf-8"))
        w, h = len(s["frames"][0][0]), len(s["frames"][0])
        ext.append(f'[ext_resource type="Texture2D" path="res://{s["out"]}" id="{i}"]')
        fr = []
        for k, d in enumerate(s.get("durations") or [1] * len(s["frames"])):
            sid += 1
            subs.append(f'[sub_resource type="AtlasTexture" id="AtlasTexture_{sid}"]\natlas = ExtResource("{i}")\n'
                        f"region = Rect2({k * w}, 0, {w}, {h})\n")
            fr.append(f'{{"duration": {float(d)}, "texture": SubResource("AtlasTexture_{sid}")}}')
        anims.append(f'{{"frames": [{", ".join(fr)}], "loop": {str(bool(s.get("loop"))).lower()}, '
                     f'"name": &"{s.get("animation", s["id"])}", "speed": {float(s["fps"])}}}')
    body = (f"[gd_resource type=\"SpriteFrames\" load_steps={len(ext) + sid + 1} format=3]\n\n" + "\n".join(ext) + "\n\n"
            + "\n".join(subs) + "\n[resource]\nanimations = [" + ", ".join(anims) + "]\n")
    out = ROOT / "assets/anim" / character / f"{character}.tres"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(body, encoding="utf-8")
    print(f"Zapisano {out.relative_to(ROOT)} ({len(anims)} animacji)")
    return 0


def check() -> int:
    pal = palette()
    bad = 0
    for p in sorted((ROOT / "art/anim").rglob("*.json")) if (ROOT / "art/anim").exists() else []:
        errs = validate(json.loads(p.read_text(encoding="utf-8")), pal)
        if errs:
            bad += 1
            print(f"{p.relative_to(ROOT)}:\n  " + "\n  ".join(errs))
    print("Animacje: OK" if not bad else f"Animacje: błędy w {bad} plikach")
    return 1 if bad else 0


def main() -> int:
    for s in (sys.stdout, sys.stderr):
        try:
            s.reconfigure(encoding="utf-8")
        except Exception:
            pass
    a = sys.argv[1:]
    if len(a) >= 2 and a[0] == "build":
        scale = int(a[a.index("--scale") + 1]) if "--scale" in a else 6
        return build(Path(a[1]) if Path(a[1]).is_absolute() else ROOT / a[1], scale)
    if len(a) >= 2 and a[0] == "tres":
        return tres(a[1])
    if a and a[0] == "check":
        return check()
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main())
