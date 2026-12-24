"""Taśmy animacji symboli automatu (bębny w panelu bocznym) z zatwierdzonej makiety (poza Godotem).

Źródło: zestawy symboli z makiety skopiowane do art/anim_v3/reels_src/ (kontrakt: base, idle, win_sprite,
win_under, win_over). Każdy zestaw renderujemy dla JEDNEGO pola (pole środkowe siatki, k = 0) z LINE_FX = False
– efekty łączące linię / całą planszę gra rysuje natywnie (lista w raporcie animatora i w notach assets.json).

Warstwy (jedno płótno, ten sam punkt zaczepienia):
  win_<sym>[_big]        = win_under (płytka pola: przyciemnienie, zabarwienie, pęknięcia, kałuża…) + win_sprite (symbol)
                           – gra chowa statyczny symbol pola i gra tę taśmę na poziomie pola,
  win_<sym>[_big]_over   = win_over (cząstki, fale, promienie wychodzące poza pole) – gra rysuje NAD wszystkimi polami,
  idle_<sym>             = pętla spoczynku (podmiana klatek; czasy w durations).
Alfa z dwóch renderów (tło czarne i białe); mnożenia/dodawania kolorów przybliżone względem średniej barwy płytki.
Rozdzielczość = skala gry (panel 869 px źródła -> 519 px w grze). Klatki przycięte i spakowane w atlas;
AtlasTexture.margin odtwarza pełne płótno (size w assets.json), więc środek pola = ANCHOR w każdej klatce.

UWAGA (22.12.2026): rysunki symboli pochodzą teraz z plików statycznych – taśmy idle_* i win_*[_big] buduje
art/anim_v3/reels_symbole.py (korzysta z funkcji tego pliku). `build` tutaj przywróciłby STARE rysunki.

Użycie:
  python3 art/anim_v3/reels_win.py measure            # obwiednie efektów (dobór płótna)
  python3 art/anim_v3/reels_win.py build [sym ...]    # taśmy + reels.tres + wpisy data/assets.json (ok. 2 min, 4 rdzenie)
  python3 art/anim_v3/reels_win.py manifest           # tylko reels.tres + wpisy assets.json z ostatniego build
  python3 art/anim_v3/reels_win.py preview <katalog>  # GIF-y i arkusze na podkładzie panelu
"""
import os, sys, json, math, time
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "reels_src")
REPO = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, SRC)
import common as C  # noqa: E402

OUT_DIR = os.path.join(REPO, "assets", "anim", "reels")
RES_DIR = "res://assets/anim/reels"
TRES = os.path.join(OUT_DIR, "reels.tres")
ASSETS = os.path.join(REPO, "data", "assets.json")
META = os.path.join(C.CACHE, "reels_meta.json")       # układ atlasów (poza repo; potrzebny do preview)

SYMS = ["blood", "soul", "skull", "key", "crown", "hourglass", "seal", "survivor"]
CELL = 4                                   # pole środkowe – najdalej od krawędzi obrazu makiety
FPS = 30
DUR = C.SHOW_SINGLE                        # 2,0 s; pokaz przy kilku liniach (1,5 s) = speed_scale 2,0/1,5
NFR = int(round(DUR * FPS))                # 60 klatek
S = 519.0 / 869.0                          # skala gry
# płótno w px gry (dobrane po `measure`, px źródła wzgl. środka pola): efekty big sięgają ok. ±300 w poziomie,
# -340 w górę (snop klucza), +370 w dół (krew); tylko odłamki czaszki lecą dalej (do krawędzi panelu) – przycięte.
CAN_W, CAN_H = 420, 480                    # = ±352 / -352 / +452 px źródła
ANCHOR = (210.0, 210.0)                    # środek okna pola w płótnie (px gry)
IDLE_HZ = 100                              # pętle spoczynku próbkowane co 0,01 s, klatki scalone w durations
ALPHA_EPS = 1.5 / 255.0
GORE = {"blood": "full"}
HIT = {  # u (czas/dur) chwili uderzenia pod dźwięk – z osi czasu zestawów
    "blood": 0.15, "soul": 0.15, "skull": 0.15, "key": 0.165, "crown": 0.15, "seal": 0.15, "survivor": 0.15,
    "hourglass": None,                     # liczone: T_A + T_FLIP*(1,25 przy big)*0,66
}
HIT_NOTE = {
    "blood": "pęknięcie kropli i błysk (T_BURST)", "soul": "fala uderzenia, dusza się wyrywa (U_ANT)",
    "skull": "cios – biała płytka, pęknięcia (A_)", "key": "klucz wbija się w zamek (T_A+SLAM); klik obrotu kl. 12, pęknięcie łańcucha kl. 18",
    "crown": "błysk uderzenia, promienie (P_ANT)", "hourglass": "błysk przy lądowaniu po podskoku (_hit_u)",
    "seal": "błysk laku i fala uderzeniowa (u 0,15)",
    "survivor": "łańcuchy pękają – błysk kością, ogniwa lecą, postać wyrywa się w górę (u 0,15)",
}
DESC = {
    "blood": "kropla pęcznieje i pęka, krew zalewa płytkę, kałuża z falą, zacieki po ramie, rozbryzg",
    "soul": "płytka gaśnie i szronieje, zielony ogień od dołu, dusza wyrywa się, wisp-y spiralą w górę, mgła pod płytką, iskry",
    "skull": "płytka gaśnie i pęka, czaszka klapie szczęką (śmiech), pierścień i promienie uderzenia, lecą kości i zęby",
    "key": "klucz wbija się w zamek i obraca, rygle odskakują, okucie się rozsuwa, snop zimnego światła, iskry",
    "crown": "płytka brązowieje, wirujące promienie, korona unosi się i obraca, ramka okna mruga, fontanna monet, gwiazdki",
    "hourglass": "drżenie, obrót o 180° ze skokiem, piasek sypie w górę, smugi piasku po płytce, fala-romb, rozprysk ziaren",
    "seal": "lak topnieje i płonie fioletem, krąg znaczków za pieczęcią, żar w płytce, fale uderzeniowe, krople laku",
    "survivor": "łańcuchy wystrzeliwują z rogów płytki i ściągają ręce w dół, szarpanie, łańcuchy pękają (ogniwa lecą), postać unosi się w bladym świetle łaski (aureola, słup światła, ogniki w górę), opada; big: obręcze spadają, drugi puls",
}


