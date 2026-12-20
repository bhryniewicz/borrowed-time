from base import *
import draw as D
from PIL import ImageDraw, ImageFont
FONT = REPO + '/assets/fonts/BTSilkscreenPL.ttf'
BLUE = ramp('#14203a', '#223c68', '#386096', '#6a96c8', '#b4d6f0')
SACK = ramp('#4a3424', '#7a5a38', '#a88450', '#cfae72', '#ecd69c')
FLESH = ramp('#5a2a36', '#8c4850', '#b86e68', '#d89a88', '#f2c8b0')
VIOL = ramp('#221a33', '#34274d', '#4a3a6a', '#6a578c')


def big_blood():
    s = Sym(40, 46, seed=2)
    bowl = (s.ellipse(20, 15, 13.5, 16) & s.rect(0, 15, 40, 34)) | s.ellipse(20, 15, 13.8, 3.4)
    stem = s.rect(18, 29, 22, 40) | s.ellipse(20, 34.5, 4.4, 2.4)
    foot = s.poly([(10, 44), (30, 44), (24, 38.5), (16, 38.5)]) | s.rect(9.5, 42.5, 30.5, 45)
    s.part(stem | foot, STEEL, R=3.5, bulge=0.9, noise=0.05)
    s.part(bowl, STEEL, R=9, bulge=0.9, noise=0.06)
    s.shift(s.rect(0, 20.5, 40, 22) & bowl, -1)                       # obręcz
    heap = (s.ellipse(20, 14, 12, 5.5) & s.rect(0, 0, 40, 15)) | s.ellipse(20, 14.6, 12, 2.6)
    s.part(heap, BLOOD, R=6, bulge=0.9, seam=VOID, bias=0.12)
    for x, l in ((8.6, 15), (12.5, 8), (30.6, 20), (26, 6)):
        drip(s, x, 15, l, 1.6)
    d = s.chain([(21, 5.5, 2.6), (21, 1.5, 0.6)]); s.part(d, BLOOD, R=2.6, bias=0.1)   # kropla nad kielichem
    s.px([(15, 11), (16, 10), (17, 10)], hexc('#f6c9c0'))
    s.part(s.ellipse(20, 26, 2.2), BLOOD, R=2.2, seam=STEEL[0], bias=0.15)
    return s


def big_souls():
    s = Sym(40, 46, seed=3)
    ring = s.ellipse(20, 5, 4.2) & ~s.ellipse(20, 5, 2.2)
    s.part(ring, STEEL, R=1.2, bias=0.1)
    cap = s.poly([(11, 14), (29, 14), (24, 8.5), (16, 8.5)]) | s.rect(9.5, 13, 30.5, 16)
    base = s.rect(9.5, 37, 30.5, 40) | s.poly([(11.5, 40), (28.5, 40), (26, 44), (14, 44)])
    glass = s.rect(11.5, 16, 28.5, 37)
    s.part(glass, ramp('#0e1a14', '#16281c', '#1e3a26', '#2c5234'), R=8, bulge=0.5, bias=0.1)
    fl = s.chain([(20, 31, 5.6), (19, 25, 3.8), (20.5, 20.5, 1.8), (21.5, 17.8, 0.6)])
    s.part(fl, GREEN, R=5, bulge=0.9, bias=0.12)
    core = s.chain([(20, 31.5, 3.2), (19.6, 27, 1.8), (20.2, 24, 0.8)])
    s.part(core, SOUL[1:], R=3, bias=0.2)
    s.px([(18, 31), (21, 31)], DEEP); s.px([(19, 33), (20, 33)], DEEP)          # twarz duszy
    for x in (11.5, 19.3, 27.2):
        s.part(s.rect(x, 16, x + 1.5, 37), STEEL[:4], R=1, bias=0.1)
    s.part(cap | base, STEEL, R=3, bulge=0.9, noise=0.05)
    for x, y in ((5, 22), (34, 19), (35, 30), (4, 33)):
        s.px([(x, y)], GREEN[3])
    s.px([(34, 18), (5, 21)], GREEN[4])
    return s


