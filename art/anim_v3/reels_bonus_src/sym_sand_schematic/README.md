# Animacje wygranej „na jedno pole” – `big_sand` i `schematic` (szkic)

Format identyczny z taśmami symboli z `art/anim_v3/reels_win.py`: płótno **420×480 px gry**, środek okna pola w
**(210, 210)**, klatki przycięte i spakowane w atlas (pakowanie półkowe, max 2048 px szer.), `AtlasTexture.margin`
odtwarza pełne płótno. Skala gry (519/869) jest już w plikach – `display_scale 1`, filtr liniowy.
Wszystko odtwarza `python3 gen.py` (ok. 3,5 min; samo `build()` taśm trwa kilkanaście sekund, reszta to podgląd).

## Pliki

| Plik | Co to |
| --- | --- |
| `preview.mp4` | 30 fps, 1920×1080, klatka gry z panelem B: rząd środkowy gra naraz – najpierw 3× wór, potem 3× schemat (przed i po – pętle spoczynku) |
| `preview_zoom.mp4` | to samo, wycinek panelu ×2 (NEAREST) |
| `win_big_sand.gif`, `win_schematic.gif` | same pokazy 2,0 s, wycinek panelu |
| `sheet.png` | arkusz kontaktowy: 18 klatek na symbol (kl. 0, 4, 8, 9, 11, 14, 18, 24, 30, 33, 37, 41, 45, 48, 50, 52, 54, 59) |
| `strips/reel_*.png` | 6 atlasów (niżej) |
| `strips/meta.json` | układ atlasów jak `reels_meta.json`: `regions` [(region x,y,w,h), (margin x,y,w,h)] na klatkę, `durations`, `fps`, `loop`, `hit_frame`, `size`, `anchor` |
| `strips/bonus_reels.tres` | gotowe `SpriteFrames` (ścieżki `res://assets/anim/reels/…` – do poprawienia przy wnoszeniu) |
| `gen.py` | generator (czyta z repo tylko `art/anim_v3/reels_src/symbols/kit.py` i `side-panel-slots.json`; z `bonus_art/` klatkę gry, panel B i symbole statyczne do podglądu) |

## Taśmy

| Animacja | Plik | Atlas | Tekstura | Klatek w taśmie | fps | Pętla | hit_frame |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `win_big_sand` | `reel_win_big_sand.png` | 2002×281 | 2,25 MB | 58 (suma `durations` = 60) | 30 | nie | 9 |
| `win_big_sand_over` | `reel_win_big_sand_over.png` | 2008×2016 | 16,19 MB | 57 (suma 60) | 30 | nie | 6 (= tik 9) |
| `idle_big_sand` | `reel_idle_big_sand.png` | 890×78 | 0,28 MB | 15 (suma 32 = 3,2 s) | 10 | tak | – |
| `win_schematic` | `reel_win_schematic.png` | 1990×308 | 2,45 MB | 57 (suma 60) | 30 | nie | 9 |
| `win_schematic_over` | `reel_win_schematic_over.png` | 2028×1338 | 10,85 MB | 58 (suma 60) | 30 | nie | 7 (= tik 9) |
| `idle_schematic` | `reel_idle_schematic.png` | 762×80 | 0,24 MB | 13 (suma 34 = 3,4 s) | 10 | tak | – |

- Rozmiar klatki (płótno) wszędzie 420×480, zaczepienie: punkt (210,210) płótna = środek okna pola
  (środek pola w px źródła panelu: `WIN_X`, `WIN_Y` z `reels_src/common.py`, × 519/869, + x panelu 1401).
- `hit_frame` jak w `reels_win.py` = indeks klatki w scalonej taśmie (`durations`), która zawiera tik uderzenia.
  Uderzenie obu animacji: **tik 9 (0,30 s)**. Dodatkowe akcenty pod dźwięk:
  - wór: tik 30 (0,95–1,0 s) „czas staje” – błysk znaku klepsydry; tik 34 start cofania; tik 52 (1,73 s) wór znów zawiązany (błysk),
  - schemat: tiki 24/27/30/33 wyskakują zębatki; tik 37–43 wyładowania; **tik 48 (1,60 s) stempel pieczęci** (drugie uderzenie).