def kit(sym):
    k = C.load_kit(sym)
    assert k is not None, "brak zestawu " + sym
    k.LINE_FX = False
    if not getattr(k, "_BT_RESTYLED", False):
        _restyle_kit(k, sym)
    return k


def _restyle_kit(k, sym):
    """18.12.2026: farba symboli w stylu ikon zakładek (reels_src/restyle.py) – każdy sprite symbolu (base, idle,
    win_sprite) przechodzi przez restyle(); rysunek i ruch zestawu bez zmian. Korona: bez złotych gwiazdek i monet
    (autor: mrocznie, nie słodko) – błyski i monety w barwach krwi."""
    import restyle as RS
    k._BT_RESTYLED = True
    for name in ("base", "base_cropped"):
        if hasattr(k, name):
            f0 = getattr(k, name)
            cache = {}

            def fb(_f=f0, _c=cache):
                if "b" not in _c:
                    _c["b"] = RS.restyle(np.asarray(_f()), sym)
                return _c["b"].copy()
            setattr(k, name, fb)
    fi = k.idle

    def fidle(t, cell=0, _f=fi):
        spr = _f(t, cell)
        return None if spr is None else RS.restyle(np.asarray(spr), sym)
    k.idle = fidle
    fw = k.win_sprite
    wcache = {}

    def fwin(tau, dur, kk=0, big=False, _f=fw):
        spr = np.asarray(_f(tau, dur, kk, big))
        key = (spr.shape, hash(spr.tobytes()))
        if key not in wcache:
            wcache[key] = RS.restyle(spr, sym)
        return wcache[key]
    k.win_sprite = fwin
    if sym == "crown":
        dark = {1: (0x6e, 0x17, 0x19), 2: (0xac, 0x17, 0x17)}
        k.STAR_COL = dark
        k.WHITE = (0xd8, 0xb5, 0xb5)
        fc = k._coin

        def coin_blood(fr, d=5, _f=fc):
            a = np.asarray(_f(fr, d)).copy()
            m = a[..., 3] > 0
            lum = a[..., :3].astype(np.float32).mean(-1)
            ramp_ = np.array([(0x1b, 0x1a, 0x1d), (0x2a, 0x15, 0x17), (0x6e, 0x17, 0x19), (0xac, 0x17, 0x17)], np.uint8)
            idx = np.clip((lum / 255.0 * 4).astype(int), 0, 3)
            a[m, :3] = ramp_[idx[m]]
            return a
        k._coin = coin_blood


def rect():
    return C.window_rect(CELL)


def center():
    return C.window_center(CELL)


def ref_color():
    """Średnia barwa wnętrza okna pola w panelu (odniesienie dla efektów mnożących/dodających)."""
    p = np.asarray(Image.open(C.SRC).convert("RGB")).astype(np.float32)
    x, y, w, h = rect()
    return p[y + 10:y + h - 10, x + 10:x + w - 10].reshape(-1, 3).mean(0)


def src_box():
    """Prostokąt płótna w px źródła (float): (x0, y0, x1, y1)."""
    cx, cy = center()
    return (cx - ANCHOR[0] / S, cy - ANCHOR[1] / S, cx + (CAN_W - ANCHOR[0]) / S, cy + (CAN_H - ANCHOR[1]) / S)


def blit_center(img, spr):
    spr = np.asarray(spr)
    h, w = spr.shape[:2]
    cx, cy = center()
    C.blit_rgba(img, spr, cx - w / 2.0, cy - h / 2.0)


def render(k, tau, big, layer):
    """Dwa rendery warstwy (tło czarne / białe), RGB uint8 pełnego obrazu makiety."""
    out = []
    for bg in (0, 255):
        img = np.full((C.H, C.W, 3), bg, np.uint8)
        if layer == "body":
            k.win_under(img, [rect()], tau, DUR, big)
            blit_center(img, k.win_sprite(tau, DUR, 0, big))
        else:
            k.win_over(img, [rect()], tau, DUR, big)
        out.append(img)
    return out


