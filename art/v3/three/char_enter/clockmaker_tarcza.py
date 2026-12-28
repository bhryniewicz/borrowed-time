#!/usr/bin/env python3
"""Zmiana bohatera, Zegarmistrz (28.12.2026): malowana tarcza zegara i spiralna przysłona – klatki bez three.js (numpy).

    python3 clockmaker_tarcza.py DIR [--frames=0,8,20] [--bg=nowa.png]   → DIR/f_00.npz … (i podgląd DIR/pv_00.png)
    python3 clockmaker_tarcza.py DIR --pack                              → taśma w assets/anim/char_enter_3d/

Od klatki 0 zamknięta przysłona z mgły zakrywa CAŁY kadr (maska 0 / 0). Wskazówki pędzą i w HIT biją dwunastą, ze
środka bije niebieskie światło, dopiero potem przysłona się rozwija i odsłania nową ilustrację, a pierścień tarczy osiada
na zegarze namalowanym za postacią (CLOCK – kadr char_screen_clockmaker; po zmianie kadru policz od nowa) i niknie.
Barwy zmierzone na tej ilustracji. Układ danych jak w pack.py (taśma, maska R/G, _path); bez `_id`. Wersja jest jedna –
wpisy `_b` w manifeście wskazują te same pliki."""
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

from malowanie import P

N, COLS, W, H = 49, 7, 960, 540
HIT, OPEN = 22, 25                        # hit_frame w manifeście; pierwsza klatka, w której widać nową ilustrację
CLOCK = (640.0, 172.0, 212.0)             # środek i promień zegara na ilustracji
BLADES, TWIST = 9, 1.15                   # listki przysłony i ich skręt
VOID, DARK = np.array([17, 15, 23.0]), np.array([33, 28, 42.0])
MIST, PALE = np.array([68, 61, 83.0]), np.array([104, 97, 118.0])
MOSS, GLOW = np.array([44, 66, 122.0]), np.array([104, 160, 232.0])   # głęboka i jasna poświata (volt-dark, volt)


def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, k):
    return a + (b - a) * k[..., None]


def tile(seed, n=512, cells=(4, 8, 16, 32), fall=0.55):
    """Kafelkujący się szum 2D, −1…1."""
    r, v, amp = np.random.default_rng(seed), 0, 1.0
    for c in cells:
        g = np.pad(r.standard_normal((c, c)), 3, mode="wrap").astype(np.float32)
        k = n // c
        big = cv2.resize(g, None, fx=k, fy=k, interpolation=cv2.INTER_CUBIC)
        v = v + amp * big[3 * k:3 * k + n, 3 * k:3 * k + n]
        amp *= fall
    return (v / np.abs(v).max()).astype(np.float32)


def pick(tex, x, y):
    """Próbka szumu w ułamkach kafla."""
    n = tex.shape[0]
    return cv2.remap(tex, (np.mod(x, 1) * n).astype(np.float32), (np.mod(y, 1) * n).astype(np.float32),
                     cv2.INTER_LINEAR, borderMode=cv2.BORDER_WRAP)