def big_sand():
    s = Sym(40, 46, seed=4)
    body = s.ellipse(20, 30, 14.5, 13) | s.poly([(12, 22), (28, 22), (25, 13), (15, 13)])
    neck = s.poly([(14, 13), (26, 13), (29.5, 5), (24, 7.5), (20, 4.5), (16, 7.5), (10.5, 5)])
    s.part(neck, SACK, R=3, bulge=0.8, noise=0.08, bias=-0.05)
    s.part(body, SACK, R=11, bulge=0.9, noise=0.12, nscale=4)
    s.part(s.chain([(14, 13.5, 1.5), (26, 13.5, 1.5)]), BLOOD, R=1.5, bias=0.1)   # sznur
    s.part(s.chain([(25, 14, 1.0), (28, 19, 0.9)]), BLOOD, R=1.0, bias=0.1)
    # znak klepsydry na worku
    for y in range(24, 37):
        t = abs(y - 30) / 6.0; hw = int(round(1 + 4 * t))
        s.px([(x, y) for x in range(20 - hw, 20 + hw + 1)], SACK[0])
    s.px([(x, 24) for x in range(14, 27)] + [(x, 36) for x in range(14, 27)], SACK[0])
    # piasek wysypany
    pile = s.poly([(27, 44), (39, 44), (34.5, 37.5)]) | s.poly([(1, 44), (10, 44), (5, 40)])
    s.part(pile, SAND, R=3, bulge=0.7, bias=0.15)
    for x, y in ((33, 34), (36, 36), (31, 31), (6, 37), (3, 39)):
        s.px([(x, y)], SAND[3])
    return s


def schematic():
    s = Sym(40, 46, seed=5)
    paper = s.poly([(7, 8), (33, 8), (33, 39), (7, 39)])
    s.part(paper, BLUE[:4], R=40, bulge=0.0, th=[-9, -8, 5], noise=0.0)
    s.shift(s.rect(7, 8, 33, 12) & paper, -1); s.shift(s.rect(7, 35.5, 33, 39) & paper, -1)
    ln = hexc('#d4e8fa'); l2 = BLUE[3]
    for x in range(10, 31, 4): s.px([(x, y) for y in range(13, 35, 2)], BLUE[1])   # siatka
    for y in range(14, 35, 4): s.px([(x, y) for x in range(9, 32, 2)], BLUE[1])
    # rysunek: koło zębate + wymiar + ostrze
    for i in range(24):
        an = i * math.pi / 12
        s.px([(int(round(16 + 5.2 * math.cos(an))), int(round(21 + 5.2 * math.sin(an))))], ln)
    for i in range(8):
        an = i * math.pi / 4
        s.px([(int(round(16 + 7 * math.cos(an))), int(round(21 + 7 * math.sin(an))))], ln)
    s.px([(15, 20), (16, 20), (17, 20), (15, 22), (16, 22), (17, 22), (15, 21), (17, 21)], ln)
    s.line(24, 14, 30, 14, ln); s.line(30, 14, 30, 26, ln); s.line(30, 26, 24, 20, ln); s.line(24, 20, 24, 14, ln)
    s.line(10, 31, 30, 31, l2); s.px([(10, 30), (10, 32), (30, 30), (30, 32)], l2)
    s.px([(12, 33), (13, 33), (15, 33), (16, 33), (17, 33), (20, 33), (21, 33)], l2)
    for y in (6.5, 40.5):
        s.part(s.chain([(5, y, 3.0), (35, y, 3.0)]), BLUE, R=3, bulge=1.0, seam=VOID, bias=0.1, noise=0.04)
        for x in (3.5, 36.5):
            s.part(s.ellipse(x, y, 2.4, 3.4), WOOD, R=2.4, seam=VOID, bias=0.2)
    s.part(s.ellipse(29, 36, 3.2), WAX, R=3.2, seam=VOID, bias=0.12)              # pieczęć
    return s


def scar():
    s = Sym(40, 46, seed=6)
    skin = s.ellipse(20, 23, 16, 16.5)
    for an, r, d in ((0.3, 3, 16.5), (1.3, 2.6, 18.6), (2.5, 3.2, 16.4), (3.6, 2.8, 17), (4.6, 2.4, 18.8), (5.5, 3, 16.6)):
        skin |= s.ellipse(20 + d * math.cos(an), 23 + d * math.sin(an) * 0.98, r)
    s.part(skin, FLESH, R=13, bulge=0.75, noise=0.12, nscale=5)
    path = [(10, 9), (14, 14), (13, 19), (19, 23), (18, 28), (24, 32), (24, 37), (29, 40)]
    wide = s.chain([(x, y, 2.6) for x, y in path]); s.shift(wide & skin, +1)
    cut = s.chain([(x, y, 1.25 if 0 < i < len(path) - 1 else 0.6) for i, (x, y) in enumerate(path)])
    s.part(cut, BLOOD[:4], R=1.3, bias=0.1)
    for (x0, y0), (x1, y1) in zip(path, path[1:]):                    # szwy
        mx, my = (x0 + x1) / 2, (y0 + y1) / 2; dx, dy = x1 - x0, y1 - y0; n = math.hypot(dx, dy)
        nx, ny = -dy / n, dx / n
        s.line(int(round(mx - nx * 4)), int(round(my - ny * 4)), int(round(mx + nx * 4)), int(round(my + ny * 4)), VOID)
        s.px([(int(round(mx - nx * 4)), int(round(my - ny * 4))), (int(round(mx + nx * 4)), int(round(my + ny * 4)))], hexc('#3a1416'))
    d = s.chain([(25.5, 38, 1.2), (25.5, 43.5, 1.5)]); s.part(d, BLOOD, R=1.5, bias=0.1)
    return s