def matte(b, w, ref):
    """-> premultiplied RGBA float32 (0..1). Alfa = maks. po kanałach; kolor dokładny dla tła = ref."""
    b = b.astype(np.float32)
    w = w.astype(np.float32)
    ac = np.clip(1.0 - (w - b) / 255.0, 0.0, 1.0)
    a = ac.max(-1)
    a[a < ALPHA_EPS] = 0.0
    prem = np.clip(b + ref[None, None, :] * (a[..., None] - ac), 0.0, 255.0) / 255.0   # = kolor * alfa
    prem = np.minimum(prem, a[..., None])
    return np.dstack([prem, a])


def to_game(prem_full):
    """Premultiplied RGBA źródła (pełny obraz) -> RGBA uint8 płótna gry (filtr BOX = średnia z powierzchni)."""
    x0, y0, x1, y1 = src_box()
    ch = []
    for c in range(4):
        im = Image.fromarray(np.ascontiguousarray(prem_full[..., c]), "F")
        ch.append(np.asarray(im.resize((CAN_W, CAN_H), Image.BOX, box=(x0, y0, x1, y1))))
    p = np.dstack(ch)
    a = np.clip(p[..., 3], 0.0, 1.0)
    rgb = np.where(a[..., None] > 1e-4, p[..., :3] / np.maximum(a[..., None], 1e-4), 0.0)
    out = np.dstack([np.clip(rgb, 0, 1) * 255.0, a * 255.0])
    out = np.clip(out + 0.5, 0, 255).astype(np.uint8)
    out[out[..., 3] == 0] = 0
    return out


def sprite_to_game(spr):
    """Sprite RGBA (straight) wyśrodkowany na polu -> płótno gry."""
    spr = np.asarray(spr).astype(np.float32) / 255.0
    full = np.zeros((C.H, C.W, 4), np.float32)
    h, w = spr.shape[:2]
    cx, cy = center()
    x = int(round(cx - w / 2.0)); y = int(round(cy - h / 2.0))
    full[y:y + h, x:x + w, :3] = spr[..., :3] * spr[..., 3:4]
    full[y:y + h, x:x + w, 3] = spr[..., 3]
    return to_game(full)


def hit_u(sym, big):
    if sym == "hourglass":
        k = kit(sym)
        return k.T_A + k.T_FLIP * (1.25 if big else 1.0) * 0.66
    return HIT[sym]


# ------------------------------------------------------------------ pomiar obwiedni
def _measure_job(args):
    sym, big = args
    k = kit(sym)
    cx, cy = center()
    res = {}
    for layer in ("body", "over"):
        bb = [1e9, 1e9, -1e9, -1e9]
        for f in range(NFR):
            b, w = render(k, f / FPS, big, layer)
            a = (np.abs(w.astype(np.int16) - b.astype(np.int16)).max(-1) < 250)
            ys, xs = np.where(a)
            if len(xs):
                bb = [min(bb[0], xs.min() - cx), min(bb[1], ys.min() - cy), max(bb[2], xs.max() + 1 - cx), max(bb[3], ys.max() + 1 - cy)]
        res[layer] = [round(v) for v in bb]
    return sym, big, res


def measure():
    from multiprocessing import Pool
    jobs = [(s, b) for s in SYMS for b in (False, True)]
    with Pool(4) as p:
        for sym, big, res in p.imap_unordered(_measure_job, jobs):
            print("%-10s big=%d  body %s  over %s  (px źródła wzgl. środka pola)" % (sym, big, res["body"], res["over"]), flush=True)


# ------------------------------------------------------------------ budowa taśm
# ------------------------------------------------------------------ wygrana „nowocześnie, ale mrocznie” (18.12.2026)
# Autor: „można odejść od pikselozy, jak wygrywamy – bardziej nowocześnie; ważne, żeby wszystko było mroczne, nie
# słodkie”. Taśmy win_* dostają (na płótnie gry, po skali): ciężkie uderzenie symbolu (przysiad → wbicie z rozciągnięciem
# → tłumione bez sprężynowania; skala liniowa, antyaliasing), miękką poświatę za symbolem, wygładzone cząstki ze smugami
# ruchu i bloomem, dym/popiół i żar unoszące się po uderzeniu. Barwy: tokeny palety (kolor piksela = token), przejścia
# tylko przez alfę (półprzezroczystość dozwolona w taśmach wygranych – wyjątek w reels_bonus_paleta.py SOFT).
MODERN = {   # poświata, dym, żar (tokeny)
    "blood": ("blood", "scab", "blood"), "soul": ("grace-dark", "ash-light", "grace"),
    "skull": ("blood", "ash-light", "blood"), "key": ("scab", "ash-light", "flesh"),
    "crown": ("blood", "scab", "blood"), "hourglass": ("scab", "ash-light", "flesh"),
    "seal": ("blood", "scab", "blood"), "survivor": ("grace-dark", "ash-light", "grace"),
}


def _tok(name):
    sys.path.insert(0, os.path.join(SRC))
    import restyle as RS
    return RS.rgb(name) / 255.0


