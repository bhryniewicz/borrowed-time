# Dozorca kotłowni (`boiler_warden`) – figura chodząca po sali

Styl małych demonów hordy (29.12.2026, ROBOCZE): twarde ziarno, 5 płaskich tonów na materiał, tusz między częściami. Z ilustracji 1 autora.

- `figure.js` – bryła jako jedno pole odległości (GLSL w three.js), pozy i spis taśm; numery materiałów w nagłówku.
- `look_toy.json` – barwy na ekranie; zmiana kolorów nie wymaga renderu (`render.sh` tylko przemaluje gotowe bufory).
- `render.sh` – bufory i farba klatka po klatce; `bufor.py` – pakowanie buforów. Wspólne narzędzia: `../../bossy/kit/`.

    THREE_DIR=<…/node_modules/three> ./render.sh <katalog roboczy> [taśma:klatka …]
    python3 ../../bossy/kit/pack_same.py <katalog roboczy>/raw <katalog roboczy>/kl boss_fig_boiler_warden [--gra]

Pozy ręki latarni, `swing`, `lean` i `bob` są podstawą tablicy `HAND` w `scripts/ui/boss_fx/boiler_warden.gd`. Zmiana póz = policzyć ją od nowa.

Przed `pack_same.py`: `bufor.py brzeg <katalog roboczy>/kl 224 222 walk` – dwie końcówki trenu wystają z kadru marszu o kilka px.
