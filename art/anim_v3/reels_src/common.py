"""Wspólna baza makiety automatu (poza Godotem). Kopia z makiety (16.12.2026) dla art/anim_v3/reels_win.py;
zmiany względem makiety: REPO liczone ze ścieżki, CACHE poza repo.
Układ współrzędnych = piksele źródła art/boczny.png (869x1810). W grze panel ma 519 px szer. (skala 519/869).
Kontrakt warstwy:  <katalog>/layer.py  ->  class Layer:  __init__(self)  ;  render(self, img, t) -> img
  img: np.ndarray HxWx3 uint8 RGB (1810x869), t: sekundy od początku filmu. Warstwa może modyfikować img w miejscu.
Kolejność w render.py: plate -> ambient.LayerUnder -> reels.Layer -> lever.Layer -> fx.Layer -> ambient.LayerOver
"""
import os, math
import numpy as np
from PIL import Image

MOCK = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(os.path.dirname(MOCK)))   # repo: art/anim_v3/reels_src -> korzeń
CACHE = os.environ.get("BT_REELS_CACHE") or os.path.join(__import__("tempfile").gettempdir(), "bt_reels_cache")   # cache klatek poza repo
os.makedirs(CACHE, exist_ok=True)
SRC = os.path.join(REPO, "art/boczny.png")
W, H = 869, 1810
FPS = 60
DUR = 17.0
GAME_SCALE = 519.0 / 869.0          # panel w grze: 519x1080 (dokładnie 1080/1810 = 0.5967)

# --- siatka 3x3 (przybliżone prostokąty płytek; reels/ doprecyzowuje maskę) ---
CELL_X = [193, 360, 528]
CELL_Y = [413, 599, 781]
CELL_W, CELL_H = 145, 166
def cell_rect(i):           # i = 0..8, wierszami
    c, r = i % 3, i // 3
    return CELL_X[c], CELL_Y[r], CELL_W, CELL_H
def cell_center(i):
    x, y, w, h = cell_rect(i)
    return x + w / 2.0, y + h / 2.0
GRID_RECT = (176, 396, 514, 568)    # x, y, w, h całego okna bębnów (ciemna rama wokół płytek)
LINES = [[0, 1, 2], [3, 4, 5], [6, 7, 8], [0, 4, 8], [6, 4, 2]]

# --- wajcha (źródło) ---
KNOB_C = (823, 677)                 # środek gałki w spoczynku
KNOB_R = 33
LEVER_PIVOT = (775, 868)            # dół drążka przy kole obudowy
LEVER_HOUSING = (705, 830, 130, 145)  # x,y,w,h koła/obudowy (zostaje w ramie)

# --- sloty HUD panelu (px źródła), z side-panel-slots.json * 869/519 ---
def _s(r): k = 869.0 / 519.0; return tuple(int(round(v * k)) for v in r)
SLOT_HOURGLASS = _s([197, 72, 125, 113])     # w źródle jest tam czaszka w łuku
SLOT_TIMER = _s([166, 613, 192, 56])         # tabliczka pod bębnami (w grze: czas 9:53)
SLOT_BLOOD = _s([113, 763, 94, 37])          # liczba pod ikoną krwi
SLOT_SOULS = _s([214, 763, 94, 37])
SLOT_SLOTS = _s([313, 763, 97, 37])
SLOT_YEARS = _s([119, 809, 284, 11])

# --- symbole ---
SYMBOLS = ["blood", "soul", "skull", "key", "crown", "hourglass", "seal"]
SYMBOL_PL = {"blood": "Krew", "soul": "Dusza", "skull": "Czaszka", "key": "Klucz",
             "crown": "Korona", "hourglass": "Klepsydra", "seal": "Pieczęć"}
SYM_MAX = (116, 132)                # maks. rozmiar symbolu w płytce (px źródła)
def load_symbols():
    """id -> RGBA uint8 (PIL.Image). Najpierw symbols/final/<id>.png, potem symbols/placeholder/<id>.png."""
    out = {}
    for s in SYMBOLS:
        for d in ("final", "placeholder"):
            p = os.path.join(MOCK, "symbols", d, s + ".png")
            if os.path.exists(p):
                im = Image.open(p).convert("RGBA")
                im.thumbnail(SYM_MAX, Image.LANCZOS if d == "placeholder" else Image.NEAREST)
                out[s] = im
                break
    return out

