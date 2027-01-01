#!/usr/bin/env python3
"""Stany stworów i bossów (walk / attack / hit / die) z istniejących sprite'ów – opis art/anim_v3/creature_states.json.

Uruchom:  python3 art/anim_v3/src/creature_states.py [--only victim_x ...] [--states walk ...] [--manifest]
                                                     [--preview DIR]
  → assets/anim/victim/<id>_<stan>.png, assets/anim/boss/<id>_<stan>.png (taśmy poziome) + SpriteFrames creature.tres
  --manifest  wpisy `<id>_<stan>` w data/assets.json (wstawiane / podmieniane tekstowo, reszta pliku nietknięta)

Lalka wycinankowa: części ciała (wielokąty) obracane kośćmi w stawach z miękkim zgięciem, warstwa po warstwie;
pod sąsiednią część wchodzi przyciemniona zakładka, więc w stawach nie ma dziur. Nogi: odwrotna kinematyka, stopa w
podporze stoi na posadzce i cofa się dokładnie z tempem marszu. Kadr każdej taśmy: środek dolnej krawędzi = stopy.
"""
from __future__ import annotations

import argparse
import importlib.util
import json
import math
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "art/anim_v3/src"))
import victim_idle as vi  # noqa: E402

DESC = ROOT / "art/anim_v3/creature_states.json"
SS = 2  # nadpróbkowanie
FIG_ZOOM = 1.39  # Damned.FIG_ZOOM
ORDER = ["wingF", "wingN", "tail", "staff", "armF", "legF", "torso", "legN", "cloth", "head", "armN"]
STANCE = 0.6
BLOOD, BLOOD_L, ASH = (84, 8, 20), (124, 18, 28), (52, 38, 50)


# ---------- macierze 2×3 ----------
def mat(a=0.0, at=(0, 0), to=None, s=1.0) -> np.ndarray:
    """Obrót o `a` stopni (zgodnie z zegarem) i skala wokół `at`, przeniesienie `at` → `to`."""
    to = at if to is None else to
    c, n = math.cos(math.radians(a)) * s, math.sin(math.radians(a)) * s
    return np.array([[c, -n, to[0] - c * at[0] + n * at[1]], [n, c, to[1] - n * at[0] - c * at[1]]])


def mul(a, b) -> np.ndarray:
    return (np.vstack([a, [0, 0, 1]]) @ np.vstack([b, [0, 0, 1]]))[:2]


def inv(a) -> np.ndarray:
    return np.linalg.inv(np.vstack([a, [0, 0, 1]]))[:2]


def ap(m, p) -> np.ndarray:
    return m @ np.array([p[0], p[1], 1.0])


def sm(x):
    x = np.clip(x, 0, 1)
    return x * x * (3 - 2 * x)


# ---------- części ----------
class Rig:
    def __init__(self, cid: str, d: dict) -> None:
        self.id, self.d = cid, d
        e = vi.man_entry(cid)
        self.up = int(d.get("up", 1))
        im = Image.open(ROOT / e["file"]).convert("RGBA")
        self.bb = im.getbbox()
        a = np.asarray(im.crop(self.bb)).astype(np.float32)
        self.ds = float(e.get("display_scale", e.get("scale", 1)))
        self.zoom = float(d["zoom"]) if "zoom" in d else self.ds * FIG_ZOOM
        self.zoom /= self.up  # px ekranu na px taśmy
        u = self.up
        if u > 1:
            a = upscale(a, u)
        self.h, self.w = a.shape[:2]
        sc = lambda p: np.array(p, float) * u  # noqa: E731
        self.pelvis, self.chest, self.neck = sc(d["pelvis"]), sc(d["chest"]), sc(d["neck"])
        self.walk = {k: (v * u if k in ("stride", "lift", "bob") else v) for k, v in d["walk"].items()}
        self.order = d.get("order", ORDER)
        self.j = {k: [sc(p) for p in v.get("j", [])] for k, v in d["parts"].items()}
        self.tex = self._timebomb(sc) if d.get("layers") == "timebomb" else self._cut(a, sc)
        self.robe = bool(d.get("robe"))
        self.cx = self.w / 2.0

    def _cut(self, a, sc) -> dict:
        """Każdy piksel należy do pierwszej części, której wielokąt go obejmuje; reszta = tułów."""
        left = a[..., 3] > 8
        own = {}
        for k in ("drop", "staff", "armN", "head", "cloth", "armF", "legN", "legF", "tail", "wingN", "wingF"):
            if k not in self.d["parts"]:
                continue
            ps = self.d["parts"][k]["p"]
            m = np.zeros(left.shape, np.uint8)
            for p in ps if isinstance(ps[0][0], list) else [ps]:
                cv2.fillPoly(m, [np.int32(sc(p))], 1)
            own[k] = (m > 0) & left
            left &= ~own[k]
        own["torso"] = left
        own.pop("drop", None)
        solid = a[..., 3] > 8
        def crumbs(m) -> np.ndarray:
            n, lab, st, _ = cv2.connectedComponentsWithStats(m.astype(np.uint8), connectivity=8)
            bad = [i for i in range(1, n) if st[i, cv2.CC_STAT_AREA] < 60 * self.up ** 2]
            return np.isin(lab, bad)
        for m in own.values():  # okruchy sąsiadów po cięciu nie wędrują z częścią
            m &= ~crumbs(m)
        out = {}
        for k, m in own.items():
            g = float(self.d["parts"].get(k, {}).get("grow", {"torso": 5, "cloth": 3, "armN": 2, "armF": 4, "legN": 6}.get(k, 8))) * self.up ** 0.7
            out[k] = self._underlap(a, m, solid, g, 1 if self.up == 1 else 2 * self.up + 1, 0.8 if self.up == 1 else 0.45)
            out[k][crumbs(out[k][..., 3] > 8)] = 0
        if "stub" in self.d["parts"].get("tail", {}):  # nasada ogona schowana w sprite za ręką
            *pts, rad = self.d["parts"]["tail"]["stub"]
            t = out["tail"]
            m = np.zeros(t.shape[:2], np.uint8)
            cv2.polylines(m, [np.int32([sc(p) for p in pts])], False, 255, int(rad * 2 * self.up), cv2.LINE_AA)
            core = cv2.erode(m, np.ones((3, 3), np.uint8), iterations=self.up)
            on = (m > 0) & (t[..., 3] < 128)
            t[on] = [26, 16, 28, 255]
            t[on & (core > 0)] = [88, 20, 44, 255]
        return out

    @staticmethod
    def _underlap(a, m, solid, g, rim, shade) -> np.ndarray:
        """Część + zakładka `g` px pod sąsiadów: kolor z najbliższego własnego piksela, coraz ciemniejszy."""
        dist, lab = cv2.distanceTransformWithLabels((~m).astype(np.uint8), cv2.DIST_L2, 5,
                                                    labelType=cv2.DIST_LABEL_PIXEL)
        # kolor brzegu bierzemy z głębi części, żeby nie rozciągać czarnego obrysu
        core = cv2.erode(m.astype(np.uint8), np.ones((3, 3), np.uint8), iterations=rim) > 0
        lum = a[..., :3].mean(-1)
        good = core & (lum > 22)
        if good.sum() < 20:
            good = m
        _, lg = cv2.distanceTransformWithLabels((~good).astype(np.uint8), cv2.DIST_L2, 5,
                                                labelType=cv2.DIST_LABEL_PIXEL)
        table = np.zeros((lg.max() + 1, 3), np.float32)
        table[lg[good]] = a[good][:, :3]
        ext = cv2.GaussianBlur(table[lg], (0, 0), 1.5)
        out = np.zeros_like(a)
        out[m] = a[m]
        add = ~m & solid & (dist <= g)
        k = shade * (1 - 0.45 * np.clip(dist / max(g, 1), 0, 1))[..., None]
        out[add, :3] = (ext * k)[add]
        out[add, 3] = 255
        return out

    def _timebomb(self, sc) -> dict:
        """Tykacz: ciało cięte jak u innych, dzwony i zegar domalowane osobnymi warstwami (`layers()` generatora)."""
        spec = importlib.util.spec_from_file_location("tb", ROOT / "art/v3/gen_creature_timebomb.py")
        self.tb = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(self.tb)
        ls = self._tb_layers()
        return {**self._cut(ls["body"], sc), "bells": ls["bells"], "clock": ls["clock"]}

    def _tb_layers(self, *look) -> dict:
        x0, y0, x1, y1 = self.bb
        return {k: v[y0:y1, x0:x1].astype(np.float32) for k, v in self.tb.layers(*look).items()}

    def set_clock(self, deg: float, glow: float, burst=0.0) -> None:
        self.tex["clock"] = self._tb_layers(deg, glow, burst)["clock"]


