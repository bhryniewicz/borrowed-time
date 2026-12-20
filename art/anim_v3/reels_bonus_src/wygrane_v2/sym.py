"""Wygrane v2 – efekty per symbol bębna i tabliczka pola wygranych (Animator, 18.12.2026).

Części `reel_winfx_sym_<symbol>_*` i `reel_winfx_board_*` (kontrakt: README.md, sekcje „Efekty per symbol”
i „Pole wygranych”). Współrzędne części: środek pola bębna = (0, 0) w px ekranu (symbole mają display_scale 1).
`keyframes()` szkicuje kluczowe klatki pomysłów (tylko do arkusza – ruch w grze robi kod)."""
import math, os
import numpy as np, cv2
from PIL import Image, ImageDraw
from font import P, ramp

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '../../../..'))
SS = 8

SYMS = {  # symbol → plik bazowy (do szkicu)
    'blood': 'assets/ui/reels/sym_blood.png', 'soul': 'assets/ui/reels/sym_soul.png', 'skull': 'assets/ui/reels/sym_skull.png',
    'key': 'assets/ui/reels/sym_key.png', 'crown': 'assets/ui/reels/sym_crown.png', 'hourglass': 'assets/ui/reels/sym_hourglass.png',
    'seal': 'assets/ui/reels/sym_seal.png', 'survivor': 'assets/ui/reels/sym_survivor.png',
    'big_blood': 'assets/ui/reels/bonus/sym_big_blood.png', 'big_souls': 'assets/ui/reels/bonus/sym_big_souls.png',
    'big_sand': 'assets/ui/reels/bonus/sym_big_sand.png', 'schematic': 'assets/ui/reels/bonus/sym_schematic.png',
    'jackpot': 'assets/ui/reels/bonus/sym_jackpot.png', 'scar': 'assets/ui/reels/bonus/sym_scar.png',
}
# punkty charakterystyczne (px od środka pola, zmierzone na PNG symboli)
SKULL_EYES = [(-16, -5), (9, -4)]
JACKPOT_EYES = [(-11, 4), (9, 4)]
CROWN_TIPS = [(-30, -20), (-15, -26), (0, -30), (15, -26), (30, -20)]
SURVIVOR_HALO = (0, -36)
HOURGLASS_NECK = (0, 0)


class Canvas:
    """Maska nadpróbkowana; (0, 0) = środek pola → piksel (ax, ay)."""
    def __init__(self, w, h, ax, ay):
        self.w, self.h, self.ax, self.ay = w, h, ax, ay
        self.im = Image.new('L', (w * SS, h * SS)); self.d = ImageDraw.Draw(self.im)

    def p(self, x, y): return ((x + self.ax) * SS, (y + self.ay) * SS)
    def poly(self, pts, v=255): self.d.polygon([self.p(*q) for q in pts], fill=v)
    def ell(self, x, y, rx, ry, v=255): self.d.ellipse([self.p(x - rx, y - ry), self.p(x + rx, y + ry)], fill=v)
    def line(self, pts, wd, v=255): self.d.line([self.p(*q) for q in pts], fill=v, width=max(1, int(wd * SS)), joint='curve')
    def arc(self, x, y, r, a0, a1, wd, v=255): self.d.arc([self.p(x - r, y - r), self.p(x + r, y + r)], a0, a1, fill=v, width=int(wd * SS))
    def mask(self): return np.asarray(self.im.resize((self.w, self.h), Image.BOX), np.float32) / 255.0


def drip(c, x, y0, length, wd, bulb=1.25):
    """Zaciek: pasek zwężający się ku górze z kroplą na dole."""
    c.poly([(x - wd * 0.35, y0), (x + wd * 0.35, y0), (x + wd * 0.5, y0 + length), (x - wd * 0.5, y0 + length)])
    c.ell(x, y0 + length, wd * 0.5 * bulb, wd * 0.62 * bulb)


def order_tex(w, h, ax, ay, strokes, blur=0.0):
    """Pęknięcie/szczelina z kanałem kolejności: strokes = [(punkty, grubość, order0, order1)] → RGBA (R = kolejność, A = pokrycie)."""
    cov = np.zeros((h * 4, w * 4), np.uint8); order = np.full((h, w), 255, np.uint8)
    for pts, th, o0, o1 in sorted(strokes, key=lambda s: -s[2]):
        pts = np.asarray(pts, np.float32) + (ax, ay)
        n = len(pts)
        for j in range(n - 1):
            o = o0 + (o1 - o0) * j / max(1, n - 2)
            a, b = pts[j], pts[j + 1]
            cv2.line(cov, (int(a[0] * 4 * 16), int(a[1] * 4 * 16)), (int(b[0] * 4 * 16), int(b[1] * 4 * 16)), 255,
                     max(1, int(th * 4)), cv2.LINE_AA, 4)
            cv2.line(order, (int(a[0]), int(a[1])), (int(b[0]), int(b[1])), int(round(o * 254)), int(th) + 3, cv2.LINE_8)
    A = cv2.resize(cov.astype(np.float32) / 255, (w, h), interpolation=cv2.INTER_AREA)
    if blur: A = np.clip(cv2.GaussianBlur(A, (0, 0), blur) * 1.6, 0, 1)
    wide = order.copy()
    for _ in range(4): wide = cv2.erode(wide, np.ones((5, 5), np.uint8))
    R = np.where(order < 255, order, wide).astype(np.float32) / 255
    return np.stack([R, np.zeros_like(R), np.zeros_like(R), A], -1)