# --- okna bębnów zmierzone w źródle (wnętrze płytki, bez fazy) ---
WIN_X = [(201, 332), (367, 499), (534, 667)]
WIN_Y = [(421, 573), (605, 755), (784, 939)]
def window_rect(i):          # (x, y, w, h) okna pola i
    c, r = i % 3, i // 3
    return WIN_X[c][0], WIN_Y[r][0], WIN_X[c][1] - WIN_X[c][0] + 1, WIN_Y[r][1] - WIN_Y[r][0] + 1
def window_center(i):
    x, y, w, h = window_rect(i); return x + w / 2.0, y + h / 2.0

# --- kolory przewodnie symboli (każdy symbol = inny kolor) ---
SYM_COLOR = {"blood": (196, 28, 36), "soul": (96, 214, 132), "skull": (232, 224, 204), "key": (84, 150, 232),
             "crown": (240, 196, 60), "hourglass": (236, 128, 44), "seal": (176, 72, 220)}
SYM_ANIM_PL = {
    "blood": "krople pęcznieją i pękają, krew zalewa płytki i ścieka po ramie",
    "soul": "dusze wyrywają się z płytek i wirują spiralą w górę, zielony ogień, mgła",
    "skull": "czaszki klapią szczękami (śmiech), oczy rozbłyskują, płytki pękają, lecą kości",
    "key": "klucz obraca się w zamku, błękitne iskry, pękają łańcuchy, snop zimnego światła",
    "crown": "korona unosi się i obraca, klejnoty błyskają, złote promienie, deszcz monet",
    "hourglass": "klepsydra się odwraca, piasek sypie w górę (czas się cofa), wir piasku",
    "seal": "lak topnieje, znak płonie fioletem, trzy pieczęcie łączy trójkąt, otwiera się oko demona",
}

# --- oś czasu (v3: pokaz 7 symboli + wielka wygrana) ---
# Spin: t_pull = chwila kliknięcia gałki. Bębny ruszają t_pull+REEL_START. stops = czas zatrzymania kolumn 0,1,2.
# wins = lista pokazów: dict(sym, cells[3], line = indeks w LINES albo None dla rozrzuconej Pieczęci).
# Pokazy idą PO KOLEI (line_shows), po nich faza sumy (total_window). tier: 1 wygrana, 2 duża, 3 wielka.
REEL_START = 0.20
WIN_DELAY = 0.15
SHOW_SINGLE = 2.0       # czas pokazu, gdy jest jedna linia
SHOW_MULTI = 1.5        # czas pokazu jednej linii, gdy linii jest kilka
TOTAL_LEN = {1: 0.7, 2: 1.1, 3: 3.2}     # faza sumy: nagroda leci do licznika, przy tier 2-3 baner
TIER_PL = {1: "WYGRANA", 2: "DUŻA WYGRANA", 3: "WIELKA WYGRANA"}
GAP = 0.45              # przerwa między końcem pokazu a następnym pociągnięciem
T_FIRST = 1.4
_PLAN = [  # (symbol, komórki, linia, wypłata, tier)
    ("blood", [3, 4, 5], 1, dict(res="blood", amount=6, text="+6 KREW"), 1),
    ("key", [0, 1, 2], 0, dict(res="soul", amount=9, text="+9 DUSZ"), 1),
    ("soul", [0, 4, 8], 3, dict(res="soul", amount=6, text="+6 DUSZ"), 1),
    ("hourglass", [6, 7, 8], 2, dict(res="time", amount=30, text="+0:30"), 1),
    ("skull", [6, 4, 2], 4, dict(res="blood", amount=9, text="+9 KREW"), 1),
    ("crown", [3, 4, 5], 1, dict(res="blood", amount=15, text="+15 KREW"), 2),
    ("seal", [1, 3, 8], None, dict(res="bonus", amount=0, text="SĄD!"), 2),
]
def _fill(win_cells, sym, rnd):
    """Reszta pól: losowe symbole bez przypadkowych linii i bez dodatkowych Pieczęci."""
    while True:
        g = [None] * 9
        for c in win_cells: g[c] = sym
        for i in range(9):
            if g[i] is None: g[i] = rnd.choice([x for x in SYMBOLS if x != "seal" and x != sym])
        if sum(1 for l in LINES if g[l[0]] == g[l[1]] == g[l[2]]) == (0 if sym == "seal" else 1): return g