- Czas trwania 2,0 s (60 tików). Przy kilku liniach `speed_scale` 1,333 jak w zwykłych symbolach.
- Warstwy: `win_<id>` = płytka (zabarwienie, promienie / siatka, błyski, pryzma piasku) + symbol – gra chowa statyczny symbol
  pola na czas pokazu; `win_<id>_over` = wszystko, co wychodzi poza pole – rysować NAD wszystkimi polami, start razem z `win_<id>`.
- Klatka 0 i ostatnia = symbol w spoczynku (zgodny z `sym_big_sand.png` / `sym_schematic.png`, bez rozmycia `grade`).
- `idle_*`: klatka 0 = symbol bazowy; start w losowym miejscu pętli, żeby pola nie mrugały razem.
- „Ogranicz ruch”: stała klatka 0 `idle_<id>`; pominąć taśmę `win_*` i od razu wynik.

## Przebieg

**big_sand – „czas się cofa” (złoto/piasek, okrąg, zegar)**
0–8 wór pęcznieje pulsami, drży, znak klepsydry rozżarza się, ze szwów pryskają ziarna · 9 pęka sznur (dwa czerwone kawałki
odlatują), biały błysk płytki, kropkowana fala-okrąg, z worka wyskakuje złoty znak klepsydry i staje nad polem ·
9–30 słup i fontanna ok. 900 ziaren (balistyka), wór wiotczeje, w polu rośnie pryzma, piasek przelewa się 5 strugami przez dolną
krawędź, promienie w płytce, tarcza zegara (12 znaczników) ze wskazówką idącą do przodu · 30–34 czas staje (ziarna wiszą i
mrugają, znak biały) · 34–52 cofanie: ta sama symulacja odtwarzana wstecz + zawirowanie, wskazówka kręci 2 obroty w lewo ze
smugą, znak klepsydry obraca się o 180°, strugi i pryzma wracają do worka · 52 wór zawiązany – błysk, pierścień, gwiazdki ·
53–59 wygaszenie.

**schematic – „projekt ożywa” (błękit, kwadrat, zębatki)**
0–8 płytka granatowieje, pieczęć odskakuje i zawisa z boku, zwój zwija się, iskry i wyładowanie · 9 zwój rozwija się z
przeskokiem do dużego arkusza (prawie całe pole), błysk, kwadratowa fala, narożniki ramy konstrukcyjnej, linia wymiarowa pod
polem · 10–34 siatka i rysunek kreślą się światłem (dwa pióra-iskry: koło zębate, zęby, ostrze, mała zębatka, wymiary) ·
24–43 cztery zębatki wyskakują z rysunku na przerywane „widma” z osiami, trzy zazębiają się nad polem i kręcą, iskry w
zazębieniach, błękitne wyładowania · 44–47 zębatki wracają w arkusz, pieczęć bierze zamach · 48 stempel: czerwony pierścień,
krople laku, błysk · 49–59 arkusz sprężyście wraca do rozmiaru symbolu, błysk przebiega po liniach.

## Do zrobienia w silniku
- Efekty łączące trzy pola / całą linię (np. wspólna struga piasku do tabliczki czasu, łuk wyładowania między trzema zwojami)
  – taśmy są „na jedno pole”, tak jak zwykłe symbole (`LINE_FX = False`).
- Lot nagrody do licznika i baner sumy – jak przy zwykłych wygranych.
- Opcjonalnie lekki wstrząs panelu 2 px na tiku 9 (oba) i 48 (schemat) – w taśmach trzęsie się tylko symbol.

## Znane niedoskonałości
- `win_big_sand_over` ma 16,19 MB (limit „ok. 16”) – przy trzech polach naraz chmura ziaren jest gęsta; w razie potrzeby
  zmniejszyć `NG` (900) albo promień fali (96 lp) w `gen.py`.
- Efekty `over` sąsiednich pól nakładają się (fontanny zasłaniają rząd wyżej, strugi rząd niżej; kwadratowe fale schematu
  w tikach 10–14 dają mocną białą kratę) – tak samo jak w taśmach krwi/czaszki, ale przy 3 polach bywa tłoczno.
- Symbol w taśmie nie ma rozmycia `grade` (0,6 px) ze statycznych `sym_*.png` – na styku spoczynek/pokaz możliwa minimalna
  różnica ostrości.
- Obrót znaku klepsydry i zębatek to obrót pixel-artu (NEAREST / przerysowanie co 1/48 okresu) – przy powiększeniu lekko ząbkuje.
- Łuki wyładowań po skali gry (0,6) są cienkie (1–2 px).
