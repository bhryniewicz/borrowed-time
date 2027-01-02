"""Pokazy nagród wielkiego bębna: klatki z render.mjs → gładkie taśmy gry (webp, filtr liniowy).
python3 -B pack.py jackpot|schematic DIR [mat_b2] ; potem import Godota (.import: compress/mode=2, high_quality – BC7).
Wyjście: assets/anim/reels_drum_prize/<id>.webp + .tres (bryła) i <id>_glow.* (łuna, ×2,4) oraz ich wpisy w data/assets.json
(tylko one się zmieniają; pole `show` – dźwięki, światło, wstrząsy – zostaje z manifestu). Bryła idzie 1 px = 1 px gry; gdy atlas
4096×8192 nie mieści klatek, płótno jest zmniejszane o najmniejszy potrzebny krok, a `scale` wpisu to oddaje. Trzeci argument – preset matowy (render z tym samym `--mat`): obróbka ../demon_capsule/mat_post.py.
W grze jest `mat_b2`; bez presetu taśma gry zostałaby nadpisana wersją błyszczącą (jej kopia: art/v3/archiwum_pokazy_blyszczace/)."""
import json
import re
import shutil
import sys
import tempfile
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[4]
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "demon_capsule"))
import mat_post  # noqa: E402
DIR = "assets/anim/reels_drum_prize"
FPS, WIDE, HIGH, PAD = 30, 4096, 8192, 2
SRC = "three.js: art/v3/three/bonus_prizes/%s/"
IDS = {"jackpot": dict(size=(1200, 1000), scale=1.32, q=84, bloom=4, paint=3, still=89, note="jackpot wielkiego bębna: pancerny sejf Szefa spada, koło samo się kręci, rygle puszczają, "
                       "drzwi wylatują – złoty blask, fontanna druków UNDEVIL INC. (J-1…J-3) i lakowa pieczęć firmy; ostatnia klatka bez druków w powietrzu (Ogranicz ruch)"),
       "schematic": dict(size=(1000, 1000), q=90, bloom=0, paint=0, still=68, note="schemat z wielkiego bębna: złożony druk firmowy rozkłada się w trzech ruchach (czerwony nagłówek), "
                         "kreski dorysowują się tuszem (rysunek Maszyny dokłada gra), spada pieczątka")}


def load(p, size, bloom, mat=None):
    a = np.asarray(Image.open(p).convert("RGBA")).astype(np.float32) / 255
    a[..., :3] *= a[..., 3:]
    a = mat_post.finish(a, size, mat) if mat else cv2.resize(a, size, interpolation=cv2.INTER_AREA)
    if bloom and not mat:  # miękka poświata najjaśniejszych miejsc
        hot = np.clip(a[..., :3] - 0.62, 0, 1) * 0.7
        b = 0.5 * cv2.GaussianBlur(hot, (0, 0), bloom) + 0.35 * cv2.GaussianBlur(hot, (0, 0), bloom * 3)
        b *= np.clip(cv2.GaussianBlur(a[..., 3], (0, 0), 2) * 1.5, 0, 1)[..., None]
        a[..., :3] = 1 - (1 - np.clip(a[..., :3], 0, 1)) * (1 - b)
    al = np.maximum(a[..., 3], a[..., :3].max(-1))
    al[al < 2.5 / 255] = 0
    c = a[..., :3] / np.maximum(al, 1e-4)[..., None]
    w = (al > 0).astype(np.float32)  # barwa przezroczystych pikseli = barwa sąsiadów
    soft = cv2.GaussianBlur(c * w[..., None], (0, 0), 3) / np.maximum(cv2.GaussianBlur(w, (0, 0), 3), 1e-3)[..., None]
    c = np.where(w[..., None] > 0, c, soft)
    return (np.dstack([c, al]) * 255).round().clip(0, 255).astype(np.uint8)