def upscale(a: np.ndarray, u: int) -> np.ndarray:
    """Sprite pikselowy → gładsza plama malarska w `u`× (kubicznie, krawędź alfy dociśnięta, ziarno pędzla)."""
    al = a[..., 3:] / 255
    pre = np.dstack([a[..., :3] * al, a[..., 3]])
    h, w = a.shape[:2]
    b = cv2.resize(pre, (w * u, h * u), interpolation=cv2.INTER_CUBIC)
    n = cv2.resize(pre, (w * u, h * u), interpolation=cv2.INTER_NEAREST)
    b = b * 0.8 + n * 0.2
    b = b + (b - cv2.GaussianBlur(b, (0, 0), 2.2)) * 0.35
    al = np.clip(b[..., 3:] / 255, 0.02, 1)
    rgb = b[..., :3] / al
    rng = np.random.default_rng(5)
    g = cv2.GaussianBlur(rng.normal(0, 1, (h * u, w * u)).astype(np.float32), (0, 0), 1.3)
    rgb = rgb * (1 + g[..., None] * 0.22)
    alpha = sm((al - 0.3) / 0.4) * 255
    return np.dstack([np.clip(rgb, 0, 255), alpha]).astype(np.float32)


# ---------- poza → kości ----------
def leg_bones(r: Rig, key: str, pel: np.ndarray, foot: tuple, ang: float) -> list:
    hip, knee, ank = r.j[key]
    h = ap(pel, hip)
    tip = 0.17 * r.h * (1 if ang > 0 else 0.45)
    a = np.array([foot[0], foot[1] - (0 if r.robe else tip * abs(math.sin(math.radians(ang))))])
    l1, l2 = np.linalg.norm(knee - hip), np.linalg.norm(ank - knee)
    v = a - h
    d = max(1e-3, float(np.linalg.norm(v)))
    s = max(1.0, d / ((l1 + l2) * 0.997))
    if s > 1.12 and not r.robe:  # noga nie sięga – stopa odrywa się zamiast gumowego rozciągnięcia
        a = h + v / d * (l1 + l2) * 1.115
        v, d, s = a - h, (l1 + l2) * 1.115, 1.12
    l1, l2 = l1 * s, l2 * s
    d = max(d, abs(l1 - l2) + 1e-3)
    ca = np.clip((l1 * l1 + d * d - l2 * l2) / (2 * l1 * d), -1, 1)
    base = math.atan2(v[1], v[0])
    k = h + l1 * np.array([math.cos(base - math.acos(ca)), math.sin(base - math.acos(ca))])  # kolano w przód
    t = lambda p, q, P, Q: mat(math.degrees(math.atan2(*(Q - P)[::-1]) - math.atan2(*(q - p)[::-1])), p, P, s)  # noqa
    out = [t(hip, knee, h, k), t(knee, ank, k, a)]
    if not r.robe:
        out.append(mat(ang, ank, a))
    return out


def chain(par: np.ndarray, js: list, angs: list) -> list:
    out, m = [], par
    for i, a in enumerate(angs):
        m = mul(m, mat(a, js[i]))
        out.append(m)
    return out


def bones(r: Rig, p: dict) -> dict:
    """Poza (słownik, brak = 0) → {część: (macierze, stawy łańcucha)}."""
    g = lambda k, z=0.0: p.get(k, z)  # noqa: E731
    pel = mul(mat(0, (0, 0), (g("x"), g("y"))), mat(g("hipa"), r.pelvis))
    tor = mul(pel, mat(g("lean"), r.pelvis))
    mid = r.pelvis * 0.6 + r.chest * 0.4
    stiff = r.d.get("layers") == "timebomb"  # ładunek na plecach się nie wygina
    B = {"torso": ([tor], []) if stiff else ([pel, tor], [r.pelvis, mid]), "bells": ([tor], []), "clock": ([tor], []),
         "head": ([mul(tor, mat(g("head"), r.neck))], [])}
    for k in ("armN", "armF"):
        if k not in r.j:
            continue
        js = r.j[k]
        n = len(js) - 1
        an = (list(g(k, [0, 0, 0])) + [0, 0, 0])[:n]
        B[k] = (chain(tor, js, an), js)
    for k in ("wingN", "wingF"):
        if k in r.j:
            js, sg = r.j[k], 1 if k == "wingN" else -1
            a = g("wing", [0, 0])
            fold = g("fold", 1.0)
            base = mul(tor, np.array([[fold, 0, js[0][0] * (1 - fold)], [0, 1, 0]]))
            B[k] = (chain(base, js, [a[0] * sg, a[1] * sg]), js)
    for k, par in (("cloth", pel), ("tail", pel)):
        if k in r.j:
            B[k] = (chain(par, r.j[k], list(g(k, [0, 0]))), r.j[k])
    if "staff" in r.j:
        at = r.j["staff"][0]
        B["staff"] = ([mat(g("staff"), at, ap(B["armF"][0][-1], at))], [])
    for k in ("legN", "legF"):
        ank = r.j[k][2]
        f = g("foot" + k[-1], [0, 0, 0])
        B[k] = (leg_bones(r, k, pel, (ank[0] + f[0], ank[1] + f[1]), f[2]), r.j[k])
    if "G" in p:
        B = {k: ([mul(p["G"], m) for m in v[0]], v[1]) for k, v in B.items()}
        if "staff" in B:  # wypuszczona laska leży na posadzce przed ciałem
            at = r.j["staff"][0]
            B["staff"] = ([mat(p.get("staff", 0), at, (r.cx + 0.1 * r.h, r.h - 0.02 * r.h))], [])
    return B