def _punch(u, hu, big):
    """(sx, sy) skali symbolu: przysiad przed uderzeniem, wbicie z rozciągnięciem, ciężkie wytłumienie (bez odbić)."""
    if u <= 0.0:
        return 1.0, 1.0
    if u < hu:
        a = (u / hu) ** 2
        return 1.0 + 0.05 * a, 1.0 - 0.07 * a
    t = (u - hu) * DUR
    tau_ = 0.075
    e = (1.0 + t / tau_) * math.exp(-t / tau_)
    A = 0.20 if big else 0.13
    sx, sy = 1.0 + A * 0.7 * e, 1.0 + A * 1.15 * e
    if u > 0.86:                                   # domknięcie do spoczynku (ostatnia klatka = 1:1)
        w = min(1.0, (u - 0.86) / 0.12)
        w = w * w * (3 - 2 * w)
        sx, sy = sx + (1 - sx) * w, sy + (1 - sy) * w
    return sx, sy


def _sprite_prem_game(spr, sx, sy):
    """Sprite (px źródła, straight) skalowany wokół środka liniowo -> premultiplied float płótna gry."""
    spr = np.asarray(spr).astype(np.float32) / 255.0
    pm = spr.copy()
    pm[..., :3] *= pm[..., 3:4]
    h, w = spr.shape[:2]
    cx, cy = center()
    x0, y0, x1, y1 = src_box()
    # przekształcenie: sprite -> płótno gry wprost (skala gry * skala uderzenia), środek sprite'a = ANCHOR
    kx, ky = S * sx, S * sy
    Mx = np.float32([[kx, 0, (round(cx - w / 2.0) - x0) * S + (w / 2.0) * S - kx * w / 2.0 + (1 - sx) * 0],
                     [0, ky, (round(cy - h / 2.0) - y0) * S + (h / 2.0) * S - ky * h / 2.0]])
    if abs(sx - 1) < 1e-4 and abs(sy - 1) < 1e-4:
        return None
    import cv2
    pm = cv2.GaussianBlur(pm, (0, 0), 0.75)                     # przedfiltr (zmniejszenie ~0,6×) – bez migotania
    out = cv2.warpAffine(pm, Mx, (CAN_W, CAN_H), flags=cv2.INTER_LINEAR,
                         borderMode=cv2.BORDER_CONSTANT, borderValue=0)
    return np.clip(out, 0, 1)


def _over_pm(dst, src):
    """premultiplied: src nad dst (w miejscu)."""
    dst *= (1.0 - src[..., 3:4])
    dst += src


def _u8_to_pm(fr):
    a = fr.astype(np.float32) / 255.0
    a[..., :3] *= a[..., 3:4]
    return a


def _pm_to_u8(pm):
    a = np.clip(pm[..., 3], 0, 1)
    rgb = np.where(a[..., None] > 1e-4, pm[..., :3] / np.maximum(a[..., None], 1e-4), 0.0)
    out = np.clip(np.dstack([np.clip(rgb, 0, 1) * 255.0, a * 255.0]) + 0.5, 0, 255).astype(np.uint8)
    out[out[..., 3] < 14] = 0
    return out


def _radial(cx, cy, r, col, alpha, sq=1.0):
    yy, xx = np.mgrid[0:CAN_H, 0:CAN_W].astype(np.float32)
    d2 = ((xx - cx) / r) ** 2 + ((yy - cy) / (r * sq)) ** 2
    a = alpha * np.exp(-d2 * 1.6)
    out = np.zeros((CAN_H, CAN_W, 4), np.float32)
    out[..., 3] = a
    out[..., :3] = col[None, None, :] * a[..., None]
    return out


def _smoke_embers(sym, big, f, hu, colors=None, seed=None):
    """Dym/popiół i żar po uderzeniu (deterministyczne, płótno gry)."""
    import cv2
    _, smoke_c, ember_c = colors or MODERN[sym]
    sc, ec = _tok(smoke_c), _tok(ember_c)
    t_hit = hu * DUR
    tau = f / FPS
    out = np.zeros((CAN_H, CAN_W, 4), np.float32)
    rs = np.random.RandomState(91 + (7 if big else 0) + (SYMS.index(sym) if seed is None else seed))
    ax, ay = ANCHOR
    n_s = 12 if big else 8
    for i in range(n_s):
        t0 = t_hit + rs.uniform(0.0, 0.35)
        life = rs.uniform(0.9, 1.4)
        x0, y0 = ax + rs.uniform(-34, 34), ay + rs.uniform(-10, 30)
        drift = rs.uniform(-18, 18)
        age = (tau - t0) / life
        if not (0.0 <= age < 1.0):
            continue
        e = 1 - (1 - age) ** 2
        r = 8 + 18 * e
        a = 0.5 * (1 - age) ** 1.6 * min(1.0, age * 8)
        out_s = _radial(x0 + drift * e, y0 - 55 * e, r, sc, a, 0.85)
        _over_pm(out, out_s)
    n_e = 16 if big else 10
    em = np.zeros((CAN_H, CAN_W, 4), np.float32)
    for i in range(n_e):
        t0 = t_hit + rs.uniform(-0.02, 0.6)
        life = rs.uniform(0.5, 0.95)
        age = (tau - t0) / life
        if not (0.0 <= age < 1.0):
            continue
        x = ax + rs.uniform(-40, 40) + math.sin(age * 6 + i) * 6
        y = ay + rs.uniform(-6, 30) - 110 * (1 - (1 - age) ** 1.5)
        a = (1 - age) ** 1.2 * (0.6 + 0.4 * math.sin(tau * 40 + i * 1.7) ** 2)
        xi, yi = int(round(x)), int(round(y))
        if 1 <= xi < CAN_W - 2 and 1 <= yi < CAN_H - 2:
            em[yi:yi + 2, xi:xi + 2, :3] = ec * a
            em[yi:yi + 2, xi:xi + 2, 3] = a
    if em[..., 3].any():
        glow = cv2.GaussianBlur(em, (0, 0), 3.0) * 2.2
        glow = np.clip(glow, 0, 1)
        _over_pm(out, glow)
        _over_pm(out, cv2.GaussianBlur(em, (0, 0), 0.6))
    return out


