# Okrzyki nad maszyną (zwykłe wygrane na linii) – szkic do oceny

> **W grze (16.12.2026, Animator):** taśmy w `assets/anim/reels_shouts/{pl,en}/`, statyczne w `static/{pl,en}/`;
> `SpriteFrames` `reels_shouts_pl.tres` / `reels_shouts_en.tres` – te same nazwy animacji `shout_<poziom>_<zasób>`
> (zasób: `blood`, `souls`, `sand`, `seal`); wpisy `reel_shout_<poziom>_<zasób>_<lang>` (+ `_static`) z polem `lang`.
> W repo są tylko źródła i `tasmy.json`; `python3 gen.py tapes` odtwarza taśmy bajt w bajt (sprawdzone), potem
> `python3 art/anim_v3/reels_bonus_wnies.py --groups=reels_shouts`. Podgląd potrzebuje nagrania gry: `BT_SHOUTS_GAME=<plik.mp4>`.
> Podglądy: `art/previews/reels_bonus/okrzyki__*`.

> **Ocaleni (17.12.2026):** `shout_3_survivor` – „OCALONY!” / „SAVED!” przy linii symbolu `survivor`; kość z obrysem
> w zieleni łaski (rampa `survivor` w `reels_bonus_paleta.py`), ruch i znikanie jak dusze + zerwane ogniwa na hicie.
> Tylko te taśmy: `python3 gen.py only survivor <katalog>` → kolorowe do `_kolor_oryginal/reels_shouts/`, przetworzenie
> `process_text` z `reels_bonus_paleta.py`, potem `reels_bonus_wnies.py --only-shouts --assets`.

> **Eskalacja (17.12.2026, Animator; uwaga autora: „basic fajnie wygląda – zrób to ciekawiej, jeżeli wygramy więcej”):**
> poziomy 1–3 bez zmian. Nowe: poziom 4, pieczęć licznika „×N”, okrzyk serii. Generator `gen4.py` (kontrakt niżej, sekcja
> „Eskalacja”); cyfry, `×`, `+` dopisane do `font.py` (litery bez zmian – stare taśmy bajt w bajt).


Krótkie słowa wyskakujące w łuku nad bębnami, nad plakietką kwoty, i zaraz znikające. Trzy poziomy × trzy zasoby
× PL/EN + „SĄD!” / „JUDGEMENT!” dla pieczęci. Krój: młodsze rodzeństwo napisu „WIELKI STRZAŁ” – gruby, pochylony
14° (1 px na 4 wiersze), ścięte narożniki 45°, kolce przy trzonach, linia bazowa rośnie z każdą literą, zero zaokrągleń.
Wszystko rysowane kodem (`font.py` – własny krój z polskimi znakami Ą Ć Ę Ł Ń Ó Ś Ź Ż; `gen.py` – styl, ruch, cząstki).

## Pliki
- `preview.mp4` (PL), `preview_en.mp4` (EN) – 60 kl./s, 1920×1080, okrzyki wklejone w nagranie gry przy trafionych liniach.
- `sheet.png` – klatki kluczowe 10 taśm PL (skala 1:1 grafiki). `arkusz_slow.png` – wszystkie 20 słów (wersje statyczne, ×2 = jak na ekranie).
- `tasmy/pl/*.png`, `tasmy/en/*.png` – taśmy (wejście + trwanie + zniknięcie w jednej taśmie), `statyczne/pl|en/*.png` – wersje statyczne.
- `tasmy.json` – dane każdej taśmy (rozmiar klatki, siatka, klatki, zaczepienie) – do wczytania przy wnoszeniu.
- `gen.py`, `font.py`, `preview.py` – generator: `python3 gen.py` (wszystko), `gen.py tapes`, `gen.py preview`.

