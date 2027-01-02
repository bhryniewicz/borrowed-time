# Główny destylator v4 – figura z ilustracji autora (29.12.2026, w grze)
PEŁZNIE CAŁYM CIAŁEM (decyzja autora 29.12.2026), wciąż stojąc: poza i pozostałe taśmy bez zmian, tylko `walk`. `skirt()` rozkłada szatę, `lay()` na końcu `build` dokłada podstawę (na końcu, bo farba zależy od numeru części), `crawl()`/`hump()` puszczają falę przez dół.
Falę przez całą sylwetkę daje `worm()` w `ruch.js` (rozciągnięcie, skurcz, pochylenie, garb; działa na każdy gotowy wierzchołek, kolba najmniej, dłonie sztywne), ręka na posadzce: `hold()` (kiedy i gdzie) i `limb()` (kąty i wyciągnięcie). Od 2.01.2027 chwyta tylko prawa; lewa w chodzie jest cały czas uniesiona i lekko się kołysze (prośba autora), poprzednia taśma: `art/v3/archiwum_bossy_przed_matem/distiller/walk_reka_w_dol/`.
Lewa dłoń TRZYMA wąż, który idzie do ust (prośba autora): ostatnia część w `build()` – z dzioba przez pięść i luzem w szatę; pole `grip` (1 trzyma, 0 puszcza – tylko śmierć od klatki 9). Nowe części dopisuj na końcu, bo `mat.json` i `mat_sprzataj.py` wskazują numery.
Po zmianie `walk_px_s` albo skali przelicz `STEP` w `ruch.js` (droga na pętlę, jeden skok). Leżąca wersja była pomyłką – nie wracać.
Postać i barwy: `boss_splash_distiller`; z małych demonów tylko kreska i cieniowanie. Siatki three.js, własny raster (bez przeglądarki), farba w Pythonie.
```
export THREE_DIR=<pakiet three>
PX=128 JOBS=3 python3 tasmy.py <wynik> [idle walk:0,6 …]    # siatki → bufory → farba → taśmy PNG + tasmy.json; PX=64 = szybka próba
python3 podglad.py <wynik> <plik.png> <skala> <kolumny> idle:0,12 …   # klatki z konturem gry
python3 pokaz.py <wynik> <kadr sali.png>                     # klatki.png, ruch.mp4
python3 fx.py <wynik> --gra                                  # szkło, mapa kolby, oprawa, ssawka, wąż, opar, rozprysk + data/boss_fx/distiller.json
```
Po każdej zmianie póz: taśmy do `assets/anim/boss/boss_fig_distiller/`, potem `fx.py --gra` (mapa musi pasować do klatek).
`parts.js` klocki · `figure.js` budowa (punkty w px ilustracji) i `gadget()` · `ruch.js` POZA, opis pól, taśmy i kadry · `siatki.mjs` → `raster.c` bufory i strzępienie ·
`paint.py` + `farba.c` farba, `flask()` wnętrze kolby · `look.json` barwy · `film_probe.gd.txt` film z prawdziwej walki.
idle 24 · walk 24 · attack 16 (cios 9) · hit 8 · die 24 (kolba pęka w 9). Kadr rysowany 544×460, stopy (272, 424); `box` w `ruch.js` tnie go do kadru gry.
Dół szaty czyta pozę sprzed `lag` klatek; plamy farby i strzępy są liczone z pozy `REST`. Liczba części i siatka muszą być w każdej pozie te same (ukryte leżą pod kadrem).
Szkło, strugę, bąble i osad maluje taśma; shader kolby dokłada wywar do poziomu umiejętności, pęknięcia i blask. Mapa niesie przechył płynu z klatki.
Wywar = neon ektoplazmy z panelu bojowego (rampa `ECT`, `../../panel_bojowy_a2/pack.py`): `look.json` (rampy 10, 13, 15, 16, `glass`, `glow`) i `color` w `data/boss_fx/distiller.json`. Ta sama zieleń na ilustracji: `art/v3/boss_splash/kolba_5.py`, potem medalion (`../../boss_bar/medals.py`).
Śmierć: do pęknięcia (klatki 0–8) shader podnosi wywar od poziomu z walki po szyjkę, więc nie ma skoku na poziom z taśmy.
**Obecny wygląd w grze: matowy** (`mat.json`, `mat_hook.py`, `mat_sprzataj.py`, `mat_fx.py`; instrukcja `../MAT.md`). Powyższe dotyczy starego wyglądu, zachowanego w `art/v3/archiwum_bossy_przed_matem/distiller/`.
Taśmy sprzed węża w dłoni (otwarta dłoń, jasne i ciemne): `art/v3/archiwum_bossy_przed_matem/distiller/otwarta_dlon/`.