def warp(tex: np.ndarray, ms: list, js: list, W: int, H: int, org: tuple, soft: float) -> np.ndarray:
    """Warstwa do kadru W×H (×SS); punkt `org` lalki = środek dolnej krawędzi. Wynik: premultiplied float 0…1."""
    full = np.zeros((H * SS, W * SS, 4), np.float32)
    ys, xs = np.nonzero(tex[..., 3] > 8)  # liczymy tylko prostokąt, w który część może trafić
    box = np.array([(x, y, 1.0) for x in (xs.min(), xs.max()) for y in (ys.min(), ys.max())])
    pts = np.concatenate([box @ m.T for m in ms])
    lo = ((pts.min(0) + [W / 2 - org[0], H - org[1]]) * SS - 6).astype(int)
    hi = ((pts.max(0) + [W / 2 - org[0], H - org[1]]) * SS + 6).astype(int)
    (x0, y0), (x1, y1) = np.clip(lo, 0, [W * SS, H * SS]), np.clip(hi, 0, [W * SS, H * SS])
    if x1 <= x0 or y1 <= y0:
        return full
    yy, xx = np.mgrid[y0:y1, x0:x1].astype(np.float32)
    ms = [m.astype(np.float32) for m in ms]
    js = [j.astype(np.float32) for j in js]
    px, py = (xx + 0.5) / SS - W / 2 + org[0], (yy + 0.5) / SS - H + org[1]
    iv = [inv(m).astype(np.float32) for m in ms]
    cand = [(m[0, 0] * px + m[0, 1] * py + m[0, 2], m[1, 0] * px + m[1, 1] * py + m[1, 2]) for m in iv]
    if len(ms) == 1:
        sx, sy = cand[0]
        ok = None
    else:
        def wts(x, y) -> list:
            out, rest = [], 1.0
            for i in range(1, len(ms)):
                a = js[i] - js[i - 1]
                b = js[i + 1] - js[i] if i + 1 < len(js) else a
                u = a / np.linalg.norm(a) + b / max(1e-3, np.linalg.norm(b))
                u = u / max(1e-3, np.linalg.norm(u))
                t = sm(((x - js[i][0]) * u[0] + (y - js[i][1]) * u[1]) / soft + 0.5)
                out.append(rest * (1 - t))
                rest = rest * t
            return out + [rest]
        best = np.full(px.shape, 1e9, np.float32)
        sx, sy = cand[0]
        for c0 in cand:
            x, y = c0
            for _ in range(7):
                w = wts(x, y)
                nx = sum(wi * c[0] for wi, c in zip(w, cand))
                ny = sum(wi * c[1] for wi, c in zip(w, cand))
                e = np.hypot(nx - x, ny - y)
                x, y = nx, ny
            inside = (x > -1) & (y > -1) & (x < tex.shape[1]) & (y < tex.shape[0])
            al = cv2.remap(tex[..., 3], (x - 0.5).astype(np.float32), (y - 0.5).astype(np.float32), cv2.INTER_LINEAR)
            e = e + np.where(inside & (al > 60), 0, 50)
            sel = e < best
            sx, sy, best = np.where(sel, x, sx), np.where(sel, y, sy), np.where(sel, e, best)
        ok = (best < 1.5)
    pre = tex.copy()
    pre[..., :3] *= pre[..., 3:] / 255
    out = cv2.remap(pre / 255, (sx - 0.5).astype(np.float32), (sy - 0.5).astype(np.float32), cv2.INTER_LINEAR,
                    borderMode=cv2.BORDER_CONSTANT, borderValue=0)
    if ok is not None:
        out *= ok[..., None]
    full[y0:y1, x0:x1] = out
    return full


def over(dst, src) -> None:
    dst[:] = src + dst * (1 - src[..., 3:])


def render(r: Rig, p: dict, W: int, H: int) -> np.ndarray:
    B = bones(r, p)
    org = (r.cx, float(r.h))
    hid = p.get("hide", ())
    if p.get("clamp"):  # leżące ciało dosuwamy do posadzki
        low = -1e9
        for k in r.order:
            if k in r.tex and k in ("torso", "head", "legN", "legF", "cloth"):
                ys, xs = np.nonzero(r.tex[k][::4, ::4, 3] > 128)
                for i, m in enumerate(B[k][0]):
                    js = B[k][1]
                    pts = np.stack([xs * 4.0, ys * 4.0], 1)
                    if len(js) > i + 1 and len(B[k][0]) > 1:
                        pts = pts[np.linalg.norm(pts - (js[i] + js[i + 1]) / 2, axis=1)
                                  < np.linalg.norm(js[i + 1] - js[i]) * 0.7]
                    if len(pts):
                        low = max(low, float(np.percentile(pts @ m[1, :2] + m[1, 2], 97)))
        lift = mat(0, (0, 0), (0, r.h - low))
        B = {k: ([mul(lift, m) for m in v[0]] if k != "staff" or "G" not in p else v[0], v[1]) for k, v in B.items()}
    f = np.zeros((H * SS, W * SS, 4), np.float32)
    for k in r.order:
        if k in r.tex and k in B and k not in hid:
            ms, js = B[k]
            over(f, warp(r.tex[k], ms, js, W, H, org, (0.16 if k == "torso" else 0.3 if k.startswith("wing") else 0.07) * r.h))
    f = cv2.resize(f, (W, H), interpolation=cv2.INTER_AREA)
    f[..., 3] = sm((f[..., 3] - 0.12) / 0.76) * (f[..., 3] > 0.05)  # twardszy brzeg, jak w sprite'ach autora
    f[..., :3] = np.minimum(f[..., :3], f[..., 3:])
    return f


