"""Małe taśmy w rozdzielczości gry (rysowane na siatce piksela grafiki lp, 1 lp = 3 px src = ~1.79 px gry):
czaszka_oczy (na bębnach), luk_czaszka (czaszka w łuku), zar_lot, idle_galka, idle_blysk, idle_kropla."""
from g_common import *

F = FIREC; B = BLOODC


class Lp:
    def __init__(s, w, h):
        s.w, s.h = w, h; s.a = np.zeros((h, w, 4), np.uint8)
        s.yy, s.xx = np.mgrid[0:h, 0:w]
    def px(s, x, y, c, a=255):
        x, y = int(math.floor(x)), int(math.floor(y))
        if 0 <= x < s.w and 0 <= y < s.h: s.a[y, x] = tuple(c) + (a,)
    def mask(s, m, c, a=255): s.a[m] = tuple(c) + (a,)
    def disc(s, cx, cy, rx, c, a=255, ry=None):
        ry = rx if ry is None else ry
        s.mask(((s.xx + 0.5 - cx) / rx) ** 2 + ((s.yy + 0.5 - cy) / ry) ** 2 <= 1.0, c, a)
    def ring(s, cx, cy, r, th, c, a=255, dash=0, ph=0):
        d = np.hypot(s.xx + 0.5 - cx, s.yy + 0.5 - cy)
        m = np.abs(d - r) <= th / 2.0
        if dash:
            ang = np.arctan2(s.yy + 0.5 - cy, s.xx + 0.5 - cx)
            m &= (np.floor((ang + ph) / (2 * math.pi) * dash) % 2 == 0)
        s.mask(m, c, a)
    def vline(s, x, y0, y1, c, a=255):
        for y in range(int(min(y0, y1)), int(max(y0, y1)) + 1): s.px(x, y, c, a)
    def hline(s, x0, x1, y, c, a=255):
        for x in range(int(min(x0, x1)), int(max(x0, x1)) + 1): s.px(x, y, c, a)
    def dither(s, cx, cy, r, c, a, ph=0):
        d = np.hypot(s.xx + 0.5 - cx, s.yy + 0.5 - cy)
        s.mask((d <= r) & ((s.xx + s.yy + ph) % 2 == 0) & (s.a[..., 3] == 0), c, a)


def fire_eye(L, cx, cy, r, lvl):
    """Rozżarzony oczodół: lvl 0..3 (żar -> biały płomień)."""
    cols = [(F[0], F[1], F[2]), (F[1], F[2], F[3]), (F[2], F[3], F[4]), (F[3], F[4], F[5])][lvl]
    L.disc(cx, cy, r, cols[0]); L.disc(cx, cy, r * 0.68, cols[1]); L.disc(cx, cy, max(0.6, r * 0.36), cols[2])


def flame(L, cx, by, h, i, seed=0):
    """Jęzor ognia w górę z (cx, by), wysokość h, klatka i (migot)."""
    for k in range(int(h)):
        q = k / max(1.0, h - 1)
        wob = math.sin(i * 1.9 + k * 0.9 + seed) * (0.4 + 1.1 * q)
        w = max(0, int(round((1 - q) * 1.6)))
        c = F[4] if q < 0.3 else (F[3] if q < 0.55 else (F[2] if q < 0.8 else F[1]))
        for dx in range(-w, w + 1): L.px(cx + wob + dx, by - k, c)
    if h > 3: L.px(cx + math.sin(i * 1.9 + seed) * 0.4, by - 1, F[5])


def embers(L, cx, cy, i, n, seed, spread=10, rise=14, period=9):
    for k in range(n):
        ph = (i + hash2(k, seed, 1) * period) % period / period
        x = cx + (hash2(k, seed, 2) - 0.5) * spread * (0.4 + ph); y = cy - ph * rise * (0.6 + hash2(k, seed, 3))
        L.px(x, y, F[4] if ph < 0.3 else (F[3] if ph < 0.6 else F[1]))


