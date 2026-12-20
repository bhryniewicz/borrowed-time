from text import *
SW, SH = 1920, 1080
LW, LH = SW // P, SH // P          # 480 x 270 lp


def blank(): return Image.new('RGBA', (SW, SH), (0, 0, 0, 0))


def put(dst, im, cx, cy):
    """Wklej obraz lp (już powiększony) środkiem w (cx,cy) px, wyrównany do siatki P."""
    x = int(round((cx - im.width / 2) / P)) * P; y = int(round((cy - im.height / 2) / P)) * P
    dst.alpha_composite(im, (x, y)); return x, y


def title(txt, unit, bands=RED_BANDS, drips=8, seed=1, **kw):
    m, by = text_mask(txt, unit, gap=1.4, nib=(1.12, 0.52))
    ys, xs = np.where(m); m = m[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    cap = (by - ys.min() - int(6 * unit), by - ys.min())
    im, pad = style(m, bands, drips=drips, seed=seed, y_range=cap, **kw)
    return up(im, P), m.shape[1] * P


def side_scroll(ir, ax, ay, sg, ln=74):
    """Wolutowy ornament od punktu (ax,ay) w stronę sg (-1 lewo, +1 prawo)."""
    ir.stroke([(ax, ay, 2.4), (ax + sg * ln * 0.6, ay, 1.8), (ax + sg * ln, ay, 0.8)])
    ir.thorn(ax + sg * ln, ay, 0 if sg > 0 else 180, 9, 2.0)
    for vs in (-1, 1):
        a0 = math.pi / 2 * vs
        ir.spiral(ax + sg * 18, ay - vs * 13, 12.5, 3.2, -a0, -sg * vs * 1.05, 2.2, 0.9)
        ir.spiral(ax + sg * 36, ay - vs * 7.5, 7, 2.2, -a0, -sg * vs * 1.0, 1.7, 0.8)
        ir.thorn(ax + sg * 27, ay, -90 * vs, 5, 1.3)
        ir.thorn(ax + sg * 18, ay - vs * 25, -90 * vs, 7, 1.6)
        ir.thorn(ax + sg * 8, ay - vs * 13, (180 if sg > 0 else 0), 5, 1.4)


def rule(ir, y, sg, x0=240, ln=150, vs=-1):
    """Pręt z cierniami od środka na bok + wolutka przy środku."""
    ir.stroke([(x0, y, 1.5), (x0 + sg * ln * 0.7, y, 1.2), (x0 + sg * ln, y, 0.5)])
    for i, d in enumerate(range(34, ln - 8, 13)):
        ir.thorn(x0 + sg * d, y, 90 * (1 if i % 2 else -1) + sg * 18, 5 if i % 2 else 6, 1.3)
    ir.spiral(x0 + sg * 13, y + vs * 10, 10, 2.8, -vs * math.pi / 2, sg * vs * 1.0, 1.9, 0.8)
    ir.thorn(x0 + sg * 13, y + vs * 20, 90 * vs, 6, 1.5)
    ir.poly([(x0 - 4, y), (x0, y - 5), (x0 + 4, y), (x0, y + 5)])


def band(y0, y1, alpha=205):
    a = np.zeros((LH, LW, 4), np.uint8)
    yy, xx = np.mgrid[0:LH, 0:LW]
    core = (yy >= y0 + 4) & (yy < y1 - 4)
    a[core] = (0x0d, 0x0c, 0x0f, alpha)
    for k, (d, al) in enumerate(((3, 0.75), (2, 0.5), (1, 0.3), (0, 0.15))):       # dither krawędzi
        for rows in (y0 + d, y1 - 1 - d):
            sel = (yy == rows) & (((xx + yy) % 2 == 0) | (al > 0.6))
            a[sel] = (0x0d, 0x0c, 0x0f, int(alpha * al))
    # wygaszenie boków
    fade = np.clip(np.minimum(xx, LW - 1 - xx) / 70.0, 0, 1)
    fade = np.floor(fade * 6) / 6
    a[..., 3] = (a[..., 3] * fade).astype(np.uint8)
    for y in (y0 + 5, y1 - 6):
        sel = (yy == y) & (fade > 0.3); a[sel] = hexc('#6e1719') + (255,)
        sel = (yy == y + (1 if y < 135 else -1)) & (fade > 0.3); a[sel] = hexc('#2e0f13') + (255,)
    return up(Image.fromarray(a, 'RGBA'), P)


def iron_layer(draw_fn, rim='#8c181b', hi='#77758a'):
    ir = Iron(LW, LH); draw_fn(ir)
    im, pad = iron_style(ir.mask(), rim, hi)
    im = im.crop((pad, pad, pad + LW, pad + LH))
    return up(im, P)


def variant1(save_layers=True):
    cy = 496
    tim, tw = title('SĄD CZASZEK', 4.9, drips=8, seed=4)
    napis = blank(); put(napis, tim, 960, cy + 6)
    sub, sw = title('CIĄGNIJ WAJCHĘ', 2.5, BONE_BANDS, drips=0, rim='#6e1719', hi='#ffffff', lo='#5d4a52', shadow=2)
    pod = blank(); put(pod, sub, 960, 656)
    # romby po bokach podtytułu
    d = iron_layer(lambda ir: [ir.poly([(x - 5, 165), (x, 160), (x + 5, 165), (x, 170)]) for x in (240 - sw // 8 - 14, 240 + sw // 8 + 14)])
    pod.alpha_composite(d)
    sk = up(skull_img(BONE, 1.0), P)
    sx = tw // 2 + 96
    orn = {}
    for sg, name in ((-1, 'ornament_l'), (1, 'ornament_r')):
        ax = 240 + sg * (sx // P + 23); ay = cy // P
        def dr(ir):
            side_scroll(ir, ax, ay, sg, 44)
            rule(ir, 98, sg, ln=168, vs=-1)
            rule(ir, 180, sg, ln=168, vs=1)
        L = iron_layer(dr)
        # połowa: przytnij do swojej strony (środek wspólny)
        a = np.asarray(L).copy()
        if sg < 0: a[:, 960:] = 0
        else: a[:, :960] = 0
        L = Image.fromarray(a, 'RGBA')
        s2 = sk if sg < 0 else sk.transpose(Image.FLIP_LEFT_RIGHT)
        put(L, s2, 960 + sg * sx, cy)
        orn[name] = L
    tlo = band(92, 186)
    full = blank()
    for l in (tlo, orn['ornament_l'], orn['ornament_r'], napis, pod): full.alpha_composite(l)
    full.save(OUT + '/komunikat_1.png')
    if save_layers:
        os.makedirs(OUT + '/komunikat', exist_ok=True)
        for n, l in (('tlo_pas', tlo), ('ornament_l', orn['ornament_l']), ('ornament_r', orn['ornament_r']), ('napis', napis), ('podtytul', pod)):
            l.save(OUT + '/komunikat/%s.png' % n)
    return full


def splat(seed=3):
    rs = np.random.RandomState(seed)
    ir = Iron(LW, LH)
    for i in range(46):
        an = rs.rand() * 2 * math.pi; d = rs.rand() ** 0.6
        x = 240 + math.cos(an) * d * 150; y = 138 + math.sin(an) * d * 62
        ir.stroke([(x, y, 10 + rs.rand() * 22)] * 2)
    for i in range(26):                                   # rozbryzgi i zacieki
        an = rs.rand() * 2 * math.pi
        x = 240 + math.cos(an) * 175; y = 138 + math.sin(an) * 86
        ir.stroke([(240 + math.cos(an) * 120, 138 + math.sin(an) * 55, 6), (x, y, 1.0)])
        ir.stroke([(x + math.cos(an) * 9, y + math.sin(an) * 7, 1.8 + rs.rand() * 2)] * 2)
    for x in rs.randint(120, 360, 14):
        ir.stroke([(x, 170, 3), (x, 196 + rs.randint(0, 34), 1.6)]);
    m = ir.mask()
    a = np.zeros((LH, LW, 4), np.uint8)
    o = dil(m, 1, K4)
    a[o] = hexc('#6e1719') + (255,)
    a[m] = hexc('#2e0f13') + (235,)
    inner = cv2.erode(m.astype(np.uint8), K8, iterations=5) > 0
    a[inner] = (0x14, 0x0a, 0x0d, 235)
    yy, xx = np.mgrid[0:LH, 0:LW]
    ring = cv2.erode(m.astype(np.uint8), K8, iterations=3) > 0
    a[ring & ~inner & ((xx + yy) % 2 == 0)] = (0x14, 0x0a, 0x0d, 235)
    return up(Image.fromarray(a, 'RGBA'), P)


def variant2():
    full = blank()
    full.alpha_composite(splat())
    def dr(ir):
        for sg in (-1, 1):                                # skrzydła z wolut i cierni
            for i, (dx, dy, r) in enumerate(((118, 126, 17), (146, 108, 13), (168, 92, 10), (150, 150, 12), (176, 166, 9))):
                vs = -1 if i < 3 else 1
                ir.spiral(240 + sg * dx, dy, r, 2.2, math.pi / 2 * vs, -sg * vs * 1.05, 2.4, 0.9)
                ir.thorn(240 + sg * dx, dy - vs * r * 1.0, -90 * vs, 7, 1.6)
            ir.stroke([(240 + sg * 100, 140, 2.6), (240 + sg * 150, 132, 2.0), (240 + sg * 205, 112, 0.8)])
            ir.thorn(240 + sg * 205, 112, -20 if sg > 0 else 200, 10, 2.0)
            for d in (120, 140, 160, 182):
                ir.thorn(240 + sg * d, 139 - (d - 100) * 0.2, 90, 6, 1.4)
    full.alpha_composite(iron_layer(dr))
    t1, _ = title('SĄD', 7.4, drips=5, seed=2)
    t2, _ = title('CZASZEK', 6.0, drips=9, seed=6)
    put(full, t1, 960, 452); put(full, t2, 960, 640)
    for dx, sc, dy in ((-190, 0.9, 262), (190, 0.9, 262), (0, 1.25, 236)):
        s = up(skull_img(BONE if dx else IVORY, sc, seed=11 + abs(dx)), P)
        if dx > 0: s = s.transpose(Image.FLIP_LEFT_RIGHT)
        put(full, s, 960 + dx, dy)
    # wstęga z podtytułem
    rb = np.zeros((LH, LW, 4), np.uint8)
    ir = Iron(LW, LH); ir.poly([(150, 200), (330, 200), (322, 208), (330, 216), (150, 216), (158, 208)])
    m = ir.mask(); o = dil(m, 1, K4)
    rb[o] = (0x0d, 0x0c, 0x0f, 255); rb[m] = hexc('#6e1719') + (255,)
    top = m & ~np.roll(m, 1, 0); rb[top, :3] = hexc('#b01d1d'); bot = m & ~np.roll(m, -1, 0); rb[bot, :3] = hexc('#2e0f13')
    full.alpha_composite(up(Image.fromarray(rb, 'RGBA'), P))
    sub, _ = title('CIĄGNIJ WAJCHĘ', 1.9, BONE_BANDS, drips=0, rim='#0d0c0f', hi='#ffffff', lo='#8a6a6c', shadow=1, out=1)
    put(full, sub, 960, 836)
    full.save(OUT + '/komunikat_2.png')
    return full


def strzal():
    os.makedirs(OUT + '/strzal', exist_ok=True)
    Wd, Hd = 1100, 340
    lw, lh = Wd // P, Hd // P
    def bl(): return Image.new('RGBA', (Wd, Hd), (0, 0, 0, 0))
    tim, tw = title('WIELKI STRZAŁ!', 3.9, GOLD_BANDS, drips=0, rim='#b01d1d', hi='#ffffff', lo='#7a1418')
    napis = bl(); put(napis, tim, Wd // 2, 104)
    # tabliczka pod kwotę
    ir = Iron(lw, lh)
    x0, x1, y0, y1 = 84, lw - 84, 51, 77
    ir.poly([(x0 + 6, y0), (x1 - 6, y0), (x1, y0 + 6), (x1, y1 - 6), (x1 - 6, y1), (x0 + 6, y1), (x0, y1 - 6), (x0, y0 + 6)])
    m = ir.mask(); pl = np.zeros((lh, lw, 4), np.uint8)
    o1 = dil(m, 1, K4); o2 = dil(o1, 1, K4); o3 = dil(o2, 1, K4)
    pl[o3] = (0x0d, 0x0c, 0x0f, 255); pl[o2] = hexc('#c0963f') + (255,); pl[o1] = hexc('#64431f') + (255,)
    top = o2 & ~o1 & (np.roll(o1, -1, 0) | np.roll(o1, -1, 1)); pl[top, :3] = hexc('#f6d86a')
    pl[m] = (0x1b, 0x0c, 0x10, 240)
    inner = cv2.erode(m.astype(np.uint8), K8, iterations=2) > 0
    pl[m & ~inner] = hexc('#2e0f13') + (255,)
    tab = up(Image.fromarray(pl, 'RGBA'), P)
    # ornamenty: woluty po bokach tabliczki + promienie nad napisem
    def dr(sg):
        def f(ir):
            ax = lw // 2 + sg * (lw // 2 - 80); ay = 64
            ir.stroke([(ax, ay, 2.2), (ax + sg * 40, ay, 1.4), (ax + sg * 58, ay, 0.6)])
            ir.thorn(ax + sg * 58, ay, 0 if sg > 0 else 180, 8, 1.8)
            for vs in (-1, 1):
                ir.spiral(ax + sg * 14, ay - vs * 9.5, 9, 3.0, -math.pi / 2 * vs, -sg * vs * 1.0, 2.0, 0.8)
                ir.spiral(ax + sg * 36, ay - vs * 6, 5.5, 2.0, -math.pi / 2 * vs, -sg * vs * 1.0, 1.6, 0.7)
                ir.thorn(ax + sg * 26, ay, -90 * vs, 5, 1.3)
        return f
    ol = iron_layer_sz(dr(-1), lw, lh); orr = iron_layer_sz(dr(1), lw, lh)
    # iskry / promienie (osobna warstwa)
    sp = np.zeros((lh, lw, 4), np.uint8)
    rs = np.random.RandomState(5)
    for i in range(26):
        x = rs.randint(20, lw - 20); y = rs.randint(3, 48) if rs.rand() < 0.7 else rs.randint(46, 82)
        if 84 < x < lw - 84 and y > 48: continue
        c = hexc('#f6d86a') if rs.rand() < 0.6 else hexc('#d6453c'); r = rs.randint(1, 4)
        for d in range(-r, r + 1):
            if 0 <= x + d < lw: sp[y, x + d] = c + (255,)
            if 0 <= y + d < lh: sp[y + d, x] = c + (255,)
        sp[y, x] = (255, 244, 192, 255)
    iskry = up(Image.fromarray(sp, 'RGBA'), P)
    kw = small_text('+1 250', 16, 6, '#f6d86a', '#7a1418', 2)        # przykładowa kwota (tylko do podglądu)
    full = bl()
    for l in (iskry, ol, orr, tab, napis): full.alpha_composite(l)
    full.save(OUT + '/strzal/_zlozenie_bez_kwoty.png')
    prev = full.copy(); put(prev, kw, Wd // 2, 256)
    prev.save(OUT + '/wielki_strzal.png')
    for n, l in (('iskry', iskry), ('ornament_l', ol), ('ornament_r', orr), ('tabliczka_kwoty', tab), ('napis', napis)):
        l.save(OUT + '/strzal/%s.png' % n)
    kw.save(OUT + '/strzal/_przyklad_kwoty.png')
    return prev


def iron_layer_sz(fn, lw, lh, rim='#b01d1d', hi='#e4c877'):
    ir = Iron(lw, lh); fn(ir)
    im, pad = iron_style(ir.mask(), rim, hi)
    return up(im.crop((pad, pad, pad + lw, pad + lh)), P)


if __name__ == '__main__':
    bg = Image.new('RGBA', (SW, SH), (38, 34, 44, 255))
    for n, f in (('1', variant1), ('2', variant2)):
        b = bg.copy(); b.alpha_composite(f()); b.convert('RGB').save(OUT + '/t_msg%s.png' % n)
    s = strzal()
    b = Image.new('RGBA', s.size, (38, 34, 44, 255)); b.alpha_composite(s); b.convert('RGB').save(OUT + '/t_strzal.png')
