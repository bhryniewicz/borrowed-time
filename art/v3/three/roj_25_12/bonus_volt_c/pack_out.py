"""Zapis kompletu: części ramy 1:1, taśma przemiany, warstwa łuków, pętle spoczynku, podgląd, fragment.json."""
import json

import numpy as np
from PIL import Image
from scipy import ndimage as nd

FR, IDLE = 16, 8
SCR = "/tmp/claude-0/s/944135267093/scratchpad/bonus_elektryczny/"
JARS = [[67, 261], [452, 261], [67, 351], [452, 351], [70, 694], [449, 694], [70, 784], [449, 784]]


def sheet(fs, mode="RGB"):
    o = Image.new(mode, (fs[0].width * len(fs), fs[0].height))
    for i, f in enumerate(fs):
        o.paste(f, (i * f.width, 0))
    return o


def sprite(P, n, crop):
    """Drążek / gałka: przezroczysty wycinek w tonach obudowy, kontur 1 px."""
    raw = P.load
    P.load = lambda a, k: raw(a, k) if k != "g" else np.zeros((P.H * P.S, P.W * P.S, 4), np.float32)
    q = P.shade(n, {}, None)
    P.load = raw
    t = q["t"] / np.maximum(q["a"], .01) + P.GRAIN * .4
    col = P.ramp(P.STONE, np.rint(t * 2) / 2)
    col[q["red"]] = P.ramp(P.REDS, t)[q["red"]]
    on = q["a"] > .45
    ink = nd.binary_dilation(on) & ~on
    col[ink] = P.STONE[0]
    im = Image.fromarray(np.dstack([col, (on | ink) * 255.]).astype(np.uint8), "RGBA")
    return im.crop(crop)


def run(P, q, still):
    W, H = P.W, P.H
    y = np.arange(H)[:, None]
    zero = np.zeros((H, W))
    # --- spoczynek: klatka 0 z łukiem jest też w ramie statycznej (ogranicz ruch)
    d = np.hypot(np.arange(W)[None] - 259, y - 122)
    disc = np.clip((58 - d) / 6, 0, 1)[..., None]
    glass = nd.gaussian_filter((np.abs(np.arange(W)[None] - 67) < 15.5) * (np.abs(y - 261) < 26) * 1., .6)
    med, jar = [], []
    for k in range(IDLE):
        ch = P.D["charge"][f"i{k}"]
        qk = P.shade("i0", P.D["charge"]["i0"], None)
        for n, v in ch.items():  # tętno ładunku: skala emisji banków
            v0 = P.D["charge"]["i0"][n]
            x, yy, r = (259, 122, 60) if n == "9" else (*JARS[int(n) - 1], 45) if int(n) <= 8 else (0, 0, 0)
            if r:
                m = (np.abs(np.arange(W)[None] - x) < r * (1 if n == "9" else .55)) & (np.abs(y - yy) < r)
                qk["E"] = np.where(m, qk["E"] * v / v0, qk["E"])
        a = P.arcs(f"i{k}")
        img = P.lever_back(P.compose(ch, qk, a * (d < 60), P.BARE), P.BARE)
        if k == 0:
            still = still * (1 - disc) + img * disc
        med.append(P.u8(still * (1 - disc) + img * disc).crop((192, 54, 326, 190)))
        ij = P.compose(ch, qk, a * (np.arange(W)[None] < 100), P.BARE)
        jar.append(Image.fromarray(np.dstack([ij, glass * 255]).clip(0, 255).astype(np.uint8), "RGBA").crop((47, 231, 87, 291)))
    # --- rama
    st = P.u8(still)
    st.save(P.WORK / "still.png")
    P.save(st.crop((0, 0, W, 956)), "frame")
    P.save(st.crop((0, 956, W, 1080)), "bottom")
    P.save(st.crop((0, 932, W, 956)), "fill")
    wall = np.zeros((356, W, 4), np.uint8)
    wall[:354, 104:417, :3] = np.asarray(st)[694:1048, 104:417]
    wall[:354, 104:417, 3] = 255
    P.save(Image.fromarray(wall, "RGBA"), "wall")
    P.save(sprite(P, "r0", (453, 421, 497, 528)), "lever")
    P.save(sprite(P, "r1", (470, 387, 515, 432)), "lever_knob")
    P.save(sheet(med), "idle")
    P.save(sheet(jar, "RGBA"), "idle_jar")
    P.save(sheet([P.fx_rgba(P.arcs(f"k{k}")).crop((438, 355, 546, 463)) for k in range(IDLE)], "RGBA"), "knob_glow")
    # --- przemiana
    fr, fx = [], []
    rv = P.D["reveal"]
    for f in range(FR):
        arc = P.arcs(f"m{f}")
        if 0 < f < 14:
            front = np.exp(-((y - rv[f] + 6 * P.noise(12, 40 + f)[:, :]) / 5.) ** 2) * .5
            arc = np.clip(arc + front, 0, 1)
        if f == 0:
            img = P.BASE
        elif f == FR - 1:
            img = np.asarray(st).astype(float)
        else:
            qf = P.shade(f"m{f}", P.D["charge"][f"m{f}"], None)
            k = np.clip((rv[f] - y) / 6. + .5, 0, 1)[..., None]
            bg = P.BARE * k + P.BASE * (1 - k)
            img = P.compose(P.D["charge"][f"m{f}"], qf, arc, bg, 1.0 if f != 13 else 1.35)
        fr.append(P.u8(img))
        if 0 < f < FR - 1:
            fx.append(P.fx_rgba(arc))
        else:
            fx.append(Image.new("RGBA", (W, H)))
        print("klatka", f, flush=True)
    P.save(sheet(fr), "morph")  # bez palety: klatki skrajne musza byc identyczne z ramami
    big = sheet(fx, "RGBA")
    a = np.asarray(big).copy()
    a[a[..., 3] < 6] = 0
    P.save(Image.fromarray(a, "RGBA").quantize(200, method=Image.Quantize.FASTOCTREE), "morph_fx")
    info(P, rv)