## Wspólne dla wszystkich taśm
- **1 px grafiki = 2 px ekranu → skaluj ×2 NEAREST.** 30 kl./s, bez pętli, PNG RGBA, klatki wierszami od lewej do prawej.
- **Zaczepienie: środek klatki** na ekranie w `(x, y)`: `x = 1660` (panel 1401 + 259 – oś łuku), `y` wg poziomu:
  poziom 1 → 181, poziom 2 → 172, poziom 3 i pieczęcie → 156. Względem panelu: (259, y).
  Szerokie słowo: `x = min(1660, 1908 − połowa szerokości napisu na ekranie)` (pole `text_w_px` w `tasmy.json` jest w px grafiki;
  dla poziomu 3 dolicz 30 px grafiki na tabliczkę) – żadne z obecnych słów tego nie wymaga (zabezpieczenie na dłuższe słowa).
  Klatka z cząstkami może wyjść w lewo poza panel na scenę – tak ma być. Plakietka kwoty (y 213–235) zostaje odsłonięta.
- Warstwa: nad panelem i nad animacjami pól, pod napisem Wielkiego Strzału. Jeden okrzyk naraz; start 0,05 s po rozpoczęciu pokazu linii.
- Dobór: poziom 1 – linia niskiego symbolu (krew, dusza); poziom 2 – średniego (czaszka, klucz); poziom 3 – wysokiego
  (korona, klepsydra) albo 2 linie naraz; pieczęcie – „SĄD!”. Zasób = to, co linia wypłaca (Krew / Dusze / Piasek).
- „Ogranicz ruch”: zamiast taśmy obraz z `statyczne/` (ten sam rozmiar i zaczepienie co taśma), pokazany na czas trwania
  taśmy, wejście i wyjście zwykłym zanikiem 0,1 s; bez białej klatki i wstrząsu.

## Poziomy – ruch i czasy
| Poziom | Klatki / czas | `hit_frame` | Znikanie od klatki | Statyczna = klatka | Ruch |
| --- | --- | --- | --- | --- | --- |
| 1 | 27 / 0,9 s | 2 | 19 | 6 | kl. 0 sylwetka w kości w skali 1,25 → 1,10 → 0,95 (przysiad) → 1,0; połysk przez litery kl. 9–17; pas koloru płynie w górę co 3 kl. |
| 2 | 36 / 1,2 s | 2 | 27 | 11 | kl. 0 sylwetka 1,28 przy −6°; lądowanie kl. 2; kiwnięcie −6° → +3° → 0° do kl. 11; 6 iskier w barwie zasobu, pierścień z kropek, 2 gwiazdki; obwódka z ditheringu pulsuje |
| 3 | 48 / 1,6 s | 2 | 38 | 32 | kl. 0 czarna sylwetka tabliczki w skali 1,4 → kl. 1 kolor 1,18 → **kl. 2 biała klatka** (całość w kości + aureola + 22 linie pędu) → kl. 3–7 wstrząs ±2 px grafiki (wbity w taśmę), kl. 3–6 wbijanie 4 gwoździ (błysk + iskry), odpryski kamienia i złota; kl. 8–30 połysk biegnie po złotej krawędzi, kl. 15–23 połysk po literach, kl. 20–21 „oddech” 103% |

Poziom 3 wejście ze skali 1,8 (wg wytycznych): w taśmie jest 1,4 (żeby klatka nie puchła) – brakującą część można dodać
w silniku: węzeł w skali 1,28 na klatce 0, potem 1,0 (opcjonalne; podgląd tego nie używa).
Do zrobienia w silniku przy poziomie 3 (opcjonalne, podgląd tego nie ma): wstrząs panelu 2 px przez 0,1 s od `hit_frame`
i 1 klatka rozjaśnienia łuku kością 25%. Dźwięk: uderzenie na `hit_frame` (klatka 2 = 0,067 s od startu taśmy).