def jackpot():
    s = Sym(40, 46, seed=7)
    big_skull(s, 3.5, 9, GOLDB, eye=None, sc=0.82)
    for sg in (-1, 1):
        ex = 3.5 + (20 + sg * 6.6) * 0.82
        s.part(s.ellipse(ex, 9 + 21.4 * 0.82, 2.2), BLOOD[1:], R=2.2, bias=0.25)
    cr = s.poly([(8.5, 14.5), (7.5, 3.5), (13.5, 9), (20, 1), (26.5, 9), (32.5, 3.5), (31.5, 14.5)])
    s.part(cr, GOLDB, R=4, bulge=0.8, seam=VOID, bias=0.12)
    s.part(s.rect(8, 12, 32, 15.6), GOLDB, R=2, seam=GOLDB[0], bias=0.05)
    for x, y in ((7.5, 3.2), (20, 1.2), (32.5, 3.2)):
        s.part(s.ellipse(x, y, 1.7), BLOOD, R=1.7, seam=VOID, bias=0.2)
    s.part(s.ellipse(20, 13.8, 1.6), BLOOD, R=1.6, seam=GOLDB[0], bias=0.2)
    for x, y in ((3, 20), (37, 26), (35, 9), (4, 36)):                # iskry
        s.px([(x, y), (x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)], GOLDB[3]); s.px([(x, y)], hexc('#fff4c0'))
    return s


SY = [('big_blood', big_blood, 'WIELKA KREW'), ('big_souls', big_souls, 'LATARNIA DUSZ'), ('big_sand', big_sand, 'WÓR PIASKU'),
      ('schematic', schematic, 'SCHEMAT'), ('scar', scar, 'BLIZNA'), ('jackpot', jackpot, 'ZŁOTA CZASZKA')]


def build():
    out = {}
    for k, f, _ in SY:
        lo, crisp = f().finish()
        hi = D.grade(crisp)
        hi.save(OUT + '/sym_%s.png' % k); out[k] = hi
        print(k, hi.size)
    return out


def sheet(out, panel='panel_B.png'):
    Z = 2
    src = Image.open(OUT + '/' + panel).convert('RGB')
    f1 = ImageFont.truetype(FONT, 40); f2 = ImageFont.truetype(FONT, 24); f3 = ImageFont.truetype(FONT, 16)
    tw, th = 157 * Z, 178 * Z
    Wd = 60 + 6 * (tw + 24) + 36; Hh = 120 + th + 80 + 200
    im = Image.new('RGB', (Wd, Hh), (0x1b, 0x1a, 0x1d)); d = ImageDraw.Draw(im)
    d.text((Wd // 2, 40), 'SYMBOLE NAGRÓD BONUSOWYCH (SZKIC)', font=f1, fill=(0xf3, 0xd8, 0xd8), anchor='mm')
    d.text((Wd // 2, 82), 'PIXEL ART 3 PX · NA PŁYTKACH MASZYNY BONUSOWEJ · POWIĘKSZENIE ×2', font=f3, fill=(0xb1, 0x8b, 0x8b), anchor='mm')
    cells = [(193, 413), (360, 413), (528, 413), (193, 599), (360, 599), (528, 599)]
    for i, (k, _, name) in enumerate(SY):
        x, y = cells[i]
        tl = src.crop((x - 6, y - 6, x + 151, y + 172)).convert('RGBA'); hi = out[k]
        tl.alpha_composite(hi, ((tl.width - hi.width) // 2, (tl.height - hi.height) // 2))
        X = 48 + i * (tw + 24)
        im.paste(tl.convert('RGB').resize((tw, th), Image.NEAREST), (X, 120))
        d.text((X + tw // 2, 120 + th + 26), name, font=f2, fill=(0xf3, 0xd8, 0xd8), anchor='mm')
        d.text((X + tw // 2, 120 + th + 52), 'sym_%s.png' % k, font=f3, fill=(0xb1, 0x8b, 0x8b), anchor='mm')
        im.paste(hi, (X + tw // 2 - hi.width // 2, 120 + th + 80), hi)
    im.save(OUT + '/symbole_bonus.png')


if __name__ == '__main__':
    sheet(build())
