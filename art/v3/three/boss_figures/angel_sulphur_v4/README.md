# Anioł Siarki v4 – chodzący piec z ilustracji (29.12.2026, taśmy wgrane, bez wpisu w data/bosses.json)
Matowy wygląd w grze od 31.12.2026: `mat.json`, `mat_hook.py`, `mat_sprzataj.py`, instrukcja `../MAT.md`; poprzednie taśmy: `art/v3/archiwum_bossy_przed_matem/angel_sulphur/`.
Dym siarkowy wokół postaci (jedyny osobny efekt, bez plików graficznych): sekcja `mist` w `data/boss_fx/angel_sulphur.json` i `shaders/boss_mist_plume.gdshader`; poprzedni: `…/angel_sulphur/fx/`. Ogień, para i żar są w taśmach.
Koncept autora: `ilustracja_autora.png`. Główny boss Braci Siarki. Z małych demonów tylko kreska i cieniowanie; potok z `iron_stoker_v4` (metal, rasteryzator bez przeglądarki) i `bell_bailiff_v4` (materia).
```
THREE_DIR=<pakiet three> PX=96 ./render.sh <raw> a:0 proba:0          # bufory, ok. 1 s na klatkę
python3 paint.py <raw>/a_0 <ekran.png> <gra.png>                      # 672×500, stopy (352, 484), bez konturu, jasność pod shader; display_scale 0.80
LOOK=look_siarka.json python3 paint.py …                              # wariant B: siarkowy żar
THREE_DIR=… PX=128 N=4 python3 tasmy.py <wynik> [walk:0,6 …]           # taśmy (PX=64: próba); die w dwóch rzędach po 14 (limit 16384 px)
python3 podglad.py <wynik> <plik.png> <skala> <kolumny> walk:0,6 …     # klatki w barwach ekranu
python3 pokaz.py <wynik>                               # klatki.png, ruch.mp4
python3 wgraj.py <wynik>                                              # z katalogu repo: wgranie do gry; potem import Godota
python3 plansza.py <robocze>                                          # plansza etapu figury; sala_probe.gd.txt ma wpisany dawny kadr 672×456. Film z walki: film_probe.gd.txt
```
`parts.js` klocki, `figure.js` budowa, `ruch.js` ruch: ciało z faz i kluczy, klapy/łańcuchy/szata/głowa na sprężynach (sim), `render.mjs` bufory i strzępienie, `paint.py` farba, `look.json` barwy.
Klatka: `FRAME` w `figure.js` (paint.py czyta z meta.json).
## Pola pozy
- Ciężar: `dx` całość, `bx by` góra nad stopami (dół szaty zostaje), `lean` pochył od pasa (+ = w prawo), `breath` pierś, `sink` osiadanie.
- Szata: `hem` spóźniony odchył dołu [j.], `amp ph` fala, `stepL/R` przesunięcie połówki dołu, `upL/R` jej uniesienie, `kneeL/R` kolano pod materią. Czubki żelaznych butów (dodane, na ilustracji ich nie widać) idą za `step`/`up`.
- Głowa: `head [skręt, pochył]`, `halo` obrót aureoli (1 = pełny).
- Ręce: `armL/R` bark, `foreL/R` łokieć, `curlL` palce lewe (+ = ku ciału), `curlR` prawe (+ = rozkłada na zewnątrz, minus = zaciska).
- Klapy, kolejność [górna lewa, środkowa lewa, dolna lewa, prawa]: `wing` obrót na osi w rad (+ = przeciw zegarowi, więc w górę: lewe minus, prawa plus), `open` listwy 0 zatrzaśnięte – 1 na sztorc (spoczynek ok. .42), `wz` skręt wokół osi x. `gears` obrót zębatek.
- Palenisko: `heat` 0–1.7, `flick` faza płomieni (pętla 0–1), `cage` rozchylenie prętów 0–1. Para: `steam` faza (pętla 0–1), `puff` siła; `em em2 em3` (funkcje): siła wyrzutu wg chwili narodzin kłębu – barki, zawór przy biodrze, rozsadzona klatka. Każdy kłąb ma stałą chwilę narodzin, więc para nie migocze. `blast {t, pow, up}`: wyrzut żaru.
- `chain` kołysanie łańcuchów [j.]. Śmierć: `fall {wing: [4], armL, armR, halo}` (każda {x, y, r, rx, hop, g}; `g` = układ ciała z chwili oderwania), `sink`, `dis` kruszenie.
Farba liczona jest ze spoczynku `REST` (a:0); liczba i siatka części musi być w każdej pozie ta sama.