## Zasoby – kolor akcentu, cząstki, sposób znikania
| Zasób | Akcent | Cząstki (rosną z poziomem) | Znikanie (0,27–0,33 s; mrugnięcie = klatki 2. i 4. znikania puste) |
| --- | --- | --- | --- |
| Krew | czerwień krwi `#ac1717` / `#d6453c` | P1: cięcie na ukos przez słowo + krople; P2: korona kropli zza napisu, zacieki z liter; P3: bryzg + krople kapiące z tabliczki | **kropla w dół**: kolumny spływają nierówno, całość zjeżdża o 6 px grafiki (12 px ekranu), barwi się na krew, na końcu rzednie w ditheringu, spadają krople |
| Dusze | zieleń dusz `#35b06a` / `#6fe09a` | P1: 4 ogniki w górę + fala jęku (pierścienie z kropek); P2: ogniki po bokach; P3: płomyki dusz z górnej krawędzi tabliczki | **uniesienie**: w górę o 6 px grafiki, wiersze falują, rozpad w ditheringu, bledną w zieleń, ogniki uciekają w górę |
| Piasek | bursztyn `#e8a83a` / `#fbd35a` | P1: garść ziaren w górę + strużka z liter; P2: dwa kłęby pyłu (oddech) + ziarna; P3: kłęby + strużki piasku z końców tabliczki | **rozsypanie liter**: od lewej do prawej litery kruszą się w ziarna, które spadają i znosi je w prawo |
| Pieczęcie | fiolet pieczęci `#7a3cc0` + złoto | pierścienie z kropek (jak przy pieczęciach na bębnach), gwiazdki | zgniecenie do poziomej kreski w kości i zwężenie do punktu |

Poziom 3 = tabliczka: ciemna emalia, złota krawędź 2 px ze światłem z lewej-góry, 4 gwoździe, kolec na każdym końcu;
litery: 1 px kość, 2 px czerń, 1 px akcent, twardy cień 3 px w bordo; pasy kość → złoto → akcent.

## Taśmy (klatka w px grafiki; na ekranie ×2)
| Plik | Słowo | Poziom | Zasób | Klatka | Klatek | Siatka | Czas (s) | Tekstura (MB) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| tasmy/pl/okrzyk_1_blood_ciach.png | CIACH! | 1 | krew | 124×64 | 27 | 5×6 | 0,9 | 0,91 |
| tasmy/pl/okrzyk_1_souls_jek.png | JĘK | 1 | dusze | 92×72 | 27 | 6×5 | 0,9 | 0,76 |
| tasmy/pl/okrzyk_1_sand_ziarnko.png | ZIARNKO | 1 | piasek | 150×66 | 27 | 5×6 | 0,9 | 1,13 |
| tasmy/pl/okrzyk_2_blood_chlust.png | CHLUST! | 2 | krew | 212×92 | 36 | 5×8 | 1,2 | 2,98 |
| tasmy/pl/okrzyk_2_souls_lament.png | LAMENT | 2 | dusze | 208×92 | 36 | 5×8 | 1,2 | 2,92 |
| tasmy/pl/okrzyk_2_sand_oddech.png | ODDECH | 2 | piasek | 202×92 | 36 | 6×6 | 1,2 | 2,55 |
| tasmy/pl/okrzyk_3_blood_rzez.png | RZEŹ! | 3 | krew | 270×136 | 48 | 6×8 | 1,6 | 6,72 |
| tasmy/pl/okrzyk_3_souls_skowyt.png | SKOWYT! | 3 | dusze | 342×130 | 48 | 6×8 | 1,6 | 8,14 |
| tasmy/pl/okrzyk_3_sand_zwloka.png | ZWŁOKA! | 3 | piasek | 342×130 | 48 | 6×8 | 1,6 | 8,14 |
| tasmy/pl/okrzyk_3_seal_sad.png | SĄD! | 3 | pieczęcie | 242×136 | 48 | 7×7 | 1,6 | 6,15 |
| tasmy/en/okrzyk_1_blood_slice.png | SLICE! | 1 | krew | 122×64 | 27 | 5×6 | 0,9 | 0,89 |
| tasmy/en/okrzyk_1_souls_groan.png | GROAN | 1 | dusze | 126×64 | 27 | 5×6 | 0,9 | 0,92 |
| tasmy/en/okrzyk_1_sand_a_grain.png | A GRAIN | 1 | piasek | 144×64 | 27 | 5×6 | 0,9 | 1,05 |
| tasmy/en/okrzyk_2_blood_gush.png | GUSH! | 2 | krew | 170×92 | 36 | 6×6 | 1,2 | 2,15 |
| tasmy/en/okrzyk_2_souls_lament.png | LAMENT | 2 | dusze | 208×92 | 36 | 5×8 | 1,2 | 2,92 |
| tasmy/en/okrzyk_2_sand_breather.png | BREATHER | 2 | piasek | 246×94 | 36 | 5×8 | 1,2 | 3,53 |
| tasmy/en/okrzyk_3_blood_carnage.png | CARNAGE! | 3 | krew | 364×132 | 48 | 6×8 | 1,6 | 8,80 |
| tasmy/en/okrzyk_3_souls_howl.png | HOWL! | 3 | dusze | 278×128 | 48 | 6×8 | 1,6 | 6,52 |
| tasmy/en/okrzyk_3_sand_reprieve.png | REPRIEVE! | 3 | piasek | 340×128 | 48 | 6×8 | 1,6 | 7,97 |
| tasmy/en/okrzyk_3_seal_judgement.png | JUDGEMENT! | 3 | pieczęcie | 386×130 | 48 | 6×8 | 1,6 | 9,19 |
| tasmy/pl/okrzyk_3_survivor_ocalony.png | OCALONY! | 3 | ocaleni | 364×132 | 48 | 6×8 | 1,6 | 8,80 |
| tasmy/en/okrzyk_3_survivor_saved.png | SAVED! | 3 | ocaleni | 302×130 | 48 | 6×8 | 1,6 | 7,19 |