def info(P, rv):
    o = lambda n: f"assets/sprites/v3/roj/bonus_volt_c_{n}.png"
    J = {"wariant": "bonus_volt_c", "nazwa": "kondensator", "uklad": "px panelu 519x1080, lewy gorny rog (0,0)", "filter": "linear", "display_scale": 1,
         "czesci": [
             {"id": "bonus_volt_c_frame", "file": o("frame"), "size": [519, 956], "pos": [0, 0], "zastepuje": "side_panel_bonus_top"},
             {"id": "bonus_volt_c_fill", "file": o("fill"), "size": [519, 24], "pos": [0, 956], "tile": "pion", "zastepuje": "side_panel_bonus_fill"},
             {"id": "bonus_volt_c_bottom", "file": o("bottom"), "size": [519, 124], "pos": [0, 956], "zastepuje": "side_panel_bonus_bottom"},
             {"id": "bonus_volt_c_wall", "file": o("wall"), "size": [519, 356], "pos": [0, 694], "zastepuje": "side_panel_bonus_wall"},
             {"id": "bonus_volt_c_lever", "file": o("lever"), "size": [44, 107], "pos": [453, 421], "os": [10.3, 95.7], "zastepuje": "side_panel_bonus_lever"},
             {"id": "bonus_volt_c_lever_knob", "file": o("lever_knob"), "size": [45, 45], "pos": [470, 387], "srodek": [21.7, 21.7], "zastepuje": "side_panel_bonus_lever_knob"}],
         "tasmy": [
             {"id": "bonus_volt_c_morph", "file": o("morph"), "size": [519, 1080], "frames": FR, "fps": 14, "loop": False, "pos": [0, 0], "reveal_y": rv,
              "opis": "nieprzezroczysta, POD symbolami i licznikami; kl. 0 = zwykla obudowa v6, kl. 15 = frame+bottom; powrot = od konca, 20 fps (pasmo nowej ramy [0, reveal_y])"},
             {"id": "bonus_volt_c_morph_fx", "file": o("morph_fx"), "size": [519, 1080], "frames": FR, "fps": 14, "loop": False, "pos": [0, 0], "reveal_y": rv,
              "opis": "same luki tych samych klatek, przezroczyste – NAD symbolami, bebnem i licznikami; zakrywa krawedz reveal_y"},
             {"id": "bonus_volt_c_idle", "file": o("idle"), "size": [134, 136], "frames": IDLE, "fps": 10, "loop": True, "pos": [192, 54], "zastepuje": "reel_morph_idle_medalion"},
             {"id": "bonus_volt_c_idle_jar", "file": o("idle_jar"), "size": [40, 60], "frames": IDLE, "fps": 10, "loop": True, "anchor": [20, 30], "srodki": JARS, "faza_kl": [0, 3, 5, 1, 6, 2, 4, 7]},
             {"id": "bonus_volt_c_knob_glow", "file": o("knob_glow"), "size": [108, 108], "frames": IDLE, "fps": 12, "loop": True, "anchor": [54, 54], "pos": [491.7, 408.7], "zastepuje": "reel_morph_idle_galka"}],
         "ladowanie_bankow_kl": [7, 8, 9, 10, 12, 13, 13, 14], "ogranicz_ruch": "bonus_volt_c_frame bez tasm (medalion i banki swieca statycznie)"}
    (P.WORK / "fragment.json").write_text(json.dumps(J, ensure_ascii=False, indent=1))