def _frames_win(sym, big):
    import cv2
    k = kit(sym)
    ref = ref_color()
    hu = hit_u(sym, big)
    glow_c = _tok(MODERN[sym][0])
    body, over = [], []
    trail = None
    for f in range(NFR):
        tau = f / FPS
        u = tau / DUR
        # płytka (win_under)
        b, w = [], []
        for bg in (0, 255):
            img = np.full((C.H, C.W, 3), bg, np.uint8)
            k.win_under(img, [rect()], tau, DUR, big)
            (b if bg == 0 else w).append(img)
        pm = _u8_to_pm(to_game(matte(b[0], w[0], ref)))
        # poświata za symbolem
        if u > hu * 0.6:
            if u < hu:
                ga = 0.7 * ((u - hu * 0.6) / (hu * 0.4)) ** 2
            else:
                t = (u - hu) * DUR
                ga = 0.32 + 0.5 * math.exp(-t / 0.2)
                if u > 0.78:
                    ga *= max(0.0, 1 - (u - 0.78) / 0.18)
            if ga > 0.01:
                _over_pm(pm, _radial(ANCHOR[0], ANCHOR[1], 58 if big else 50, glow_c, ga * (1.15 if big else 1.0)))
        # symbol: uderzenie (skala liniowa) albo 1:1 jak taśma spoczynku
        spr = k.win_sprite(tau, DUR, 0, big)
        sx, sy = _punch(u, hu, big)
        sp = _sprite_prem_game(spr, sx, sy)
        if sp is None:
            sp = _u8_to_pm(sprite_to_game(spr))
        _over_pm(pm, sp)
        body.append(_pm_to_u8(pm) if f else sprite_to_game(spr))      # klatka 0 = symbol w spoczynku 1:1
        # nakładka: wygładzone cząstki, smugi ruchu, bloom, dym i żar
        b, w = render(k, tau, big, "over")
        op = _u8_to_pm(to_game(matte(b, w, ref)))
        op = cv2.GaussianBlur(op, (0, 0), 0.85)
        if trail is None:
            trail = op.copy()
        else:
            tr = trail * 0.55
            _over_pm(tr, op)
            trail = tr
        cur = _smoke_embers(sym, big, f, hu)
        if trail[..., 3].any():
            bloom = np.clip(cv2.GaussianBlur(trail, (0, 0), 3.5) * 0.75, 0, 1)
            _over_pm(cur, bloom)
            _over_pm(cur, trail)
        if u > 0.84:                                       # domknięcie: nakładka gaśnie do zera
            cur *= max(0.0, 1.0 - (u - 0.84) / 0.12)
        over.append(_pm_to_u8(cur))
    return body, over


def modern_post(body, over, colors, hit_f, big=False, seed=0, smooth=0.85):
    """Ten sam przebieg „nowocześnie, mrocznie” dla gotowych klatek gry (generatory bonusu, gdzie symbol jest już
    wtopiony w płytkę): poświata POD płytką+symbolem, nakładka wygładzona ze smugami, bloomem, dymem i żarem.
    body/over: listy RGBA uint8 (CAN_H×CAN_W); klatka 0 bez zmian (= spoczynek)."""
    import cv2
    hu = hit_f / float(NFR)
    glow_c = _tok(colors[0])
    nb, no = [body[0]], []
    trail = None
    for f in range(len(over)):
        u = f / float(NFR)
        if f:
            pm = np.zeros((CAN_H, CAN_W, 4), np.float32)
            ga = 0.0
            if u > hu * 0.6:
                ga = 0.7 * min(1.0, ((u - hu * 0.6) / max(hu * 0.4, 1e-3))) ** 2 if u < hu else \
                    (0.32 + 0.5 * math.exp(-(u - hu) * DUR / 0.2)) * (max(0.0, 1 - (u - 0.78) / 0.18) if u > 0.78 else 1.0)
            if ga > 0.01:
                pm = _radial(ANCHOR[0], ANCHOR[1], 58 if big else 50, glow_c, ga * (1.15 if big else 1.0))
            _over_pm(pm, _u8_to_pm(body[f]))
            nb.append(_pm_to_u8(pm))
        op = cv2.GaussianBlur(_u8_to_pm(over[f]), (0, 0), smooth)
        if trail is None:
            trail = op.copy()
        else:
            tr = trail * 0.55
            _over_pm(tr, op)
            trail = tr
        cur = _smoke_embers(None, big, f, hu, colors=colors, seed=seed)
        if trail[..., 3].any():
            _over_pm(cur, np.clip(cv2.GaussianBlur(trail, (0, 0), 3.5) * 0.75, 0, 1))
            _over_pm(cur, trail)
        if u > 0.84:
            cur *= max(0.0, 1.0 - (u - 0.84) / 0.12)
        no.append(_pm_to_u8(cur))
    return nb[:len(body)], no


