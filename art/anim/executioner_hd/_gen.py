"""Generator klatek animacji Kata HD (executioner_hd).

Uruchom: python3 art/anim/executioner_hd/_gen.py, potem tools/art/anim.py build dla każdego JSON-a.

Źródło: art/src/char_executioner_hd.json (32×48). Warstwy wycinane z siatki bazowej:
  topór (głowica x20–31 y0–15, trzonek x23–26 do y47; pod dłonią trzonek odtworzony),
  dłoń prawa (x22–27 y23–28), kaptur+pelerynka (wiersze 0–19), tors (wiersze 15–25), nogi/pas/fartuch (26–47).
Topór obraca się wokół punktu na trzonku najbliższym sąsiadem (odwzorowanie odwrotne), potem sprzątanie:
obrys VOID 1 px, bez osieroconych pikseli. Kąt 0 = głowica do góry, kąt > 0 = zgodnie z zegarem (ostrze tnie w prawo).
Stopy zawsze w tym samym miejscu (podłoga = wiersz 47 siatki bazowej).
"""
import json
import math
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
SRC = json.loads((ROOT / "art/src/char_executioner_hd.json").read_text(encoding="utf-8"))["frames"][0]
SW, SH = 32, 48

W, H = 110, 110          # roboczy kanwas (przycinany na koniec wspólnie dla wszystkich animacji)
OX, OY = 40, 50          # pozycja siatki bazowej w kanwasie
FLOOR = OY + 47


def g(x, y):
    if 0 <= x < SW and 0 <= y < SH:
        return SRC[y][x]
    return "."


# ---------- maski warstw ----------
CAPE = {15: (3, 21), 16: (3, 22), 17: (8, 17), 18: (10, 15), 19: (12, 13)}


def in_hand(x, y):
    return 22 <= x <= 27 and 23 <= y <= 28


def in_axe(x, y):
    if in_hand(x, y):
        return False
    if y <= 10:
        return x >= 19
    return x >= 23


def in_hood(x, y):
    if in_axe(x, y) or in_hand(x, y):
        return False
    if y <= 14:
        return True
    r = CAPE.get(y)
    return bool(r) and r[0] <= x <= r[1]


AXE = {}
for y in range(SH):
    for x in range(SW):
        if in_axe(x, y) and g(x, y) != ".":
            AXE[(x, y)] = g(x, y)
for y in range(23, 29):                       # trzonek pod dłonią
    for x, ch in zip(range(23, 27), "VFfV"):
        AXE[(x, y)] = ch

HAND = {(x, y): g(x, y) for y in range(23, 29) for x in range(22, 28) if g(x, y) != "."}
HOOD = {(x, y): g(x, y) for y in range(0, 20) for x in range(SW) if in_hood(x, y) and g(x, y) != "."}


def torso_layer(left_arm=True, right_arm=True):
    """Tors (wiersze 15–25) z dziurami pod pelerynką wypełnionymi klatką piersiową; wiersze 26–27 = kopia 25 (zapas pod pas)."""
    x0 = 2 if left_arm else 6
    x1 = 22 if right_arm else 19
    t = {}
    for y in range(15, 26):
        for x in range(x0, x1 + 1):
            if in_axe(x, y) or in_hand(x, y):
                continue
            ch = g(x, y)
            if in_hood(x, y) or ch == ".":
                yy = y
                while yy < 26 and (in_hood(x, yy) or g(x, yy) == "."):
                    yy += 1
                ch = g(x, yy) if yy < 26 else "."
            if ch != ".":
                t[(x, y)] = ch
    for y in (26, 27):
        for x in range(max(x0, 6), min(x1, 19) + 1):
            if (x, 25) in t:
                t[(x, y)] = t[(x, 25)]
    return t


def legs_layer(left_arm=True, right_arm=True):
    lg = {}
    for y in range(26, SH):
        for x in range(SW):
            if in_axe(x, y) or in_hand(x, y) or g(x, y) == ".":
                continue
            if not left_arm and x <= 5:
                continue
            if not right_arm and x >= 20 and y <= 28:
                continue
            lg[(x, y)] = g(x, y)
    return lg


# ---------- kanwas ----------
def blank():
    return [["."] * W for _ in range(H)]