# ---------- pozy ----------
def gait(r: Rig, ph: float) -> dict:
    """Chód: faza 0…1; stopa w podporze cofa się równo, w przelocie idzie łukiem w przód."""
    w = r.walk
    S, keep = w["stride"], w["keep"]
    p = {}
    for k, off in (("legN", 0.0), ("legF", 0.5)):
        u = (ph + off) % 1.0
        cx = r.pelvis[0] + (r.j[k][2][0] - r.pelvis[0]) * keep
        ang = 0.0
        if u < STANCE:
            x, y = S / 2 - S * u / STANCE, 0.0
            ang = 14 * sm((u / STANCE - 0.72) / 0.28)
        else:
            t = (u - STANCE) / (1 - STANCE)
            x, y = -S / 2 + S * (t - math.sin(2 * math.pi * t) / (2 * math.pi) * 0.6), -w["lift"] * math.sin(math.pi * t)
            ang = 14 + 14 * math.sin(math.pi * min(1, t * 2)) if t < 0.5 else 14 - 26 * (t - 0.5) * 2
        p["foot" + k[-1]] = [cx + x - r.j[k][2][0], y, 0 if r.robe else ang]
    c, s = math.cos(2 * math.pi * ph), math.sin(2 * math.pi * ph)
    c2 = math.cos(4 * math.pi * (ph - 0.06))
    p["y"] = w["bob"] * (0.55 + 0.75 * c2)  # najniżej tuż po postawieniu stopy
    sway = w.get("sway", 1.2)
    p["x"] = -s * sway * 0.5 * r.up
    p["lean"] = w["lean"] + sway * 0.6 * c2
    p["head"] = -w["lean"] * 0.6 - sway * math.cos(4 * math.pi * (ph - 0.14))
    A = w["arm"]
    lag = math.cos(2 * math.pi * (ph - 0.08))
    lag2 = math.cos(2 * math.pi * (ph - 0.16))
    p["armN"] = [A * c, A * 0.45 * (lag - 1) * 0.7, A * 0.3 * lag2]
    p["armF"] = [-A * c, -A * 0.45 * (lag + 1) * 0.7, -A * 0.3 * lag2]
    if "staff" in r.j:
        p["armF"] = [-A * 0.45 * c, A * 0.35 * c]
        p["staff"] = 3 * lag
    p["cloth"] = [6 * lag + w["lean"], 9 * lag2 + 3]
    p["tail"] = [7 * lag, 11 * lag2]
    f = w.get("wing", 0)
    p["wing"] = [f * (c2 * 0.8 + 0.2), f * 1.4 * math.cos(4 * math.pi * (ph - 0.16))]
    p["fold"] = 1 - 0.03 * (f > 0) * (1 + math.cos(4 * math.pi * (ph - 0.1)))
    return p


def mix(a: dict, b: dict, t: float) -> dict:
    """Mieszanie póz (liczby i listy)."""
    out = {}
    for k in set(a) | set(b):
        va, vb = a.get(k), b.get(k)
        if k in ("fold",):
            va, vb = 1.0 if va is None else va, 1.0 if vb is None else vb
        if va is None:
            va = [0] * len(vb) if isinstance(vb, list) else 0
        if vb is None:
            vb = [0] * len(va) if isinstance(va, list) else 0
        if isinstance(va, list):
            n = max(len(va), len(vb))
            va, vb = va + [0] * (n - len(va)), vb + [0] * (n - len(vb))
            out[k] = [x + (y - x) * t for x, y in zip(va, vb)]
        else:
            out[k] = va + (vb - va) * t
    return out


def stand(r: Rig) -> dict:
    """Postawa bazowa bitewna: stopy jak w sprite, lekko ugięte."""
    return {"y": 0.012 * r.h, "lean": 2}


def attack_poses(r: Rig) -> list[dict]:
    """6 kl.: 0–1 zamach w tył, 2 wyrzut, 3 CIOS, 4 dociągnięcie, 5 powrót."""
    h, st = r.h, stand(r)
    step = (0.05 if r.robe else 0.11) * h
    k = 0.75 if r.robe else 1.0
    wind = {"x": -0.05 * h, "y": 0.035 * h, "lean": -10 * k, "head": 6, "armN": [38 * k, -62 * k, -16],
            "armF": [20, -24, 0], "cloth": [-6, -8], "tail": [10, 14], "wing": [9, 12], "fold": 0.96,
            "footF": [0, 0, 0], "staff": -8}
    if "staff" in r.j:
        wind["armF"] = [14, -20]
    peak = {**wind, "x": -0.065 * h, "y": 0.045 * h, "lean": -14 * k, "armN": [58 * k, -92 * k, -22],
            "wing": [14, 18], "footF": [step * 0.4, -0.05 * h * k, -8 * k]}
    strike = {"x": 0.09 * h, "y": 0.055 * h, "lean": 20 * k, "head": -10, "armN": [-78 * k, -26 * k, 10],
              "armF": [-12, 10, 0], "cloth": [10, 16], "tail": [-10, -16], "wing": [-12, -16], "fold": 1.02,
              "footF": [step, 0, 0], "staff": 7}
    fast = mix(peak, strike, 0.55)
    fast["armN"] = [-22 * k, -58 * k, -10]
    ease = mix(strike, st, 0.35)
    ease["armN"] = [-50 * k, 14 * k, 18]
    ease["footF"] = [step, 0, 0]
    back = mix(strike, st, 0.8)
    back["armN"] = [-14 * k, 4, 8]
    return [mix(st, wind, 0.85), peak, fast, strike, ease, back]


def hit_poses(r: Rig) -> list[dict]:
    st = stand(r)
    h = r.h
    a = {"x": -0.055 * h, "y": 0.04 * h, "lean": -13, "head": -15, "armN": [-26, -22, 16], "armF": [-24, -20, 14],
         "cloth": [-12, -18], "tail": [-12, -14], "wing": [-10, -14], "fold": 0.94, "staff": -9, "footN": [0, 0, 0]}
    b = {"x": -0.035 * h, "y": 0.06 * h, "lean": 5, "head": 13, "armN": [6, -20, -6], "armF": [6, -16, -6],
         "cloth": [8, 12], "tail": [8, 12], "wing": [6, 10], "staff": 4}
    return [a, b, mix(b, st, 0.65)]


