from base import *
from PIL import ImageDraw, ImageFont
FONT = REPO + '/assets/fonts/BTSilkscreenPL.ttf'
GS = 519 / 869
# --- arkusz propozycje.png
f1 = ImageFont.truetype(FONT, 48); f2 = ImageFont.truetype(FONT, 32); f3 = ImageFont.truetype(FONT, 16)
names = [('A', 'KOSTNICA', 'kość, czaszki, gromnice'), ('B', 'KRWAWY OŁTARZ', 'bordo, złoto, łańcuchy, kielich'), ('C', 'PASZCZA DEMONA', 'obsydian, rogi, kły, żar')]
src = Image.open(SRC)
gap = 50; Wd = 60 + 4 * 869 + 3 * gap + 60; Hd = 150 + 1810 + 130
sh = Image.new('RGB', (Wd, Hd), (0x1b, 0x1a, 0x1d)); d = ImageDraw.Draw(sh)
d.text((Wd // 2, 60), 'MASZYNA BONUSOWA „3 CZASZKI" · PROPOZYCJE (SZKICE)', font=f1, fill=(0xf3, 0xd8, 0xd8), anchor='mm')
d.text((Wd // 2, 112), 'TEN SAM UKŁAD I ROZMIAR CO ZWYKŁY PANEL (869×1810) · POLA 3×3 I WAJCHA W TYCH SAMYCH MIEJSCACH', font=f3, fill=(0xb1, 0x8b, 0x8b), anchor='mm')
items = [('—', 'ZWYKŁA MASZYNA', 'dla porównania', src)] + [(a, b, c, Image.open(OUT + '/panel_%s.png' % a)) for a, b, c in names]
for i, (a, b, c, im) in enumerate(items):
    x = 60 + i * (869 + gap)
    sh.paste(im.convert('RGB'), (x, 150))
    d.text((x + 434, 150 + 1810 + 42), (a + ' · ' if a != '—' else '') + b, font=f2, fill=(0xf3, 0xd8, 0xd8) if a != '—' else (0xb1, 0x8b, 0x8b), anchor='mm')
    d.text((x + 434, 150 + 1810 + 86), c.upper(), font=f3, fill=(0xb1, 0x8b, 0x8b), anchor='mm')
sh.save(OUT + '/propozycje.png')
sh.resize((sh.width // 2, sh.height // 2), Image.LANCZOS).save(OUT + '/t_propozycje_small.png')

# --- podglądy w kadrze gry
sl = json.load(open(REPO + '/assets/ui/side_panel/v6/side-panel-slots.json')) if (json := __import__('json')) else None
PX0 = 1920 - 519
def with_panel(frame, syms=None):
    f = frame.convert('RGBA')
    pan = Image.open(OUT + '/best/side-panel-frame.png').convert('RGBA')
    hud = frame.crop((PX0, 0, 1920, 1080)).convert('RGBA')
    f.alpha_composite(pan, (PX0, 0))
    # liczniki HUD z klatki (czas, waluty) – przeniesione jasne piksele cyfr
    ha = np.asarray(hud).astype(int); pa = np.asarray(f.crop((PX0, 0, 1920, 1080))).copy()
    for (x, y, w, h) in ([150, 610, 225, 70], [113, 763, 300, 60]):
        reg = ha[y:y + h, x:x + w]; lum = reg[..., :3].sum(-1)
        m = lum > 330
        pa[y:y + h, x:x + w][m] = reg[m]
    f.paste(Image.fromarray(pa.astype(np.uint8), 'RGBA'), (PX0, 0))
    if syms:
        for i, k in enumerate(syms):
            s = Image.open(OUT + '/sym_%s.png' % k) if os.path.exists(OUT + '/sym_%s.png' % k) else Image.open(MOCK + '/symbols/final/%s.png' % k)
            s = s.resize((round(s.width * GS), round(s.height * GS)), Image.LANCZOS)
            x, y, w, h = sl['reel_%d' % i]
            f.alpha_composite(s, (PX0 + x + (w - s.width) // 2, y + (h - s.height) // 2))
    for n, k in (('side-panel-lever.png', 'lever_rod'), ('side-panel-lever-knob.png', 'lever_knob')):
        f.alpha_composite(Image.open(OUT + '/best/' + n), (PX0 + sl[k][0], sl[k][1]))
    return f

fr = Image.open(OUT + '/frame_end.png')
f = with_panel(fr, ['big_blood', 'schematic', 'big_souls', 'scar', 'jackpot', 'big_sand', 'big_souls', 'big_blood', 'schematic'])
msg = Image.open(OUT + '/komunikat_1.png')
msg = msg.resize((1440, 810), Image.NEAREST)          # 4 px -> 3 px na piksel grafiki, bez rozmycia
dark = Image.new('RGBA', (PX0, 1080), (13, 12, 15, 90)); f.alpha_composite(dark, (0, 0))
f.alpha_composite(msg, (700 - 720, 540 - 405 - 30))
f.convert('RGB').save(OUT + '/podglad_bonus.png')

fr = Image.open(OUT + '/fr_9.png').convert('RGBA')
st = Image.open(OUT + '/wielki_strzal.png'); st = st.resize((st.width * 3 // 4, st.height * 3 // 4), Image.NEAREST)
fr.alpha_composite(st, (700 - st.width // 2, 16))
fr.convert('RGB').save(OUT + '/podglad_strzal.png')