def _frames_idle(sym):
    """Pętla spoczynku: [(klatka RGBA, ticki)], klatka 0 = symbol bazowy."""
    k = kit(sym)
    base = k.base()
    per = {"blood": 7.0, "soul": 3.7, "skull": 6.5, "key": 5.2, "crown": 5.3 * 4, "hourglass": 0.48, "seal": 3.4, "survivor": 4.2}[sym]
    n = int(round(per * IDLE_HZ))
    seq = []
    for i in range(n):
        spr = k.idle(i / IDLE_HZ, 0)
        seq.append(None if spr is None else np.asarray(spr))
    # przesuń start na pierwszą chwilę spoczynku po zdarzeniu (klatka 0 = base)
    start = 0
    if any(s is None for s in seq):
        start = next(i for i in range(n) if seq[i] is None and seq[i - 1] is not None) if any(s is not None for s in seq) else 0
    seq = seq[start:] + seq[:start]
    runs = []
    for s in seq:
        key = None if s is None else (s.shape, hash(s.tobytes()))
        if runs and runs[-1][0] == key:
            runs[-1][2] += 1
        else:
            runs.append([key, s, 1])
    cache = {}
    out = []
    for key, s, d in runs:
        if key not in cache:
            cache[key] = sprite_to_game(base if s is None else s)
        out.append((cache[key], d))
    return out


def _bbox(fr):
    ys, xs = np.where(fr[..., 3] > 0)
    if not len(xs):
        return None
    return xs.min(), ys.min(), xs.max() + 1, ys.max() + 1


def pack(frames, max_w=2048):
    """Przycięte klatki (z 1 px pustego marginesu) w atlas półkowy. -> (atlas RGBA, [(region, margin)] na klatkę)."""
    uniq = {}
    order = []
    for fr in frames:
        h = hash(fr.tobytes())
        if h not in uniq:
            uniq[h] = len(order); order.append(fr)
    # 0: pusta klatka 2x2
    items = []
    for fr in order:
        bb = _bbox(fr)
        if bb is None:
            items.append(None); continue
        x0, y0, x1, y1 = max(bb[0] - 1, 0), max(bb[1] - 1, 0), min(bb[2] + 1, fr.shape[1]), min(bb[3] + 1, fr.shape[0])
        items.append((x0, y0, x1, y1))
    pos = [None] * len(order)
    x, y, row_h = 2, 0, 2
    W = 2
    idx = sorted(range(len(order)), key=lambda i: -(items[i][3] - items[i][1]) if items[i] else 0)
    for i in idx:
        if items[i] is None:
            continue
        w = items[i][2] - items[i][0]; h = items[i][3] - items[i][1]
        if x + w > max_w:
            x, y, row_h = 0, y + row_h, 0
        pos[i] = (x, y)
        x += w; row_h = max(row_h, h); W = max(W, x)
    H = y + row_h
    atlas = np.zeros((H, W, 4), np.uint8)
    regions = []
    for i, fr in enumerate(order):
        if items[i] is None:
            regions.append(((0, 0, 2, 2), (0, 0, CAN_W - 2, CAN_H - 2))); continue
        x0, y0, x1, y1 = items[i]; px, py = pos[i]
        atlas[py:py + y1 - y0, px:px + x1 - x0] = fr[y0:y1, x0:x1]
        regions.append(((int(px), int(py), int(x1 - x0), int(y1 - y0)), (int(x0), int(y0), int(CAN_W - (x1 - x0)), int(CAN_H - (y1 - y0)))))
    per_frame = [regions[uniq[hash(fr.tobytes())]] for fr in frames]
    return atlas, per_frame


def _merge_runs(frames):
    """Klatki -> [(klatka, ticki)] (scalone powtórzenia z rzędu)."""
    out = []
    for fr in frames:
        if out and np.array_equal(out[-1][0], fr):
            out[-1][1] += 1
        else:
            out.append([fr, 1])
    return [(f, d) for f, d in out]


def _to_palette(atlas, fn):
    """Kolorowy atlas -> 21 tokenów jak reels_bonus_paleta.py (oryginał do reels_bonus_src/_kolor_oryginal/reels/,
    zieleń grace tylko w taśmach dusz i Ocalonego). Regiony atlasu bez zmian."""
    sys.path.insert(0, HERE)
    import reels_bonus_paleta as P
    orig = os.path.join(P.ORIG, "reels", fn)
    os.makedirs(os.path.dirname(orig), exist_ok=True)
    Image.fromarray(atlas, "RGBA").save(orig, optimize=True)
    return P.quantize_image(atlas, alarm=fn.startswith(P.ALARM_OK), grace=P.grace_ok(fn))