def _build():
    import random
    rnd = random.Random(7); out = []; t = T_FIRST
    for n, (sym, cells, line, pay, tier) in enumerate(_PLAN, 1):
        stops = [round(t + d, 3) for d in (1.0, 1.3, 1.6)]
        s = dict(n=n, t_pull=round(t, 3), stops=stops, grid=_fill(cells, sym, rnd), tier=tier, payout=pay,
                 wins=[dict(sym=sym, cells=cells, line=line)], lines=[line] if line is not None else [])
        s["win_len"] = SHOW_SINGLE + TOTAL_LEN[tier]
        out.append(s); t = stops[2] + WIN_DELAY + s["win_len"] + GAP
    # finał: trzy rzędy naraz (korony, czaszki, krew), 3. kolumna kręci dłużej
    stops = [round(t + d, 3) for d in (1.1, 1.6, 2.7)]
    s = dict(n=len(out) + 1, t_pull=round(t, 3), stops=stops, tier=3,
             grid=["crown"] * 3 + ["skull"] * 3 + ["blood"] * 3, lines=[0, 1, 2],
             wins=[dict(sym="crown", cells=[0, 1, 2], line=0), dict(sym="skull", cells=[3, 4, 5], line=1), dict(sym="blood", cells=[6, 7, 8], line=2)],
             payout=dict(res="blood", amount=90, text="+90 KREW", detail="3 LINIE ×3"))
    s["win_len"] = 3 * SHOW_MULTI + TOTAL_LEN[3]
    out.append(s)
    return out
SPINS = _build()
DUR = round(SPINS[-1]["stops"][2] + WIN_DELAY + SPINS[-1]["win_len"] + 1.6, 2)
WIN_LEN = SHOW_SINGLE + TOTAL_LEN[1]      # tylko dla starego kodu; używaj win_window()/line_shows()/total_window()
START_VALUES = dict(blood=0, soul=0, slots="1/4", timer_s=593)   # 9:53; piasek leci cały czas

LEVER_DOWN = 0.20       # czas opadania wajchy
LEVER_HOLD = 0.14
LEVER_UP = 0.70         # powrót sprężysty (z przeskokiem)
CURSOR_LEAD = 0.75      # kursor rusza do gałki tyle przed t_pull

def clamp(x, a=0.0, b=1.0): return max(a, min(b, x))
def ease_out_cubic(x): x = clamp(x); return 1 - (1 - x) ** 3
def ease_in_cubic(x): x = clamp(x); return x ** 3
def ease_in_out(x): x = clamp(x); return x * x * (3 - 2 * x)
def ease_out_back(x, s=1.70158): x = clamp(x); return 1 + (s + 1) * (x - 1) ** 3 + s * (x - 1) ** 2
def spring(x, damp=5.0, freq=3.2):      # 0 -> 1 z gasnącym drganiem; x w [0,1]
    x = clamp(x); return 1 - math.exp(-damp * x) * math.cos(freq * 2 * math.pi * x) if x < 1 else 1.0

def lever_amount(t):
    """0 = wajcha w spoczynku (góra), 1 = wciśnięta do końca. Może lekko wyjść poza [0,1] (sprężyna)."""
    for s in SPINS:
        d = t - s["t_pull"]
        if d < 0 or d > LEVER_DOWN + LEVER_HOLD + LEVER_UP: continue
        if d < LEVER_DOWN: return ease_in_out(d / LEVER_DOWN)
        if d < LEVER_DOWN + LEVER_HOLD: return 1.0
        u = (d - LEVER_DOWN - LEVER_HOLD) / LEVER_UP      # powrót: ok. 0,14 s do góry, potem gasnące drganie
        return math.exp(-5.0 * u) * math.cos(2 * math.pi * 1.25 * u) * (1 - u ** 4)
    return 0.0

