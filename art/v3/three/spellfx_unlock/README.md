# spellfx_unlock – Wyścig szczurów, Wspólna wina, Burza mózgów, Bomba zegarowa (automat bojowy, na całą salę)

1. `THREE_DIR=<pakiet three> node render.mjs <robocze> [taśma,…]` – podmalówki (światło + numer materiału), klocki z `../icons_painted/kit.js`;
2. `python3 pack.py <robocze> [podgląd.png] [taśma,…]` – malowanie rampami ikon (`../../gen_icons_painted.py`) → `assets/sprites/v3/roj/spellfx_*.png`;
3. z katalogu repo `python3 art/v3/three/spellfx_unlock/register.py` – wpisy w `data/spell_fx/<zaklęcie>.json`, `data/assets.json`
   i zielone loty symboli do kamienia (`spellfx__screen_travel_*`); potem `godot --headless --import`.

Rozmiary i kotwice taśm: `tapes.json` (piksele logiczne, w grze ×2). Ikony: `../icons_painted/spells_unlock.js`.
W grze: `scripts/ui/j4/spell_fx/{rat_race,shared_blame,brainstorm,time_bomb}.gd`, a to, co trwa do końca zaklęcia – `_hall_bonds.gd`.
Bomba (`bomb_*`): ta sama bryła co ikona (`timeBomb` w `../icons_painted/spells_unlock.js`), na sali rysuje ją `_hall_bomb.gd`
według lontu z logiki; kolory ognia = rampa `fire` w `pack.py`. Promień tarczy na posadzce idzie z `radius_px` (taśma dla 240 px).