Waga: największa taśma 9,2 MB nieskompresowanej tekstury; cały zestaw jednego języka ~40 MB – ładować tylko bieżący język,
najlepiej leniwie (jeden okrzyk naraz na ekranie). Na dysku całość PL+EN ~1,3 MB. Dokładne liczby po każdym
przebiegu generatora są w `tasmy.json` (tabela wyżej jest z przebiegu z 16.12.2026).

## Dlaczego pełne taśmy, a nie obraz słowa + wspólne efekty
Efekty wychodzą z kształtu liter (spływające kolumny, kruszenie w ziarna, płynące pasy, połysk, krople z dolnych krawędzi,
obrót liczony na masce, nie na gotowych pikselach) – w silniku wyszłoby to gorzej, a taśmy w skali ×2 są lekkie.

## Uwagi do podglądu
- Nagranie nie ma linii dla każdej pary poziom–zasób, więc trzy okrzyki pokazane są na „cudzej” linii: ZIARNKO i ODDECH
  na linii klepsydr (+0:30), SKOWYT! na linii kluczy (+9 dusz). Reszta trafia na właściwy symbol.
- W nagraniu po linii koron gra pokazuje własną starą plakietkę „BIG WIN”, a po pieczęciach „JUDGEMENT! BONUS GAME” –
  to obecny stan gry, nie część tego zestawu (okrzyk „SĄD!” ma tę drugą zastąpić).
- Słowa i progi poziomów są robocze (tabela z wytycznych) – zmiana słowa = jedna linia w `WORDS` w `gen.py`.

## Eskalacja – poziom 4, seria, licznik (17.12.2026) – kontrakt dla Grafika

Generator: `python3 gen4.py` (kolor → `../_kolor_oryginal/reels_shouts/…`, krok palety `process_text` jak reszta okrzyków:
21 tokenów, siatka 2×2 lp, alfa 0/1 → `assets/anim/reels_shouts/…`, dopisuje do `tasmy.json`), potem
`python3 ../../reels_bonus_wnies.py --only-shouts --assets`. Arkusz/GIF: `python3 gen4.py sheet <png> [gif]`.
Wszystko 30 kl./s, bez pętli, ×2 NEAREST, zaczep = środek klatki (`anchor`), oś łuku x = 1660 (panel 259).

