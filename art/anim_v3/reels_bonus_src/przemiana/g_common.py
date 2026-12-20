"""Wspólne stałe i narzędzia generatora animacji PRZEMIANY (zwykła maszyna <-> maszyna bonusowa B „Krwawy ołtarz”).
Układy współrzędnych:
  src  – źródło panelu 869x1810 (art/boczny.png, bonus_art/panel_B.png); 1 piksel grafiki (lp) = 3 px src
  gra  – panel w grze 519x1080 (skala 519/869), stoi na ekranie w x = 1401..1920
  c    – siatka 1/3 rozdzielczości gry: 173x360, skaluj x3 NEAREST (kurtyna, pęknięcia, finał)
Czas: t w sekundach od chwili zatrzymania bębnów z 3 czaszkami; taśmy mają 30 kl./s (klatka n = t*30).
"""
import os, sys, json, math
import numpy as np, cv2
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
SCR = os.environ.get('BT_BONUS_SCR') or os.path.normpath(HERE + '/../_wejscie')   # dawniej scratchpad sesji
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', '..'))
ART = SCR + '/bonus_art'
TMP = HERE + '/tmp'
OUT = HERE + '/tasmy'
for d in (TMP, OUT): os.makedirs(d, exist_ok=True)
sys.path.insert(0, HERE + '/lib')

W, H = 869, 1810
GW, GH = 519, 1080
CW, CH = 173, 360
K = GW / W
PANEL_X = 1401
FPS = 30
SLOTS = json.load(open(REPO + '/assets/ui/side_panel/v6/side-panel-slots.json'))

# ------------------------------------------------------------------ oś czasu WEJŚCIA (s)
T_EYES = 0.00      # czaszki na bębnach zapalają oczy (kolejno co 0.08 s)
T_FLY = 0.30       # trzy żary lecą do czaszki w łuku
T_ARCH = 0.50      # czaszka w łuku: rozbłysk oczu  (hit 1)
T_CRACK = 0.50     # pęknięcia żaru + drżenie
T_CUR = 0.90       # krew bucha z góry (hit 2) – kurtyna
T_FLASH = 2.15     # błysk końcowy (hit 3)
T_IN = 2.50        # koniec wejścia -> pętla spoczynku
N_IN = int(round(T_IN * FPS))          # 75 klatek
# ------------------------------------------------------------------ oś czasu POWROTU (s)
T_OUT = 1.20
T_DRAIN = 0.27     # start fali krwi spływającej w dół
N_OUT = int(round(T_OUT * FPS))        # 36 klatek

# ------------------------------------------------------------------ kurtyna (siatka c)
CUR_IN = dict(TF=0.60, PF=1.55, LAG=0.30, TG=0.55, PG=1.40, seed=7, drips=15, dlen=(8, 34), streak=0.14)
CUR_OUT = dict(TF=0.62, PF=1.30, LAG=0.13, TG=0.62, PG=1.30, seed=23, drips=19, dlen=(6, 26), streak=0.10)


def trail_time(yc):
    """Chwila (s od startu wejścia), w której górna krawędź kurtyny mija wiersz yc siatki c – wtedy odsłania się maszyna bonusowa."""
    p = CUR_IN
    return T_CUR + p['LAG'] + 0.035 + p['TG'] * (np.clip(np.asarray(yc, np.float32) / CH, 0, 1)) ** (1.0 / p['PG'])


# ------------------------------------------------------------------ kolory
def hexc(h): h = h.lstrip('#'); return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
BLOODC = [hexc(c) for c in ('#1c080b', '#2e0f13', '#5e1418', '#8c181b', '#b01d1d', '#d6453c', '#f08a70')]
FIREC = [hexc(c) for c in ('#6e1719', '#b8201f', '#e2571e', '#f59a2a', '#fbd35a', '#fff4c0')]
GOLDC = [hexc(c) for c in ('#35241a', '#64431f', '#93692b', '#c0963f', '#e4c877', '#fff4c0')]
VOID = hexc('#1b1a1d')
STONE = [hexc(c) for c in ('#231f29', '#342f3b', '#4a4350', '#6a6070')]


# ------------------------------------------------------------------ szum / rng
def smooth_noise(n, scale, rs, lo=0.0, hi=1.0):
    k = rs.rand(int(n / scale) + 3).astype(np.float32)
    x = np.arange(n) / scale
    i = x.astype(int); f = x - i; f = f * f * (3 - 2 * f)
    v = k[i] * (1 - f) + k[i + 1] * f
    return lo + (hi - lo) * v


def hash2(x, y, s=0):
    """Deterministyczny szum 0..1 z całkowitych współrzędnych."""
    h = (np.asarray(x, np.int64) * 374761393 + np.asarray(y, np.int64) * 668265263 + int(s) * 2147483647) & 0xffffffff
    h = (h ^ (h >> 13)) * 1274126177 & 0xffffffff
    return ((h ^ (h >> 16)) & 0xffff) / 65535.0


# ------------------------------------------------------------------ skalowanie
def src_to_game_rgba(a):
    """RGBA uint8 869x1810 (src) -> 519x1080 (gra), filtr AREA z premultiplikacją."""
    f = a.astype(np.float32); al = f[..., 3:4] / 255.0
    pm = np.concatenate([f[..., :3] * al, f[..., 3:4]], -1)
    r = cv2.resize(pm, (GW, GH), interpolation=cv2.INTER_AREA)
    al = np.maximum(r[..., 3:4], 1e-3) / 255.0
    out = np.concatenate([np.clip(r[..., :3] / al, 0, 255), r[..., 3:4]], -1)
    out[r[..., 3] < 6] = 0
    return (out + 0.5).astype(np.uint8)


