# Odwrócony v4 – figura z ilustracji (28.12.2026, W GRZE)
Postać i barwy: `boss_splash_turned_back` (punkty mierzone w px ilustracji); z małych demonów tylko kreska i cieniowanie. Potok z `../overtime_v4/`.
```
THREE_DIR=<pakiet three> PX=96 N=3 python3 tasmy.py <wynik> [rest:0 idle walk:0,6 …]   # bufory → farba → taśmy PNG 544×398, stopy (272, 392), tasmy.json; PX=64 = szybka próba, 128 wymaga ok. 2 GB na proces
python3 podglad.py <wynik> <plik.png> <skala> <kolumny> idle:0,12 …                    # klatki z konturem gry
python3 pokaz.py <wynik> <kadr sali 1920×1080>                                        # klatki.png, ruch.mp4
```
`film_probe.gd.txt` – film z prawdziwej walki (figura z gry). `sala_probe.gd.txt` – porównanie w sali.
Pliki gry są odkręcone od `look` (gain 1.35, gamma 0.78) z wpisu `boss_fig_turned_back` w `data/assets.json`: po zmianie `look` trzeba przemalować.
`parts.js` klocki (`lathe` = kolec, `ribbon flat` = poziome przekroje), `figure.js` budowa, `ruch.js` POZA (`BASE`) i taśmy, `stage.js` bufory i strzępienie, `paint.py` farba, `look.json` barwy.
## Ruch: idle 24 · walk 24 · attack 16 (cios 9) · hit 8 · die 24 (o posadzkę 13)
Natura: odwrotna kolejność – obręcz i kolce ruszają pierwsze i ciągną go za plecy, głowa i wleczony rąbek zostają. Dół czyta pozę sprzed `lag` klatek.
Atak: `ik` prowadzi dłoń na trzon kolca 0 (`grab`), `hold` + `hAng` = kolec w dłoni, `sz`/`front` = przed plecami, `smear` = smuga. Śmierć: `REL`/`LAND` w `figure.js` (kiedy wypada i gdzie ląduje każdy kolec), `fall` = opadnięcie pustego płaszcza (`sink`), obręcz odtacza się sama, `dis` = rozpad.
Krew: `blood` = chwila wytrysku, 28 kropel z dziur po kolcach. Liczba i siatka części musi być w każdej pozie ta sama.

## Wygląd matowy (1.01.2027, W GRZE)
`mat.json`, `mat_hook.py`, `mat_sprzataj.py`, `mat_fx.py` – kolejność w `../MAT.md`. Poprzedni wygląd: `art/v3/archiwum_bossy_przed_matem/turned_back/`.