def die_poses(r: Rig) -> list[dict]:
    """8 kl.: 0 cios, 1–2 nogi puszczają, 3–4 upadek (4 = uderzenie o posadzkę), 5–7 ciało się rozpada."""
    h, kind = r.h, r.d.get("fall", "back")
    leg = float(np.linalg.norm(r.j["legN"][1] - r.j["legN"][0]) + np.linalg.norm(r.j["legN"][2] - r.j["legN"][1]))
    a = hit_poses(r)[0]
    a = {**a, "lean": -17, "x": -0.07 * h}
    feet = (r.pelvis[0], r.h)
    limp = {"armN": [18, -30, -14], "armF": [10, -26, -12], "tail": [10, 14], "wing": [-16, -26], "fold": 0.9}
    if kind == "back":
        b = {**limp, "x": -0.12 * h, "y": 0.42 * leg, "lean": -24, "head": -14, "armN": [-55, -30, 10],
             "armF": [-60, -30, 10], "cloth": [-14, -14]}
        out = [a, {**mix(a, b, 0.6)}, b]
        for ang, d in ((-46, 0.5), (-82, 0.3)):
            q = {**b, "y": d * leg * 0.7, "lean": -10 if ang > -60 else -5, "head": -20 if ang > -60 else -6,
                 "armN": [-50, -20, 8] if ang > -60 else [-6, 6, 0], "armF": [-110, -20, 8] if ang > -60 else [-178, -12, 0],
                 "clamp": True, "fold": 0.8 if ang > -60 else 0.45, "G": mat(ang, feet, (feet[0] - 0.02 * h + 0.3 * h * abs(ang) / 80, feet[1]))}
            out.append(q)
        out += [dict(out[-1]) for _ in range(3)]
    else:  # nogi się składają, potem twarzą w posadzkę
        kn = {"kneel": 0.5, "crumple": 0.6, "sink": 0.26}[kind] * (0.8 if r.robe and kind == "kneel" else 1)
        b = {**limp, "x": 0.02 * h, "y": kn * leg, "lean": 10, "head": 20, "cloth": [4, 8], "staff": 10}
        c = {**limp, "x": 0.05 * h, "y": (kn + 0.08) * leg, "lean": 34, "head": 26, "cloth": [10, 14], "staff": 40,
             "armN": [-10, -26, -10], "armF": [-40, -20, 0], "fold": 0.8, "wing": [-6, -12], "clamp": True}
        d = {"y": 0.22 * leg, "lean": 6, "head": -6, "armN": [4, -6, 0], "armF": [-170, -12, 0], "cloth": [2, 4],
             "tail": [-6, -10], "fold": 0.42, "wing": [4, 8], "staff": 84, "clamp": True,
             "G": mat(82, feet, (feet[0] - 0.4 * h, feet[1]))}
        out = [a, mix(a, b, 0.6), b, c, d, dict(d), dict(d), dict(d)]
    return out


# ---------- farba na wierzchu: krew, popiół ----------
def splat(f: np.ndarray, x: float, y: float, rx: float, ry: float, ang: float, col, k=1.0) -> None:
    h, w = f.shape[:2]
    m = np.zeros((h * 4, w * 4), np.uint8)
    cv2.ellipse(m, (int(x * 4), int(y * 4)), (max(1, int(rx * 4)), max(1, int(ry * 4))), ang, 0, 360, 255, -1)
    m = cv2.resize(m, (w, h), interpolation=cv2.INTER_AREA).astype(np.float32)[..., None] / 255 * k
    f[:] = np.dstack([np.float32(np.broadcast_to(np.array(col) / 255, (h, w, 3))), np.ones((h, w))]) * m + f * (1 - m)


def spray(f: np.ndarray, rng, x, y, size, t, way=-1.0, n=32) -> None:
    """Rozbryzg krwi: cienkie smugi od rany w stronę `way`, z czasem opadają."""
    for _ in range(n):
        a = rng.normal(0, 0.8) + (math.pi if way < 0 else 0)
        sp = rng.uniform(0.35, 1.0) * size
        px = x + math.cos(a) * sp * (0.35 + t)
        py = y + (math.sin(a) - 0.25) * sp * (0.35 + t) + size * 0.9 * t * t
        r = min(size, 75) * (0.008 + 0.034 * rng.random() ** 2) * (1 - 0.35 * t)
        splat(f, px, py, r * rng.uniform(1.5, 6) * (1 - 0.5 * t), r, math.degrees(math.atan2(math.sin(a) + 1.5 * t,
              math.cos(a))), BLOOD if rng.random() < 0.6 else BLOOD_L, 0.95)


def pool(W: int, H: int, x, rx, k, rng) -> np.ndarray:
    f = np.zeros((H, W, 4), np.float32)
    ry = rx * 0.13
    for i in range(7):
        dx = rng.uniform(-0.6, 0.6)
        s = rng.uniform(0.4, 0.75)
        splat(f, x + dx * rx, H - ry * 1.15 + rng.uniform(-0.3, 0.3) * ry, rx * s, ry * s, 0, BLOOD, 0.92 * k)
    splat(f, x - rx * 0.2, H - ry * 1.5, rx * 0.35, ry * 0.22, 0, BLOOD_L, 0.6 * k)
    return f


def decay(r: Rig, f: np.ndarray, t: float, rng) -> np.ndarray:
    """Rozpad: ciało czernieje, dziury z żarzącym brzegiem zjadają je od góry, popiół unosi się pasmami."""
    H, W = f.shape[:2]
    rg = np.random.default_rng(r.d["seed"] * 7)
    q = max(W, H) / 256
    n = lambda c: cv2.resize(rg.normal(0, 1, (max(2, int(H / c / q)), max(2, int(W / c / q)))).astype(np.float32),  # noqa
                             (W, H), interpolation=cv2.INTER_CUBIC)
    no = n(17) * 0.6 + n(7) * 0.45 + n(3) * 0.2
    ys = np.nonzero(f[..., 3].max(1) > 0.3)[0]
    top = ys[0] if len(ys) else 0
    yy = np.mgrid[0:H, 0:W][0]
    hgt = np.clip((H - yy) / max(1.0, H - top), 0, 1)
    v = no * 0.32 + 1.0 - 0.45 * hgt  # niżej = trwa dłużej
    cut = 0.1 + 1.35 * t
    keep = sm((v - cut) / 0.07)
    rim = np.clip(1 - np.abs(v - cut - 0.07) / 0.09, 0, 1) * (f[..., 3] > 0.3)
    g = f.copy()
    g[..., :3] *= 1 - 0.6 * t
    a = f[..., 3:]
    g[..., :3] += (np.array(BLOOD_L) / 255 * rim[..., None] * a) * 0.75 * (1 - 0.4 * t)
    g *= keep[..., None]
    lost = np.argwhere((f[..., 3] > 0.5) & (keep < 0.4))
    if len(lost):
        for _ in range(int(34 * (1 - 0.35 * t))):
            y, x = lost[rng.integers(len(lost))]
            up = rng.uniform(0.02, 0.32) * H * (0.4 + t)
            rr = rng.uniform(0.6, 2.2) * min(q, 1.1) * (1.25 - 0.6 * t)
            splat(g, x + rng.normal(0, 3) * q - up * 0.12, y - up, rr * rng.uniform(1, 2.2), rr, rng.uniform(0, 180),
                  ASH if rng.random() < 0.75 else BLOOD_L, 0.85 - 0.45 * t)
    return g


def under(f, bg) -> np.ndarray:
    return f + bg * (1 - f[..., 3:])


