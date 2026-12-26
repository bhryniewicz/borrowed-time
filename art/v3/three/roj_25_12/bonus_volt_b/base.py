"""Podkłady: pusta zwykła obudowa (bez symboli i liczników), mur dołu w barwach v6, tekstury dla three.js."""
import sys
from pathlib import Path
import numpy as np
from PIL import Image

R = Path(__file__).resolve().parents[5]
UI = R / 'assets/ui/side_panel'
OUT = Path(sys.argv[1]) / 'base'
OUT.mkdir(parents=True, exist_ok=True)


def rgba(p):
    return Image.open(p).convert('RGBA')


n = Image.new('RGBA', (519, 1080))
n.paste(rgba(UI / 'v6/side-panel-top-wall.png'), (0, 0))
n.paste(rgba(UI / 'v6/side-panel-bottom-wall.png'), (0, 956))
n.save(OUT / 'frame_v6.png')
bay = rgba(UI / 'v6/tabs/tab-bay.png')
n.alpha_composite(bay, (104, 802))
st = rgba(UI / 'v6/tabs/tab-stones.png')
for i, x in enumerate((132, 218, 304)):
    n.alpha_composite(st.crop((i * 88, 0, i * 88 + 88, 129)), (x, 830))
n.save(OUT / 'normal.png')

# mur: rysunek cegieł istniejącego lower_wall, tony i ziarno z v6
w = np.array(rgba(UI / 'bonus/lower_wall.png')).astype(float)
lum = w[..., 0] * .5 + w[..., 1] * .3 + w[..., 2] * .2
lv = np.interp(lum, [10, 20, 32, 42, 60, 90], [13, 24, 33, 38, 50, 58])
g = np.array(n)[..., :3].astype(float).mean(2)
stone = g[430:572, 60:100]
stone = np.concatenate([stone, stone[::-1]], 0)
stone = np.concatenate([stone, stone[:, ::-1]], 1)
stone = np.tile(stone / stone.mean(), (2, 7))[:356, :519]
lv = lv * (1 + (stone - 1) * .55) * .92
rgb = np.stack([lv * .985, lv * .965, lv * 1.16], 2)
o = np.dstack([np.clip(rgb, 0, 255), w[..., 3]]).astype(np.uint8)
Image.fromarray(o).save(OUT / 'wall.png')
# tekstury: metal (płyta pola), kamień
Image.fromarray(np.array(n)[262:330, 122:196]).resize((128, 128), 1).save(OUT / 'plate.png')
n.crop((60, 430, 100, 572)).save(OUT / 'stone.png')