def boxes(fr):
    out = []
    for f in fr:
        on = f[..., 3] > 4
        ys, xs = np.where(on.any(1))[0], np.where(on.any(0))[0]
        h0, w0 = on.shape
        if not len(xs):
            out.append((0, 0, 4, 4))
            continue
        x0, y0 = max(0, xs[0] - PAD) // 4 * 4, max(0, ys[0] - PAD) // 4 * 4
        w, h = (-(-(min(hi, e + 1 + PAD) - s) // 4) * 4 for hi, e, s in ((w0, xs[-1], x0), (h0, ys[-1], y0)))
        out.append((int(x0), int(y0), int(min(w, w0 - x0)), int(min(h, h0 - y0))))
    return out


def layout(bx):
    """Półki od najwyższej klatki; każda klatka na pierwszą, na której się mieści (bloki 4×4)."""
    shelves, at, y = [], [None] * len(bx), 0
    for i in sorted(range(len(bx)), key=lambda k: -bx[k][3]):
        w, h = (-(-v // 4) * 4 for v in bx[i][2:])
        s = next((s for s in shelves if s[1] + w <= WIDE), None)
        if s is None:
            s = [y, 0]
            shelves.append(s)
            y += h
        at[i] = (s[1], s[0], *bx[i])
        s[1] += w
    return at, y


def tres(k, regs, size):
    n = len(regs)
    s = [f'[gd_resource type="SpriteFrames" load_steps={n + 2} format=3]\n', f'[ext_resource type="Texture2D" path="res://{DIR}/{k}.webp" id="1"]\n']
    s += [f'[sub_resource type="AtlasTexture" id="A{i}"]\natlas = ExtResource("1")\nregion = Rect2({x}, {y}, {w}, {h})\n'
          f"margin = Rect2({x0}, {y0}, {size[0] - w}, {size[1] - h})\nfilter_clip = true\n" for i, (x, y, x0, y0, w, h) in enumerate(regs)]
    fr = ", ".join(f'{{\n"duration": 1.0,\n"texture": SubResource("A{i}")\n}}' for i in range(n))
    s.append(f'[resource]\nanimations = [{{\n"frames": [{fr}],\n"loop": false,\n"name": &"{k}",\n"speed": {FPS}.0\n}}]\n')
    (ROOT / DIR / f"{k}.tres").write_text("\n".join(s))


def manifest(e, before):
    p = ROOT / "data/assets.json"
    s = p.read_text()
    body = "\n".join("    " + ln for ln in json.dumps(e, ensure_ascii=False, indent=2).split("\n"))
    at = re.search(r'    \{\n      "id": "%s".*?\n    \}' % e["id"], s, re.S)
    i, j = (at.start(), at.end()) if at else [re.search(r'    \{\n      "id": "%s"' % before, s).start()] * 2
    s = s[:i] + body + ("" if at else ",\n") + s[j:]
    json.loads(s)
    p.write_text(s)


def sheet(k, frames, scale, q, size0):
    """Atlas taśmy `k`; `frames(size)` podaje klatki. Zwraca (rozmiar płótna, skala)."""
    while True:
        size = tuple(round(v / scale / 4) * 4 for v in size0)
        fr = frames(size)
        regs, high = layout(boxes(fr))
        if high <= HIGH:
            break
        scale = round(scale + (0.02 if high < HIGH * 1.05 else 0.05 if high < HIGH * 1.25 else 0.1), 3)
        print(k, high, "za wysoki → skala", scale)
    img = np.zeros((high, WIDE, 4), np.uint8)
    for f, (x, y, x0, y0, w, h) in zip(fr, regs):
        img[y:y + h, x:x + w] = f[y0:y0 + h, x0:x0 + w]
    p = ROOT / DIR / f"{k}.webp"
    tmp = Path(tempfile.gettempdir()) / f"{k}_pack.webp"
    Image.fromarray(img).save(tmp, quality=q, alpha_quality=92, method=5, exact=True)
    shutil.move(tmp, p)  # od razu cały plik – równoległy import Godota nie trafi na połowę
    tres(k, regs, size)
    print(k, img.shape[1::-1], len(fr), "kl.", size, "skala", scale, f"{p.stat().st_size / 1e6:.2f} MB, BC7 {img.size / 4 / 1e6:.1f} MB")
    return size, scale


def main():
    pid, raw = sys.argv[1], Path(sys.argv[2])
    name = sys.argv[3] if len(sys.argv) > 3 else ""
    mat = mat_post.preset(name) if name else None
    if mat:  # rysunek na papierze i nagłówki druków są za drobne na pełne wygładzenie; kontur w px gry niezależnie od skali taśmy
        mat["post"].update(paint=IDS[pid]["paint"], ink_px=mat["post"]["ink_px"] / IDS[pid].get("scale", 1.0))
    c, ev = IDS[pid], json.loads((raw / "events.json").read_text())
    n = ev.pop("end")
    old = {e["id"]: e for e in json.loads((ROOT / "data/assets.json").read_text())["assets"]}
    for k, src, scale, q, bloom, size0 in ((pid, "body", c.get("scale", 1.0), c["q"], c["bloom"], c["size"]), (f"{pid}_glow", "glow", 2.4, 84, 0, (1200, 960))):
        size, scale = sheet(k, lambda s: [load(raw / f"{i:03d}_{src}.png", s, bloom, mat if src == "body" else None) for i in range(n)], scale, q, size0)
        e = {"id": f"reel_drum_prize_{k}", "file": f"{DIR}/{k}.webp", "category": "Animacje", "size": list(size), "anchor": [size[0] // 2, size[1] // 2],
             "scale": scale, "filter": "linear", "frames": n, "fps": FPS, "loop": False, "hit_frame": ev["hit"], "gore": "none"}
        if k == pid:
            e["events"] = {**ev, "still": c["still"]}
            e["show"] = old[e["id"]]["show"]
        e.update({"spriteframes": f"{DIR}/{k}.tres", "animations": [k], "layer": "prize_icon", "status": "placeholder", "source": SRC % pid + (f" (preset {name})" if name else ""),
                  "note": c["note"] if k == pid else f"łuna i światło za przedmiotem (`reel_drum_prize_{pid}`): ten sam czas i środek"})
        manifest(e, f"reel_drum_prize_{pid}")
    print(ev)


if __name__ == "__main__":
    main()