# ---------- stany ----------
def frames_of(r: Rig, state: str) -> tuple[list[np.ndarray], dict]:
    rng = np.random.default_rng(r.d["seed"])
    big = 1.35 if any(k in r.j for k in ("wingN",)) else 1.0
    W0 = int(max(r.w, r.h * 0.75))
    half = lambda k: int(math.ceil(W0 * k / 8)) * 8  # noqa: E731
    if state in ("walk", "idle"):
        W, H = half(1.7 if big == 1 else 1.35), int(r.h * 1.08)
        N = int(r.walk.get("frames", 8))
        if state == "idle":
            N = 8
            fr = []
            for k in range(N):
                s, l = math.sin(2 * math.pi * k / N), math.sin(2 * math.pi * (k / N - 0.12))
                b = (1 - math.cos(2 * math.pi * k / N)) / 2
                fr.append(render(r, {"y": 0.022 * r.h * b, "lean": 1.5 * b, "head": 2.5 * l, "armN": [2 * l, -4 * b],
                                     "armF": [-2 * l, -4 * b], "cloth": [2 * s, 4 * l], "tail": [4 * s, 7 * l],
                                     "wing": [3 * s, 5 * l]}, W, H))
            return fr, {"fps": 6, "dur": [1] * N, "loop": True}
        fr = []
        for k in range(N):
            if r.id == "victim_timebomb":  # wskazówka drga, żar w wyrwie pulsuje
                r.set_clock(-62 + 8 * (k % 2), (1.0, 0.75, 0.5, 0.3)[k % 4])
            fr.append(render(r, gait(r, k / N), W, H))
        dist = r.walk["stride"] / STANCE
        fps = N * r.d["speed"] / (dist * r.zoom)
        return fr, {"fps": round(fps, 1), "dur": [1] * N, "loop": True, "loop_px": round(dist, 1), "px_s": r.d["speed"]}
    if state == "attack":
        W, H = half(1.45 if r.id == "boss_main" else 1.75), int(r.h * 1.15)
        fr = timebomb_attack(r) if r.id == "victim_timebomb" else [render(r, p, W, H) for p in attack_poses(r)]
        return fr, {"fps": 10, "dur": [2, 2, 1, 1, 2, 1], "loop": True, "hit": 3}
    cx, cy = r.chest[0] - r.cx, r.chest[1] - r.h
    if state == "hit":
        W, H = half(1.6 if big == 1 else 1.35), int(r.h * 1.08)
        fr = []
        for k, p in enumerate(hit_poses(r)):
            f = render(r, p, W, H)
            spray(f, np.random.default_rng(r.d["seed"] + 40), W / 2 + cx - 0.04 * r.h, H + cy, 0.4 * r.h, 0.22 + k * 0.33, n=26 - 7 * k)
            fr.append(f)
        return fr, {"fps": 12, "dur": [1, 1, 1], "loop": False, "hit": 0}
    W, H = half({"back": 2.7}.get(r.d.get("fall"), 2.0) if big == 1 else {"back": 2.3}.get(r.d.get("fall"), 1.7)), int(r.h * 1.1)
    fr = []
    last = None
    for k, p in enumerate(die_poses(r)):
        f = render(r, p, W, H) if k < 5 else last.copy()
        if k == 4:
            last = f.copy()
            xs = np.nonzero(f[-int(0.25 * r.h):, :, 3].max(0) > 0.4)[0]
            mx, sp = (float(np.average([xs[0], xs[-1]])), (xs[-1] - xs[0]) * 0.42) if len(xs) else (W / 2, r.w * 0.4)
        if k >= 5:
            f = decay(r, f, {5: 0.18, 6: 0.52, 7: 0.86}[k], rng)
        if k < 4:
            spray(f, np.random.default_rng(r.d["seed"] + 90), W / 2 + cx - 0.05 * r.h, H + cy + 0.05 * r.h * k, 0.5 * r.h,
                  0.22 + k * 0.28, n=32 - 6 * k)
        if k >= 3:
            q = {3: 0.45, 4: 0.8, 5: 1.0, 6: 1.0, 7: 1.0}[k]
            if k == 3:
                pl = pool(W, H, W / 2, r.w * 0.22, 0.8, np.random.default_rng(3))
            else:
                pl = pool(W, H, mx, min(sp, W * 0.42) * q, 0.95 if k < 7 else 0.6, np.random.default_rng(3))
            f = under(f, pl)
        fr.append(f)
    return fr, {"fps": 10, "dur": [1, 1, 1, 1, 1, 2, 2, 2], "loop": False, "hit": 4}


def to_img(f: np.ndarray) -> Image.Image:
    a = np.clip(f[..., 3:], 0, 1)
    rgb = np.clip(f[..., :3] / np.maximum(a, 1e-3), 0, 1)
    return Image.fromarray((np.dstack([rgb * (a > 0.01), a]) * 255 + 0.5).astype(np.uint8), "RGBA")


# ---------- Tykacz: zegar na klatkach ----------
def shard(f: np.ndarray, x, y, r, a, col, thin=0.7, k=1.0) -> None:
    """Odłamek z tuszowym cieniem."""
    p = np.array([(math.cos(a + b) * r * q, math.sin(a + b) * r * q)
                  for b, q in ((0, 1.2), (math.pi / 2, thin), (math.pi, 1.0), (math.pi * 1.5, thin))])
    h, w = f.shape[:2]
    for d, c in ((0.9, (8, 6, 9)), (0.0, col)):
        m = np.zeros((h * 4, w * 4), np.uint8)
        cv2.fillPoly(m, [np.int32((p + [x + d, y + d]) * 4)], 255)
        m = cv2.resize(m, (w, h), interpolation=cv2.INTER_AREA).astype(np.float32)[..., None] / 255 * k
        f[:] = np.dstack([np.float32(np.broadcast_to(np.array(c) / 255, (h, w, 3))), np.ones((h, w))]) * m + f * (1 - m)


def dial_at(r: Rig, pose: dict, W: int, H: int) -> np.ndarray:
    d = np.array(r.tb.DIAL) - r.bb[:2]
    return ap(bones(r, pose)["clock"][0][-1], d) + [W / 2 - r.cx, H - r.h]