def current_spin(t):
    """Ostatni spin, którego t_pull <= t (albo None)."""
    cur = None
    for s in SPINS:
        if t >= s["t_pull"]: cur = s
    return cur
def win_window(s):
    """(t0, t1) całego pokazu wygranej spinu s albo None."""
    if not s.get("wins"): return None
    t0 = s["stops"][2] + WIN_DELAY
    return t0, t0 + s["win_len"]
def line_shows(s):
    """Pokazy po kolei: lista dict(sym, cells, line, t0, t1, k) – k = numer pokazu w spinie."""
    if not s.get("wins"): return []
    t0 = s["stops"][2] + WIN_DELAY; d = SHOW_SINGLE if len(s["wins"]) == 1 else SHOW_MULTI
    return [dict(w, t0=t0 + k * d, t1=t0 + (k + 1) * d, k=k) for k, w in enumerate(s["wins"])]
def total_window(s):
    """(t0, t1) fazy sumy (po wszystkich pokazach) albo None."""
    ww = win_window(s)
    if not ww: return None
    return ww[1] - TOTAL_LEN[s["tier"]], ww[1]
def active_show(t):
    """(spin, show) pokazu trwającego w chwili t albo (None, None)."""
    for s in SPINS:
        for sh in line_shows(s):
            if sh["t0"] <= t < sh["t1"]: return s, sh
    return None, None
def prev_grid(s):
    """Siatka widoczna przed spinem s (spoczynek przed 1. spinem)."""
    i = SPINS.index(s)
    return SPINS[i - 1]["grid"] if i > 0 else IDLE_GRID
IDLE_GRID = ["key", "blood", "crown", "soul", "skull", "hourglass", "blood", "seal", "key"]

def blit_rgba(img, spr, x, y, alpha=1.0):
    """Nakłada sprite RGBA (np.uint8 HxWx4 lub PIL) na img RGB uint8 w (x,y) = lewy górny róg, z przycięciem."""
    if isinstance(spr, Image.Image): spr = np.asarray(spr.convert("RGBA"))
    h, w = spr.shape[:2]; x = int(round(x)); y = int(round(y))
    x0, y0 = max(x, 0), max(y, 0); x1, y1 = min(x + w, img.shape[1]), min(y + h, img.shape[0])
    if x1 <= x0 or y1 <= y0: return img
    s = spr[y0 - y:y1 - y, x0 - x:x1 - x].astype(np.float32)
    a = s[..., 3:4] / 255.0 * alpha
    dst = img[y0:y1, x0:x1].astype(np.float32)
    img[y0:y1, x0:x1] = (dst * (1 - a) + s[..., :3] * a + 0.5).astype(np.uint8)
    return img

_KITS = {}
def load_kit(sym):
    """Moduł symbols/kits/<sym>/sym.py (animacje symbolu) albo None, gdy go nie ma lub się nie ładuje."""
    if sym in _KITS: return _KITS[sym]
    import importlib.util, sys, traceback
    p = os.path.join(MOCK, "symbols", "kits", sym, "sym.py"); m = None
    if os.path.exists(p):
        try:
            spec = importlib.util.spec_from_file_location("symkit_" + sym, p)
            m = importlib.util.module_from_spec(spec); sys.modules[spec.name] = m; spec.loader.exec_module(m)
        except Exception:
            traceback.print_exc(); m = None
    _KITS[sym] = m
    return m

def load_plate():
    """Panel bez drążka i gałki (lever/plate.png), a gdy go jeszcze nie ma - oryginał."""
    p = os.path.join(MOCK, "lever", "plate.png")
    return np.asarray(Image.open(p if os.path.exists(p) else SRC).convert("RGB")).copy()

FONT_SILK = os.path.join(REPO, "assets/fonts/BTSilkscreenPL.ttf")
FONT_BODY = os.path.join(REPO, "assets/fonts/PixelifySans-Variable.ttf")
FONT_DIGITS = os.path.join(REPO, "assets/fonts/BTBodyDigits.ttf")
