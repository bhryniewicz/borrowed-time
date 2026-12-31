# Komornik z dzwonami v4 – z ilustracji (29.12.2026, w grze: `boss_fig_bell_bailiff*`)
Postać i barwy: `boss_splash_bell_bailiff`; z małych demonów tylko kreska i cieniowanie. Kierunek zatwierdzony na Panu Nadgodzinie, potok z `overtime_v4`.
```
THREE_DIR=<pakiet three> PX=64 ./render.sh <raw> a:0 && python3 paint.py <raw>/a_0 <ekran.png> <gra.png>   # jedna klatka 512×416, stopy (240, 396)
THREE_DIR=… PX=96 N=2 python3 tasmy.py <wynik> [idle walk:0,6 …]   # bufory → farba → kl/*.png + kl/*.json (miejsca dzwonów) → taśmy PNG; PX=64 = próba
python3 podglad.py <wynik> <plik.png> <skala> <kolumny> idle:0,12 …  # klatki z konturem gry
python3 pokaz.py <wynik> <kadr sali>                                # klatki.png, ruch.mp4 (czyta tasmy.json)
THREE_DIR=… node render.mjs . <raw> dzwon:0 && python3 dzwon.py <raw>/dzwon_0 <plik.png>                   # boss_fig_bell_bailiff_bell (bije / pęknięty)
```
`parts.js` klocki, `figure.js` budowa, `ruch.js` POZA i taśmy, `stage.js` bufory i strzępienie, `paint.py` farba, `look.json` barwy, `film_probe.gd.txt` film z walki.
## Ruch
idle 24 · walk 24 · attack 16 (cios 9) · hit 8 · die 24 (tablica o posadzkę 14). Ciało prowadzą klucze w `ruch.js` (`base`), a wszystko, co wisi – dzwony, serca, tablica, ogniwa, łańcuch, dół szaty – liczy wahadło z przyspieszenia karku (`sim`), więc nie trzeba go kluczować.
Kroku nie widać, bo nie ma nóg: `legL/R`, `upL/R` przesuwają połówki dołu szaty (podpora cofa się równo z marszem 35 px/s).
Śmierć: `free1–3` urwane dzwony (lot i odbicia w `loose`), `fall` zapadanie szaty, `slab`/`slabY` tablica spada sama, `dim` gasnąca twarz.
Farba jest przyklejona do spoczynku `REST` (`a:0`); liczba i siatka części muszą być w każdej pozie te same. Miejsca dzwonów na klatkach → `data/boss_fx/bell_bailiff.json`.
## Matowy wygląd (31.12.2026, teraz w grze; instrukcja `../MAT.md`)
```
THREE_DIR=… DALEJ=1 PX=128 python3 -B ../_mat/tasmy.py . <wynik> --mat=mat_b2 && python3 -B ../_mat/tasmy.py . <wynik> --gra   # taśmy i sprite
THREE_DIR=… python3 -B mat_fx.py <wynik> --gra                                                             # dzwon z piersi i dzwony umiejętności
```
`mat.json` bryła i barwy · `mat_hook.py` łuna tablicy, światło twarzy (gaśnie z polem `dim`) · `mat_fx.py` `boss_fig_bell_bailiff_bell` (z bryły figury) i `boss_fx_bell_bailiff_*` (rysowane wprost).
Lokalnie nadpisany tylko próg łuny (`preset.luna`): twarz jest mała i przy wspólnym progu nie oświetla niczego. Miejsca dzwonów w `data/boss_fx/bell_bailiff.json` bez zmian.
Stary wygląd: `art/v3/archiwum_bossy_przed_matem/bell_bailiff/`; `paint.py`, `tasmy.py`, `dzwon.py` dalej go dają. `cloth`/`strips`: część strzępów schowana w `mat.json` (`wyrzuc`).
