# Główny destylator – figura na sali (`distiller`, 29.12.2026, ROBOCZE)

Styl małych demonów: bryła three.js (SDF) → bufory → twarda farba z `../../bossy/kit/`. Gra dostaje tylko PNG.

| Plik | Co robi |
| --- | --- |
| `figure.js`, `pose.js` | bryła, materiały i kadry taśm; pozy (`idle`, `walk`, `attack`, `hit`, `die`) |
| `render.py` | bufory po jednej klatce (`.npz`); `BUFORY=<kat>` – gdzie trzymać surowe pliki |
| `maluj.py`, `look_toy.json` | barwy i tony; opar, krew, płyn, odłamki, popiół |
| `mapa.py` | mapa kolby na każdej klatce, szkło, miejsca w `data/boss_fx/distiller.json` |
| `kadr.py` | rozmiar i kotwica taśm w `data/assets.json` i `.tres` |
| `fx/` | ssawka, wąż, oprawa, opar i rozprysk (dawny malowany styl) |

```
THREE_DIR=<pakiet three> python3 render.py /tmp/k/raw          # albo: walk attack:4 …
python3 maluj.py /tmp/k/raw /tmp/k/kl
python3 kadr.py /tmp/k/raw/meta.json
python3 ../../bossy/kit/pack_same.py /tmp/k/kl /tmp/k/kl boss_fig_distiller --gra
python3 mapa.py /tmp/k/raw /tmp/k --gra                        # po każdej zmianie póz lub bryły
THREE_DIR=<pakiet three> node fx/render.mjs /tmp/k/fx && python3 fx/fx.py /tmp/k/fx --gra
```
