#!/usr/bin/env python3
"""Ciało widma z dymu. Każdy zaczep (wierzchołek szaty/rąk z siatki, siatki.mjs) wypuszcza jeden kłąb: rodzi się tam, gdzie ciało było `wiek` klatek temu,
puchnie, obraca się, odpływa z wiatrem taśmy i gaśnie; życie kłębu dzieli długość pętli, więc pętla zamyka się bez skoku i nic nie jest losowane między klatkami.
Kłęby składane od tyłu do przodu (krycie + ton z własnej wypukłości), całość wykrzywia i rozciąga w pasma płynny szum. Taśma niesie gładką gęstość; progi krycia, kratkę i płynność między klatkami dokłada shaders/boss_smoke.gdshader.
klatka(taśma, nr, tyl, przod) -> RGBA 616×449 w barwach ekranu (liczone w kratce 2 px): tyl/przod = części lite z paint.py (krycie 255), dym najwyżej MAX_A."""
import json, os
import cv2, numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); W, H, K = 308, 225, 2; MAX_A = 240; TAU = 2 * np.pi
hx = lambda c: np.array([int(c[i:i + 2], 16) for i in (1, 3, 5)], np.float32)
sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


def szum(n=512, okt=((8, .5), (16, .28), (32, .15), (64, .07)), seed=3):
    """Kafel bez szwów, 0..1."""
    r = np.random.default_rng(seed); o = np.zeros((n, n), np.float32)
    for f, a in okt: g = np.pad(r.random((f, f)).astype(np.float32), 3, mode='wrap'); s = n // f; o += a * cv2.resize(g, None, fx=s, fy=s, interpolation=cv2.INTER_CUBIC)[3 * s:3 * s + n, 3 * s:3 * s + n]
    o = np.argsort(np.argsort(o.ravel())).reshape(n, n) / (n * n - 1.); return o.astype(np.float32)


N1, N2 = szum(), szum(seed=9)
# wiatr [px taśmy na klatkę], życie kłębu, pęcznienie, ile zwiewa przód ciała
RUCH = {'idle': dict(wiatr=(-1.9, -.9), zycie=24, front=.10), 'walk': dict(wiatr=(-7.5, -.2), zycie=12, front=.05), 'attack': dict(wiatr=(-3.6, -.5), zycie=16, front=.08), 'hit': dict(wiatr=(-2.4, -.6), zycie=24, front=.10), 'die': dict(wiatr=(-1.8, -1.6), zycie=24, front=.12)}
#        ton, krycie, promień
MAT = {1: (.00, 1.0, 1.0), 2: (.13, 1.05, .92), 3: (-.08, .95, 1.05), 4: (-.42, 1.15, .80), 5: (.24, 2.2, 1.0), 6: (-.02, 1.25, 1.0), 8: (.3, .8, .9), 9: (.1, .7, 1.0), 12: (.30, .8, 1.3)}
key = lambda t, *k: float(np.interp(t, [a for a, _ in k], [b for _, b in k]))