def put(c, x, y, ch):
    if 0 <= x < W and 0 <= y < H and ch != ".":
        c[y][x] = ch


def stamp(c, layer, dx=0, dy=0, eyes="R"):
    for (x, y), ch in layer.items():
        if ch == "R" and eyes != "R":
            ch = eyes
        put(c, OX + x + dx, OY + y + dy, ch)


N4 = ((1, 0), (-1, 0), (0, 1), (0, -1))


def outlined(pix):
    """pix: {(x,y): ch} bez obrysu → z obrysem VOID 1 px (4-sąsiedztwo)."""
    out = dict(pix)
    for (x, y) in pix:
        for ax, ay in N4:
            q = (x + ax, y + ay)
            if q not in out:
                out[q] = "V"
    return out


def axe_pixels(theta, piv_src, piv_dst):
    """Topór obrócony o theta (stopnie, zgodnie z zegarem) wokół punktu piv_src (wsp. siatki bazowej, rogi pikseli)
    umieszczonego w piv_dst (wsp. kanwasu). Zwraca {(x,y): ch} we wsp. kanwasu."""
    a = math.radians(theta)
    c, s = math.cos(a), math.sin(a)
    px, py = piv_src
    qx, qy = piv_dst
    raw = {}
    for yy in range(int(qy) - 40, int(qy) + 41):
        for xx in range(int(qx) - 40, int(qx) + 41):
            dx, dy = xx + 0.5 - qx, yy + 0.5 - qy
            sx = dx * c + dy * s + px
            sy = -dx * s + dy * c + py
            k = (math.floor(sx + 1e-6), math.floor(sy + 1e-6))
            if k in AXE:
                raw[(xx, yy)] = AXE[k]
    col = {p: ch for p, ch in raw.items() if ch != "V"}
    # osierocone piksele koloru (bez sąsiada koloru) – precz
    col = {p: ch for p, ch in col.items() if any((p[0] + ax, p[1] + ay) in col for ax, ay in N4)}
    res = dict(col)
    for p, ch in raw.items():          # wewnętrzne linie VOID (oczko głowicy, styk z trzonkiem)
        if ch == "V" and any((p[0] + ax, p[1] + ay) in col for ax, ay in N4):
            res[p] = "V"
    return outlined(res)


def axe_point(theta, piv_src, piv_dst, src_pt):
    a = math.radians(theta)
    c, s = math.cos(a), math.sin(a)
    x, y = src_pt[0] - piv_src[0], src_pt[1] - piv_src[1]
    return (piv_dst[0] + x * c - y * s, piv_dst[1] + x * s + y * c)


def line(x0, y0, x1, y1):
    n = max(abs(x1 - x0), abs(y1 - y0)) or 1
    return [(round(x0 + (x1 - x0) * t / n), round(y0 + (y1 - y0) * t / n)) for t in range(n + 1)]


HAND_IN = ["bFFF", "FfFf", "FFFF", "fFfF"]


def hand_blob(c, h):
    pix = {}
    hx, hy = h
    for j, r in enumerate(HAND_IN):
        for i, ch in enumerate(r):
            pix[(hx - 1 + i, hy - 1 + j)] = ch
    for (x, y), ch in outlined(pix).items():
        put(c, x, y, ch)


def arm(c, s, h):
    """Ramię 2 px (FLESH/sand z cieniem) od barku s do dłoni h, z obrysem; potem dłoń 4×4."""
    pix = {}
    for (x, y) in line(*s, *h):
        pix[(x, y)] = "F"
        pix[(x + 1, y)] = "f" if (x + 1, y) not in pix else pix[(x + 1, y)]
        pix[(x, y + 1)] = pix.get((x, y + 1), "F")
        pix[(x + 1, y + 1)] = pix.get((x + 1, y + 1), "f")
    hx, hy = h
    for j, r in enumerate(HAND_IN):
        for i, ch in enumerate(r):
            pix[(hx - 1 + i, hy - 1 + j)] = ch
    for (x, y), ch in outlined(pix).items():
        put(c, x, y, ch)


