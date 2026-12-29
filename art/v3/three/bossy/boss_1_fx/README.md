# Boss 1 – znaki umiejętności (`scripts/ui/boss_fx/boiler_warden.gd`)

- `figure.js`, `look.json` – latarnia (zapalona, zgaszona) i koło zaworu; render i farba z `../kit/`.
- `pool.py` – krąg światła na posadzce z cieniami prętów klatki, malowany pędzlem z `../kit/paint.py`.

    THREE_DIR=<…/node_modules/three> ./run.sh <katalog roboczy>    # zapis do assets/sprites/v3/boss_fx/

Pozycje latarni w ręku (`data/boss_fx/boiler_warden.json`) liczy z póz `glass()` w `../../boss_figures/boiler_warden_v4/figure.js`. Zmiana póz = policzyć je od nowa.
