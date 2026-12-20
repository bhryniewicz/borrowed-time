import sys
import panels
from panels import *
_argv = panels._argv
v = _argv[0] if _argv else 'B'
os.makedirs(OUT + '/best', exist_ok=True)
im = Image.open(SRC).convert('RGBA')
for x0, y0, x1, y1 in G.CUR_ICONS:           # jak w gen_side_panel_v6.main
    icon = im.crop((x0, y0, x1, y1)); bg = G.median_color(im, (x0, y1 + 2, x1, y1 + 10))
    im.paste(bg, (x0, y0, x1, y1))
    mask = Image.new('L', icon.size)
    mask.putdata([255 if sum(abs(a - b) for a, b in zip(p[:3], bg[:3])) > 24 else 0 for p in icon.getdata()])
    im.paste(icon, (x0, y0 - G.CUR_LIFT), mask)
frame0, _, _ = G._cut_lever(im)
full = build(v, np.asarray(im.convert('RGB')))
frame = build(v, np.asarray(frame0.convert('RGB')), knob=False)
knob, rod = G._lever_masks(W, H, 0.0); rod = rod & ~knob
s = 1080 / H; w = round(W * s)
big = frame.resize((w, 1080), Image.LANCZOS)
T, F = G.TOP_H, G.FILL_H
big.crop((0, 0, w, T)).save(OUT + '/best/side-panel-top.png')
big.crop((0, T - F, w, T)).save(OUT + '/best/side-panel-fill.png')
big.crop((0, T, w, 1080)).save(OUT + '/best/side-panel-bottom.png')
big.save(OUT + '/best/side-panel-frame.png')
fa = np.asarray(full)
for name, m in (('side-panel-lever.png', rod), ('side-panel-lever-knob.png', knob)):
    p = fa.copy(); p[..., 3] = np.where(m, 255, 0); p[~m, :3] = 0
    sp = Image.fromarray(p, 'RGBA').resize((w, 1080), Image.LANCZOS)
    bb = sp.getbbox(); sp.crop(bb).save(OUT + '/best/' + name); print(name, bb)
# kontrola: złożenie
chk = big.copy()
sl = json.load(open(REPO + '/assets/ui/side_panel/v6/side-panel-slots.json'))
for n, k in (('side-panel-lever.png', 'lever_rod'), ('side-panel-lever-knob.png', 'lever_knob')):
    chk.alpha_composite(Image.open(OUT + '/best/' + n), tuple(sl[k][:2]))
chk.save(OUT + '/best/_zlozenie_kontrolne.png')
import glob
for f in sorted(glob.glob(OUT + '/best/*.png')):
    a = Image.open(f); o = REPO + '/assets/ui/side_panel/v6/' + os.path.basename(f)
    print(os.path.basename(f), a.size, Image.open(o).size if os.path.exists(o) else '-')