def _build_job(sym):
    t0 = time.time()
    anims = {}
    for big in (False, True):
        body, over = _frames_win(sym, big)
        sfx = "_big" if big else ""
        anims["win_%s%s" % (sym, sfx)] = dict(runs=_merge_runs(body), loop=False, fps=FPS, big=big, layer="body")
        anims["win_%s%s_over" % (sym, sfx)] = dict(runs=_merge_runs(over), loop=False, fps=FPS, big=big, layer="over")
    anims["idle_%s" % sym] = dict(runs=_frames_idle(sym), loop=True, fps=IDLE_HZ, big=False, layer="idle")
    out = {}
    for name, a in anims.items():
        atlas, regs = pack([f for f, _ in a["runs"]])
        fn = "reel_%s.png" % name
        Image.fromarray(_to_palette(atlas, fn), "RGBA").save(os.path.join(OUT_DIR, fn), optimize=True)
        out[name] = dict(file=fn, regions=regs, durations=[d for _, d in a["runs"]], loop=a["loop"], fps=a["fps"],
                         big=a["big"], layer=a["layer"], atlas=list(atlas.shape[1::-1]))
    print("%s: %.0f s" % (sym, time.time() - t0), flush=True)
    return sym, out


def write_tres(all_anims):
    names = sorted(all_anims)
    ext = {n: i + 1 for i, n in enumerate(names)}
    sub = []
    anim_txt = []
    sid = 0
    for n in names:
        a = all_anims[n]
        fr_txt = []
        seen = {}
        for (reg, mar), d in zip(a["regions"], a["durations"]):
            reg, mar = tuple(reg), tuple(mar); key = (reg, mar)
            if key not in seen:
                sid += 1; seen[key] = sid
                sub.append('[sub_resource type="AtlasTexture" id="AtlasTexture_%d"]\natlas = ExtResource("%d")\n'
                           'region = Rect2(%d, %d, %d, %d)\nmargin = Rect2(%d, %d, %d, %d)\nfilter_clip = true\n'
                           % (sid, ext[n], *reg, *mar))
            fr_txt.append('{\n"duration": %s,\n"texture": SubResource("AtlasTexture_%d")\n}' % (float(d), seen[key]))
        anim_txt.append('{\n"frames": [%s],\n"loop": %s,\n"name": &"%s",\n"speed": %s\n}'
                        % (", ".join(fr_txt), "true" if a["loop"] else "false", n, float(a["fps"])))
    head = '[gd_resource type="SpriteFrames" load_steps=%d format=3]\n\n' % (len(names) + sid + 1)
    exts = "".join('[ext_resource type="Texture2D" path="%s/%s" id="%d"]\n' % (RES_DIR, all_anims[n]["file"], ext[n]) for n in names)
    body = "\n".join(sub)
    res = '[resource]\nanimations = [%s]\n' % ", ".join(anim_txt)
    with open(TRES, "w", encoding="utf-8") as fh:
        fh.write(head + exts + "\n" + body + "\n" + res)


def write_assets(all_anims):
    """Wpisy reel_win_* / reel_idle_* scalane na tekście pliku (reels_bonus_wnies.merge_assets): cudze wpisy
    zostają bajt w bajt, nowe symbole trafiają za ostatni wpis swojego prefiksu (17.12.2026)."""
    sys.path.insert(0, HERE)
    import reels_bonus_wnies as W
    old = W.PREFIXES
    W.PREFIXES = ("reel_win_", "reel_idle_")
    try:
        W.merge_assets(entries(all_anims))
    finally:
        W.PREFIXES = old