def smear(c, segs, src_pts, occupied):
    """Smuga BONE_SHADE: tor punktów ostrza (src_pts) dla kolejnych (theta, piv_dst) z segs."""
    for (x, y) in src_pts:
        prev = None
        for th, pv in segs:
            p = axe_point(th, PIV, pv, (x, y))
            p = (round(p[0]), round(p[1]))
            pts = [p] if prev is None else line(*prev, *p)
            for q in pts:
                if q not in occupied and 0 <= q[0] < W and 0 <= q[1] < H and c[q[1]][q[0]] == ".":
                    put(c, q[0], q[1], "b")
            prev = p


def spray(c, pt, phase):
    """Rozprysk ALARM/BLOOD z punktu uderzenia (phase 0 = wybuch, 1 = opadające krople)."""
    x, y = pt
    if phase == 0:
        pts = [(0, -1, "R"), (-1, -2, "R"), (1, -2, "r"), (-2, -3, "r"), (2, -4, "R"), (-3, -2, "R"), (3, -2, "r"),
               (-1, -5, "R"), (1, -6, "r"), (-4, -4, "r"), (4, -5, "R"), (0, -3, "r"), (5, -3, "r"), (-5, -1, "R"),
               (3, -7, "R"), (-2, -7, "r"), (6, -6, "r"), (-6, -3, "r")]
    else:
        pts = [(-1, -1, "r"), (1, -1, "R"), (-3, -1, "r"), (4, -2, "R"), (-5, 0, "r"), (2, -4, "r"), (-2, -4, "R"),
               (6, -3, "r"), (-4, -5, "r"), (5, -1, "r")]
    for ax, ay, ch in pts:
        put(c, x + ax, y + ay, ch)


def stain(c, pt):
    x, y = pt
    for ax, ch in zip(range(-4, 5), "DrrrrrrrD"):
        put(c, x + ax, y, ch)
    for ax, ch in zip(range(-3, 4), "DDrrDDD"):
        put(c, x + ax, y - 1, ch)


# ---------- postać ----------
PIV = (25.0, 30.0)            # chwyt do zamachu: punkt na trzonku między dłońmi
GRIP = [(25.0, 27.5), (25.0, 33.5)]   # dłonie na trzonku (wsp. siatki bazowej, środek dłoni)
SH_L, SH_R = (4, 17), (20, 17)        # barki (lewy górny róg kreski ramienia)

TORSO_ARMS = torso_layer(True, True)
LEGS_ARMS = legs_layer(True, True)
TORSO_NO = torso_layer(False, False)
LEGS_NO = legs_layer(False, False)


def base_body(c, t=0, h=0, eyes="R", hand_dy=None):
    stamp(c, TORSO_ARMS, 0, t)
    stamp(c, LEGS_ARMS)
    stamp(c, HOOD, 0, h, eyes)


def pose(c, t, h, theta, piv_dst, behind=False, eyes="R", smear_from=None, arms_behind=False, smear_k=0.45):
    """Poza z toporem w obu dłoniach. piv_dst we wsp. siatki bazowej (przesuwane o OX/OY)."""
    pv = (piv_dst[0] + OX, piv_dst[1] + OY)
    ax = axe_pixels(theta, PIV, pv)
    if smear_from:
        segs = []
        (th0, p0) = smear_from
        p0 = (p0[0] + OX, p0[1] + OY)
        for i in range(13):
            k = smear_k + (1 - smear_k) * i / 12
            segs.append((th0 + (theta - th0) * k, (p0[0] + (pv[0] - p0[0]) * k, p0[1] + (pv[1] - p0[1]) * k)))
        smear(c, segs, [(30, 1), (30, 6), (30, 11)], ax)
    hands = [axe_point(theta, PIV, pv, gp) for gp in GRIP]
    hands = [(round(x - 0.5), round(y - 0.5)) for x, y in hands]
    shl, shr = ((3, 15), (20, 15)) if arms_behind else (SH_L, SH_R)
    shs = [(shl[0] + OX, shl[1] + OY + t), (shr[0] + OX, shr[1] + OY + t)]
    # bliższy bark → dłoń, żeby ramiona się nie krzyżowały bez potrzeby
    d0 = math.dist(shs[0], hands[0]) + math.dist(shs[1], hands[1])
    d1 = math.dist(shs[0], hands[1]) + math.dist(shs[1], hands[0])
    pairs = [(shs[0], hands[0]), (shs[1], hands[1])] if d0 <= d1 else [(shs[0], hands[1]), (shs[1], hands[0])]
    if behind:
        for (x, y), ch in ax.items():
            put(c, x, y, ch)
    stamp(c, TORSO_NO, 0, t)
    stamp(c, LEGS_NO)
    if arms_behind:          # ramiona w górze: wychodzą zza kaptura, dłonie na wierzchu
        for s, hnd in pairs:
            arm(c, s, hnd)
    stamp(c, HOOD, 0, h, eyes)
    if not behind:
        for (x, y), ch in ax.items():
            put(c, x, y, ch)
    if arms_behind:
        for s, hnd in pairs:
            hand_blob(c, hnd)
    else:
        for s, hnd in pairs:
            arm(c, s, hnd)
    return ax


