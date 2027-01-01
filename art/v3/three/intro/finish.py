"""Warstwy intra po render.mjs → gra: wygładzenie malarskie, przycięcie, WebP, taśmy chodu i wpisy manifestu.
python3 -B finish.py RAW [id …]   # RAW – katalog renderu (--ss=1.6); id – tylko te warstwy (np. s1_bg walka)"""
import json
import re
import sys
from pathlib import Path

import cv2
import numpy as np

HERE, ROOT = Path(__file__).parent, Path(__file__).resolve().parents[4]
sys.path.insert(0, str(HERE.parent / "demon_capsule"))
from mat_post import paint  # noqa: E402

OUT = ROOT / "assets/sprites/v3/intro"
R_PAINT = 4  # promień wygładzenia w px renderu
COLS = 4


def load(f, size):
    """Klatka w rozmiarze gry; maluje tylko okolicę obrazu (krok 5 px gry = 8 px renderu przy --ss=1.6)."""
    a = cv2.cvtColor(cv2.imread(str(f), cv2.IMREAD_UNCHANGED), cv2.COLOR_BGRA2RGBA)
    k, out = a.shape[1] / size[0], np.zeros((size[1], size[0], 4), np.float32)
    ys, xs = np.where(a[::4, ::4, 3] > 0)
    lo = [max(0, int(v.min() * 4 / k) // 5 * 5 - 10) for v in (xs, ys)]
    hi = [min(m, int(v.max() * 4 / k) // 5 * 5 + 15) for v, m in zip((xs, ys), size)]
    c = a[round(lo[1] * k):round(hi[1] * k), round(lo[0] * k):round(hi[0] * k)].astype(np.float32) / 255
    c = cv2.resize(paint(c, R_PAINT), (hi[0] - lo[0], hi[1] - lo[1]), interpolation=cv2.INTER_AREA)
    out[lo[1]:hi[1], lo[0]:hi[0]] = np.clip(c, 0, 1)
    return out


def bbox(a):
    ys, xs = np.where(a[..., 3] > 0.01)
    return max(0, xs.min() - 2), max(0, ys.min() - 2), min(a.shape[1], xs.max() + 3), min(a.shape[0], ys.max() + 3)


def save(a, name):
    al = a[..., 3:]
    rgb = np.where(al > 0.004, a[..., :3] / np.maximum(al, 0.004), 0)
    px = (np.dstack([rgb, al]).clip(0, 1) * 255 + 0.5).astype(np.uint8)
    px = px[..., :3] if al.min() > 0.99 else px
    cv2.imwrite(str(OUT / f"{name}.webp"), cv2.cvtColor(px, cv2.COLOR_RGBA2BGRA if px.shape[2] == 4 else cv2.COLOR_RGB2BGR), [cv2.IMWRITE_WEBP_QUALITY, 93])


def main(raw, only):
    meta, done = json.loads((raw / "meta.json").read_text()), []
    OUT.mkdir(parents=True, exist_ok=True)
    groups = {}
    for k in meta:
        m = re.match(r"(walka|walkb|cart|escort|s3_hose|s4_lid|s2_door)_?(\d+)$", k)
        groups.setdefault(m[1] if m else k, []).append((int(m[2]) if m else 0, k))
    for name, keys in groups.items():
        if only and name not in only:
            continue
        keys.sort()
        size = (meta[keys[0][1]]["w"], meta[keys[0][1]]["h"])
        fr = [load(raw / f"{k}.png", size) for _, k in keys]
        boxes = np.array([bbox(f) for f in fr])
        x0, y0, x1, y1 = *boxes[:, :2].min(0), *boxes[:, 2:].max(0)
        w, h, cols = int(x1 - x0), int(y1 - y0), min(COLS, len(fr))
        rows = -(-len(fr) // cols)
        sheet = np.zeros((h * rows, w * cols, 4), np.float32)
        for i, f in enumerate(fr):
            sheet[i // cols * h:i // cols * h + h, i % cols * w:i % cols * w + w] = f[y0:y1, x0:x1]
        save(sheet, f"intro_{name}")
        e = {"id": f"intro_{name}", "file": f"assets/sprites/v3/intro/intro_{name}.webp", "category": "Tła", "size": [w, h], "scale": 1, "filter": "linear", "display_scale": 1.0,
             "frames": len(fr), "at": [int(x0), int(y0)], "canvas": list(size), "status": "placeholder", "source": "three.js: art/v3/three/intro/ (render.mjs, finish.py)",
             "note": "warstwa intra; `at` – miejsce na płótnie `canvas` (kadr 1920×1080 z zapasem na ruch kamery), klatki w rzędach po 4"}
        if meta[keys[0][1]]["pts"]:
            e["points"] = meta[keys[0][1]]["pts"]
        done.append(e)
        print(name, w, h, len(fr))
    manifest(done)


def manifest(new):
    """Punktowo: podmienia albo dopisuje na końcu tylko wpisy intro_*, reszta pliku bez zmian."""
    f = ROOT / "data/assets.json"
    t = f.read_text()
    for e in new:
        body = "\n".join("    " + l for l in json.dumps(e, ensure_ascii=False, indent=2).split("\n"))
        m = re.search(r'    \{\n      "id": "%s",.*?\n    \}' % e["id"], t, re.S)
        if m:
            t = t[:m.start()] + body + t[m.end():]
        else:
            i = t.rindex("\n    }") + 6
            t = t[:i] + ",\n" + body + t[i:]
    json.loads(t)
    f.write_text(t)


main(Path(sys.argv[1]), sys.argv[2:])