def run_skull_eyes():
    """Oczy czaszki-symbolu na bębnie. Kotwica: środek klatki = środek pola (symbol 82x82 wyśrodkowany)."""
    frames = []
    NP, NL = 16, 6
    for i in range(NP + NL):
        L = Lp(64, 64)
        for sg in (-1, 1):
            cx, cy = 32 + sg * 6.1, 30.4
            if i < 2: L.px(cx - 0.5, cy - 0.5, F[1] if i == 0 else F[3])
            elif i < 5:
                fire_eye(L, cx, cy, 1.2 + 0.6 * (i - 2), min(3, i - 1))
            elif i < 7:
                L.dither(cx, cy, 8.5, F[1], 150, i)
                for k in range(1, 9 if i == 5 else 7):
                    c = F[5] if k < 3 else (F[4] if k < 6 else F[3])
                    for dx, dy in ((k, 0), (-k, 0), (0, k), (0, -k)): L.px(cx - 0.5 + dx, cy - 0.5 + dy, c)
                    if k < 5:
                        for dx, dy in ((k, k), (-k, k), (k, -k), (-k, -k)): L.px(cx - 0.5 + dx * 0.7, cy - 0.5 + dy * 0.7, F[3])
                fire_eye(L, cx, cy, 3.6 if i == 5 else 3.2, 3)
            else:
                j = i - 7
                L.dither(cx, cy, 6.5 + (i % 2), F[0], 140, i)
                flame(L, cx - 0.5, cy - 2, 5 + min(j, 4) + (1 if i % 3 == 0 else 0) + (i % 2), i, seed=sg)
                fire_eye(L, cx, cy, 2.9 + 0.3 * ((i + (sg > 0)) % 2), 3 if i % 4 else 2)
                embers(L, cx, cy - 3, i, 4, 10 + sg, period=NL if i >= NP else 9)
        frames.append(lp_free(L.a))
    fw, fh = frames[0].shape[1], frames[0].shape[0]
    save_strip('czaszka_oczy', frames, anchor=[fw // 2, fh // 2], pos='środek pola z czaszką (reel_i: x+w/2, y+h/2)', fps=30, space='gra', scale=1, loop=False,
               loop_tail=[NP, NP + NL - 1], hit_frame=5, start_frame=0, parent='nad symbolem czaszki na bębnie, pod BonusClip',
               opis='oczodoły czaszki-symbolu zapalają się: żar, rozbłysk krzyżem, potem płomienie z oczu i iskry; 3 czaszki odpalane co 0.08 s; klatki 0-15 raz, pętla 16-21 aż zakryje je kurtyna')
    return frames


ARCH_RECT = (176, 56, 344, 236)
ARCH_LP0 = (98, 31)


def run_arch():
    """Czaszka w łuku zwykłej ramy: rozbłysk oczu, płomienie, potem krwawe łzy. Start t = T_ARCH."""
    n0 = int(round(T_ARCH * FPS)); frames = []
    ex = (132.3 - ARCH_LP0[0], 156.8 - ARCH_LP0[0]); ey = 67.0 - ARCH_LP0[1]
    nose = (144.9 - ARCH_LP0[0], 77.2 - ARCH_LP0[1]); teeth = [(x - ARCH_LP0[0], 90.5 - ARCH_LP0[1]) for x in (138.2, 144.7, 151.2)]
    N = 20
    for i in range(N):
        L = Lp(96, 104)
        blood = clamp((i - 6) / 12.0)
        # poświata
        if i >= 1:
            L.dither((ex[0] + ex[1]) / 2, ey + 2, 26 + (i % 2) * 2 if i > 2 else 34, F[0], 130, i)
        # krew: łzy z oczodołów, z nosa i spomiędzy zębów
        if blood > 0:
            for k, x in enumerate(ex):
                ln = 34 * ease_in(blood) + 2
                for dxx, sc, c in ((-1.6, 1.0, B[3]), (0.4, 0.8, B[4]), (2.2, 0.55, B[3])):
                    l2 = ln * sc
                    xx = x + dxx + (1.2 if k else -1.2)
                    L.vline(xx, ey + 3, ey + 3 + l2, c); L.vline(xx + 1, ey + 3, ey + 3 + l2 - 1, B[2] if c == B[3] else B[3])
                    L.px(xx, ey + 3 + l2, B[5]); L.px(xx, ey + 4 + l2, B[4]); L.px(xx + 1, ey + 3 + l2, B[3])
            ln = 22 * ease_in(clamp(blood * 1.1 - 0.1))
            if ln > 1:
                L.vline(nose[0], nose[1] + 2, nose[1] + 2 + ln, B[4]); L.px(nose[0], nose[1] + 3 + ln, B[5])
            for k, (tx, ty) in enumerate(teeth):
                ln = (16 + 5 * (k % 2)) * ease_in(clamp(blood * 1.3 - 0.3 - 0.1 * k))
                if ln > 1:
                    L.vline(tx, ty - 3, ty + ln, B[3]); L.px(tx, ty + ln + 1, B[5])
        # nos i zęby żarzą się
        if i >= 2:
            L.disc(nose[0] + 0.5, nose[1], 1.8, F[2] if i % 2 else F[1], ry=2.6); L.px(nose[0], nose[1], F[4])
            for tx, ty in teeth: L.vline(tx, ty - 2, ty + 2, F[2] if (i + int(tx)) % 2 else F[1])
        # oczy
        for k, x in enumerate(ex):
            if i == 0:
                fire_eye(L, x, ey, 3.0, 3)
            elif i <= 2:
                r = 12 if i == 1 else 9
                for q in range(1, r + 1):
                    c = F[5] if q < r * 0.4 else (F[4] if q < r * 0.7 else F[3])
                    for dx, dy in ((q, 0), (-q, 0), (0, q), (0, -q)): L.px(x - 0.5 + dx, ey - 0.5 + dy, c)
                    if q < r * 0.6:
                        for dx, dy in ((q, q), (-q, q), (q, -q), (-q, -q)): L.px(x - 0.5 + dx * 0.72, ey - 0.5 + dy * 0.72, F[3])
                L.ring(x, ey, 7.5 if i == 1 else 10, 1.2, F[4] if i == 1 else F[2], dash=0 if i == 1 else 12)
                fire_eye(L, x, ey, 5.6, 3)
            else:
                h = 9 + 2 * math.sin(i * 1.3 + k) + (3 if i < 8 else 0) - 4 * blood
                flame(L, x - 1.5, ey - 3, h * 0.8, i, seed=k); flame(L, x + 1.0, ey - 3, h, i, seed=k + 3)
                lvl = 3 if blood < 0.3 else (2 if blood < 0.7 else (2 if i % 2 else 1))
                L.disc(x, ey, 5.2, F[lvl - 1], ry=4.6); L.disc(x, ey, 3.6, F[lvl], ry=3.2); L.disc(x, ey + 0.3, 1.9, F[min(5, lvl + 2)], ry=1.7)
                if blood > 0.5: L.disc(x, ey + 3.2, 4.2, B[3], ry=1.6)
                embers(L, x, ey - 4, i, 5, 20 + k, spread=14, rise=22)
        frames.append(lp_to_game(L.a, ARCH_LP0, ARCH_RECT))
    save_strip('luk_czaszka', frames, pos=list(ARCH_RECT[:2]), fps=30, space='gra', scale=1, loop=False, start_frame=n0, hit_frame=1,
               loop_tail=[N - 2, N - 1], parent='nad zwykłą ramą, pod BonusClip',
               opis='czaszka w łuku: rozbłysk oczu krzyżem, ogień w oczodołach, potem krwawe łzy z oczu, nosa i zębów; ostatnie 2 klatki w pętli aż zakryje je kurtyna')
    return frames


def run_comet():
    frames = []
    for i in range(4):
        L = Lp(15, 15)
        L.dither(7.5, 7.5, 6.5, F[1], 150, i)
        for k in range(6):
            a = k * math.pi / 3 + i * 0.6; r = 4.2 + (k + i) % 2
            L.px(7 + math.cos(a) * r, 7 + math.sin(a) * r, F[3] if (k + i) % 2 else F[2])
        L.disc(7.5, 7.5, 3.2, F[3]); L.disc(7.5, 7.5, 2.2, F[4]); L.disc(7.5, 7.5, 1.2, F[5])
        frames.append(lp_free(L.a))
    fw = frames[0].shape[1]
    save_strip('zar_lot', frames, anchor=[fw // 2, fw // 2], pos='ruch w silniku', fps=30, space='gra', scale=1, loop=True, parent='nad panelem',
               opis='żar lecący z każdej z 3 czaszek do czaszki w łuku (ruch i smuga w silniku)')
    return frames


def run_knob():
    frames = []; N = 20
    for i in range(N):
        L = Lp(60, 60); c = 30.0
        u = i / N
        L.dither(c, c, 17.0 + 2.0 * math.sin(2 * math.pi * u), F[0], 120, i % 2)
        for ph in (0.0, 0.5):
            q = (u + ph) % 1.0
            r = 13.5 + 14.0 * q
            col = GOLDC[5] if q < 0.18 else (GOLDC[4] if q < 0.40 else (F[3] if q < 0.62 else (F[2] if q < 0.82 else F[0])))
            L.ring(c, c, r, 1.3 if q < 0.6 else 1.0, col, dash=0 if q < 0.45 else (16 if q < 0.75 else 28), ph=q * 3)
        # wytnij środek (gałka jest osobnym sprite'em pod spodem)
        d = np.hypot(L.xx + 0.5 - c, L.yy + 0.5 - c); L.a[d < 12.4] = 0
        # iskierki na orbicie
        for k in range(5):
            a = 2 * math.pi * (k / 5.0 + u * 0.4); rr = 20 + 4 * math.sin(2 * math.pi * (u + k * 0.37))
            tw = (i + k * 4) % N
            if tw < 5:
                x, y = c + math.cos(a) * rr, c + math.sin(a) * rr
                L.px(x, y, GOLDC[5])
                if tw in (1, 2, 3):
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)): L.px(x + dx, y + dy, GOLDC[4] if tw == 2 else F[3])
        # błysk na gałce
        if i < 5:
            a = (1, 3, 4, 2, 1)[i]; x, y = c - 4.5, c - 5.5
            for k in range(1, a + 1):
                for dx, dy in ((k, 0), (-k, 0), (0, k), (0, -k)): L.px(x + dx, y + dy, GOLDC[5] if k < a else GOLDC[4])
            L.px(x, y, (255, 255, 255))
        frames.append(lp_free(L.a))
    fw = frames[0].shape[1]
    save_strip('idle_galka', frames, anchor=[fw // 2, fw // 2], pos='środek gałki (lever_knob_c = 491.7, 408.7); dziecko gałki – jedzie z wajchą', fps=15, space='gra', scale=1, loop=True,
               parent='nad gałką wajchy', opis='spoczynek: dwa złote pierścienie rozchodzą się od gałki, łuna, iskierki, błysk na gałce – „pociągnij”')
    return frames


def run_glint():
    frames = []
    for i, a in enumerate((0, 1, 2, 4, 5, 3, 2, 1)):
        L = Lp(13, 13); c = 6
        for k in range(a, 0, -1):
            col = GOLDC[4] if k < a else GOLDC[3]
            for dx, dy in ((k, 0), (-k, 0), (0, k), (0, -k)): L.px(c + dx, c + dy, col)
        if a >= 4:
            for dx, dy in ((1, 1), (-1, 1), (1, -1), (-1, -1)): L.px(c + dx, c + dy, GOLDC[4])
            if a == 5:
                for dx, dy in ((2, 2), (-2, 2), (2, -2), (-2, -2)): L.px(c + dx, c + dy, GOLDC[3])
        L.px(c, c, GOLDC[5] if a < 4 else (255, 255, 255))
        frames.append(lp_free(L.a))
    fw = frames[0].shape[1]
    save_strip('idle_blysk', frames, anchor=[fw // 2, fw // 2], pos='lista punktów w README', fps=15, space='gra', scale=1, loop=False, parent='BonusClip, nad ramą',
               opis='gwiazdka-błysk na złocie; silnik odpala ją losowo w punktach z listy')
    return frames


def run_drop():
    frames = []
    for i in range(15):
        L = Lp(15, 11); cx = 7
        if i < 8:                                    # pęcznienie i oderwanie (kotwica: góra-środek = czubek zacieku)
            ln = (0, 1, 1, 2, 3, 4, 5, 7)[i]; r = (1.0, 1.0, 1.4, 1.4, 1.7, 1.7, 1.9, 1.9)[i]
            if i < 7: L.vline(cx, 0, ln, B[3])
            else: L.vline(cx, 0, 1, B[3])
            L.disc(cx + 0.5, ln + r, r, B[4], ry=r * 1.15); L.px(cx - (1 if r > 1.5 else 0), ln + r - 0.5, B[5]); L.px(cx + (1 if r > 1.2 else 0), ln + 2 * r - 0.2, B[2])
        elif i == 8:                                 # kropla w locie (kotwica: środek)
            L.vline(cx, 2, 4, B[3]); L.disc(cx + 0.5, 6.5, 1.7, B[4], ry=2.2); L.px(cx, 5.6, B[5]); L.px(cx + 1, 8.0, B[2])
        else:                                        # rozprysk (kotwica: dół-środek)
            j = i - 9
            if j < 2: L.hline(cx - 1 - j, cx + 1 + j, 9, B[4]); L.hline(cx - j, cx + j, 10, B[3])
            else: L.hline(cx - 2, cx + 2, 10, B[3] if j < 4 else B[2])
            for k, (vx, vy) in enumerate(((-1.5, -2.6), (-0.6, -3.4), (0.7, -3.1), (1.6, -2.4))):
                t = j + 0.5; x = cx + vx * t; y = 9 + vy * t + 0.55 * t * t
                if y < 10.5 and j < 5: L.px(x, y, B[5] if j < 2 else B[4])
        frames.append(lp_free(L.a))
    fw, fh = frames[0].shape[1], frames[0].shape[0]
    save_strip('idle_kropla', frames, anchor=[fw // 2, 0], pos='czubki zacieków pod belką – lista w README', fps=15, space='gra', scale=1, loop=False, parent='BonusClip, nad ramą i bębnami',
               opis='kapiąca krew: klatki 0-7 pęcznienie i oderwanie (kotwica góra-środek), klatka 8 kropla w locie (ruch w silniku), klatki 9-14 rozprysk (kotwica dół-środek)')
    return frames


def run():
    run_skull_eyes(); run_arch(); run_comet(); run_knob(); run_glint(); run_drop()


if __name__ == '__main__':
    run()
    def sheet(name, k, bg=(40, 36, 46)):
        fr = load_strip(name); h, w = fr[0].shape[:2]
        im = Image.new('RGBA', (len(fr) * w, h), bg + (255,))
        for i, f in enumerate(fr): im.alpha_composite(Image.fromarray(f, 'RGBA'), (i * w, 0))
        return im.resize((im.width * k, im.height * k), Image.NEAREST)
    top = Image.open(REPO + '/assets/ui/side_panel/v6/side-panel-top.png').convert('RGBA')
    fr = load_strip('luk_czaszka'); x0, y0, x1, y1 = ARCH_RECT
    im = Image.new('RGBA', (10 * (x1 - x0), 2 * (y1 - y0)))
    for i in range(20):
        t = top.crop(ARCH_RECT); t.alpha_composite(Image.fromarray(fr[i], 'RGBA')); im.paste(t, ((i % 10) * (x1 - x0), (i // 10) * (y1 - y0)))
    im.save(TMP + '/chk_arch.png')
    sk = Image.open(REPO + '/assets/ui/reels/sym_skull.png').convert('RGBA')
    fr = load_strip('czaszka_oczy'); w = fr[0].shape[1]
    im = Image.new('RGBA', (11 * w, 2 * w), (52, 48, 58, 255))
    for i in range(22):
        t = Image.new('RGBA', (w, w), (52, 48, 58, 255)); t.alpha_composite(sk, ((w - 82) // 2, (w - 82) // 2)); t.alpha_composite(Image.fromarray(fr[i], 'RGBA'))
        im.paste(t, ((i % 11) * w, (i // 11) * w))
    im.save(TMP + '/chk_eyes.png')
    a = sheet('idle_galka', 1); b = sheet('idle_blysk', 3); c = sheet('idle_kropla', 3); d = sheet('zar_lot', 3)
    im = Image.new('RGBA', (max(a.width, b.width, c.width), a.height + b.height + c.height + d.height))
    y = 0
    for s in (a, b, c, d): im.paste(s, (0, y)); y += s.height
    im.save(TMP + '/chk_small.png')