def lp_to_game(lp_rgba, anchor_lp, rect_game):
    """Płótno w pikselach grafiki (lp), którego lewy górny róg leży w (ax,ay) lp panelu -> wycinek gry rect=(x0,y0,x1,y1)."""
    big = np.zeros((H + 6, W + 6, 4), np.uint8)
    up = np.repeat(np.repeat(lp_rgba, 3, 0), 3, 1)
    ax, ay = int(anchor_lp[0] * 3), int(anchor_lp[1] * 3)
    h = min(up.shape[0], big.shape[0] - ay); w = min(up.shape[1], big.shape[1] - ax)
    big[ay:ay + h, ax:ax + w] = up[:h, :w]
    g = src_to_game_rgba(big[:H, :W])
    x0, y0, x1, y1 = rect_game
    return g[y0:y1, x0:x1].copy()


def lp_free(lp_rgba):
    """Płótno lp niezależne od położenia w panelu (kotwica = środek) -> rozmiar gry (skala 3*K)."""
    up = np.repeat(np.repeat(lp_rgba, 3, 0), 3, 1)
    h, w = up.shape[:2]
    gw, gh = int(round(w * K)), int(round(h * K))
    f = up.astype(np.float32); al = f[..., 3:4] / 255.0
    pm = np.concatenate([f[..., :3] * al, f[..., 3:4]], -1)
    r = cv2.resize(pm, (gw, gh), interpolation=cv2.INTER_AREA)
    al = np.maximum(r[..., 3:4], 1e-3) / 255.0
    out = np.concatenate([np.clip(r[..., :3] / al, 0, 255), r[..., 3:4]], -1)
    out[r[..., 3] < 6] = 0
    return (out + 0.5).astype(np.uint8)


def c_up(a):
    return np.repeat(np.repeat(a, 3, 0), 3, 1)


# ------------------------------------------------------------------ atlas
MANIFEST = {}
MAN_PATH = HERE + '/tasmy.json'
if os.path.exists(MAN_PATH):
    MANIFEST.update(json.load(open(MAN_PATH)))


def save_strip(name, frames, **meta):
    """frames: lista RGBA uint8 o stałym rozmiarze -> atlas-siatka PNG + wpis w tasmy.json."""
    n = len(frames); fh, fw = frames[0].shape[:2]
    maxc = max(1, 4096 // fw)
    cols = min(n, maxc, max(1, int(math.ceil(math.sqrt(n * fh / fw)))))
    while (int(math.ceil(n / cols)) * fh) > 4096 and cols < maxc: cols += 1
    rows = int(math.ceil(n / cols))
    atlas = np.zeros((rows * fh, cols * fw, 4), np.uint8)
    for i, f in enumerate(frames):
        r, c = divmod(i, cols)
        atlas[r * fh:(r + 1) * fh, c * fw:(c + 1) * fw] = f
    assert atlas.shape[0] <= 4096 and atlas.shape[1] <= 4096, (name, atlas.shape)
    Image.fromarray(atlas, 'RGBA').save(OUT + '/%s.png' % name, optimize=True)
    e = dict(file='tasmy/%s.png' % name, frame=[fw, fh], frames=n, grid=[cols, rows], atlas=[cols * fw, rows * fh],
             mb=round(cols * fw * rows * fh * 4 / 1048576.0, 2))
    e.update(meta)
    MANIFEST[name] = e
    json.dump(MANIFEST, open(MAN_PATH, 'w'), indent=1, ensure_ascii=False)
    print('tasma %-18s %4dx%-4d x%-3d siatka %dx%d  %.1f MB' % (name, fw, fh, n, cols, rows, e['mb']))
    return e


def load_strip(name):
    e = MANIFEST[name]
    a = np.asarray(Image.open(HERE + '/' + e['file']).convert('RGBA'))
    fw, fh = e['frame']; cols = e['grid'][0]
    return [a[(i // cols) * fh:(i // cols + 1) * fh, (i % cols) * fw:(i % cols + 1) * fw] for i in range(e['frames'])]


def over(dst, src, x, y):
    """Nakłada RGBA src na dst (RGB lub RGBA, uint8) w (x,y) z przycięciem; w miejscu."""
    h, w = src.shape[:2]; H_, W_ = dst.shape[:2]
    x0, y0 = max(0, x), max(0, y); x1, y1 = min(W_, x + w), min(H_, y + h)
    if x1 <= x0 or y1 <= y0: return
    s = src[y0 - y:y1 - y, x0 - x:x1 - x]
    a = s[..., 3:4].astype(np.float32) / 255.0
    d = dst[y0:y1, x0:x1]
    d[..., :3] = (d[..., :3] * (1 - a) + s[..., :3] * a + 0.5).astype(np.uint8)
    if dst.shape[2] == 4:
        d[..., 3] = np.maximum(d[..., 3], s[..., 3])


def ease_out(x): x = min(max(x, 0.0), 1.0); return 1 - (1 - x) ** 3
def ease_in(x): x = min(max(x, 0.0), 1.0); return x * x
def clamp(x, a=0.0, b=1.0): return min(max(x, a), b)