class Dym:
    def __init__(s, raw):
        s.raw = raw; s.look = json.load(open(HERE + '/look.json')); s.meta = json.load(open(raw + '/meta.json')); A = json.load(open(raw + '/zaczepy.json')); n = s.n = len(A); r = np.random.default_rng(11)
        g = lambda k: np.array([a[k] for a in A], np.float32); s.mat, s.u, s.v, s.w = g('mat').astype(int), g('u'), g('v'), g('w'); s.smuga = np.array([a['kind'] == 'smuga' for a in A]); s.part = g('k').astype(int)
        s.r1, s.r2, s.r3, s.r4, s.off = r.random((5, n)).astype(np.float32); s.P = {}; s.off = (s.part * .381 + s.r4) % 1
        s.y0 = s.poz('idle', 0)[:, 1]

    def poz(s, tape, t):
        """Zaczepy w chwili t (px taśmy, y w dół; z w jednostkach)."""
        if tape not in s.P: a = np.fromfile(f'{s.raw}/{tape}.zaczepy', np.float32).reshape(-1, s.n, 3); a[..., 0] = 308 + a[..., 0] * 32; a[..., 1] = 386 - a[..., 1] * 32; s.P[tape] = a
        a = s.P[tape]; n = len(a); t = np.broadcast_to(np.asarray(t, np.float32), (s.n,)); t = t % n if tape in ('idle', 'walk') else np.clip(t, 0, n - 1); i = np.floor(t).astype(int); f = (t - i)[:, None]; k = np.arange(s.n); j = (i + 1) % n if tape in ('idle', 'walk') else np.minimum(i + 1, n - 1)
        return a[i, k] * (1 - f) + a[j, k] * f

    def kleby(s, tape, t):
        """Lista kłębów klatki: x, y, z, promień, wydłużenie, kąt, krycie, ton, zieleń."""
        R = RUCH[tape]; L = R['zycie']; wiek = (t + s.off * L) % L; e = wiek / L; ph = s.r1 * TAU; low = np.clip((s.y0 - 150) / 190, 0, 1)             # 0 przy kapturze, 1 przy rąbku
        shed = R['front'] + (1 - R['front']) * np.clip(low ** 1.3 + .25 * s.u * (s.mat != 5), 0, 1); shed = shed * (.55 + .9 * s.r2) * np.where(s.mat == 5, .3, 1)
        p = s.poz(tape, t - wiek * (.25 + .45 * low)); x, y, z = p.T.copy(); D = wiek * shed; x += R['wiatr'][0] * D; y += R['wiatr'][1] * D * (1.2 - .6 * low)
        zawir = (3 + 15 * shed) * e; x += zawir * np.sin(e * 5 + ph); y += zawir * np.cos(e * 4.2 + ph * 1.7)                                                 # wir na końcu życia
        rad = np.clip(s.w * 32 * .52, 5.5, 23) * (.72 + .6 * s.r3) * np.array([MAT[m][2] for m in s.mat]); rad = np.where(np.isin(s.mat, (5, 6)), np.maximum(s.w * 32 * 1.25, 5) * (.85 + .35 * s.r3), rad) * (.72 + .75 * e * (.5 + shed)) * (1 - .22 * low) * np.where((s.mat == 2) & (s.y0 < 150), .78, 1); ton = np.array([MAT[m][0] for m in s.mat]) - .02 * low + .22 * (s.r1 - .5) * (.3 + low); zie = np.where(s.smuga, 1., 0.)
        a = np.array([MAT[m][1] for m in s.mat]) * (.74 - .22 * low) * np.where((s.r3 < .30) & (low > .3) | (s.mat == 4) & (s.y0 < 150), 0, 1) * np.sin(np.pi * np.clip(e, .001, .999)) ** .55 * (1 - .45 * np.clip(shed * e, 0, 1)); dl = 1.15 + 1.5 * low + (.9 if tape == 'walk' else .3) * shed; kat = np.where(s.r2 > .5, 1, -1) * wiek * .035 + ph
        os_ = np.arctan2(R['wiatr'][1] - .9 * (1 - low), R['wiatr'][0] * shed - .001); kat2 = os_ + .5 * np.sin(ph) + .3 * np.sin(e * 4 + ph)
        cx, cy = 308 + 25, 386 - 215                                                                                                                       # pierś
        if tape == 'attack':
            k = key(t, (0, 0), (3, .08), (6.5, .26), (7.5, .24), (9, -.05), (11, -.03), (16, 0)); x += (cx - 30 - x) * k; y += (cy - y) * k; a = a * (1 + 1.2 * max(k, 0)); rad = rad * (1 - .5 * max(k, 0))
        if tape in ('hit', 'die'):
            b = key(t, (0, .72), (1, 1), (2, .86), (3, .62), (4, .40), (5, .22), (6, .09), (7, .02), (8, 0)) * (1 if tape == 'hit' else .55); d = np.hypot(x - cx - 20, y - cy) + 1; kier = np.arctan2(y - cy, x - cx - 20) + (s.r3 - .5) * 1.7 + b * 1.1 * np.sin(ph)   # rozerwanie na boki, z podkręceniem
            s_ = b * (38 + 75 * s.r2) * (.55 + .45 * np.minimum(d / 90, 1)); x += np.cos(kier) * s_ - 26 * b; y += np.sin(kier) * s_ * .75; a = a * (1 - .84 * b); rad = rad * (1 + .30 * b)
        if tape == 'die':
            g = np.clip((t - 4.5 - (1 - low) * 5.5 - 3 * s.r2) / 7.5, 0, 1); x += g * (np.sin(ph) * 60 - 25); y -= g * g * (40 + 45 * s.r3); a = a * (1 - g) ** 1.4; rad = rad * (1 + .8 * g)
        ok = (a > .015) & (x > -60) & (x < 676) & (y > -60) & (y < 510); o = np.stack([x, y, z, rad, dl, kat2, a, ton, zie, kat, s.r1, s.r3], 1)[ok]
        if tape == 'attack' and 7.4 < t < 15.5: o = np.vstack([o, s.szpon(t)])
        return o[np.argsort(o[:, 2])]

    def szpon(s, t):
        """Pasmo dymu wyrzucone w stronę celu: trzy zakrzywione palce, potem zwiewane."""
        o = []; r = np.random.default_rng(5); zas = key(t, (7.4, 0), (8, .45), (9, 1), (16, 1)); sil = key(t, (7.4, .5), (8, 1), (10, 1), (12, .55), (15.5, 0)); od = max(0, t - 10)
        for n, (y1, y2, w) in enumerate(((-28, -6, 15), (4, 44, 18), (38, 96, 14))):
            for k in range(34):
                e = (k + r.random()) / 34 * zas; q = r.random(4); x = 330 + e * 262; y = 150 + y1 * np.sin(e * 3.1) * 1.3 + y2 * e * e + (q[0] - .5) * w * (1.2 - e); x -= od * (3 + 5 * q[1]); y -= od * 1.5 * q[2]; rad = w * (1.12 - .8 * e) * (.8 + .5 * q[3]) * (1 + .07 * od)
                o.append([x, y, .2 + .3 * q[0], rad, 2.1, np.arctan2(y2 * 2 * e, 262), .62 * sil * (1 - .3 * e), .12 + .15 * e, .25 + .45 * e, q[1] * 6 + t * .05, q[2], q[3]])
        return np.array(o)

    def pole(s, tape, t):
        """Złożone kłęby w kratce 2 px: krycie, ton, zieleń."""
        C, T, Z = (np.zeros((H + 40, W + 40), np.float32) for _ in range(3)); lam = (-.50, -.66)
        for x, y, z, rad, dl, kat, a, ton, zie, obr, q1, q2 in s.kleby(tape, t):
            x, y, rad = x / K + 20, y / K + 20, rad / K; R = int(rad * dl + 3); X, Y = int(x), int(y); x0, x1, y0, y1 = max(0, X - R), min(W + 40, X + R + 1), max(0, Y - R), min(H + 40, Y + R + 1)
            if x1 - x0 < 3 or y1 - y0 < 3: continue
            yy, xx = np.mgrid[y0:y1, x0:x1].astype(np.float32); dx, dy = xx - x, yy - y; c, d = np.cos(kat), np.sin(kat); u, v = (dx * c + dy * d) / (rad * dl), (-dx * d + dy * c) / rad; c, d = np.cos(obr), np.sin(obr); m = 2.6
            i, j = ((dx * c + dy * d) * m + q1 * 512).astype(int) & 511, ((-dx * d + dy * c) * m + q2 * 512).astype(int) & 511; n = N1[j, i]; b = 1 - np.sqrt(u * u + v * v)
            al = sm(.0, .62, b * 1.25 + (n - .5) * .75 * sm(-.1, .25, b + .05)) * (b > 0) * min(a, .97); h = (np.sqrt(np.clip(b, 0, 1)) + (n - .5) * .55) * rad; gy, gx = np.gradient(h); li = np.clip((gx * lam[0] + gy * lam[1]) * -.62, -1, 1) * -1
            cc, tt, zz = C[y0:y1, x0:x1], T[y0:y1, x0:x1], Z[y0:y1, x0:x1]; tt *= 1 - .20 * al * (1 - al) * 2; v_ = .47 + ton - .40 * li + (n - .5) * .10; tt += (v_ - tt) * al; zz += (zie - zz) * al; cc += (1 - cc) * al
        return C, T / np.maximum(1e-3, 1) , Z

    def pasma(s, tape, i, n, h, xx, yy, C, T, Z):
        """Dym w pasmach: ziarno szumu płynące w tył rozciągnięte wzdłuż krętych linii przepływu; mocno w dole i na brzegach, wcale w gęstym środku."""
        R = RUCH[tape]; f = 15; k = 512 * i / (n if n != 8 else 24); zi = N2[((yy * f * .9 - k) % 512).astype(int) & 511, ((xx * f * .9 + k * (2 if tape == 'walk' else 1)) % 512).astype(int) & 511]
        kr = N1[((yy * 2.2 + 22 * np.sin(h)) % 512).astype(int) & 511, ((xx * 2.2 + 22 * np.cos(h)) % 512).astype(int) & 511] - .5; a0 = np.arctan2(.34, -.94) if tape == 'walk' else np.arctan2(.80, -.60); th = a0 + kr * (2.9 if tape == 'walk' else 4.2); ux, uy = np.cos(th).astype(np.float32), np.sin(th).astype(np.float32)
        S = [m.copy() for m in (C, T, Z)]; q = sm(.24, .62, zi); G_ = q.copy(); sw = 1.
        for zn in (-1, 1):
            px, py = xx.copy(), yy.copy()
            for j in range(1, 11):
                dx, dy = (cv2.remap(m, px, py, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE) for m in (ux, uy)); px += zn * dx * 1.5; py += zn * dy * 1.5; w = 1 - j / 12; sw += w; G_ += w * cv2.remap(q.astype(np.float32), px, py, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
                for m, o in zip((C, T, Z), S): o += w * cv2.remap(m, px, py, cv2.INTER_LINEAR)
        S = [m / sw for m in S]; g = sm(.30, .70, G_ / sw); wl = np.clip(sm(75, 125, yy) * .85 + .55 * (1 - sm(.3, .8, C)), 0, 1) * (1 - .8 * (1 - sm(60, 82, yy)) * sm(.3, .6, C)); o = [a * (1 - wl) + b * wl for a, b in zip((C, T, Z), S)]
        sila = np.clip(wl * (1.15 - .75 * sm(.55, 1, o[0])), 0, 1); return o[0] * (1 + sila * (1.45 * g - .95)), o[1] * (1 + sila * (1.45 * g - .95)) + sila * o[0] * .52 * (g - .42), o[2] * (1 + sila * (1.45 * g - .95))

    def swiatla(s, tape, i):
        q = s.meta['pose'][tape][i]; g = s.meta['glass'][tape][i]; P = [(308 + g[0], 386 + g[1], 92, q['dim'] * min(1, q['lf'] * 1.2))]
        if q['cf'] > .04: f = s.ogien(tape, i); P.append((*f, 62, .95 * q['cf'] * q['flame']))
        return P

    def ogien(s, tape, i):
        """Środek ognia w piersi = kłęby pustki pod kapturem."""
        k = (s.mat == 4) & (s.y0 > 150) & (s.y0 < 215); p = s.poz(tape, i)[k]; return float(np.median(p[:, 0])), float(np.median(p[:, 1]))

    def klatka(s, tape, i, tyl, przod):
        C, T, Z = s.pole(tape, i); n = len(s.P[tape]); L = RUCH[tape]['zycie']; h = i / L * TAU; yy, xx = np.mgrid[0:H + 40, 0:W + 40].astype(np.float32); luz = 1 - sm(.35, .95, cv2.GaussianBlur(C, (0, 0), 4))
        # pasma i wiry: płynny szum krążący w pętli wykrzywia pole, mocniej na rzadkich brzegach
        at = lambda N, f, a, b: N[((yy * f + b) % 512).astype(int) & 511, ((xx * f + a) % 512).astype(int) & 511] - .5
        ax = at(N1, 1.3, 26 * np.cos(h), 26 * np.sin(h)) * 15 + at(N2, 3.1, 30 * np.cos(h + 2), 30 * np.sin(h + 2)) * 6; ay = at(N2, 1.3, 26 * np.cos(h + 1) + 90, 26 * np.sin(h + 1)) * 13 + at(N1, 3.1, 30 * np.cos(h + 4) + 40, 30 * np.sin(h + 4)) * 6; k = .18 + .95 * luz
        C, T, Z = (cv2.remap(m, xx + ax * k, yy + ay * k, cv2.INTER_LINEAR)[20:20 + H, 20:20 + W] for m in (C, T, Z)); ra = np.minimum.reduce([xx[:H, :W], W - 1 - xx[:H, :W], yy[:H, :W], H - 1 - yy[:H, :W]]); C = C * sm(1, 26, ra)
        T = T * 1.; yy, xx = yy[:H, :W], xx[:H, :W]; rz = 1 - .40 * sm(85, 165, yy) - (.25 * sm(150, 40, xx) if tape == 'walk' else 0); C, T, Z = s.pasma(tape, i, n, h, xx, yy, C, T, Z); rz = rz * sm(0, 12, ra); C, T, Z = C * rz, T * rz, Z * rz; luz = 1 - sm(.3, .9, C)
        T = T / np.maximum(C, .08); T = T + .55 * (T - cv2.GaussianBlur(T * C, (0, 0), 5) / np.maximum(cv2.GaussianBlur(C, (0, 0), 5), .05)) * sm(.1, .5, C)                 # wyraźniejsze grzbiety kłębów
        k = (s.mat == 4) & (s.y0 < 150); p = s.poz(tape, i)[k][:, :2] / K; c = p.mean(0); w_, V = np.linalg.eigh(np.cov((p - c).T)); d_ = np.stack([xx[:H, :W] - c[0], yy[:H, :W] - c[1]], -1) @ V / (np.sqrt(w_) * (2.15, 2.0)); d = np.hypot(d_[..., 0], d_[..., 1]) + (at(N2, 5, 30 * np.cos(h), 30 * np.sin(h))[:H, :W]) * .45
        zyw = float(np.clip(C[max(0, int(c[1]) - 8):int(c[1]) + 8, max(0, int(c[0]) - 8):int(c[0]) + 8].mean() * 1.5 - .15, 0, 1)) * (key(i, (9, 1), (13.5, 0)) if tape == 'die' else 1); o_ = (1 - sm(.75, 1.05, d)) * zyw; T = T * (1 - o_) + .06 * o_; Z = Z * (1 - o_); C = np.maximum(C, o_); T = T + .26 * zyw * sm(.95, 1.1, d) * (1 - sm(1.15, 1.6, d)) * sm(.2, .6, C)      # pustka kaptura i jaśniejszy brzeg
        gy, gx = np.gradient(cv2.GaussianBlur(C, (0, 0), 1.6))
        for x, y, r, sila in s.swiatla(tape, i):                                                                                                         # zielony odblask: bliżej latarni i na kłębach zwróconych do niej
            dx, dy = x / K - xx, y / K - yy; d = np.hypot(dx, dy) + 1; f = np.exp(-(d * K / r) ** 2) * sila; ku = np.clip(-(gx * dx + gy * dy) / d * 9, -.5, 1); Z = Z + f * (.75 + .5 * ku); T = T + f * (.24 + .22 * ku)
        ramp, ziel = (np.stack([hx(c) for c in s.look[k]]) for k in ('dym', 'dym_ziel')); T = T + .16 * luz * sm(.1, .4, C) + .07 * (1 - sm(78, 112, yy)) * (1 - o_); lv = np.clip(T * len(ramp) - .5, 0, len(ramp) - 1.001); j = lv.astype(int); f = (lv - j)[..., None]; gz = np.clip(Z * 1.15 - .12, 0, 1)[..., None] * .88
        col = (ramp[j] * (1 - f) + ramp[j + 1] * f) * (1 - gz) + (ziel[j] * (1 - f) + ziel[j + 1] * f) * gz; gora = 1 - sm(78, 112, yy); al = np.clip(C * (1.12 + .30 * gora) - .05, 0, 1) * MAX_A / 255; al = np.where(o_ > .9, 1, al)                 # progi i kratkę dokłada gra: shaders/boss_smoke.gdshader
        up = lambda m: cv2.resize(m.astype(np.float32), (616, 450), interpolation=cv2.INTER_LINEAR)[:449]; al = up(al); o = np.zeros((449, 616, 4), np.float32); o[..., :3] = col = up(col); o[..., 3] = al
        if tyl is not None: m = tyl[..., 3] > 0; a = al * .38; o[m, :3] = (tyl[..., :3] * (1 - a[..., None]) + col * a[..., None])[m]; o[m, 3] = 1
        if przod is not None: m = przod[..., 3] > 0; o[m, :3] = przod[m][:, :3]; o[m, 3] = 1
        o[..., 3] *= 255; o[o[..., 3] < 3] = 0; return np.clip(np.round(o), 0, 255).astype(np.uint8)