| Id (wpis) | Animacja / `.tres` | Klatka (lp) | Kl. | `hit_frame` | `hit2_frame` | Znikanie od | Statyczna | Zaczep ekranu (y) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `reel_shout_4_<zasób>_<lang>` (blood, souls, sand, seal, survivor) | `shout_4_<zasób>` w `reels_shouts_<lang>.tres` | 274–414 × 158–166 | 60 (2,0 s) | 2 | 8–13 (pole wpisu) | 48 | `hit2_frame` + 14 | 150 (panel 150) |
| `reel_shout_streak_<lang>` | `shout_streak` w `reels_shouts_<lang>.tres` | 326×96 / 368×96 | 36 (1,2 s) | 2 | – | 27 | 11 | 172 |
| `reel_shout_mult_<N>` (N = 2..9, bez języka) | `shout_mult_<N>` w `reels_shouts_mult.tres` | 184×140 | 45 (1,5 s) | 2 | – | 36 | 12 | wg `stamp_at` rodzica |

Każdy ma `_static` (ten sam rozmiar i zaczep). Słowa poziomu 4: MASAKRA!/MASSACRE!, MĘKA!/AGONY!, WIEKI!/AGES!,
WYROK!/VERDICT!, CUD!/MIRACLE!; seria: SERIA!/STREAK!. Zmiana słowa = jedna linia `WORDS4` / `STREAK` w `gen4.py`.

**Poziom 4 – ruch:** kl. 0 czarna sylwetka tabliczki 1,4 → kl. 1 kolor → **kl. 2 biała klatka** (uderzenie tabliczki,
`hit_frame`) → kl. 3–6 wstrząs ±2 lp, gwoździe, z krawędzi wyrastają kolce (rama: korona kolców u góry, krótsze u dołu,
poświata pulsuje co 3 kl.) → od kl. 3 **litery wbijane po kolei, jedna na klatkę** (spadają z −22 lp w 3 klatki, iskry
przy stopie; klatki lądowania w `letter_frames` – opcjonalny „tik” dźwięku) → **`hit2_frame` = ostatnia litera**: cała
tabliczka biała + aureola, kolce wydłużone, rozbłysk-gwiazda za literami (10 kl.), 3 echa konturu napisu rozchodzą się
(11 kl.), wstrząs ±3 lp wbity w taśmę (6 kl.), linie pędu, odpryski kamienia/złota + zasób (krew: 34 krople; dusze:
12 ogników; piasek: kłęby + fontanna ziaren; pieczęć: gwiazdki) → trwanie: kapanie krwi / ogniki / strużki / gwiazdki,
połysk po literach od `hit2`+10 → znikanie od kl. 48 jak zasób na poziomach 1–3 (krew spływa, dusze unoszą się,
piasek się kruszy, pieczęć zgniata). Ocalony – ruch dusz.
**Pieczęć ×N:** gwiaździsta pieczęć w emalii krwi, wbijana ze skali 1,6 i −16° → kl. 2 biała, wstrząs, iskry; „tyk” 106%
kl. 14–15 (miejsce na dźwięk licznika); zgniecenie do kreski od kl. 36.
**Seria:** słowo w stylu poziomu 2 (krwawe), od kl. 2 łańcuchy dopinane po ogniwie z obu stron (4 ogniwa, brzęk =
gwiazdka), grzechoczą co 3 kl.; od kl. 27 łańcuchy pękają i spadają, słowo się zgniata.

**Zaczepy w wpisie (px grafiki względem zaczepu taśmy; na ekranie ×2):**
- `stamp_at` (poziom 4, seria) – środek pieczęci `reel_shout_mult_<N>`: prawy górny róg tabliczki / koniec prawego łańcucha.
- `amount_at` (poziom 4) – środek-góra kwoty „+N [ikona]” pod dolnymi kolcami. Glify: `reel_plaque_glyphs` (wiersz `hot`
  w chwili pokazu, potem `bone`), ×2, wyśrodkowane w x; komórka w `(pen_x − 1, amount_at.y)`, `pen_x += advance`.
