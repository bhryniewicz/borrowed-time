#!/usr/bin/env python3
"""Pułapki z arkuszy autora (25.12.2026): wycięcie z fioletowej mgły → tekstury `machine_<id>`.

python3 art/v3/cut_traps_25_12.py [--masks] [--owal]
  --masks  przelicza maski modelem isnet (`pip install rembg`); bez tego bierze zapisane w pulapki_25_12/maski/
  --owal   zamiast plików gry – wariant porównawczy z miękkim owalem mgły (do --out=KATALOG)

Ilustracji nie przemalowujemy: piksele bryły są z arkusza, zmienia się tylko krycie. Poprawki masek per kadr: FRAMES
(`cut` – usuń sylwetki zamku i pochodnie, `fill` – szkło i podest, które model uznał za tło, `smoke` – zielony dym /
wiązka odmieszane z mgły, `red` – poświata żaru, `foot` – linia, na której kończy się podest).
Wyjście: assets/sprites/v6_3/machines/traps/{idle,outline,hd}/ i assets/ui/machines/icons/; wpisy manifestu: --manifest.
"""
import json
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art/v3/src/pulapki_25_12"
OUT = ROOT / "assets/sprites/v6_3/machines/traps"
ICONS = ROOT / "assets/ui/machines/icons"
CANVAS, UNIT = 320, 2.5          # płótno gry; UNIT px pliku = 1 px dawnego płótna 128 (display_scale 0,4)
BOX = (112, 102)                 # największa bryła w jednostkach dawnego płótna (dzisiejsze Maszyny 92×92)
FOOT = (64, 126)                 # MachineView.V6_FOOT
HD = 512

