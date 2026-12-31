# Pan 777 v4 – żywy automat z ilustracji (28–29.12.2026, w grze: wariant `a`)
Postać i barwy: `boss_splash_triple_seven`; z małych demonów tylko kreska i cieniowanie. `a` = sam automat, `b` = ze szponem i pięścią (nieużyty).
```
THREE_DIR=<pakiet three> PX=96 ROB=2 PACZKA=7 python3 tasmy.py <wynik> [idle walk:0,6 …]   # bufory → farba → taśmy PNG 576×400; PX=64 = szybka próba
python3 podglad.py <wynik> <plik.png> <skala> <kolumny> idle:0,12 …                        # klatki z konturem gry
python3 pokaz.py <wynik> <kadr sali>                                                        # klatki.png, ruch.mp4 (czyta tasmy.json: klatki, fps)
node --experimental-default-type=module punkty.mjs > data/boss_fx/triple_seven.json         # okno bębnów na każdej klatce (efekty umiejętności)
python3 <ten katalog>/wgraj.py <wynik>      # z katalogu repo: taśmy, .tres, sprite, wpisy boss_fig_triple_seven* w data/assets.json; potem import i punkty.mjs
```
`parts.js` klocki siatek, `figure.js` budowa, `ruch.js` POSE i taśmy, `stage.js` bufory (pasami, mało pamięci), `paint.py` farba, `look.json` barwy, `film_probe.gd.txt` film z walki.
Kadr 576×400, stopy (288, 390): zapas u góry na kapelusz i podskok. idle 24 · walk 24 · attack 20 (cios 11) · hit 8 · die 28 (o posadzkę 15; klatki 18–20 trwają dwa tiki).
## Ruch
`cialo` = ciężar skrzyni (przechył na krawędzi, podskok, ugięcie), `sprezyny` = kapelusz, głowa, szata i dźwignia liczone w czasie za ciałem – spóźniają się same. `kreci` = bęben (bieg, stop z przestrzałem), `rzut` = spadanie z odbiciami.
Figura nie odbija się w lewo (`no_flip`, cyfry), więc marsz jest symetryczny. Pola pozy opisane w `ruch.js`; liczba i siatka części musi być w każdej pozie ta sama, bo farba czyta pozę `rest`. Wyjątek: bębny (`live`) – tam (s, q) przewija symbole.
## Wygląd matowy (31.12.2026, teraz w grze)
`mat.json` bryła i barwy, `mat_hook.py` malunek bębnów, oczu, lampek, żaru i ronda, `poza.mjs` pola pozy dla niego; render i wgranie: `../MAT.md`. `mat_fx.py <katalog> [--gra]` = 8 znaków `boss_fx_triple_seven_*`.
Poprzedni wygląd (malowany `paint.py`): `art/v3/archiwum_bossy_przed_matem/triple_seven/`.