def axe_base(c):
    stamp(c, AXE)


def lowest_axe(theta, piv_dst):
    ax = axe_pixels(theta, PIV, (piv_dst[0] + OX, piv_dst[1] + OY))
    return max(y for (x, y) in ax) - OY, ax


def impact_pivot(theta, px):
    """Dobierz y chwytu tak, żeby najniższy piksel topora (obrys) leżał na podłodze (y47)."""
    for py in range(10, 47):
        lo, _ = lowest_axe(theta, (px, py))
        if lo >= 47:
            return (px, py - (lo - 47))
    return (px, 30)


# ---------- idle ----------
def idle():
    fr, dur = [], []
    # (tors dy, kaptur dy, oczy, tiki): oddech – pierś opada, kaptur/pelerynka dochodzi klatkę później
    for t, h, eyes, d in ((0, 0, "R", 3), (1, 0, "R", 2), (1, 1, "R", 3), (0, 1, "R", 2), (0, 1, "D", 1), (0, 0, "R", 2)):
        c = blank()
        axe_base(c)
        stamp(c, TORSO_ARMS, 0, t)
        stamp(c, LEGS_ARMS, 0, 0)
        stamp(c, HOOD, 0, h, eyes)
        stamp(c, HAND, 0, t)
        fr.append(c)
        dur.append(d)
    return fr, dur


# ---------- egzekucja ----------
IMPACT_TH = 128
IMPACT_PV = impact_pivot(IMPACT_TH, 21)
BLADE_TIP = None


def execute(gore=True):
    frames, dur = [], []

    def base_frame(with_stain=None):
        c = blank()
        axe_base(c)
        stamp(c, TORSO_ARMS)
        stamp(c, LEGS_ARMS)
        stamp(c, HOOD)
        stamp(c, HAND)
        if with_stain:
            stain(c, with_stain)
        return c

    # 0: poza bazowa
    frames.append(base_frame()); dur.append(2)
    # 1: przysiad, chwyt oburącz, topór odrywa się od podłogi i odchyla w lewo (przeciwny kierunek do cięcia)
    c = blank(); pose(c, 1, 1, 0, (24, 25)); frames.append(c); dur.append(3)
    # 2: wznoszenie – prostuje się, topór nad lewym barkiem
    c = blank(); pose(c, 0, 0, -14, (22, 9), behind=True, arms_behind=True); frames.append(c); dur.append(2)
    # 3: szczyt – wyciągnięty w górę, topór odchylony za głowę; pelerynka jeszcze opada (opóźnienie)
    PEAK = (-42, (21, 1))
    c = blank(); pose(c, -1, 0, PEAK[0], PEAK[1], behind=True, arms_behind=True); frames.append(c); dur.append(4)
    # 4: cięcie – 1 klatka, smuga po torze ostrza
    SW_ = (62, (20, 14))
    c = blank(); pose(c, 0, -1 + 1, SW_[0], SW_[1], smear_from=PEAK); frames.append(c); dur.append(1)
    # 5: UDERZENIE – ostrze w podłodze po prawej, głęboki przysiad, kaptur dochodzi niżej
    c = blank()
    ax = pose(c, 2, 3, IMPACT_TH, IMPACT_PV)
    # punkt styku: najniższy kolorowy piksel ostrza
    cols = [(x, y) for (x, y), ch in ax.items() if ch != "V"]
    ymax = max(y for x, y in cols)
    xs = [x for x, y in cols if y == ymax]
    hit = (round(sum(xs) / len(xs)), ymax)
    if gore:
        spray(c, hit, 0)
    frames.append(c); dur.append(2)
    floor_pt = (hit[0], FLOOR)
    # 6: przytrzymanie – krople opadają, plama rośnie
    c = blank()
    if gore:
        stain(c, floor_pt)
    pose(c, 2, 2, IMPACT_TH, IMPACT_PV)
    if gore:
        spray(c, (hit[0], hit[1] + 1), 1)
    frames.append(c); dur.append(4)
    # 7: wyrwanie topora z podłogi
    c = blank()
    if gore:
        stain(c, floor_pt)
    pose(c, 1, 2, 70, (22, 21)); frames.append(c); dur.append(3)
    # 8: topór wraca do pionu przy prawym boku, pelerynka jeszcze się kołysze
    c = blank()
    if gore:
        stain(c, floor_pt)
    pose(c, 0, 1, 14, (23, 26)); frames.append(c); dur.append(2)
    # 9: poza bazowa
    frames.append(base_frame(floor_pt if gore else None)); dur.append(3)
    return frames, dur