def jag(rng, a, b, n, amp):
    a = np.array(a, np.float32); b = np.array(b, np.float32); d = b - a; nr = np.array([-d[1], d[0]]) / (np.linalg.norm(d) + 1e-6)
    return [tuple(a + d * t + nr * (rng.uniform(-amp, amp) if 0 < t < 1 else 0)) for t in np.linspace(0, 1, n)]


# ------------------------------------------------------------------ części per symbol
def build(save_mask, save_rgba, reg):
    rng = np.random.default_rng(40)
    def M(key, w, h, ax, ay, fn, tint, note, blend='mix', blur=0.0, sym=None):
        c = Canvas(w, h, ax, ay); fn(c); m = c.mask()
        if blur:
            m = np.maximum(m, np.clip(cv2.GaussianBlur(m, (0, 0), blur) * 1.3, 0, 1) * 0.75)
        rel = 'sym/%s.png' % key
        save_mask(rel, m)
        reg('sym_' + key, rel, (w, h), anchor=(ax, ay), tint=tint, blend=blend, note=note + '; zaczep = środek pola bębna', symbol=sym)

    def O(key, w, h, ax, ay, strokes, tint, note, blend='mix', blur=0.0, sym=None):
        rel = 'sym/%s.png' % key
        sz = save_rgba(rel, order_tex(w, h, ax, ay, strokes, blur))
        reg('sym_' + key, rel, sz, anchor=(ax, ay), tint=tint, blend=blend, sym=sym, channels='R=order A=coverage',
            note=note + '; R = kolejność odsłaniania 0..1, A = pokrycie (RGB to dane); zaczep = środek pola bębna')

    # 1. Krew – kropla pęka koroną i ścieka po polu
    def corona(c):
        for i in range(14):
            a = -math.pi + i / 13 * math.pi + rng.uniform(-0.08, 0.08)
            r0, r1 = 16, rng.uniform(38, 62); wd = rng.uniform(4, 7)
            ca, sa = math.cos(a), math.sin(a)
            c.poly([(ca * r0 - sa * wd, sa * r0 + ca * wd), (ca * r1, sa * r1), (ca * r0 + sa * wd, sa * r0 - ca * wd)])
            c.ell(ca * (r1 + 3), sa * (r1 + 3), wd * 0.45, wd * 0.45)
        c.ell(0, 0, 22, 13)
    M('blood_corona', 140, 90, 70, 70, corona, 'blood → scab', 'korona rozbryzgu (wachlarz kolców w górę od środka kropli); rośnie skalą 0,3 → 1', sym='blood')
    def bdrips(c):
        for x, L, w in ((-22, 70, 7), (-9, 104, 9), (4, 58, 6), (16, 92, 8), (27, 46, 5)):
            drip(c, x, 0, L, w)
        c.ell(0, 0, 34, 8)
    M('blood_drips', 90, 150, 45, 20, bdrips, 'blood → scab', 'zacieki spływające po polu w dół (5 strug); odsłaniaj z góry: shader `uv.y < progress` albo region', sym='blood')

    # 2. Dusza – duch wyrywa się w górę i rozwiewa w zieloną mgłę
    def trail(c):
        for t in np.linspace(0, 1, 120):
            c.ell(math.sin(t * 10) * 6 * t, 30 - t * 143, 14 * (1 - t) + 2, 14 * (1 - t) + 2)
    M('soul_trail', 90, 190, 45, 150, trail, 'grace / grace-dark', 'smuga ducha (falujący ogon w górę); przesuwaj UV fx_noise, alfa ≤ 0,6', blur=5, sym='soul')
    def wail(c):
        c.ell(0, 0, 13, 17); c.ell(-7, -6, 3, 4, 0); c.ell(7, -6, 3, 4, 0); c.ell(0, 7, 4, 6, 0)
    M('soul_wail', 40, 46, 20, 23, wail, 'grace-dark', 'maska „krzyczącej twarzy” – echo wyrwane z ducha (skala 1 → 2,2, zanik)', blur=1.2, sym='soul')

    # 3. Czaszka – zapalają się oczodoły, pęka czaszka od czoła
    def eyes(c):
        for x, y in SKULL_EYES: c.ell(x, y, 6.5, 7.5)
    M('skull_eyes', 80, 60, 40, 30, eyes, 'alarm (rdzeń) / blood (poświata add)', 'oczodoły czaszki – rozpalenie (rdzeń mix alarm → bone-shade, poświata tej samej maski rozmyta add)', blur=4, sym='skull')
    r2 = np.random.default_rng(7)
    strokes = [(jag(r2, (2, -34), (-4, -12), 6, 3), 2.0, 0.0, 0.55), (jag(r2, (-4, -12), (-12, -1), 4, 2), 1.4, 0.55, 1.0),
               (jag(r2, (-1, -24), (12, -15), 4, 2), 1.2, 0.3, 0.8), (jag(r2, (-3, -17), (-16, -24), 4, 2), 1.0, 0.45, 0.9)]
    O('skull_crack', 80, 80, 40, 44, strokes, 'ink (szczelina) / alarm (żar)', 'pęknięcie czaszki od czoła ku oczodołowi', sym='skull')

    # 4. Klucz – za kluczem otwiera się dziurka, klucz obraca się w zamku, rdza się sypie
    def hole(c):
        c.ell(0, -10, 14, 14); c.poly([(-9, -2), (9, -2), (15, 30), (-15, 30)])
    M('key_hole', 70, 90, 35, 40, hole, 'void-deep', 'sylwetka dziurki od klucza za symbolem (otchłań)', sym='key')
    def hole_rim(c):
        c.ell(0, -10, 18, 18); c.poly([(-12, -2), (12, -2), (19, 34), (-19, 34)])
        c.ell(0, -10, 14, 14, 0); c.poly([(-9, -2), (9, -2), (15, 30), (-15, 30)], 0)
    M('key_hole_rim', 70, 90, 35, 40, hole_rim, 'blood → alarm', 'żarząca się krawędź dziurki (add)', blend='add', blur=3, sym='key')

    # 5. Korona – krwawi z ostrzy, za nią cierniowa aureola
    def cdrips(c):
        for (x, y), L in zip(CROWN_TIPS, (34, 52, 66, 46, 30)):
            drip(c, x, y, L, 5)
    M('crown_drips', 90, 130, 45, 40, cdrips, 'blood → scab', 'krew spływa z 5 ostrzy korony (odsłanianie z góry)', sym='crown')
    def thorns(c):
        for i in range(18):
            a = i / 18 * 2 * math.pi; ca, sa = math.cos(a), math.sin(a)
            r0, r1, wd = 40, 40 + (14 if i % 2 else 22), 3.2
            c.poly([(ca * r0 - sa * wd, sa * r0 + ca * wd), (ca * r1, sa * r1), (ca * r0 + sa * wd, sa * r0 - ca * wd)])
        c.arc(0, 0, 42, 0, 360, 4)
    M('crown_thorns', 140, 140, 70, 70, thorns, 'scab / scab-dark', 'cierniowa aureola za koroną (obrót 20°/s, skala 0,7 → 1)', sym='crown')

    # 6. Klepsydra – obraca się, przesypuje żar
    def stream(c):
        for y in range(0, 64, 4):
            c.ell(math.sin(y * 0.6) * 0.8, y + 2, 1.8, 2.4)
    M('hourglass_stream', 12, 64, 6, 0, stream, 'alarm → blood', 'strużka żaru (kafel pionowy, przesuwaj UV w dół 120 px/s), od szyjki w dół', blend='add', blur=1.0, sym='hourglass')
    def heap(c):
        c.poly([(-20, 0), (-10, -6), (0, -11), (10, -6), (20, 0)]); c.ell(0, 0, 20, 3)
    M('hourglass_heap', 50, 20, 25, 15, heap, 'alarm → blood → scab', 'kopczyk żaru w dolnej bańce (skala Y 0 → 1), zaczep = podstawa kopczyka (0, +24)', blend='add', blur=1.5, sym='hourglass')

    # 7. Pieczęć – lak topi się i spływa, odcisk pieczęci uderza falą
    def melt(c):
        c.ell(0, 0, 30, 10)
        for x, L, w in ((-24, 22, 8), (-12, 44, 10), (2, 30, 9), (15, 52, 11), (26, 18, 7)):
            drip(c, x, 0, L, w, 1.15)
    M('seal_melt', 80, 100, 40, 28, melt, 'blood → scab', 'topiący się lak spływa spod pieczęci (zaczep = środek pola; lak od y +28)', sym='seal')
    def sigil(c):
        c.arc(0, 0, 44, 0, 360, 4); c.arc(0, 0, 34, 0, 360, 1.6)
        for i in range(8):
            a = i / 8 * 2 * math.pi + math.pi / 8
            c.line([(math.cos(a) * 34, math.sin(a) * 34), (math.cos(a) * 44, math.sin(a) * 44)], 2.2)
        for i in range(3):
            a = -math.pi / 2 + i * 2 * math.pi / 3
            c.poly([(math.cos(a) * 26, math.sin(a) * 26), (math.cos(a + 0.25) * 16, math.sin(a + 0.25) * 16),
                    (math.cos(a - 0.25) * 16, math.sin(a - 0.25) * 16)])
    M('seal_sigil', 100, 100, 50, 50, sigil, 'scab / blood', 'odcisk pieczęci (pierścień z karbami) – uderzenie: skala 1,6 → 1, potem fala jak fx_ring', sym='seal')

    # 8. Ocalony – aureola rozbłyska, łańcuchy pękają
    def halo(c):
        c.arc(SURVIVOR_HALO[0], SURVIVOR_HALO[1], 16, 0, 360, 4)
    M('survivor_halo', 70, 70, 35, 71, halo, 'grace (łaska)', 'rozbłysk aureoli nad głową (add, skala 1 → 1,3)', blend='add', blur=4, sym='survivor')
    def rays(c):
        for i in range(12):
            a = -math.pi / 2 + (i - 5.5) * 0.2; ca, sa = math.cos(a), math.sin(a); wd = 2.2 if i % 2 else 4.0
            hx, hy = SURVIVOR_HALO
            c.poly([(hx + ca * 18, hy + sa * 18), (hx + ca * 92 - sa * wd, hy + sa * 92 + ca * wd), (hx + ca * 92 + sa * wd, hy + sa * 92 - ca * wd)])
    M('survivor_rays', 180, 140, 90, 136, rays, 'grace / bone-shade', 'promienie łaski w górę z aureoli (alfa ≤ 0,5)', blur=4, sym='survivor')

    # 9. Kielich krwi (bonus) – przelewa się przez krawędź
    def overflow(c):
        c.ell(0, -22, 24, 6)
        for x, L, w in ((-23, 40, 6), (-16, 64, 8), (17, 58, 7), (24, 34, 5)):
            drip(c, x, -22, L, w)
    M('big_blood_overflow', 70, 110, 35, 40, overflow, 'blood → scab', 'krew przelewa się przez krawędź kielicha (od y −22) i spływa po czaszy', sym='big_blood')

    # 10. Latarnia dusz (bonus) – bucha zielonym płomieniem
    def flame(c):
        c.poly([(-12, 0), (-14, -18), (-6, -34), (-8, -52), (0, -78), (6, -50), (12, -36), (14, -16), (10, 0)])
        c.ell(0, -2, 12, 7)
    M('big_souls_flame', 40, 90, 20, 50, flame, 'grace → grace-dark', 'jęzor płomienia z daszka latarni (od y −30): skala Y 0 → 1,2 → 1, falowanie fx_noise', blur=2, sym='big_souls')

    # 11. Worek piasku (bonus) – rozpruwa się, sypie piasek
    r3 = np.random.default_rng(9)
    O('big_sand_tear', 60, 40, 30, 20, [(jag(r3, (-18, 4), (18, 8), 9, 4), 3.0, 0.0, 1.0)], 'void-deep / scab', 'rozprucie worka (zygzak w poprzek, od lewej)', sym='big_sand')
    def pour(c):
        c.poly([(-10, 0), (10, 0), (22, 70), (-22, 70)])
    M('big_sand_pour', 50, 80, 25, -14, pour, 'flesh / bone-shade', 'struga piasku z rozprucia (od y +14), alfa × fx_noise przesuwany w dół', blur=3, sym='big_sand')

    # 12. Schemat (bonus) – linie planu rozżarzają się jak wypalane
    r4 = np.random.default_rng(11)
    st = []
    st.append(([(math.cos(a) * 12 - 6, math.sin(a) * 12 - 4) for a in np.linspace(0, 2 * math.pi, 20)], 1.2, 0.0, 0.4))
    st.append(([(-26, 14), (-6, 14), (-6, -4)], 1.2, 0.2, 0.5))
    st.append(([(6, -16), (26, -16), (26, 10), (8, 18)], 1.2, 0.4, 0.8))
    for i in range(6):
        a = i / 6 * 2 * math.pi
        st.append(([(-6 + math.cos(a) * 12, -4 + math.sin(a) * 12), (-6 + math.cos(a) * 17, -4 + math.sin(a) * 17)], 1.4, 0.4, 0.5))
    st.append((jag(r4, (-24, -22), (20, 22), 7, 2), 0.9, 0.6, 1.0))
    O('schematic_lines', 70, 64, 35, 32, st, 'alarm → blood (żar, add)', 'linie planu wypalane w pergaminie (koło zębate, prowadnice)', blend='add', blur=0.8, sym='schematic')
    def burn(c):
        c.d.rectangle([c.p(-34, -30), c.p(34, 30)], outline=255, width=6 * SS)
    M('schematic_burn', 80, 72, 40, 36, burn, 'scab-dark → alarm (brzeg)', 'tlący się brzeg pergaminu (maska ramki; brzeg × fx_noise)', blur=3, sym='schematic')

    # 13. Jackpot – oczy buchają płomieniem, korona strzela promieniami
    def jeyes(c):
        for x, y in JACKPOT_EYES:
            c.poly([(x - 5, y + 3), (x - 6, y - 6), (x - 2, y - 14), (x, y - 26), (x + 3, y - 13), (x + 6, y - 5), (x + 5, y + 3)])
            c.ell(x, y, 5, 4)
    M('jackpot_eyes', 60, 60, 30, 40, jeyes, 'alarm → blood', 'płomienie z oczodołów (w górę, falowanie fx_noise)', blend='add', blur=2.5, sym='jackpot')
    def jrays(c):
        for i in range(16):
            a = i / 16 * 2 * math.pi; ca, sa = math.cos(a), math.sin(a); L = 110 if i % 2 else 80; wd = 7 if i % 2 else 4
            c.poly([(0, 0), (ca * L - sa * wd, sa * L + ca * wd), (ca * L + sa * wd, sa * L - ca * wd)])
    M('jackpot_rays', 220, 220, 110, 110, jrays, 'scab / blood', 'wachlarz 16 promieni za czaszką (obrót 14°/s; alfa × radialny zanik w shaderze)', blur=2, sym='jackpot')

    # 14. Blizna (bonus) – rozchodzi się, szwy pękają, krwawi
    r5 = np.random.default_rng(13)
    O('scar_open', 100, 100, 50, 50, [(jag(r5, (-30, 30), (32, -32), 12, 2.5), 4.0, 0.0, 1.0)], 'ink (szczelina) / blood (brzegi)',
      'rozchodząca się blizna po przekątnej (od dołu-lewej)', sym='scar')
    def stitch(c): c.line([(-4, 0), (4, 0)], 2.2)
    M('scar_stitch', 12, 6, 6, 3, stitch, 'bone-shade / flesh-dark', 'pęknięty szew – cząsteczka (odpryskuje w bok od szczeliny)', sym='scar')