- `plate_w_px` (poziom 4), `badge_w_px` (pieczęć) – do dosuwania przy prawej krawędzi.
- Dosunięcie poziomu 4: `x = min(1660, 1908 − 2·(stamp_at.x + badge_w_px/2))` gdy pokazana pieczęć, inaczej
  `min(1660, 1908 − plate_w_px)`. Lewy koniec tabliczki może wyjść poza panel (≤ 50 px) – jak cząstki.
- `amount_at` wypada na ekranie ~y 220–235, czyli na plakietce kwoty ReelHud (213–235): przy poziomie 4 **zalecane**
  schować plakietkę kwoty i pokazać kwotę pod okrzykiem (albo odwrotnie: pominąć `amount_at`) – decyzja Grafika.

**Zalecana oś czasu (silnik, od startu taśmy okrzyku):**
1. 0,067 s (kl. 2) – uderzenie tabliczki (dźwięk, bez hit-stopu).
2. `letter_frames` – opcjonalne krótkie tyknięcia.
3. `hit2_frame` – hit-stop ~0,08 s, wstrząs panelu ≤ 2 px przez 0,1 s, 1 klatka rozjaśnienia łuku (jak poziom 3, mocniej).
4. `hit2_frame` + 2 – kwota w `amount_at` (glify `hot` 3 tiki, potem `bone`; opcjonalnie liczenie od 0 jak tabliczka bonusu).
5. `hit2_frame` + 4 – pieczęć `×N` w `stamp_at` (jej `hit_frame` 2 = drugi dźwięk); pieczęć znika razem z okrzykiem
   (start znikania pieczęci = start znikania okrzyku, kl. 48 – 36 = 12 kl. przed nim → uciąć pieczęć na kl. 36, gdy
   okrzyk wchodzi w kl. 48, albo puścić całą; obie wersje działają).
6. Seria: po zakończeniu (albo od `exit_frame`) okrzyku linii – `reel_shout_streak_<lang>`, a od jego kl. 6 pieczęć `×N`
   (N = liczba wygranych spinów pod rząd, 9+ → `×9`) w `stamp_at` serii. Jeden okrzyk linii + jedna seria naraz.

**Reguły poziomów – propozycja (liczby do `data/balance.json` przez Mechanika; nic nie jest w kodzie):**
- Poziomy 1–3 bez zmian (`grade` symbolu; tier 2 → 3). Wielki Strzał (2+ linie, `tier_huge_lines` = 2) – bez okrzyków.
- **Poziom 4** gdy w jednym spinie jest **więcej niż jedna wygrana poniżej Wielkiego Strzału**: linia + pieczęcie
  (scatter) – drugi okrzyk to poziom 4 zasobu linii z pieczęcią `×2`; albo **seria ≥ 3** i linia poziomu 3 (`grade` 3)
  – poziom 4 z pieczęcią `×<seria>`; albo wypłata linii ≥ 2× bazowej `amount` (przyszłe mnożniki perków) – `×<mnożnik>`.
- **Seria:** licznik kolejnych spinów z wygraną (`wins` niepuste); okrzyk serii od 2. wygranej pod rząd (próg np.
  `reels.shout_streak_min` = 2), reset po pustym spinie. Wymaga licznika w `ReelSystem`/payloadzie `reels_spun`
  (np. `streak`) – prośba do Mechanika.
- „Ogranicz ruch”: `_static` każdego elementu, zanik 0,1 s, bez wstrząsu i hit-stopu (jak poziomy 1–3).

**Pamięć:** poziom 4 10,4–15,4 MB nieskompresowanej tekstury na taśmę, pieczęć 4,8 MB, seria 4,8–5,4 MB; naraz
najwyżej okrzyk + pieczęć (~20 MB) – ładować leniwie jak dziś (`ReelShout` ładuje tylko pliki bieżącego pociągnięcia).
Dokładne liczby w `tasmy.json` (`mem_mb`).
