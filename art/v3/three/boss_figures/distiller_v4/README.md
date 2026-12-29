# Główny destylator v4 – figura z ilustracji autora (29.12.2026, w grze)
Od 29.12.2026 PEŁZNIE jak mniejszy brat Zatora (decyzja autora): płaszcz rozlany po posadzce, kolba wleczona pod garbem, głowa nisko z przodu, dwie ręce chwytają podłogę. Poprzednia, stojąca wersja: historia gita.
Postać i barwy: `boss_splash_distiller`; z małych demonów tylko kreska i cieniowanie. Siatki three.js, własny raster (bez przeglądarki), farba w Pythonie.
```
export THREE_DIR=<pakiet three>
PX=128 JOBS=3 python3 tasmy.py <wynik> [idle walk:0,6 …]    # siatki → bufory → farba → taśmy PNG + tasmy.json; PX=64 = szybka próba
python3 podglad.py <wynik> <plik.png> <skala> <kolumny> idle:0,12 …   # klatki z konturem gry
python3 pokaz.py <wynik> <kadr sali.png>                     # klatki.png, ruch.mp4
python3 fx.py <wynik> --gra                                  # szkło, mapa kolby, oprawa, ssawka, wąż, opar, rozprysk + data/boss_fx/distiller.json
```
Po każdej zmianie póz: taśmy do `assets/anim/boss/boss_fig_distiller/`, potem `fx.py --gra` (mapa musi pasować do klatek).
`parts.js` klocki · `figure.js` budowa (jednostki, głowa w px ilustracji obrócona w przód) i `gadget()` · `ruch.js` POZA, opis pól, taśmy i kadry · `siatki.mjs` → `raster.c` bufory i strzępienie ·
`paint.py` + `farba.c` farba, `flask()` wnętrze kolby · `look.json` barwy · `film_probe.gd.txt` film z prawdziwej walki.
idle 24 · walk 24 · attack 16 (cios 9) · hit 8 · die 24 (kolba pęka w 9). Kadr rysowany 544×460, stopy (272, 424); `box` w `ruch.js` tnie go do kadru gry.
Garb i ogon płaszcza czytają pozę sprzed `lag` klatek; dłonie stoją w układzie posadzki (`nx, ny` bliższa, `mx, my` dalsza), łokieć liczy się sam. `STEP` w `ruch.js` = droga na pętlę chodu; po zmianie `walk_px_s` albo skali przelicz.
Kolba leży na ukos (`TILT`), a lustro wywaru trzyma poziom (`slosh`). plamy farby i strzępy są liczone z pozy `REST`. Liczba części i siatka muszą być w każdej pozie te same (ukryte leżą pod kadrem).
Szkło, strugę, bąble i osad maluje taśma; shader kolby dokłada wywar do poziomu umiejętności, pęknięcia i blask. Mapa niesie przechył płynu z klatki.
Wywar = neon ektoplazmy z panelu bojowego (rampa `ECT`, `../../panel_bojowy_a2/pack.py`): `look.json` (rampy 10, 13, 15, 16, `glass`, `glow`) i `color` w `data/boss_fx/distiller.json`. Ta sama zieleń na ilustracji: `art/v3/boss_splash/kolba_5.py`, potem medalion (`../../boss_bar/medals.py`).
Śmierć: do pęknięcia (klatki 0–8) shader podnosi wywar od poziomu z walki po szyjkę, więc nie ma skoku na poziom z taśmy.
