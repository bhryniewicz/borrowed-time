# Boss 5 – alchemik z kolbą w brzuchu (`distiller`, 28.12.2026, ROBOCZE)

Podmalówka z three.js + malowanie. Gra dostaje tylko PNG; nic z tego folderu nie jest ładowane przez Godota.

| Plik | Co robi |
| --- | --- |
| `tekstura.py` | farba z ilustracji autora: tło i kolba zaklejone barwą płaszcza |
| `scene.glsl.js` | bryła jako jedno pole odległości (bez szwów między częściami); farba przyklejona do ciała |
| `pose.js` | pozy taśm: `idle`, `walk`, `attack`, `hit`, `die` |
| `scene.js`, `index.html`, `render.mjs` | render klatek w Chromium bez okna |
| `maluj.py` | plamy, zjedzony obrys, mgła u dołu; opar, krew, szkło, kałuża, popiół |
| `pack.py` | taśmy, `SpriteFrames`, sprite statyczny; na stdout wpisy do `data/assets.json` |

```
python3 tekstura.py <boss_5.png> /tmp/k/farba.png
THREE_DIR=<pakiet three> node render.mjs /tmp/k/farba.png /tmp/k/raw --px=82      # albo: walk attack:4 …
python3 maluj.py /tmp/k/raw /tmp/k/kl
python3 pack.py /tmp/k/kl /tmp/k/raw/meta.json > /tmp/k/wpisy.json
```

## Efekty umiejętności (`fx/`)

`fx.js` renderuje mapę kolby na każdej klatce taśm (R, G = punkt na szkle, A = widoczne szkło), szkło, ssawkę, węża
i oprawę; `fx.py` je maluje, robi opar i rozprysk, a miejsca kolby wpisuje do `data/boss_fx/distiller.json`.
Po zmianie póz postaci trzeba zrobić mapy od nowa.

```
THREE_DIR=<pakiet three> node fx/render.mjs /tmp/k/fx      # sam dodatek `parts` pomija mapy
python3 fx/fx.py /tmp/k/fx --gra
```
