# Pan Nadgodzina v4 – widmo z ilustracji (28.12.2026, w grze: `boss_fig_overtime*`)
Postać i barwy: `boss_splash_overtime`; z małych demonów tylko kreska i cieniowanie. `a` zwarty, `b` rozwiany.
```
THREE_DIR=<pakiet three> ./render.sh <raw> [a:0 b:0]
python3 paint.py <raw>/a_0 <ekran.png> <gra.png>   # 544×366, stopy (272, 340), bez konturu, jasność pod shader
python3 plansza.py <robocze> <chwila sali>         # sala: sala_probe.gd.txt (--dir --shots --order=a,b)
```
`parts.js` klocki siatek, `figure.js` budowa i POZA, `stage.js` bufory i strzępienie, `paint.py` farba, `look.json` barwy.
## Ruch (taśmy: `ruch.js`)
```
THREE_DIR=… PX=128 python3 tasmy.py <wynik> [idle walk:0,6 …]   # bufory → farba → taśmy PNG 544×366; PX=64 = szybka próba
python3 podglad.py <wynik> <plik.png> <skala> <kolumny> idle:0,12 …  # klatki z konturem gry
python3 pokaz.py <wynik> <kadr sali>                              # klatki.png, ruch.mp4 (czyta tasmy.json: klatki, fps)
```
`film_probe.gd.txt` – film z prawdziwej walki, taśmy podmienione tylko w pamięci. idle 24 · walk 24 · attack 16 (cios 9) · hit 8 · die 24.
Pola pozy: `ph` faza fali, `amp`, `lift`, `lean`, `trail` odpływ dołu, `dx`, `tear` rozwianie, `thin` wędrujące przerzedzenia, `armL/R`, `curl` palce, `pend`, `hour/min/sec`, `minLen` + `smear` (cięcie wskazówką), `spin`, `spread`, `life` (płatki i smugi), `rip` + `burst` (trafienie), `dis` (rozwianie od dołu), `cx cy cr` zegar, `fx fy fr` wahadło, `gfall` zębatki, `dim` światło.
Dół ciała czyta pozę sprzed `lag` klatek (opóźnienie materii). Strzępy, dziury, plamy farby i połowa światła są liczone z pozy `REST` (b), więc idą z ciałem. Liczba i siatka części musi być w każdej pozie ta sama.