def timebomb_attack(r: Rig) -> list[np.ndarray]:
    """Cios jak u innych; od uderzenia ziarna czasu lecą ze szponów do tarczy, a wskazówka przeskakuje."""
    W, H = int(math.ceil(max(r.w, r.h * 0.75) * 1.75 / 8)) * 8, int(r.h * 1.15)
    rng = np.random.default_rng(12)
    seeds = [(rng.uniform(0, 0.55), rng.uniform(-1, 1), rng.uniform(1.0, 2.6), rng.random()) for _ in range(54)]
    look = [(-62, 0.35), (-84, 0.5), (-62, 0.7), (-20, 1.0), (28, 1.0), (-40, 0.6)]
    fr = []
    for k, p in enumerate(attack_poses(r)):
        r.set_clock(*look[k])
        f = render(r, p, W, H)
        if k >= 3:
            c = dial_at(r, p, W, H)
            ms, js = bones(r, p)["armN"]
            a = ap(ms[-1], js[-1]) + [W / 2 - r.cx, H - r.h]
            for lag, off, size, hue in seeds:
                t = (k - 2) * 0.42 - lag
                if not 0 < t < 1:
                    continue
                q = a + (c - a) * t + np.array([0, -34 * math.sin(math.pi * t)]) + off * np.array([5, 9]) * (1 - t * 0.7)
                shard(f, q[0], q[1], size, t * 5 + off * 3, (226, 74, 40) if hue < 0.35 else (232, 196, 160), 0.6)
        fr.append(f)
    return fr


def timebomb_die(r: Rig) -> tuple[list[np.ndarray], dict]:
    """9 kl.: 0–2 tarcza pęka od żaru, nogi puszczają, 3 = pęknięcie (hit_frame), 4 upadek, 5–8 popiół, godziny ulatują."""
    W, H = int(math.ceil(r.w * 2.0 / 8)) * 8, int(r.h * 1.3)
    po = die_poses(r)
    poses = po[:4] + [{**po[4], "armN": [-34, -14, 0]}] * 5
    rng = np.random.default_rng(11)
    bits = [(rng.uniform(0, math.tau), rng.uniform(0.35, 1.1), rng.uniform(2.4, 6.5), int(rng.integers(0, 4))) for _ in range(40)]
    c = dial_at(r, poses[3], W, H)
    fr, last = [], None
    for k, p in enumerate(poses):
        if k < 5:
            r.set_clock(-62 + 40 * k, 1.0, (0.35, 0.7, 1.0, 2.0, 2.0)[k])
            f = render(r, p, W, H)
            last = f
        if k in (0, 1, 2, 3):
            q = dial_at(r, p, W, H)
            spray(f, np.random.default_rng(90 + k), q[0], q[1], (0.25, 0.3, 0.4, 0.62)[k] * r.h, 0.25 + k * 0.1,
                  way=1.0 if k == 3 else -1.0, n=(10, 14, 20, 46)[k])
        if k == 4:
            xs = np.nonzero(f[-int(0.25 * r.h):, :, 3].max(0) > 0.4)[0]
            mx, sp = float(np.average([xs[0], xs[-1]])), (xs[-1] - xs[0]) * 0.42
        if k >= 5:
            f = decay(r, last, (0.14, 0.40, 0.66, 0.90)[k - 5], np.random.default_rng(50 + k))
        if k >= 3:
            pl = pool(W, H, W / 2 if k == 3 else mx, min(r.w * 0.22 if k == 3 else sp, W * 0.42)
                      * (0.6, 0.8, 0.95, 1, 1, 1)[k - 3], 0.95 if k < 8 else 0.6, np.random.default_rng(3))
            f = under(f, pl)
            t = (k - 3) / 5
            fade = 1.0 if k < 6 else (0.85, 0.6, 0.35)[k - 6]
            for ang, sp_, rr, kind in bits:  # odłamki tarczy i obręczy spadają na posadzkę
                d = 16 + sp_ * (40 + 70 * min(1, t * 1.6))
                x, y = c[0] + math.cos(ang) * d, c[1] + math.sin(ang) * d * 0.7 + 190 * t * t
                shard(f, x, min(y, H - 5 - sp_ * 5), rr * (1 - 0.3 * t), ang + min(t, 0.6) * 9,
                      [(164, 138, 128), (92, 84, 90), (124, 18, 28), (94, 66, 68)][kind], 0.55, fade)
            for i in range(12):  # godziny: czarno-żarowe kreski ulatują w górę
                a = i * math.tau / 12 - math.pi / 2
                d = 24 + (24 + i * 7 % 5 * 6) * t
                shard(f, c[0] + math.cos(a) * d + 5 * math.sin(i * 2 + t * 5), c[1] + math.sin(a) * d * 0.8 - (50 + i * 5 % 7 * 9) * t,
                      6.5 - 2 * t, a, (226, 74, 40) if i % 3 == 0 else (232, 196, 160), 0.34, fade)
        fr.append(f)
    return fr, {"fps": 12, "dur": [1, 1, 1, 1, 2, 2, 2, 2, 2], "loop": False, "hit": 3}


# ---------- zapis ----------
def write_tres(path: Path, items: list[tuple[str, str, dict]]) -> None:
    ext, sub, anims, sid = [], [], [], 0
    for i, (name, png, m) in enumerate(items, 1):
        ext.append(f'[ext_resource type="Texture2D" path="res://{png}" id="{i}"]')
        fr = []
        w, h = m["size"]
        for k in range(m["n"]):
            sid += 1
            sub.append(f'[sub_resource type="AtlasTexture" id="AtlasTexture_{sid}"]\natlas = ExtResource("{i}")\n'
                       f"region = Rect2({k * w}, 0, {w}, {h})\nfilter_clip = true\n")
            fr.append('{\n"duration": %.1f,\n"texture": SubResource("AtlasTexture_%d")\n}' % (m["dur"][k], sid))
        anims.append('{\n"frames": [%s],\n"loop": %s,\n"name": &"%s",\n"speed": %.1f\n}'
                     % (", ".join(fr), str(m["loop"]).lower(), name, m["fps"]))
    path.write_text(f"[gd_resource type=\"SpriteFrames\" load_steps={len(ext) + sid + 1} format=3]\n\n" + "\n".join(ext)
                    + "\n\n" + "\n".join(sub) + "\n[resource]\nanimations = [" + ", ".join(anims) + "]\n", encoding="utf-8")


NOTE = {
    "walk": "chód, pętla; zwrot w prawo (jak sprite), stopa w podporze cofa się równo z marszem",
    "attack": "cios w marszu, pętla ok. 0,9 s; hit_frame = uderzenie",
    "hit": "trafienie, jednorazowo: odrzut i krew",
    "die": "śmierć, jednorazowo: upadek (hit_frame = uderzenie o posadzkę), rozpad w popiół; po ostatniej klatce figura znika",
    "idle": "stanie (trzymany / zatrzymany), pętla",
}