# ------------------------------------------------------------------ pole wygranych (tabliczka u góry)
def board(strong):
    W_, H_ = 760, 170          # tekstura; tabliczka 720×150 + margines 20 na ostrza i cień
    ox, oy = 20, 0
    c = Canvas(W_, H_, 0, 0)
    def L(fn):
        cc = Canvas(W_, H_, 0, 0); fn(cc); return cc.mask()
    outer = [(ox, oy), (ox + 720, oy), (ox + 690, oy + 150), (ox + 30, oy + 150)]
    inner = [(ox + 18, oy + 10), (ox + 702, oy + 10), (ox + 676, oy + 138), (ox + 44, oy + 138)]
    m_out = L(lambda k: (k.poly(outer), k.poly([(ox + 4, oy + 60), (ox - 14, oy + 75), (ox + 10, oy + 92)]),
                         k.poly([(ox + 716, oy + 60), (ox + 734, oy + 75), (ox + 710, oy + 92)])))
    m_in = L(lambda k: k.poly(inner))
    rgba = np.zeros((H_, W_, 4), np.float32)
    def lay(col, a):
        a = np.clip(a, 0, 1)[..., None]; rgba[..., :3] = rgba[..., :3] * (1 - a) + col * a; rgba[..., 3:4] = rgba[..., 3:4] * (1 - a) + a
    Y = np.repeat(np.linspace(0, 1, H_, dtype=np.float32)[:, None], W_, 1)
    X = np.repeat(np.linspace(0, 1, W_, dtype=np.float32)[None, :], H_, 0)
    sh = cv2.GaussianBlur(np.roll(m_out, (6, 4), (0, 1)), (0, 0), 5)
    lay(P['void-deep'], sh * 0.8)
    lay(P['void-deep'], cv2.dilate(m_out, np.ones((5, 5), np.uint8)))
    rim = ramp(Y, [(0, 'blood' if strong else 'scab'), (0.5, 'scab'), (1, 'scab-dark')])
    lay(rim, m_out)
    # kamień ramy: szum + rysy
    rng = np.random.default_rng(21 if strong else 20)
    n = cv2.resize(rng.random((H_ // 6, W_ // 6)).astype(np.float32), (W_, H_), interpolation=cv2.INTER_CUBIC)
    lay(P['scab-deep'], m_out * np.clip((n - 0.55) * 2, 0, 1) * 0.7)
    lay(P['void-deep'], cv2.dilate(m_in, np.ones((5, 5), np.uint8)))
    # nisza: głęboko w czerń, światło z góry (żarówka) – bordo u góry
    inside = ramp(Y, [(0.05, 'scab-deep'), (0.45, 'void-deep'), (0.85, 'ink')])
    lay(inside, m_in)
    vig = np.clip(np.abs(X - 0.5) * 2, 0, 1) ** 2
    lay(P['ink'], m_in * vig * 0.6)
    top_light = np.exp(-((X - 0.5) / 0.28) ** 2) * np.clip(1 - (Y - 0.06) / 0.35, 0, 1)
    lay(P['scab'] if strong else P['scab-dark'], m_in * top_light * (0.55 if strong else 0.45))
    # rysy w niszy
    cr = np.zeros((H_ * 4, W_ * 4), np.uint8)
    for _ in range(14 if strong else 7):
        x0, y0 = rng.uniform(40, 720), rng.uniform(15, 140); pts = [(x0, y0)]
        a = rng.uniform(0, 2 * math.pi)
        for _ in range(rng.integers(3, 8)):
            a += rng.normal(0, 0.5); pts.append((pts[-1][0] + math.cos(a) * 9, pts[-1][1] + math.sin(a) * 9))
        q = (np.array(pts) * 4 * 16).astype(np.int32)
        cv2.polylines(cr, [q], False, 255, 4, cv2.LINE_AA, 4)
    crm = cv2.resize(cr.astype(np.float32) / 255, (W_, H_), interpolation=cv2.INTER_AREA) * m_in
    lay(P['ink'], crm * 0.9)
    if strong:
        lay(P['blood'], np.clip(cv2.GaussianBlur(crm, (0, 0), 2.5) * 2.5, 0, 1) * 0.6 * m_in)
    # nity w narożnikach
    for x, y in ((ox + 22, oy + 22), (ox + 698, oy + 22), (ox + 48, oy + 128), (ox + 672, oy + 128)):
        k = Canvas(W_, H_, 0, 0); k.ell(x - 4, y, 5, 5); m = k.mask()
        lay(P['void-deep'], cv2.dilate(m, np.ones((3, 3), np.uint8))); lay(P['panel'], m)
        k = Canvas(W_, H_, 0, 0); k.ell(x - 5.5, y - 1.5, 1.6, 1.6); lay(P['flesh-dark'], k.mask())
    # mocna: zacieki krwi z górnej krawędzi do niszy
    if strong:
        k = Canvas(W_, H_, 0, 0)
        for x in rng.uniform(60, 700, 11):
            drip(k, x, 2, rng.uniform(14, 52), rng.uniform(4, 8))
        dm = k.mask()
        lay(P['void-deep'], cv2.dilate(dm, np.ones((3, 3), np.uint8)) * 0.8)
        lay(ramp(Y, [(0, 'blood'), (0.3, 'scab'), (0.5, 'scab-dark')]), dm)
        k = Canvas(W_, H_, 0, 0)
        for x in rng.uniform(60, 700, 11): k.ell(x - 1, 5, 1.2, 3)
        lay(P['alarm'], k.mask() * 0.6)
    # górna krawędź (światło z góry) – cienka kość
    edge = np.clip(m_out - np.roll(m_out, 2, 0), 0, 1)
    lay(P['flesh-dark'] if not strong else P['bone-shade'], edge * 0.5)
    return rgba


BOARD_SLOTS = {'shout': [380, 62], 'amount': [380, 124], 'size': [720, 150], 'anchor_top': [380, 0]}


def build_board(save_rgba, reg):
    for key, strong, desc in (('board', False, 'pole wygranych u góry ekranu – nisza w kamieniu, rama bordo, nity'),
                              ('board_strong', True, 'pole wygranych, wersja mocna („2 linie naraz”): krew spływa z ramy, żar w rysach, jaśniejsza krawędź')):
        rgba = board(strong)
        sz = save_rgba(key + '.png', rgba)
        reg(key, key + '.png', sz, anchor=(380, 0), slots=dict(BOARD_SLOTS),
            note=desc + '; tabliczka 720×150 w teksturze 760×170 (margines na ostrza i cień); zaczep środek-góra; slots: środek okrzyku i kwoty (px tekstury)')


# ------------------------------------------------------------------ szkice klatek kluczowych (arkusz)
def _sym_img(k):
    a = np.asarray(Image.open(os.path.join(ROOT, SYMS[k])).convert('RGBA'), np.float32) / 255
    return a


def _load(out_dir, key):
    return np.asarray(Image.open(os.path.join(out_dir, 'sym', key + '.png')).convert('RGBA'), np.float32) / 255


def _over(cv, rgba, cx, cy, ax, ay, alpha=1.0, color=None, sx=1.0, sy=1.0, rot=0.0, add=False, order=None):
    """Nakłada część na płótno szkicu: zaczep (ax, ay) w punkt (cx, cy); color – barwa białej maski."""
    a = rgba.copy()
    if order is not None:      # odsłanianie wg kanału R
        a[..., 3] *= np.clip((order - a[..., 0]) / 0.05, 0, 1)
    h, w = a.shape[:2]
    R = cv2.getRotationMatrix2D((0, 0), rot, 1.0)
    A = np.diag([sx, sy]) @ R[:, :2]; t = np.array([cx, cy]) - A @ np.array([ax, ay]); Mx = np.hstack([A, t[:, None]])
    H_, W_ = cv.shape[:2]
    pm = a.copy(); pm[..., :3] *= pm[..., 3:4]
    wp = cv2.warpAffine(pm, Mx, (W_, H_), flags=cv2.INTER_LINEAR, borderValue=0)
    al = np.clip(wp[..., 3:4] * alpha, 0, 1)
    col = np.broadcast_to(P[color], wp[..., :3].shape) if color else wp[..., :3] / np.maximum(wp[..., 3:4], 1e-5)
    if add:
        cv[...] = np.clip(cv + col * al, 0, 1)
    else:
        cv[...] = cv * (1 - al) + col * al


def keyframes(out_dir, cell=130):
    """Dla każdego symbolu 3 szkice (wejście – szczyt – wybrzmienie) → lista (symbol, [klatki RGB])."""
    res = []
    C = cell / 2
    base = {k: _sym_img(k) for k in SYMS}
    def bg():
        c = np.zeros((cell, cell, 3), np.float32); c[:] = P['void-2']
        c[int(C - 51):int(C + 51), int(C - 45):int(C + 45)] = P['panel'] * 0.55 + P['void-2'] * 0.45
        return c
    def sym(cv, k, s=1.0, rot=0.0, dy=0.0, alpha=1.0, tint=None, tint_a=0.0):
        im = base[k]; h, w = im.shape[:2]
        if tint_a > 0:
            im = im.copy(); im[..., :3] = im[..., :3] * (1 - tint_a) + P[tint] * tint_a
        _over(cv, im, C, C + dy, w / 2, h / 2, alpha, sx=s, sy=s, rot=rot)
    def part(cv, key, a=1.0, col=None, sx=1.0, sy=1.0, rot=0.0, add=False, order=None, dx=0.0, dy=0.0):
        m = _load(out_dir, key); meta_anchor = SK[key]
        _over(cv, m, C + dx, C + dy, meta_anchor[0], meta_anchor[1], a, col, sx, sy, rot, add, order)
    def glow(cv, x, y, r, col, a):
        Y, X = np.mgrid[0:cell, 0:cell].astype(np.float32)
        g = np.exp(-(((X - C - x) ** 2 + (Y - C - y) ** 2) / (2 * r * r))) * a
        cv[...] = np.clip(cv + P[col] * g[..., None], 0, 1)
    def reveal_y(key, p):
        m = _load(out_dir, key).copy(); ay = SK[key][1]; h = m.shape[0]
        cut = int(ay + (h - ay) * p); m[cut:, :, 3] = 0; return m

    plans = {
        'blood': [lambda c: (sym(c, 'blood', 1.15, dy=4), part(c, 'blood_corona', 0.9, 'blood', 0.4, 0.4)),
                  lambda c: (part(c, 'blood_corona', 1.0, 'blood', 1.0, 1.0), sym(c, 'blood', 0.9, tint='alarm', tint_a=0.3), glow(c, 0, 0, 22, 'blood', 0.5)),
                  lambda c: (sym(c, 'blood'), _over(c, reveal_y('blood_drips', 0.9), C, C + 10, 45, 20, 1.0, 'scab'))],
        'soul': [lambda c: (sym(c, 'soul', 1.05), glow(c, 0, 0, 24, 'grace-dark', 0.4)),
                 lambda c: (part(c, 'soul_trail', 0.55, 'grace-dark', dy=-8), sym(c, 'soul', 1.0, dy=-22, alpha=0.85), part(c, 'soul_wail', 0.5, 'grace-dark', 1.6, 1.6, dy=-30)),
                 lambda c: (sym(c, 'soul', 0.95, alpha=0.6), part(c, 'soul_trail', 0.3, 'grace-dark', dy=-30))],
        'skull': [lambda c: (sym(c, 'skull', 1.08), part(c, 'skull_eyes', 0.5, 'blood', add=True)),
                  lambda c: (sym(c, 'skull', 1.0), part(c, 'skull_eyes', 0.9, 'alarm'), part(c, 'skull_eyes', 0.9, 'blood', 1.5, 1.5, add=True), part(c, 'skull_crack', 1.0, 'ink', order=0.6)),
                  lambda c: (sym(c, 'skull', 1.0), part(c, 'skull_eyes', 0.8, 'blood'), part(c, 'skull_crack', 1.0, 'ink', order=1.0))],
        'key': [lambda c: (part(c, 'key_hole', 0.6, 'void-deep', 0.6, 0.6), sym(c, 'key', 1.05)),
                lambda c: (part(c, 'key_hole', 1.0, 'void-deep', 1.1, 1.1), part(c, 'key_hole_rim', 0.9, 'blood', 1.1, 1.1, add=True), sym(c, 'key', 1.0, rot=-45)),
                lambda c: (part(c, 'key_hole', 0.9, 'void-deep', 1.1, 1.1), part(c, 'key_hole_rim', 0.5, 'scab', 1.1, 1.1, add=True), sym(c, 'key', 0.95, rot=-90))],
        'crown': [lambda c: (part(c, 'crown_thorns', 0.6, 'scab', 0.7, 0.7), sym(c, 'crown', 1.1)),
                  lambda c: (part(c, 'crown_thorns', 1.0, 'scab', 1.0, 1.0, rot=10), sym(c, 'crown', 1.0), _over(c, reveal_y('crown_drips', 0.45), C, C, 45, 40, 1, 'blood')),
                  lambda c: (part(c, 'crown_thorns', 0.7, 'scab-dark', 1.0, 1.0, rot=20), sym(c, 'crown', 1.0), _over(c, reveal_y('crown_drips', 1.0), C, C, 45, 40, 1, 'scab'))],
        'hourglass': [lambda c: (sym(c, 'hourglass', 1.05, rot=90)),
                      lambda c: (sym(c, 'hourglass', 1.0, rot=180), part(c, 'hourglass_stream', 0.9, 'alarm', 1, 0.4, add=True), part(c, 'hourglass_heap', 0.8, 'alarm', 1, 0.5, add=True, dy=24), glow(c, 0, 18, 14, 'blood', 0.5)),
                      lambda c: (sym(c, 'hourglass', 1.0, rot=180), part(c, 'hourglass_stream', 0.6, 'blood', 1, 0.4, add=True), part(c, 'hourglass_heap', 1.0, 'blood', add=True, dy=24))],
        'seal': [lambda c: (part(c, 'seal_sigil', 0.5, 'blood', 1.6, 1.6), sym(c, 'seal', 1.15)),
                 lambda c: (part(c, 'seal_sigil', 1.0, 'blood'), sym(c, 'seal', 1.0), glow(c, 0, 0, 30, 'blood', 0.35)),
                 lambda c: (part(c, 'seal_sigil', 0.4, 'scab'), sym(c, 'seal', 0.98, dy=3), _over(c, reveal_y('seal_melt', 1.0), C, C, 40, 28, 1, 'blood'))],
        'survivor': [lambda c: (sym(c, 'survivor', 1.03), part(c, 'survivor_halo', 0.6, 'grace', add=True)),
                     lambda c: (part(c, 'survivor_rays', 0.45, 'grace-dark'), sym(c, 'survivor', 1.0), part(c, 'survivor_halo', 1.0, 'grace', 1.25, 1.25, add=True)),
                     lambda c: (part(c, 'survivor_rays', 0.2, 'grace-dark'), sym(c, 'survivor', 1.0, dy=-3), part(c, 'survivor_halo', 0.6, 'grace', add=True))],
        'big_blood': [lambda c: (sym(c, 'big_blood', 1.06), glow(c, 0, -22, 14, 'blood', 0.4)),
                      lambda c: (sym(c, 'big_blood', 1.0), _over(c, reveal_y('big_blood_overflow', 0.5), C, C, 35, 40, 1, 'blood')),
                      lambda c: (sym(c, 'big_blood', 1.0), _over(c, reveal_y('big_blood_overflow', 1.0), C, C, 35, 40, 1, 'scab'))],
        'big_souls': [lambda c: (sym(c, 'big_souls', 1.05), glow(c, 0, 0, 20, 'grace-dark', 0.5)),
                      lambda c: (part(c, 'big_souls_flame', 0.9, 'grace', 1, 1.2, dy=-30), sym(c, 'big_souls', 1.0), glow(c, 0, -10, 26, 'grace-dark', 0.6)),
                      lambda c: (part(c, 'big_souls_flame', 0.5, 'grace-dark', 0.8, 0.8, dy=-30), sym(c, 'big_souls', 1.0))],
        'big_sand': [lambda c: (sym(c, 'big_sand', 1.05)),
                     lambda c: (sym(c, 'big_sand', 1.0), part(c, 'big_sand_tear', 1.0, 'void-deep', order=0.7, dy=10), part(c, 'big_sand_pour', 0.6, 'flesh', 1, 0.6, dy=10)),
                     lambda c: (sym(c, 'big_sand', 0.96, dy=3), part(c, 'big_sand_tear', 1.0, 'void-deep', order=1.0, dy=10), part(c, 'big_sand_pour', 0.8, 'flesh', dy=10))],
        'schematic': [lambda c: (sym(c, 'schematic', 1.05), part(c, 'schematic_burn', 0.4, 'scab-dark')),
                      lambda c: (sym(c, 'schematic', 1.0), part(c, 'schematic_lines', 1.0, 'alarm', add=True, order=0.55), part(c, 'schematic_burn', 0.6, 'blood', add=True)),
                      lambda c: (sym(c, 'schematic', 1.0), part(c, 'schematic_lines', 0.8, 'blood', add=True, order=1.0), part(c, 'schematic_burn', 0.6, 'scab-dark'))],
        'jackpot': [lambda c: (part(c, 'jackpot_rays', 0.4, 'scab', 0.6, 0.6), sym(c, 'jackpot', 1.1)),
                    lambda c: (part(c, 'jackpot_rays', 0.9, 'scab', rot=8), sym(c, 'jackpot', 1.0), part(c, 'jackpot_eyes', 1.0, 'alarm', add=True), glow(c, 0, 0, 30, 'blood', 0.4)),
                    lambda c: (part(c, 'jackpot_rays', 0.5, 'scab-dark', rot=16), sym(c, 'jackpot', 1.0), part(c, 'jackpot_eyes', 0.6, 'blood', 0.8, 0.8, add=True))],
        'scar': [lambda c: (sym(c, 'scar', 1.04)),
                 lambda c: (part(c, 'scar_open', 1.0, 'ink', 1.2, 1.2, order=0.6), sym(c, 'scar', 1.0), part(c, 'scar_open', 0.8, 'blood', 1.0, 1.0, order=0.6)),
                 lambda c: (sym(c, 'scar', 1.0), part(c, 'scar_open', 1.0, 'blood', 1.0, 1.0, order=1.0), part(c, 'scar_stitch', 1, 'bone-shade', dx=20, dy=-30, rot=40))],
    }
    for k, fr in plans.items():
        out = []
        for f in fr:
            cv = bg(); f(cv); out.append(cv)
        res.append((k, out))
    return res


SK = {}   # klucz części → zaczep (wypełniane przez gen.py z czesci.json)
