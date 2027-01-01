# Pan Nadgodzina v4 – istota z dymu (29.12.2026, w grze: `boss_fig_overtime*`)
**W grze od 1.01.2027: wersja matowa** (kłęby z konturem, `../MAT.md`). Opis niżej dotyczy wersji z mgły (archiwum: `art/v3/archiwum_bossy_przed_matem/overtime/`; powrót = pliki + pole `smoke` z `wpisy_manifestu.json`).
```
THREE_DIR=<pakiet three> PX=128 DALEJ=1 python3 -B mat_dym.py <wynik>     # kłęby na kotwicach z kleby.mjs + lite części → kl/
python3 -B mat_sprzataj.py <wynik> ; python3 -B ../_mat/tasmy.py . <wynik> --gra ; python3 -B mat_fx.py <katalog> --gra     # potem import Godota
```
Ciało = kłębiący się dym, lite są tylko zegar, wahadło, zębatki i końce szponów. Poza i barwy: `boss_splash_overtime`. Wersja w litym płaszczu: git `ce9010e`.
```
THREE_DIR=<pakiet three> PX=64 N=3 python3 bufory.py <wynik> [idle walk:0,6 …]   # bryła → źródło dymu + pomalowane atrybuty (powtórka tylko po zmianie bryły lub ruchu)
python3 dym.py <wynik> [idle walk …]                                             # dym → kl/*.png i taśmy 544×366, stopy (272, 340)
python3 wgraj.py <wynik>                                                         # taśmy, sprite, manifest; potem import Godota
python3 pokaz.py <wynik> <kadr sali> <katalog>                                   # klatki.png, ruch.mp4
```
`parts.js`, `figure.js`, `ruch.js` bryła, budowa i POZA · `stage.js` dwa przebiegi (materia = źródło dymu, atrybuty) · `paint.py` farba atrybutów · `look.json` barwy (`dym`, `swiatlo`) i parametry shadera (`smoke`) · `shader_py.py` shader gry w Pythonie · `film_probe.gd.txt` film z walki.
## Dym (`dym.py`)
Sylwetka płaszcza rodzi gęstość; pole prędkości (`WIATR` + wiry z szumu bezźródłowego) ją niesie, gęstość gaśnie z wiekiem (`zycie`). Pole i źródło są okresowe, a rozbieg trwa 2 pętle, więc pętla zamyka się bez skoku. Szum kłębów płynie tym samym wiatrem i wygryza dziury (`gryz`), światło idzie z góry-lewej przez dym, rdzeń ciemny i gęsty. Cios, trafienie i śmierć: `EX` (podmuch `v`, siła źródła `src`).
Krycie w taśmie: 1 = lite, < 1 = gęstość dymu. Progi, kratkę 2 px, falowanie i przenikanie klatek robi `shaders/boss_smoke.gdshader` (pole `smoke` wpisu figury; bez konturu gry).
## Ruch (`ruch.js`)
idle 24 · walk 24 · attack 16 (cios 9) · hit 8 · die 24. Pola pozy: `ph` faza fali, `amp`, `lift`, `lean`, `trail` odpływ dołu, `dx`, `tear`, `thin`, `armL/R`, `curl` palce, `pend`, `hour/min/sec`, `minLen` + `smear` (cięcie), `spin`, `spread`, `life`, `rip` + `burst`, `dis`, `cx cy cr` zegar, `fx fy fr` wahadło, `gfall` zębatki, `dim` światło. Dół ciała czyta pozę sprzed `lag` klatek. Liczba i siatka części musi być w każdej pozie ta sama. Ruch zegara zmieniony = nowe punkty `chest` w `data/boss_fx/overtime.json`.
