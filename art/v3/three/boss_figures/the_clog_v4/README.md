# Zator v4 – masa z ilustracji (w grze od 29.12.2026)
Postać i barwy: `boss_splash_the_clog` (punkty mierzone wprost na niej); z małych demonów tylko kreska. Potok z `overtime_v4`, ale bez przeglądarki.
```
THREE_DIR=<pakiet three> PX=128 python3 tasmy.py <wynik> [idle walk:0,6 …]   # siatki → bufory → farba → taśmy PNG 552×400; PX=64 = szybka próba
python3 podglad.py <wynik> <plik.png> <skala> <kolumny> idle:0,12 …           # klatki z konturem gry
python3 pokaz.py <wynik> <kadr sali>                                           # klatki.png, ruch.mp4 (czyta <wynik>/tasmy.json: klatki, fps, loop, hit_frame)
THREE_DIR=… node punkty.mjs > data/boss_fx/the_clog.json                       # miejsca efektów na klatkach (po każdej zmianie ruchu)
```
`parts.js` klocki, `figure.js` budowa, `ruch.js` pozy i taśmy (pola opisane w pliku), `siatki.mjs` + `raster.c` bufory (gcc), `paint.py` farba, `look.json` barwy, `plansza.py` porównanie, `film_probe.gd.txt` film z walki.
idle 24 · walk 24 · attack 16 (cios 10) · hit 8 · die 24 (rozerwanie 8, zawór pada 16). Stopy (242, 384), plik liczony pod wspólne `ui.creature_look` (bez `look` we wpisie).
Góra masy czyta pozę sprzed `lag` klatek (`q.late`). W śmierci masa się spłaszcza, a rury, okno, ujścia i ręce (`grp`) opadają sztywno. Liczba i siatka części musi być w każdej pozie ta sama.
Chód (29.12.2026): dłonie trzymają posadzkę (`gripL/gripR`, układ figury), ramię obraca się i ciągnie jak smoła; `STEP` pasuje do `walk_px_s` 45. Cios, trafienie i śmierć liczą się od stałej `WAS` (dawny chód), więc zmiana chodu ich nie rusza.

## Wygląd matowy (31.12.2026, teraz w grze)
`mat.json` bryła i barwy; render i wgranie: `../MAT.md`, po renderze `mat_sprzataj.py <wynik>`. `mat_fx.py <katalog> [--gra]` = twarz, ikony i kałuża (`boss_fx_the_clog_*`).
Poprzedni wygląd (malowany `paint.py`): `art/v3/archiwum_bossy_przed_matem/the_clog/`.