def entry(r_id: str, state: str, png: str, tres: str, m: dict, ds: float) -> dict:
    e = {"id": f"{r_id}_{state}", "file": png, "category": "Animacje", "size": m["size"], "scale": 1,
         "display_scale": ds, "filter": "linear", "frames": m["n"], "fps": m["fps"], "loop": m["loop"],
         "durations": m["dur"], "hit_frame": m.get("hit"), "gore": "blood" if state in ("hit", "die") else "none",
         "spriteframes": tres, "animations": [f"{r_id.removeprefix('victim_')}_{state}"],
         "anchor": [m["size"][0] // 2, m["size"][1]], "figure_h": m["fig_h"]}
    if "loop_px" in m:
        e["loop_px"], e["walk_px_s"] = m["loop_px"], m["px_s"]
    e.update({"status": "placeholder", "source": "generator art/anim_v3/src/creature_states.py z grafiki "
              f"{r_id} (opis art/anim_v3/creature_states.json)",
              "note": f"{NOTE[state]}. Kadr większy od sprite'a: `anchor` = stopy (środek dolnej krawędzi), `figure_h` = wysokość "
                      "obrysu sprite'a w px taśmy – skala na ekranie = wysokość figury / figure_h"
                      + ("; `loop_px` = droga na pętlę w px taśmy, `walk_px_s` = marsz (px ekranu/s), do którego policzono fps" if "loop_px" in m else "")})
    return e


def update_manifest(entries: list[dict]) -> None:
    """Jak victim_idle.update_manifest, ale nowe wpisy idą kolejno za sprite'em bazowym."""
    lines = vi.MANIFEST.read_text(encoding="utf-8").split("\n")
    for ent in entries:
        ids = vi._blocks(lines)
        if ent["id"] in ids:
            s, e = ids[ent["id"]]
            lines[s:e + 1] = (vi._entry_text(ent) + ("," if lines[e].endswith(",") else "")).split("\n")
            continue
        s, e = ids[ent["id"].rsplit("_", 1)[0]]
        if lines[e] == "    },":
            lines[e + 1:e + 1] = (vi._entry_text(ent) + ",").split("\n")
        else:
            lines[e] = "    },"
            lines[e + 1:e + 1] = vi._entry_text(ent).split("\n")
    txt = "\n".join(lines)
    json.loads(txt)
    vi.MANIFEST.write_text(txt, encoding="utf-8")


def rebuild_tres() -> None:
    """Oba creature.tres z wpisów manifestu – po przebiegu tylko części postaci (`--only` + `--manifest`)."""
    man = {e["id"]: e for e in json.loads(vi.MANIFEST.read_text(encoding="utf-8"))["assets"]}
    groups = {}
    for cid in json.loads(DESC.read_text(encoding="utf-8"))["chars"]:
        for st in ("walk", "attack", "hit", "die", "idle"):
            e = man.get(f"{cid}_{st}")
            if e and Path(e["spriteframes"]).name == "creature.tres":
                m = {"n": e["frames"], "size": e["size"], "dur": e["durations"], "loop": e["loop"], "fps": e["fps"]}
                groups.setdefault(e["spriteframes"], []).append((e["animations"][0], e["file"], m))
    for tres, items in groups.items():
        write_tres(ROOT / tres, items)


def collect(src: Path) -> None:
    """Taśmy z równoległych przebiegów `--dry DIR/<id> --only <id>` → assets, .tres i manifest."""
    ents = []
    for cid in json.loads(DESC.read_text(encoding="utf-8"))["chars"]:
        ents += json.loads((src / cid / "meta.json").read_text(encoding="utf-8"))
    groups = {}
    for e in ents:
        (ROOT / e["file"]).parent.mkdir(parents=True, exist_ok=True)
        (ROOT / e["file"]).write_bytes((src / Path(e["file"]).name).read_bytes())
        m = {"n": e["frames"], "size": e["size"], "dur": e["durations"], "loop": e["loop"], "fps": e["fps"]}
        groups.setdefault(e["spriteframes"], []).append((e["animations"][0], e["file"], m))
    for tres, items in groups.items():
        write_tres(ROOT / tres, items)
    update_manifest(ents)
    print(f"wniesiono {len(ents)} taśm")


def main() -> None:
    ap_ = argparse.ArgumentParser()
    ap_.add_argument("--only", nargs="*")
    ap_.add_argument("--states", nargs="*")
    ap_.add_argument("--manifest", action="store_true")
    ap_.add_argument("--dry", metavar="DIR", help="taśmy do DIR zamiast do assets/ (bez .tres i manifestu)")
    ap_.add_argument("--collect", metavar="DIR", help="zamiast liczyć: wnieś taśmy i meta z DIR (równoległe --dry)")
    ns = ap_.parse_args()
    if ns.collect:
        collect(Path(ns.collect))
        return
    desc = json.loads(DESC.read_text(encoding="utf-8"))["chars"]
    entries, groups = [], {"victim": [], "boss": []}
    for cid, d in desc.items():
        if ns.only and cid not in ns.only:
            continue
        if "creatures_mat" in vi.man_entry(cid).get("source", "") and not ns.dry:  # wygląd matowy: pliki prowadzi art/v3/three/creatures_mat/
            print("POMINIĘTY", cid, "– matowy")
            continue
        r = Rig(cid, d)
        grp = "boss" if cid.startswith("boss") else "victim"
        out = Path(ns.dry) if ns.dry else ROOT / "assets/anim" / grp
        out.mkdir(parents=True, exist_ok=True)
        tres = f"assets/anim/{grp}/creature.tres"
        states = ["walk", "attack", "hit", "die"] + (["idle"] if grp == "boss" else [])
        for st in states:
            if ns.states and st not in ns.states:
                continue
            tb = cid == "victim_timebomb"
            fr, m = timebomb_die(r) if tb and st == "die" else frames_of(r, st)
            imgs = [to_img(f) for f in fr]
            w, h = imgs[0].size
            m.update({"n": len(imgs), "size": [w, h], "fig_h": r.h})
            s = Image.new("RGBA", (w * len(imgs), h))
            for k, im in enumerate(imgs):
                s.paste(im, (k * w, 0))
            s.save(out / f"{cid}_{st}.png", optimize=True)
            png = f"assets/anim/{grp}/{cid}_{st}.png"
            groups[grp].append((f"{cid.removeprefix('victim_')}_{st}", png, m))
            ds = r.ds if grp == "victim" else round(r.ds / r.up, 4)
            entries.append(entry(cid, st, png, tres, m, ds))
            print(f"{cid}_{st}: {len(imgs)} kl. {w}x{h} · {m['fps']} fps · {sum(m['dur']) / m['fps']:.2f} s", flush=True)
    if ns.dry:
        (Path(ns.dry) / "meta.json").write_text(json.dumps(entries, ensure_ascii=False))
        return
    mat = any("creatures_mat" in vi.man_entry(c).get("source", "") for c in desc)
    if not ns.only and not ns.states and not mat:  # z matowymi lista byłaby niepełna – creature.tres zostaje
        for g, items in groups.items():
            write_tres(ROOT / f"assets/anim/{g}/creature.tres", items)
    if ns.manifest:
        update_manifest(entries)
        if ns.only or ns.states:
            rebuild_tres()
        print(f"manifest: {len(entries)} wpisów")


if __name__ == "__main__":
    main()