R = lambda x0, y0, x1, y1: [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
disc = lambda x, y, r: [(x + r * np.cos(t), y + r * np.sin(t)) for t in np.linspace(0, 2 * np.pi, 25)]
FRAMES = {
    "1_00": dict(foot=354, fill=[R(165, 288, 452, 346)], cut=[R(0, 270, 130, 470)]),
    "1_01": dict(foot=378, fill=[R(108, 218, 141, 342), R(354, 206, 406, 364), R(42, 364, 492, 378), disc(330, 308, 14)],
                 smoke=[[(140, 60), (300, 60), (300, 150), (290, 236), (150, 236)]]),
    "1_02": dict(foot=386, fill=[R(130, 303, 452, 345), [(104, 340), (456, 340), (456, 386), (104, 386)]],
                 cut=[R(0, 0, 98, 470), R(466, 0, 558, 470)]),
    "1_10": dict(foot=408, fill=[[(28, 290), (246, 290), (246, 306), (455, 310), (528, 352), (528, 386), (28, 386)],
                                 [(118, 404), (150, 372), (200, 346), (246, 366), (294, 398), (300, 408), (118, 408)]]),
    "1_11": dict(foot=390, fill=[[(150, 347), (380, 347), (380, 302), (456, 302), (462, 390), (108, 390)]], cut=[R(436, 170, 557, 292), R(463, 280, 557, 471)]),
    "1_12": dict(foot=392, fill=[R(66, 346, 470, 390)]),
    "2_00": dict(foot=398, fill=[[(170, 330), (425, 330), (432, 398), (140, 398), (150, 350)]],
                 cut=[R(0, 0, 128, 470), R(438, 262, 557, 470)]),
    "2_01": dict(foot=396, fill=[R(374, 194, 420, 342), disc(163, 230, 23), [(110, 326), (446, 326), (446, 362), (486, 362), (486, 396), (110, 396)]],
                 cut=[R(0, 0, 104, 470), R(0, 0, 120, 322), R(490, 0, 557, 470)],
                 smoke=[[(165, 20), (420, 20), (420, 90), (300, 90), (290, 140), (260, 205), (190, 205)]]),
    "2_02": dict(foot=394, fill=[[(212, 165), (240, 148), (278, 155), (284, 200), (276, 262), (255, 290), (232, 255), (212, 240)],
                                 [(298, 200), (300, 155), (330, 148), (353, 165), (356, 250), (332, 264), (312, 290), (296, 240)],
                                 [(124, 346), (424, 346), (440, 372), (440, 394), (108, 394)]],
                 cut=[R(426, 0, 558, 284), R(446, 280, 558, 470)], red=[R(212, 270, 360, 340)]),
    "2_10": dict(foot=386, fill=[[(56, 325), (228, 322), (228, 302), (400, 302), (452, 326), (456, 356), (496, 356), (496, 386), (56, 386)],
                                 R(272, 150, 316, 272)]),
    "2_11": dict(foot=392, fill=[[(228, 336), (232, 286), (258, 258), (290, 250), (322, 256), (346, 284), (352, 336)], R(414, 196, 462, 296),
                                 [(82, 345), (438, 345), (438, 300), (512, 300), (526, 340), (526, 392), (82, 392)]], cut=[R(0, 300, 76, 471)]),
    "2_12": dict(foot=390, fill=[[(82, 340), (350, 340), (350, 374), (488, 374), (488, 390), (82, 390)], R(184, 184, 220, 226)],
                 smoke=[[(366, 104), (500, 40), (558, 40), (558, 170), (440, 165), (372, 142)]], fade_x=(430, 552)),
    "p": dict(foot=874, fill=[[(748, 430), (1000, 400), (1160, 500), (1178, 735), (1190, 868), (628, 868), (628, 792), (694, 784), (694, 714), (752, 704)],
                              R(870, 170, 960, 330)], cut=[R(0, 874, 1536, 1024)]),
}
# id → (rodzina, kadr, odbicie lustrzane, zastępczy)
TRAPS = {
    "horn_crusher": ("mech", "1_10", False, False), "salt_pump": ("mech", "1_12", False, False),
    "exorcism_bell": ("mech", "2_11", False, True), "relic_mill": ("mech", "1_10", True, True),
    "fear_condenser": ("tesla", "2_02", False, False), "sacred_light": ("tesla", "2_10", False, True),
    "sigil_projector": ("tesla", "2_12", False, False), "penance_clock": ("tesla", "p", False, False),
    "resonance_cage": ("ecto", "2_00", False, False), "mist_compressor": ("ecto", "2_01", False, False),
    "soul_separator": ("ecto", "1_02", False, False), "ecto_still": ("ecto", "1_01", False, False),
    "seal_generator": ("seal", "1_00", False, False), "cleansing_furnace": ("seal", "1_11", False, False),
}
SMOKE = np.array([124, 172, 112], np.float32)
FOG = np.array([62, 48, 76], np.float32)


def frame(key):
    if key == "p":
        return Image.open(SRC / "prasa_duza.png").convert("RGB"), "prasa_duza"
    im = Image.open(SRC / f"arkusz_{key[0]}.png").convert("RGB")
    r, c, (w, h) = int(key[2]), int(key[3]), im.size
    return im.crop((w * c // 3, h * r // 2, w * (c + 1) // 3, h * (r + 1) // 2)), f"arkusz_{key}"


def make_masks():
    from rembg import new_session, remove
    s = new_session("isnet-general-use")
    for key in FRAMES:
        im, name = frame(key)
        big = im if key == "p" else im.resize((im.width * 2, im.height * 2), Image.BICUBIC)
        remove(big, session=s, only_mask=True).resize(im.size, Image.BICUBIC).save(SRC / f"maski/{name}.png")


def region(size, polys, blur):
    m = Image.new("L", size)
    for p in polys:
        ImageDraw.Draw(m).polygon(p, fill=255)
    a = np.asarray(m, np.float32) / 255
    return cv2.GaussianBlur(a, (0, 0), blur) if blur else a


def ramp(v, lo, hi):
    t = np.clip((v - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def over(top, ta, bot, ba):
    a = ta + ba * (1 - ta)
    rgb = (top * ta[..., None] + bot * (ba * (1 - ta))[..., None]) / np.maximum(a, 1e-4)[..., None]
    return rgb, a


def cut(key, oval=False):
    """RGBA kadru (px arkusza) i ramka samej bryły (bez dymu i wiązki)."""
    f = FRAMES[key]
    im, name = frame(key)
    rgb = np.asarray(im, np.float32)
    h, w = rgb.shape[:2]
    k = 2.0 if key == "p" else 1.0
    raw = np.asarray(Image.open(SRC / f"maski/{name}.png").convert("L"), np.float32) / 255
    keep = 1 - region((w, h), f.get("cut", []), 1.0 * k)
    a = ramp(raw, 0.34, 0.86)
    a = np.maximum(a, region((w, h), f.get("fill", []), 1.2 * k)) * keep
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    solid = a.copy()
    if oval:                                           # wariant: zostaje mgła u podstawy, zanika owalem
        ys, xs = np.nonzero(solid > 0.5)
        cx, rx = (xs.min() + xs.max()) / 2, (xs.max() - xs.min()) / 2 + 20
        d = np.hypot((xx - cx) / rx, (yy - f["foot"]) / 62)
        a = np.maximum(a * (yy < f["foot"]), 1 - ramp(d, 0.35, 1.0))
    else:
        rag = cv2.GaussianBlur(np.random.default_rng(7).random((1, w)).astype(np.float32), (0, 0), 4 * k)[0]
        rag = (rag - rag.mean()) / (rag.std() + 1e-6) * 1.2 * k          # postrzępiona dolna krawędź, nie linijka
        a *= 1 - ramp(yy, f["foot"] - 7 * k + rag, f["foot"] + 1 * k + rag)
    # odcięcie fioletowej obwódki: brzeg bierze barwę najbliższego piksela pewnej bryły
    sure = (raw > 0.9) | (region((w, h), f.get("fill", []), 0) > 0)
    _, lab = cv2.distanceTransformWithLabels((~sure).astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)
    sy, sx = np.nonzero(sure)
    lut = np.zeros((lab.max() + 1, 3), np.float32)
    lut[lab[sy, sx]] = rgb[sy, sx]
    col = rgb if oval else np.where(sure[..., None], rgb, lut[lab])
    ys, xs = np.nonzero(a > 0.5)
    box = (xs.min(), ys.min(), xs.max() + 1, int(f["foot"]))
    if f.get("smoke"):                                 # zieleń = nadwyżka G nad mgłą
        ex = cv2.GaussianBlur(rgb[..., 1] - (rgb[..., 0] + rgb[..., 2]) / 2, (0, 0), 0.8)
        g = ramp(ex, -4, 34) * region((w, h), f["smoke"], 7) * 0.92
        if "fade_x" in f:
            g *= 1 - ramp(xx, *f["fade_x"])
        g *= ramp(yy, 0, 34)
        un = np.clip((rgb - FOG * (1 - g[..., None])) / np.maximum(g, 0.25)[..., None], 0, 255)
        lum = un.max(-1, keepdims=True)
        un = np.where(g[..., None] > 0.6, un, SMOKE * np.clip(lum / 172, 0.55, 1.1))
        col, a = over(col, a, un, g)
    if f.get("red"):
        ex = cv2.GaussianBlur(rgb[..., 0] - rgb[..., 2], (0, 0), 1.0)
        g = ramp(ex, 2, 60) * region((w, h), f["red"], 6) * 0.8
        col, a = over(col, a, np.broadcast_to(np.array([200, 34, 34], np.float32), col.shape), g)
    out = np.dstack([np.clip(col, 0, 255), a * 255]).round().astype(np.uint8)
    out[out[..., 3] < 3] = 0
    return Image.fromarray(out, "RGBA"), box


def premul_resize(im, size):
    a = np.asarray(im, np.float32) / 255
    p = np.dstack([a[..., :3] * a[..., 3:], a[..., 3]])
    p = np.clip(cv2.resize(p, size, interpolation=cv2.INTER_AREA if size[0] < im.width else cv2.INTER_CUBIC), 0, 1)
    p[..., :3] /= np.maximum(p[..., 3:], 1e-4)
    return Image.fromarray((np.clip(p, 0, 1) * 255).round().astype(np.uint8), "RGBA")


def place(im, box, canvas, fit, foot):
    """Bryła wpisana w `fit`, środek podstawy w `foot` (px płótna)."""
    bw, bh = box[2] - box[0], box[3] - box[1]
    k = min(fit[0] / bw, fit[1] / bh)
    s = premul_resize(im, (round(im.width * k), round(im.height * k)))
    c = Image.new("RGBA", (canvas, canvas))
    c.paste(s, (round(foot[0] - (box[0] + bw / 2) * k), round(foot[1] - box[3] * k)))
    return c


def outline(im, r=5):
    """Obrys celu: krycie +2 px (jednostki Piwnicy) w `bone`, jak machines_v6.py."""
    bone = tuple(int(t["value"][i:i + 2], 16) for t in
                 json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]
                 if t["name"] == "bone" for i in (1, 3, 5))
    a = np.pad((np.asarray(im)[..., 3] > 110).astype(np.uint8) * 255, r)
    n, lab, st, _ = cv2.connectedComponentsWithStats(a)
    for i in range(1, n):
        if st[i, cv2.CC_STAT_AREA] < 60:
            a[lab == i] = 0
    big = cv2.GaussianBlur(cv2.dilate(a, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))), (0, 0), 0.7)
    out = np.zeros((*a.shape, 4), np.uint8)
    out[..., :3], out[..., 3] = bone, big
    return Image.fromarray(out, "RGBA")


def build():
    for d in ("idle", "outline", "hd"):
        (OUT / d).mkdir(parents=True, exist_ok=True)
    for tid, (_, key, flip, _) in TRAPS.items():
        im, box = cut(key)
        if flip:
            im = im.transpose(Image.FLIP_LEFT_RIGHT)
            box = (im.width - box[2], box[1], im.width - box[0], box[3])
        idle = place(im, box, CANVAS, (BOX[0] * UNIT, BOX[1] * UNIT), (FOOT[0] * UNIT, FOOT[1] * UNIT))
        idle.save(OUT / f"idle/trap-{tid}.png", optimize=True)
        outline(idle).save(OUT / f"outline/trap-{tid}-outline.png", optimize=True)
        place(im, box, HD, (476, 440), (HD / 2, HD - 12)).save(OUT / f"hd/trap-{tid}-hd.png", optimize=True)
        place(im, box, 128, (122, 116), (64, 125)).save(ICONS / f"icon_machine_{tid}.png", optimize=True)
        print(tid, key, box)


def manifest():
    """Punktowo: tylko wpisy tych pułapek (nowe na końcu, istniejące podmienione)."""
    p = ROOT / "data/assets.json"
    d = json.loads(p.read_text())
    new = []
    for tid, (fam, key, flip, temp) in TRAPS.items():
        src = "pulapki_25_12/" + ("prasa_duza.png" if key == "p" else f"arkusz_{key[0]}.png kadr {key[2:]}")
        base = {"scale": 1, "frames": 1, "category": "Maszyny", "filter": "linear"}
        end = {"status": "placeholder" if temp else "ok", "source": f"art/v3/cut_traps_25_12.py ({src}; ilustracja autora 25.12.2026)"}
        note = f"pułapka, rodzina {fam}" + (" – GRAFIKA ZASTĘPCZA (kadr pożyczony, czeka na rysunek autora)" if temp else "")
        t = {"style": "v6", "display_scale": 1 / UNIT, "floor_scale": 1.225, "floor_filter": "linear"}
        rel = "assets/sprites/v6_3/machines/traps"
        o = CANVAS + 10
        new += [{"id": f"machine_{tid}", "file": f"{rel}/idle/trap-{tid}.png", "size": [CANVAS, CANVAS], **base, **t, **end, "note": note},
                {"id": f"machine_{tid}_outline", "file": f"{rel}/outline/trap-{tid}-outline.png", "size": [o, o], **base, **t, **end, "note": "obrys celu"},
                {"id": f"machine_hd_{tid}", "file": f"{rel}/hd/trap-{tid}-hd.png", "size": [HD, HD], **base, "display_scale": 1.0, **end, "note": note + "; duży kadr do panelu"},
                {"id": f"icon_machine_{tid}", "file": f"assets/ui/machines/icons/icon_machine_{tid}.png", "size": [128, 128], **base, "display_scale": 1.0, **end, "note": note + "; miniatura"}]
    write_entries(p, new)


def write_entries(p, new):
    d = json.loads(p.read_text())
    at = {a["id"]: i for i, a in enumerate(d["assets"])}
    for e in new:
        if e["id"] in at:
            d["assets"][at[e["id"]]] = e
        else:
            d["assets"].append(e)
    p.write_text(json.dumps(d, ensure_ascii=False, indent=2) + "\n")


if __name__ == "__main__":
    if "--masks" in sys.argv:
        make_masks()
    dst = next((Path(a[6:]) for a in sys.argv if a.startswith("--out=")), None)
    if "--owal" in sys.argv:
        for v in (False, True):
            cut("1_00", v)[0].save(dst / f"wariant_{'owal' if v else 'ostry'}.png")
    else:
        build()
        if "--manifest" in sys.argv:
            manifest()