def dial():
    """Tarcza malowana grubym pędzlem: krycie farby (pierścień, zęby) i ciemny tusz (cyfry, kreski). Promień 1 = 400 px."""
    s, c = 400, 520
    ring, ink = (np.zeros((2 * c, 2 * c), np.uint8) for _ in range(2))
    rnd = np.random.default_rng(5)
    at = lambda a, r, t=0.0: (int(c + s * (r * np.sin(a) + t * np.cos(a))), int(c - s * (r * np.cos(a) - t * np.sin(a))))
    for i in range(36):                                               # nierówne zęby na obrzeżu
        a = i * np.pi / 18 + rnd.normal(0, 0.015)
        for t in (ring, ink):                                         # zęby ciemne jak obrzeże – jedna sylwetka
            cv2.line(t, at(a, 0.98), at(a, 1.085), 255, int(30 + rnd.normal(0, 4)))
    cv2.circle(ring, (c, c), int(s * 1.03), 255, -1)
    cv2.circle(ring, (c, c), int(s * 0.56), 0, -1)
    cv2.circle(ink, (c, c), int(s * 0.99), 255, 40)
    for i in range(90):                                               # wewnętrzny brzeg: pociągnięcia różnej grubości
        a, w = i * np.pi / 45, 10 + 9 * np.sin(i * 0.31) + rnd.normal(0, 4)
        cv2.line(ink, at(a, 0.585), at(a + 0.08, 0.585), 255, int(max(3, w)))
    glyph = {"I": [((0, -1), (0, 1))], "V": [((-0.8, 1), (0, -1)), ((0.8, 1), (0, -1))],
             "X": [((-0.8, 1), (0.8, -1)), ((0.8, 1), (-0.8, -1))]}
    wide = {"I": 0.062, "V": 0.11, "X": 0.11}
    for i, txt in enumerate(["XII", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI"]):
        a, t = i * np.pi / 6, -sum(wide[g] for g in txt) / 2
        for g in txt:
            t += wide[g] / 2
            for p, q in glyph[g]:
                j = rnd.normal(0, 0.006, 4)
                cv2.line(ink, at(a, 0.775 + p[1] * 0.105 + j[0], t + p[0] * 0.045 + j[1]),
                         at(a, 0.775 + q[1] * 0.105 + j[2], t + q[0] * 0.045 + j[3]), 255, 17)
            t += wide[g] / 2
    return (cv2.GaussianBlur(ring, (0, 0), 5).astype(np.float32) / 255,
            cv2.GaussianBlur(ink, (0, 0), 5).astype(np.float32) / 255, s, c)


_g = {}


def camera(f):
    """Środek i promień tarczy: najazd od wielkiej, uderzenie, potem osiada na zegarze z ilustracji."""
    a = 1 - (1 - min(f / 17, 1)) ** 3
    cx, cy, r = 520 + 75 * a, 262.0, 660 - 335 * a          # na prawo od karty postaci
    r *= 1 - 0.035 * np.exp(-((f - HIT - 1) / 2.0) ** 2)              # odbicie w chwili bicia
    b = float(ss(HIT + 2, 41, f))
    return cx + (CLOCK[0] - cx) * b, cy + (CLOCK[1] - cy) * b, r + (CLOCK[2] - r) * b


def hands(f):
    """Kąty wskazówek (minutowa, godzinowa), 0 = dwunasta."""
    k = min(max(f, 0) / HIT, 1.0)
    left = (1 - k ** 1.6)
    over = 0.10 * np.exp(-max(f - HIT, 0) / 1.6) * np.sin(max(f - HIT, 0) * 2.2)
    return -2 * np.pi * 2.35 * left + over, -2 * np.pi * 0.62 * left + over * 0.5


def hand(th, r, ang, length, fat):
    """Wskazówka z łezką – miękki kształt pociągnięcia pędzla."""
    d = th - ang
    t, l = r * np.sin(d), r * np.cos(d)
    wid = fat * (0.34 + 0.9 * np.exp(-((l - length * 0.66) / (length * 0.13)) ** 2)) * ss(length, length * 0.72, l)
    wid = np.maximum(wid, fat * 1.5 * np.sqrt(np.clip(1 - (r / (fat * 1.9)) ** 2, 0, 1)))
    return ss(1.0, 0.45, np.abs(t) / np.maximum(wid, 1e-4)) * ((l > -fat * 1.9) & (wid > 1e-3))


def frame_art(f):
    """Barwa (0–255, premultiplied) i maska nowej ilustracji (0…1) w W × H."""
    if not _g:
        _g.update(a=tile(1), b=tile(2, cells=(8, 16, 32, 64), fall=0.7), c=tile(3, cells=(2, 4, 8)), dial=dial())
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    cx, cy, R = camera(f)
    u, v = (x - cx) / R, (y - cy) / R
    # brzegi strzępi szum przyklejony do tarczy – jak na ilustracjach postaci
    jx = pick(_g["b"], u * 0.42 + 0.3, v * 0.42) * 0.026 + pick(_g["a"], u * 0.3, v * 0.3) * 0.010
    jy = pick(_g["b"], u * 0.42, v * 0.42 + 0.6) * 0.026 + pick(_g["a"], u * 0.3 + 0.5, v * 0.3) * 0.010
    u, v = u + jx, v + jy
    r, th = np.hypot(u, v), np.arctan2(u, -v)                         # kąt od dwunastej, zgodnie z zegarem
    lr = np.log(r + 0.08)
    wind = 0.055 * f if f <= HIT else 0.055 * HIT + 0.9 * float(ss(HIT, N, f))
    spir = th + TWIST * lr + wind                                     # linie skrętu przysłony
    tau = 2 * np.pi

    # mgła ciągnięta po skręcie + listki zachodzące na siebie
    st = pick(_g["a"], spir / tau * 2, lr * 0.16 - f * 0.004) * 0.6 + pick(_g["b"], spir / tau, lr * 0.10 - f * 0.006) * 0.55
    cloud = pick(_g["c"], x / 1100 + f * 0.0016, y / 1100 - f * 0.001) * 0.8 + pick(_g["a"], x / 900 - f * 0.002, y / 900) * 0.35
    ph = np.mod(spir / tau * BLADES + st * 0.16, 1.0)
    blade = ss(0.0, 0.10, ph) * (1 - 0.86 * ph)                       # jasny brzeg listka gaśnie w cień następnego
    tone = np.clip(0.10 + 0.52 * blade + 0.26 * st + 0.34 * cloud, 0, 1)
    dab = pick(_g["b"], u * 0.9 + 0.35 * st, v * 0.9) * 0.6 + pick(_g["b"], spir / tau * 3, lr * 0.5) * 0.6
    tone = np.clip(tone + 0.17 * dab, 0, 1)
    vig = 1 - 0.55 * ss(0.35, 1.05, np.hypot((x - 480) / 560, (y - 262) / 400))
    art = mix(np.broadcast_to(VOID, (H, W, 3)), MIST, tone * vig)

    # światło prześwitujące między listkami i zza tarczy
    charge = float(ss(2, HIT, f)) ** 1.5
    flash = float(np.exp(-((f - HIT - 0.5) / 2.2) ** 2)) if f <= HIT else float(np.exp(-(f - HIT) / 6.0))
    seam = np.exp(-((ph - 0.05) / 0.10) ** 2) * (0.6 + 0.7 * st)
    halo = np.exp(-((r - 1.12) / 0.26) ** 2) * (0.42 + 0.6 * cloud + 0.35 * st)
    art = mix(art, MOSS * 1.15, np.clip(halo * vig * (0.75 + 0.25 * charge), 0, 0.85))
    core = np.exp(-(r / (0.16 + 0.34 * charge + 0.35 * flash)) ** 1.5)
    art = mix(art, MOSS * 1.35, np.clip(core * (0.3 + 0.6 * charge) * (0.8 + 0.5 * st), 0, 0.9))
    art = mix(art, GLOW, np.clip(seam * core * (0.25 + 0.9 * charge) + core ** 3 * (0.2 * charge + 0.35 * flash), 0, 0.8))

    # otwarcie przysłony: brzeg z listków, nadgryziony szumem
    k = np.clip((f - OPEN + 1) / (45 - OPEN), 0, 1)
    px = np.hypot(x - cx, y - cy)
    edge = 1 + 0.17 * (ph - 0.5) + 0.20 * st + 0.10 * cloud
    far = 30 + 960 * k ** 2.0
    d = px / (far * edge) if f >= OPEN else np.full((H, W), 9.0, np.float32)
    soft = 0.10 + 0.16 * k
    shown = 1 - ss(1 - soft, 1 + 0.02, d)
    lip = np.exp(-((d - 1.0) / 0.075) ** 2) * (1 - 0.85 * k) * (0.75 + 0.6 * st)
    art = mix(art, GLOW * 0.92, np.clip(lip, 0, 0.8))
    keep = 1 - shown                                                  # krycie mgły
    art = art * keep[..., None]
    # strzępy mgły zostają chwilę nad odsłoniętą ilustracją
    wisp = np.clip(ss(0.02, 0.6, st + cloud * 0.7 + 0.15 - 0.9 * k) * 0.75 * (1 - ss(0.45, 1.0, k)), 0, 1) * shown
    art = art * (1 - wisp[..., None]) + mix(np.broadcast_to(DARK, (H, W, 3)), MIST * 1.1, tone) * wisp[..., None]
    see = shown * (1 - wisp) * (0.35 + 0.65 * ss(0.0, 0.8, k + 0.25 * (1 - np.clip(d, 0, 1))))

    # pierścień tarczy
    ring_t, ink_t, s, c = _g["dial"]
    mx, my = (u * s + c).astype(np.float32), (v * s + c).astype(np.float32)
    ring, ink = (cv2.remap(t, mx, my, cv2.INTER_LINEAR, borderValue=0) for t in (ring_t, ink_t))
    gone = float(ss(OPEN + 5, 44, f))                                 # farba tarczy ściera się plamami
    stay = ss(gone * 1.5 - 0.5, gone * 1.5, 0.5 + 0.42 * st + 0.35 * cloud) if gone > 0 else 1.0
    lit = np.clip(0.30 - 0.30 * v - 0.16 * u + 0.34 * st + 0.25 * cloud + 0.26 * dab, 0, 1)
    face = mix(np.broadcast_to(DARK * 1.05, (H, W, 3)), PALE * 0.92, lit * (1 - 0.45 * gone))
    face = mix(face, MOSS * 1.3, np.clip((0.22 * charge + 0.6 * flash) * np.exp(-((r - 0.56) / 0.2) ** 2), 0, 0.8))
    face = mix(face, VOID * 0.95, np.clip(ink * (0.86 + 0.25 * st), 0, 0.94))
    veil = ss(0.05, 0.75, cloud * 0.9 + st * 0.45 + 0.12) * 0.62       # mgła płynie też po tarczy – znika w niej miejscami
    ra = np.clip(ring * 0.95, 0, 1) * stay * (1 - veil * (1 - 0.6 * shown))
    shadow = cv2.GaussianBlur(ra, (0, 0), 16) * 0.45 * (1 - ra)       # tarcza kładzie się cieniem na mgłę
    art = art * (1 - shadow[..., None])
    see = see * (1 - shadow * 0.6)
    art = art * (1 - ra[..., None]) + face * ra[..., None]
    see = see * (1 - ra)

    # wskazówki – smuga z całej migawki
    ha = np.zeros((H, W), np.float32)
    away = 1 - float(ss(OPEN, OPEN + 7, f))
    if away > 0:
        for i in range(10):
            m, h = hands(f - 0.45 + i * 0.09)
            ha += np.maximum(hand(th, r, m, 0.92, 0.046), hand(th, r, h, 0.58, 0.060))
        ha = np.clip(ha / 10 * 1.15, 0, 1)
        ha = ha * (ss(1 - away - 0.35, 1 - away + 0.05, 0.5 + 0.5 * st) if away < 1 else 1) * 0.97
        rim = np.clip(cv2.GaussianBlur(ha, (0, 0), 7) - ha, 0, 1) * (0.6 * charge + 0.8 * flash)
        art = mix(art, GLOW, np.clip(rim, 0, 0.7))
        art = art * (1 - ha[..., None]) + (VOID * 0.9 + MOSS * 0.25 * flash) * ha[..., None]
        see = see * (1 - ha)

    # bicie dwunastej: szerokie pociągnięcia światła od środka
    if flash > 0.02:
        ray = np.clip(pick(_g["b"], th / tau, lr * 0.05 + 0.2) * 1.6 + 0.15, 0, 1) * np.exp(-r / (0.35 + 0.75 * flash))
        art = art + GLOW * (ray * flash * 0.36)[..., None] * (1 - 0.85 * ha[..., None])
        art = art + GLOW * (np.exp(-(r / 0.13) ** 2) * flash * 0.3 * (1 - 0.7 * ha))[..., None]
    # na końcu zostaje czysta ilustracja
    end = float(ss(N - 8, N - 1, f))
    art = art * (1 - end)
    see = see + (1 - see) * end
    return art.astype(np.float32), np.clip(see, 0, 1).astype(np.float32)


def brush(art, see):
    """Pędzel: strzępione brzegi, płaskie plamy (Kuwahara), smuga wzdłuż kształtu – mocniej niż malowanie.paint."""
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    n = lambda c, s: P.noise(H, W, c, s)
    ax, ay = ((n(24, s) * 0.7 + n(8, s + 1) * 0.6 + n(4, s + 2) * 0.35).astype(np.float32) * 1.9 for s in (11, 21))
    wob = lambda a: cv2.remap(a, x + ax, y + ay, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
    art, see = P.blur(wob(art), 1.6), P.blur(wob(see), 2.0)
    art = P.kuwahara(art, 6, 5.0)
    u, v = P.flow(P.blur(art.mean(2), 2.0), 7)
    art = P.smear(art, u, v, 7, 1.2)
    lum = P.blur(art.mean(2), 0.9)
    jit = P.smear(n(60, 41) * 0.13 + n(18, 42) * 0.10, u, v, 8, 1.6)
    flat = P.blur(P.masses(lum, jit), 1.2)
    art = art * np.clip((lum * 0.6 + flat * 0.4 + 0.5) / (lum + 0.5), 0.6, 1.5)[..., None]
    return art, see


def frame(job):
    f, out, bg = job
    art, see = frame_art(f)
    if f < N - 1:
        art, see = brush(art, see)
    if f < OPEN:
        see = see * 0
    rgb = np.clip(art + 0.5, 0, 255).astype(np.uint8)
    see = np.clip(see * 255 + 0.5, 0, 255).astype(np.uint8)
    mask = np.dstack([see * 0, see, see * 0])
    np.savez_compressed(out / f"f_{f:02d}.npz", rgb=rgb, mask=mask)
    if bg:
        nw = np.asarray(Image.open(bg).convert("RGB").resize((W, H)), np.float32)
        Image.fromarray(np.clip(rgb + nw * (see[..., None] / 255.0), 0, 255).astype(np.uint8)).save(out / f"pv_{f:02d}.png")
    return f


def pack(src):
    from pack import save
    a, b = (np.zeros((COLS * H, COLS * W, 3), np.uint8) for _ in range(2))
    for i in range(N):
        d = np.load(src / f"f_{i:02d}.npz")
        y, x = i // COLS * H, i % COLS * W
        a[y:y + H, x:x + W] = np.sqrt(d["rgb"] / 255.0) * 255 + 0.5
        b[y:y + H, x:x + W] = d["mask"]
    name = "char_enter_3d_clockmaker"
    save(Image.fromarray(a), name + ".webp", quality=92, method=6)
    save(Image.fromarray(b), name + "_mask.webp", lossless=True, quality=60, method=4, exact=True)
    h = np.zeros((N * 2, 1, 12), "<f4")
    h[..., :9] = np.eye(3).ravel()
    save(Image.fromarray(np.frombuffer(h.tobytes(), np.uint8).reshape(N * 2, -1, 4), "RGBA"), name + "_path.png")


def main():
    out = Path(sys.argv[1])
    opt = dict(a[2:].split("=", 1) for a in sys.argv[2:] if "=" in a)
    if "--pack" in sys.argv:
        return pack(out)
    out.mkdir(parents=True, exist_ok=True)
    fs = [int(v) for v in opt["frames"].split(",")] if "frames" in opt else range(N)
    with ProcessPoolExecutor(3) as ex:
        for f in ex.map(frame, [(f, out, opt.get("bg")) for f in fs]):
            print(f, end=" ", flush=True)
    print()


if __name__ == "__main__":
    main()
