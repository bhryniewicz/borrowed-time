# WIELKI STRZAŁ – animacja wielkiej wygranej zwykłego automatu (szkic do oceny)

Odtworzenie od zera: `python3 gen.py` (ok. 3 min; `--no-preview` = same taśmy, kilka sekund).
Pliki: `gen.py` (taśmy + oś czasu + podgląd), `banner.py` (część A), `machine.py` (część B), `fxlib.py` (iskry, pierścienie, atlas),
`lib/text.py` (kopia kroju z `bonus_art/text.py`; litera „B" dopisana w `fxlib.py`). Zależności zewnętrzne: warstwy
`bonus_art/strzal/*.png`, panel `assets/ui/side_panel/v6/`, klatka gry `bonus_art/_robocze/fr_9.png`, symbole `mock/symbols/final/`.

Podgląd: `preview.mp4` (PL), `preview_en.mp4` (EN) – 1920×1080, 30 fps, 0,4 s ciszy + 7,3 s pokazu + 0,5 s ogona. `sheet.png` – 20 kluczowych klatek.
Liczby (kotwice, oś czasu, emiter) są też w `out/meta.json`.

## Taśmy (`out/`), wszystkie 30 fps, klatki wierszami od lewej-górnej, PNG z alfą

Taśmy są w rozdzielczości siatki piksela – w grze **skaluj ×N NEAREST** (kolumna „skala").

| Plik | Klatka | Klatek | Siatka | Skala | Zaczepienie (lewy górny róg klatki) | hit_frame | Czas | Pętla |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `banner_pl_intro.png` / `banner_en_intro.png` | 400×132 | 30 | 10×3 | ×3 | ekran (102, 0) → 1200×396 px, środek x = 700 | 15 (huk) | 1,0 s | nie |
| `banner_pl_loop.png` / `banner_en_loop.png` | 400×132 | 60 | 10×6 | ×3 | jw. | – | 2,0 s | tak (klatka 0 = stan spoczynkowy) |
| `banner_pl_outro.png` / `banner_en_outro.png` | 400×132 | 12 | 10×2 | ×3 | jw. | 0 (błysk) | 0,4 s | nie |
| `banner_hit.png` (nakładka, bez języka) | 400×132 | 14 | 7×2 | ×3 | jw., nad napisem | 0 | 0,47 s | nie |
| `spire_sheaf.png` | 128×176 | 26 | 13×2 | ×2 | czubek iglicy = punkt (64,150) klatki; czubki w panelu: (85,45) i (436,45); prawa iglica `flip_h` | 4 | 0,87 s | nie |
| `window_burst.png` | 360×300 | 28 | 7×4 | ×2 | panel (−201, 105) → ekran (1200, 105) | 2 | 0,93 s | nie |
| `cell_burst.png` | 112×112 | 16 | 8×2 | ×2 | środek klatki (56,56) = środek pola bębna | 1 | 0,53 s | nie |
| `rays_loop.png` | 300×300 | 24 | 8×3 | ×2 | panel (−42, 105); pola bębnów i tabliczka czasu wycięte (przezroczyste) | – | 2,0 s przy 12 fps / 1,0 s przy 24 fps | tak |
| `floor_wave.png` | 424×214 | 22 | 8×3 | ×3 | ekran (129, 438); źródło fali = krawędź panelu (1401, 800) | 0 | 0,73 s | nie |
| `frame_glow.png` | 519×1080 | 1 | – | ×1 | panel (0,0); światła ramy w złocie – animowana tylko alfa | – | – | – |
| `coin_spin.png` | 11×11 | 6 | 6×1 | ×3 | środek | – | 18 fps | tak |
| `blood_drop.png` | 5×7 | 2 | 2×1 | ×3 | środek; kl. 0 = wznoszenie, kl. 1 = opadanie (vy > 500 px/s) | – | – | – |
| `blood_splat.png` | 14×7 | 6 | 6×1 | ×3 | środek dołu = punkt upadku | 0 | 20 fps, ostatnia klatka stoi | nie |
| `glint.png` | 9×9 | 5 | 5×1 | ×3 | środek | – | 30 fps | nie |
| `banner_pl_static.png` / `banner_en_static.png` | 400×132 | 1 | – | ×3 | jak napis | – | – | wariant „ogranicz ruch" |

Największa tekstura: pętla napisu 4000×792 (12,7 MB), wybuch okna 2520×1200 (12,1 MB). Reszta mniejsza.

**Kwota** – rysuje gra (Label, Silkscreen 48 px, kolor `#f6d86a`, obrys `#0d0c0f` + obwódka `#7a1418`), środek (700, 210),
pole tabliczki: x 540, y 171, 321×78 px. Doliczanie: po każdym dolocie komety 0,45 s `ease_out` (krok 5), przy dolocie
2 klatki biała + 3 klatki skala ×1,5; w finale 4 klatki ×1,5.

## Oś czasu (sekundy od startu wielkiej wygranej; linie po 1,5 s)

| t | Co |
| --- | --- |
| 0,00 | `banner_*_intro`; przyciemnienie pola gry (x 0..1400) `#0d0c0f` do 32% w 0,3 s |
| 0,50 | **huk** (klatka 15 intro): błysk ekranu 22% → 0 w 0,1 s, wstrząs 6 px / 0,22 s, `frame_glow` alfa 0,8, `rays_loop` wchodzi do alfy 0,55 w 0,3 s (12 fps) |
| 1,00 | start `banner_*_loop` |
| 0,9 / 2,4 / 3,9 | linia 1 / 2 / 3. Od startu linii L: +0,05 `spire_sheaf` (linia 1 lewa iglica, 2 prawa, 3 obie); +0,10 / +0,16 / +0,22 `cell_burst` na kolejnych polach linii (minus 1 klatka, żeby hit trafił w ten moment), wstrząs 3 px / 0,15 s, `frame_glow` 0,6; z każdego pola 9 monet + 3 krople; +0,35 → +0,70 kometa w kolorze linii leci łukiem z środkowego pola do tabliczki; przy dolocie `banner_hit`, wstrząs 3 px, doliczenie kwoty |
| 5,40 | **finał**: `window_burst` (start 2 klatki wcześniej), `banner_hit`, błysk ekranu 34%, wstrząs 12 px / 0,5 s, `frame_glow` 1,0 i potem pulsowanie 0,28 ± 0,14, `rays_loop` alfa 1,0 i 24 fps, `spire_sheaf` na obu iglicach (hit w 5,40, powtórki od 5,70 i 6,02), `floor_wave` od 5,43, fontanna 90 monet + 55 kropli |
| 6,90 | `banner_*_outro` (0,4 s), promienie i przyciemnienie gasną w 0,3 s |
| 7,30 | koniec |

`frame_glow`: alfa = szczyt × exp(−t / 0,16 s). Wstrząs: przesunięcie całego widoku w krokach 3 px, amplituda maleje liniowo.

## Elementy do zrobienia w silniku

1. **Fontanna monet** (`coin_spin`, cząsteczki albo pula sprite'ów): start w polu linii (±25 px) lub w oknie bębnów
   (środek ekranu 1659,5; 405; ±130 × ±150); cel na posadzce: x = 1345 − |N(0, 430)| (obcięte do 170..1345), y losowo 480..1000;
   czas lotu T = 0,55 + |dx| / 2400 + U(0; 0,25), najwyżej 1,25 s; grawitacja 2600 px/s²; vx = dx / T, vy = (dy − ½·g·T²) / T.
   Po upadku 2 odbicia: (0,28 s, wysokość 46 px, 35% vx) i (0,16 s, 14 px, 15% vx), przy pierwszym `glint`. Potem leży 0,9 s
   (klatka 0, co ok. 0,9 s `glint`), miga 0,3 s i znika. Obrót 18 fps z losową fazą. Pozycje przyciągane do siatki 3 px.
   Kolejność rysowania: leżące wg y, lecące na wierzchu. Finał: 90 monet rozłożonych na 0,55 s (gęściej na początku).
2. **Krople krwi** (`blood_drop`): ta sama balistyka, bez odbicia; ogon = 2 kwadraty (6 i 3 px) w poprzednich pozycjach
   (33 i 66 ms wstecz); przy upadku `blood_splat` (20 fps), ostatnia klatka stoi do 1,0 s, potem alfa → 0 w 0,3 s. Finał: 55 kropli w 0,4 s.
3. **Kometa linia → tabliczka**: krzywa Béziera 2. stopnia, punkt kontrolny w połowie drogi, 150 px nad wyższym końcem; 0,35 s;
   głowa 21×21 px biała z krzyżem ±21 px, ogon 9 kwadratów (21 → 9 px) co 12 ms w kolorze linii.
4. Przyciemnienie pola gry, błysk ekranu, wstrząs, alfa `rays_loop` i `frame_glow`, liczba w tabliczce – jak w osi czasu.
5. Podświetlenie trafionych pól w podglądzie to tylko zaznaczenie – w grze grają tam istniejące animacje symboli.

## „Ogranicz ruch"

Napis: `banner_*_static.png` od razu (bez intro/pętli/wyjścia), kwota wpisana bez doliczania. Maszyna: tylko `frame_glow` alfa 0,5
i klatka 0 `rays_loop` alfa 0,55 nieruchomo; bez snopów, wybuchów, fali, wstrząsu i błysku ekranu; monet najwyżej 12, bez odbić.