def grid(c):
    return ["".join(r) for r in c]


ANIMS = {
    "executioner_hd_idle": dict(name="idle", loop=True, fps=6, gore=None, title="Idle HD",
                                note="Oddech: tors opada 1 px, kaptur i pelerynka dochodzą klatkę później; topór stoi na podłodze, dłoń zsuwa się po trzonku; oczy przygasają raz (najkrótsza klatka)."),
    "executioner_hd_execute": dict(name="execute", loop=False, fps=12, hit=5, gore="full", title="Execute HD",
                                   note="Przysiad i chwyt oburącz (2), wzniesienie i przytrzymanie topora nad prawym barkiem (3–4), cięcie ze smugą (5), uderzenie w podłogę po prawej z rozpryskiem (6), przytrzymanie z opadającymi kroplami (7), wyrwanie topora i powrót do pozy bazowej (8–10)."),
    "executioner_hd_execute_reduced": dict(name="execute_reduced", loop=False, fps=12, hit=5, gore="reduced", title="Execute HD (krew ograniczona)",
                                           note="Ten sam ruch i czasy co Execute HD, bez rozprysku i plamy."),
}
BUILT = {
    "executioner_hd_idle": idle(),
    "executioner_hd_execute": execute(True),
    "executioner_hd_execute_reduced": execute(False),
}

if __name__ == "__main__":
    xs, ys = [], []
    for frames, _ in BUILT.values():
        for c in frames:
            for y, r in enumerate(c):
                for x, ch in enumerate(r):
                    if ch != ".":
                        xs.append(x); ys.append(y)
    x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys)
    # klatka 0 idle musi być identyczna z siatką bazową
    f0 = grid(BUILT["executioner_hd_idle"][0][0])
    assert [r[OX:OX + SW] for r in f0[OY:OY + SH]] == SRC, "klatka 1 != poza bazowa"
    for key, (frames, dur) in BUILT.items():
        m = ANIMS[key]
        data = {"id": key, "character": "executioner_hd", "animation": m["name"],
                "out": f"assets/anim/executioner_hd/{key}.png", "fps": m["fps"], "loop": m["loop"],
                "durations": dur}
        if m.get("hit") is not None:
            data["hit_frame"] = m["hit"]
        if m["gore"]:
            data["gore"] = m["gore"]
        data["title"] = m["title"]
        data["note"] = m["note"]
        data["frames"] = [[r[x0:x1 + 1] for r in grid(c)[y0:y1 + 1]] for c in frames]
        (HERE / f"{key}.json").write_text(json.dumps(data, indent=1, ensure_ascii=False), encoding="utf-8")
    print("kadr", x1 - x0 + 1, "x", y1 - y0 + 1, "| siatka bazowa w kadrze: x", OX - x0, "y", OY - y0,
          "| podłoga y", FLOOR - y0, "| uderzenie: chwyt", IMPACT_PV)
