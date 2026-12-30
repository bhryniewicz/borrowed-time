"""Kopia ../narzedzia/plansza.py BEZ odbicia (siodemki czytaja sie od lewej).
python3 plansza.py <katalog> "<Nazwa>" [wys. w sali]: obecna | szkic 1 | szkic 2 | wersja 4; u gory duze, na dole w sali."""
import sys, os, numpy as np; S = '/tmp/claude-0/s/944135267093/scratchpad'; sys.dont_write_bytecode = True; sys.path.insert(0, S+'/p57_szkice')
from kreska import w_sali, skala, przytnij; from PIL import Image, ImageDraw, ImageFont
D = os.path.abspath(sys.argv[1]); ID = os.path.basename(D); nazwa = sys.argv[2]; h = int(sys.argv[3]) if len(sys.argv) > 3 else 345
F = lambda s: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', s); T = (232, 220, 208); M = 30; w, dw, H = 620, 1240, 1060; okno = (395, 335, 1215, 875)
K = [('OBECNA Z GRY', f'{S}/p57_szkice/{ID}/obecna.png', h*.92, .5, w), ('SZKIC 1', f'{S}/p57_szkice/{ID}/figura.png', h*.95, .97, w), ('SZKIC 2 – nowe ręce', f'{S}/p61_rece/{ID}/figura.png', h*.95, .97, w), ('WERSJA 4 – malowana, z jednej bryły', D+'/figura.png', h, .97, dw)]
kh = round(540*dw/820); P = Image.new('RGB', (M+sum(k[4]+M for k in K), 150+H+70+kh+M), (40, 38, 50)); d = ImageDraw.Draw(P); d.text((M, 22), f'{nazwa} – wersja 4 (szkic, nic nie jest w grze)', font=F(38), fill=T); x = M
for op, pl, hh, lite, W in K:
    im = przytnij(Image.open(pl).convert('RGBA')); d.text((x, 94), op, font=F(28), fill=T); g = im; s = min((W-20)/g.width, (H-20)/g.height); f = Image.fromarray(np.uint8(skala(g, g.height*s)*255)); pole = Image.new('RGB', (W, H), (47, 45, 58)); pole.paste(f, ((W-f.width)//2, H-10-f.height), f); P.paste(pole, (x, 150)); q = W/820; d.text((x, 150+H+18), f'w sali, postać {round(hh)} px'+(f', powiększenie {q:.1f}×' if W == dw else ', pomniejszone'), font=F(24), fill=T); P.paste(w_sali(im, hh, okno=okno, powiek=q, lite=lite, odbij=False).resize((W, round(540*q))), (x, 150+H+60)); x += W+M
P.save(D+'/plansza.png'); print(P.size)