def entries(all_anims):
    ax, ay = ANCHOR
    new = []
    for sym in SYMS:
        for n in ["win_%s" % sym, "win_%s_over" % sym, "win_%s_big" % sym, "win_%s_big_over" % sym, "idle_%s" % sym]:
            a = all_anims[n]
            big = a["big"]
            if a["layer"] == "idle":
                hf = None
            else:
                hf = int(math.ceil(hit_u(sym, big) * DUR * FPS - 1e-6))      # pierwszy tik z u >= chwila uderzenia
                # indeks klatki w scalonej taśmie (durations) zawierającej tik hf
                acc = 0
                for i, d in enumerate(a["durations"]):
                    if acc + d > hf:
                        hf = i; break
                    acc += d
            if a["layer"] == "body":
                what = "pole: win_under (płytka) + symbol; gra chowa statyczny reel_sym_%s na czas pokazu" % sym
            elif a["layer"] == "over":
                what = "nakładka NAD wszystkimi polami: efekty wychodzące poza pole (win_over); start razem z win_%s%s" % (sym, "_big" if big else "")
            else:
                what = "pętla spoczynku (klatka 0 = symbol bazowy); start w losowym miejscu pętli, żeby pola nie mrugały razem"
            note = ("płótno %dx%d px gry, środek okna pola w (%g, %g); klatki przycięte w atlas – AtlasTexture.margin odtwarza płótno; "
                    "filtr liniowy, display_scale 1 (skala gry 519/869 już w pliku). %s. " % (CAN_W, CAN_H, ax, ay, what))
            if a["layer"] != "idle":
                note += ("Pokaz 2,0 s (jedna linia); przy kilku liniach (1,5 s) speed_scale = 1.333. hit_frame = %s. "
                         "Efekty linii/planszy rysuje gra natywnie (art/anim_v3/reels_win.py, raport animatora 16.12.2026). "
                         "„Ogranicz ruch”: klatka 0 = symbol w spoczynku, pominąć taśmę i od razu wynik." % HIT_NOTE[sym])
            else:
                note += "„Ogranicz ruch”: stała klatka 0."
            new.append({
                "id": "reel_%s" % n,
                "file": "assets/anim/reels/%s" % a["file"],
                "category": "Animacje",
                "size": [CAN_W, CAN_H],
                "anchor": [ax, ay],
                "scale": 1,
                "display_scale": 1,
                "filter": "linear",
                "frames": len(a["durations"]),
                "fps": a["fps"],
                "loop": a["loop"],
                "durations": a["durations"],
                "hit_frame": hf,
                "gore": GORE.get(sym, "none") if a["layer"] != "idle" else "none",
                "spriteframes": "assets/anim/reels/reels.tres",
                "animations": [n],
                "status": "placeholder",
                "source": "v3: makieta automatu v3 (zatwierdzona 16.12.2026) – zestaw %s: %s; generator art/anim_v3/reels_win.py" % (sym, DESC[sym]),
                "note": note,
            })
    return new


def build(only=None):
    from multiprocessing import Pool
    os.makedirs(OUT_DIR, exist_ok=True)
    syms = only or SYMS
    with Pool(min(4, len(syms))) as p:
        res = dict(p.imap_unordered(_build_job, syms))
    meta_p = META
    all_anims = json.load(open(meta_p)) if os.path.exists(meta_p) else {}
    for sym, anims in res.items():
        all_anims.update(anims)
    with open(meta_p, "w") as fh:
        json.dump(all_anims, fh)
    if all(any(n.endswith(s) for n in all_anims) for s in ["idle_" + s for s in SYMS]):
        write_tres(all_anims)
        write_assets(all_anims)
        print("reels.tres + data/assets.json zapisane")


# ------------------------------------------------------------------ podgląd
def _unpack(name, meta):
    """Pełne klatki płótna z atlasu (jak AtlasTexture z margin)."""
    a = meta[name]
    atlas = np.asarray(Image.open(os.path.join(OUT_DIR, a["file"])).convert("RGBA"))
    out = []
    for (reg, mar), d in zip(a["regions"], a["durations"]):
        fr = np.zeros((CAN_H, CAN_W, 4), np.uint8)
        x, y, w, h = reg
        fr[mar[1]:mar[1] + h, mar[0]:mar[0] + w] = atlas[y:y + h, x:x + w]
        out += [fr] * d
    return out


def _over(dst, src):
    a = src[..., 3:4].astype(np.float32) / 255.0
    dst[:] = (dst.astype(np.float32) * (1 - a) + src[..., :3].astype(np.float32) * a + 0.5).astype(np.uint8)


def preview(out_dir):
    os.makedirs(out_dir, exist_ok=True)
    meta = json.load(open(META))
    plate = Image.open(C.SRC).convert("RGB")
    x0, y0, x1, y1 = src_box()
    bg = np.asarray(plate.resize((CAN_W, CAN_H), Image.BOX, box=(x0, y0, x1, y1))).copy()
    for sym in SYMS:
        for sfx in ("", "_big"):
            body = _unpack("win_%s%s" % (sym, sfx), meta); over = _unpack("win_%s%s_over" % (sym, sfx), meta)
            frames = []
            for b, o in zip(body, over):
                im = bg.copy(); _over(im, b); _over(im, o); frames.append(im)
            ims = [Image.fromarray(f) for f in frames]
            ims[0].save(os.path.join(out_dir, "win_%s%s.gif" % (sym, sfx)), save_all=True, append_images=ims[1:],
                        duration=int(1000 / FPS), loop=0, disposal=1)
            sel = frames[::5][:12]
            sheet = np.vstack([np.hstack(sel[r * 6:(r + 1) * 6]) for r in range(2)])
            Image.fromarray(sheet).save(os.path.join(out_dir, "sheet_%s%s.png" % (sym, sfx)))
        idle = _unpack("idle_%s" % sym, meta)
        frames = []
        for fr in idle[::4]:
            im = bg.copy(); _over(im, fr); frames.append(Image.fromarray(im))
        frames[0].save(os.path.join(out_dir, "idle_%s.gif" % sym), save_all=True, append_images=frames[1:], duration=40, loop=0)
    print("podgląd:", out_dir)


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else "build"
    if cmd == "measure":
        measure()
    elif cmd == "build":
        build(sys.argv[2:] or None)
    elif cmd == "manifest":                # tylko reels.tres + data/assets.json z ostatniego build
        m = json.load(open(META)); write_tres(m); write_assets(m)
    elif cmd == "preview":
        preview(sys.argv[2] if len(sys.argv) > 2 else os.path.join(HERE, "_preview"))
