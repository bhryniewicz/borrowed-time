# Anioł NIMB-u v4 – figura i ruch z konceptu autora (29.12.2026; taśmy wgrane jako `boss_fig_angel_nimbus*`, bossa nie ma jeszcze w `data/bosses.json`)
**W grze od 31.12.2026: wygląd matowy** – `mat/` (`mat.json`, lotki bez zębów w `mat/figure.js`, aura `mat/aura.py`) + `../_mat/`, instrukcja `../MAT.md`. Poprzednie taśmy: `art/v3/archiwum_bossy_przed_matem/angel_nimbus/`. Uruchamianie: `python3 -B ../_mat/tasmy.py mat <wynik> --mat=mat_b2`, potem `--gra`, kopia taśm do `<czyste>`, `python3 -B mat/piorun.py <czyste> <roboczy> --gra` i `python3 -B mat/aura.py <roboczy> --gra` (1.01.2027: pioruny i aura w macie; taśmy sprzed zmiany, gotowe jako `<czyste>`: `…/angel_nimbus/fx/mat_31_12/`). Klatki idle/walk/attack/hit są o 32 px wyższe u dołu (aura 16), `anchor` i skala bez zmian.
Postać i barwy: `ilustracja_autora.png`; z małych demonów tylko kreska i cieniowanie. Potok z `../boiler_warden_v4/` (siatki three.js w node → `raster.c` → farba, bez przeglądarki).
```
export THREE_DIR=<pakiet three>
PX=128 JOBS=3 PORCJA=1 python3 tasmy.py <wynik> [idle walk attack hit die | a:0 idle:0,6 …]   # klatki 928×672, stopy (448, 624), barwa pliku gry; PX=64 = szybka próba
python3 gra.py <wynik> <gra>             # taśmy przycięte do własnych kadrów (6 kolumn), aura w połowie rozdzielczości, sprite, .tres, wpisy.json
node punkty.mjs data/boss_fx/angel_nimbus.json   # kryształ, twarz, laska na każdej klatce, miejsce uderzenia pioruna
python3 glebia.py <boss_splash…png> <…_depth.png>  # plansza z konceptu i mapa głębi
python3 podglad.py <wynik> <plik.png> <skala> <kolumny> a:0 idle:0,6 …   # klatki z konturem gry
python3 pokaz.py <gra> <wyjście>         # klatki.png, ruch.mp4
```
Skala na ekranie: 0.72 px na px pliku (skrzydła w górze nie wchodzą na pasek życia). `film_probe.gd.txt` – film z prawdziwej sali, figura i aura podmienione w pamięci; `aura.py` – wariant A (w grze) i B (do wglądu); `sala_probe.gd.txt`, `plansza.py` – etap figury.
`parts.js` klocki (`feather` lotka, `gear`, `gem`, `zig` piorun, `within` – macierz na grupę części, `env.floor` – co sięga posadzki, kładzie się na niej) · `figure.js` budowa · `ruch.js` POZA i taśmy · `look.json` barwy.
## Ruch
idle 24 kl. 13/s · walk 24 kl. 18/s (35 px/s) · attack 20 (cios 11) · hit 8 · die 28 (posadzka 13).
- `beat(u)` – jedno machnięcie: 42% cyklu szybko w dół, reszta powoli w górę. Ramię, przedramię i dłoń czytają je z opóźnieniem 0 / 0.07 / 0.17, stąd fala do końcówek; w powrocie skrzydło się składa (`reach`, `fan`), a lotki stają krawędzią (`open`). Ciało unosi się po uderzeniu.
- Łańcuchy: wahadło z przyspieszenia zaczepu (`sim`). Szata czyta pozę sprzed `lag` klatek.
- Zębatki: `gears` liczy pętle, każde koło robi całkowitą liczbę swoich okresów (najwyżej 1/6 zęba na klatkę).
- Śmierć: `brkL brkR` pękające skrzydła, `fall` zapadanie szaty, `T` czas dla urwanych części – chwile w `OFF` (lotki, koła), aureola 8.5, laska 9.5; tor lotu liczy `drop()`. `cry` gasi kryształ, oczy i laskę, `aura` siłę poświaty.
## Pola pozy
ciało `dx lift lean trail ph amp tear head bob` · skrzydła (stopnie od poziomu, + w górę) `a1 a2 a3 fan open bow asym reach` · mechanizmy `halo gears` · łańcuchy `chL chL2 chR chR2 chS` · laska `arm staff` (rad, + w górę) · światło `pulse bolt bseed dim cry` · piorun w posadzkę `strike sseed` · trafienie `rip burst` · śmierć `brkL brkR fall T dis`.
Liczba części i siatka muszą być w każdej pozie te same; ukryte części leżą poza kadrem (90, 90).
## Czego brakuje w grze
Aury gra nie rysuje: taśmy `boss_fig_angel_nimbus_aura_<stan>` mają te same klatki co figura i leżą pod nią. Wystarczy drugi `TextureRect` w `BossFigure._body` pod `_sprite` (bez shadera konturu), który w `figure_tape.gd` dostaje tę samą klatkę co figura (jak `_follow` w `film_probe.gd.txt`).
