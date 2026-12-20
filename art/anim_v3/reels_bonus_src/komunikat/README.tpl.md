# Komunikat po 3 czaszkach – „OSTATECZNA PRÓBA / CIĄGNIJ WAJCHĘ” (EN: „FINAL TRIAL / PULL THE LEVER”)

> **v5 (18.12.2026, uwaga autora do v4: „wygląda okropnie; bardziej pod vibe gry, jak to anime; nie na cały ekran;
> fancy; wszystko w kolorach palety”) – OBOWIĄZUJĄCY KONTRAKT DLA KODU.** Rysuje `gen_v5.py` → `v5/` (taśmy
> `v5/tasmy/`, maszynowo `v5/tasmy_v5.json` z `_contract`, podgląd `v5/preview_{pl,en}.mp4`, `v5/sheet_v5.png`).
> W grze: `assets/anim/reels_banner/v5/`, SpriteFrames `reels_banner_v5.tres` (wspólne) + `reels_banner_v5_{pl,en}.tres`,
> id `reel_banner_v5_*` (wnoszenie: `python3 art/anim_v3/reels_bonus_wnies.py --only-banner --assets`). Sekcje v4 i
> starsze niżej są historyczne (ich taśmy zostają w manifeście, dopóki kod ich używa).
>
> **Co to jest:** anime CUT-IN z rodziny Wielkiego Strzału v2, zwarty (ok. 750×300 px ekranu ≈ 53 % pola gry):
> ukośny czarny klin z rastrem i bordo pod spodem, przechył −3°, kolce aury, paski akcentu, zacieki krwi; po bokach
> czaszki v1 (pęknięta, płonące oczy); napis krojem Wielkiego Strzału (pochylony, kolce; brakujące litery C N P F J U V
> Ó Ą Ę dorysowane w `gen_v5.py`): kość/krew cel-shading, obrys void-deep → krew → ink, twardy cień scab-deep; pod
> klinem tabliczka bordo z podtytułem i strzałkami ku wajsze. **Tylko 21 tokenów, alfa 0/255** (sprawdza
> `reels_bonus_paleta.py --check`), `alarm` tylko w rdzeniu błysku cięcia (`fala` kl. 0).
>
> **Wszystkie taśmy v5: `display_scale` 1, `filter: "nearest"`** (węzeł rysujący `TEXTURE_FILTER_NEAREST`; przy
> całkowitych pozycjach LINEAR daje to samo, ale NEAREST gwarantuje czyste tokeny). Klatki = AtlasTexture z `margin`
> (przycięte), rysowanie jak w v4: `ReelBonusFrames.draw(ci, id, tex, at)` – zaczep (`anchor`) w punkcie `at`.
>
> **Zaczep na ekranie:** jak v4 – wszystkie warstwy poza czaszkami: zaczep = środek klina, rysowane w
> **C = (field_right / 2, 470)** (projekt: C = (700, 470)). Czaszki (warstwa `oczy_*`, zaczep = środek czaszki):
> lewa w **C + (−321, 21)**, prawa w **C + (322, −13)** z `flip_h` (przesunięcia NIE są symetryczne w y – przechył klina;
> w kodzie zamiast `EYES_DX/EYES_DY` dwa wektory).
>
> | id (`reel_banner_v5_…`) | klatka (px) | zaczep | kl. | fps | `durations` (tiki) | pętla | hit | warstwa | co robi |
> | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
> | `in` | 1000×540 | (500, 270) | 7 | 30 | 2,1,1,1,1,2,2 (= 10) | nie | 4 | 2 | iskra i cięcie przez kadr (0–2), klin otwiera się w kości (3), **4 = UDERZENIE**: klin w czerni z kościanym obrysem 116 %, 5 kolory 105 %, 6 spoczynek |
> | `kartusz` (obraz) | 725×283 | (348, 132) | 1 | – | – | – | – | 2 | klin w spoczynku bez czaszek i napisów (zastępuje `in` od t = 10) |
> | `fala` | 1000×540 | (500, 270) | 3 | 30 | 2,3,1 (= 6) | nie | 0 | 1 | błysk cięcia (soczewka z rdzeniem `alarm`) + wybuch promieni w kości (0), w krwi z iskrami i kroplami (1); ostatnia pusta |
> | `zar_loop` | 1000×540 | (500, 270) | 6 | 15 | 1×6 (= 0,4 s) | tak | – | 3 | linie pędu płyną przez klin, iskrzenie krawędzi |
> | `krew_loop` | 1000×540 | (500, 270) | 8 | 8 | 2×8 (= 2,0 s) | tak | – | 4 | zacieki pęcznieją, krople odrywają się i spadają |
> | `oczy_in` | 330×270 | (215, 150) | 8 | 30 | 1,1,2,1,1,1,1,2 (= 10) | nie | 2 | 5 | wjazd czaszki z boku: czarna sylwetka ze smugami (0), kościana (1), **2 = uderzenie** (spłaszczenie, promienie), odbicie (3), zapłon oczu z gwiazdą (4), płomienie opadają |
> | `oczy_loop` | 330×270 | (215, 150) | 8 | 12 | 3×8 (= 2,0 s) | tak | – | 5 | płomienie w oczodołach i nad nimi, iskry; prawa: indeks pętli przesunięty o pół okresu |
> | `napis_in_{pl,en}` | 1000×540 | (500, 270) | 19 | 30 | 2×19 (= 38) | nie | 15 | 6 | litery wbijane „na dwójkach”: mniejsze słowo wpada kościaną sylwetką (PL parami OS·TA·TE·CZ·NA, EN po literze), większe: wbicie sylwetki 155 % + lądowanie z echem konturu; **15 = kulminacja** (cały napis błyska kością), 16–17 echa, 18 spoczynek |
> | `napis_loop_{pl,en}` | 1000×540 | (500, 270) | 7 | 30 | 48,2,2,2,2,2,2 (= 2,0 s) | tak | – | 6 | spoczynek, potem ukośny połysk kości przez litery |
> | `podtytul_in_{pl,en}` | 1000×540 | (500, 270) | 4 | 30 | 1,1,1,2 | nie | – | 7 | kreska cięcia, tabliczka w kości, bordo, litery (3 = spoczynek) |
> | `podtytul_loop_{pl,en}` | 1000×540 | (500, 270) | 8 | 8 | 2×8 (= 2,0 s) | tak | 6 | 7 | strzałki biegną w prawo (ku wajsze), kl. 6–7 obrys błyska kością; kl. 0 spokojna |
> | `out_{pl,en}` | 1000×540 | (500, 270) | 7 | 30 | 1,2,2,2,3,3,2 (= 15 = 0,50 s) | nie | 0 | 8 | **0 = błysk cięcia** na ukos przez całość, połówki rozjeżdżają się wzdłuż cięcia, od krawędzi kruszą się w odłamki spadające jako krew i rdza; ostatnia pusta |
> | `static_{pl,en}` (obraz) | 746×285 | (369, 132) | 1 | – | – | – | – | RM | „Ogranicz ruch”: całość w spoczynku |
>
> Uderzenia liter (`hit_frames` w manifeście, klatki taśmy `napis_in_*`, pod dźwięk wbicia): PL i EN
> [0, 1, 2, 3, 4, 6, 8, 10, 12, 14, 15] → t = 12 + 2·klatka: 12, 14, 16, 18, 20, 24, 28, 32, 36, 40, **42** (kulminacja,
> 1,40 s → `BANNER_SND_AT`). Obie wersje językowe mają tę samą oś.
>
> **Kolejność warstw (od spodu):** przyciemnienie pola (jak v4) → 1 `fala` → 2 `in` / `kartusz` → 3 `zar_loop` →
> 4 `krew_loop` → 5 czaszki L i P → 6 napis → 7 podtytuł. Przy wyjściu **tylko** przyciemnienie + 8 `out_<lang>`.
>
> **Oś czasu** (t w klatkach 30 fps od startu; w kodzie stałe v4 → v5):
>
> | t | co | stała |
> | --- | --- | --- |
> | 0–8 | przyciemnienie pola 0 → 90/255 (bez zmian) | – |
> | 0 | start `in` (do t 9) | – |
> | **5** | **uderzenie** (hit `in` kl. 4): start `fala`; hit-stop 2 klatki (`HIT_STOP_F` bez zmian); wstrząs (px) t5 (0, +7), t6 (−5, −3), t7 (+3, +2), t8 (−1, −1), t9 0 – gdy `Settings.screen_shake` | `HIT_F` = `FALA_F` = 5, `SHAKE` |
> | 7 | start `oczy_in` na obu czaszkach (lewa wjeżdża z lewej, prawa – flip_h – z prawej); **t 9 = uderzenie czaszek** (hit kl. 2), t 12 zapłon oczu; potem `oczy_loop` (prawa + pół okresu) | `EYES_F` = 7 |
> | 10 | `in` → obraz `kartusz`; start `zar_loop`, `krew_loop` | `KARTUSZ_F` = 10 |
> | 12 | start `napis_in_<lang>` (38 tików, do t 49), potem `napis_loop_<lang>` | `NAPIS_F` = 12 |
> | 42 | kulminacja napisu (ostatnie uderzenie dźwięku, 1,40 s) | `BANNER_SND_AT` |
> | **45** (1,50 s) | start `podtytul_in_<lang>`, potem `podtytul_loop_<lang>`; **od tej chwili można ciągnąć wajchę** | `SUB_F` = 45, `BANNER_READY_S` = 1,50 (bez zmian) |
> | wyjście | `out_<lang>` 15 tików = 0,50 s (`BANNER_OUT_S` bez zmian; hit 0 = błysk), przyciemnienie gaśnie jak w v4 | – |
>
> **Zmiany w `reel_bonus_banner.gd` (Grafik), poza tym mechanicznie v4 → v5:** `PRE = "reel_banner_v5_"`; stałe osi jak
> w tabeli; `_lin.texture_filter = NEAREST`; czaszki: dwa przesunięcia `C + (−321, 21)` i `C + (322, −13)` zamiast
> `±EYES_DX, EYES_DY`; `SHAKE` = [(0, 7), (−5, −3), (3, 2), (−1, −1)]. Reszta (warstwy, pętle, `static_<lang>` przy
> „Ogranicz ruch”, wyjście tylko `out_<lang>`) bez zmian.
>
> **„Ogranicz ruch”:** jak v4 – `static_<lang>` w C z przenikaniem alfy `RM_BANNER_S`, bez fali, wstrząsów i taśm;
> wajcha od razu. Klatka 0 każdej pętli jest czytelnym spoczynkiem.
>
> **Pamięć** (nieskompresowane): wspólne 12,6 MB + obraz `kartusz` 0,8 + język PL 14,4 / EN 12,5 + `static` 0,8 =
> **PL 28,6 MB, EN 26,7 MB** (v4: 58 MB). Status `placeholder` – czeka na akceptację autora.

> **v4 (17.12.2026, uwaga autora „nie na całą szerokość pola, ładniejsze, mniej pikselowate, bardziej fancy”) –
> historyczny (zastąpiony przez v5).** Rysuje `gen_v4.py` → `v4/` (taśmy `v4/tasmy/`, maszynowo `v4/tasmy_v4.json`,
> podgląd `v4/preview_{pl,en}.mp4`, `v4/sheet_v4.png`). W grze: `assets/anim/reels_banner/v4/`, SpriteFrames
> `reels_banner_v4.tres` (wspólne) + `reels_banner_v4_{pl,en}.tres`, id `reel_banner_v4_*` (wnoszenie:
> `python3 art/anim_v3/reels_bonus_wnies.py --only-banner --assets`). Sekcje v1–v3 niżej są historyczne
> (taśmy v3 zostają w manifeście, dopóki `reel_bonus_banner.gd` ich używa).
>
> **Co to jest:** zwarty kartusz-ilustracja na środku pola gry (ok. 820×560 px ekranu ≈ 58% pola): gotycka tarcza
> z kutego żelaza z runami i nitami, kościana wstawka, ciemne pole z wyrytą klepsydrą; po bokach czaszki v1 (ten sam
> kształt) na skrzyżowanych piszczelach, u góry mała czaszka w koronie kolców umoczonych we krwi; pod spodem wstęga
> z podtytułem i zacieki krwi. Napis krojem pióra v1, gładki, laka krwi z fazą i połyskiem. Gama: void/żelazo,
> bordo scab/blood, kość bone (odcienie pośrednie dozwolone – ilustracja).
>
> **Wszystkie taśmy v4: `filter: "linear"`** (TEXTURE_FILTER_LINEAR na węźle/CanvasItem rysującym – *nie* Nearest jak
> v3), `display_scale` z manifestu (1, 2 albo 4), klatki to AtlasTexture z `margin` (przycięte – rozmiar klatki =
> `size` z manifestu). Rysowanie jak dotąd `ReelBonusFrames.draw(ci, id, tex, at)` – zaczep (`anchor`) × ds w punkcie `at`.
>
> **Zaczep na ekranie:** wszystkie warstwy poza oczami mają zaczep = środek kartusza i rysuje się je w punkcie
> **C = (field_right / 2, 470)** (projekt: pole 0..1401 → C = (700, 470)). Oczy: zaczep = środek czaszki; lewa w
> **C + (−338, 2)**, prawa w **C + (338, 2)** z `flip_h`.
>
> | id (`reel_banner_v4_…`) | klatka (px taśmy) | ds | kl. | fps | pętla | hit | warstwa | co robi |
> | --- | --- | --- | --- | --- | --- | --- | --- | --- |
> | `fala` | 400×250 (→1600×1000) | 4 | 12 | 30 | nie | 0 | 1 | rozbłysk + eliptyczny pierścień światła i pył; ostatnia pusta |
> | `in` | 520×320 (→1040×640) | 2 | 18 | 30 | nie | 14 | 2 | punkt w głębi (0–3), nadlot z głębi (4–13), **14 = uderzenie z błyskiem**, osiadanie 15–17 |
> | `kartusz` (obraz) | 1040×640 | 1 | 1 | – | – | – | 2 | spoczynek bez napisów, oczy zgaszone (zastępuje `in` od t = 18) |
> | `zar_loop` | 520×320 | 2 | 20 | 10 | tak | – | 3 | fala żaru po runach od korony w dół + „oddech” pola; kl. 0 najciemniej |
> | `krew_loop` | 1040×640 | 1 | 20 | 10 | tak | – | 4 | krople pęcznieją na końcach zacieków, odrywają się i spadają |
> | `oczy_in` | 180×210, zaczep (90, 140) | 1 | 13 | 30 | nie | 2 | 5 | zapłon oczu: iskra, **2 = błysk-gwiazda**, płomienie wystrzelają i opadają |
> | `oczy_loop` | 180×210, zaczep (90, 140) | 1 | 24 | 12 | tak | – | 5 | płomienie w oczodołach + iskry; prawa czaszka z przesunięciem fazy +12 kl. |
> | `napis_in_{pl,en}` | 1040×640 | 1 | 33 | 30 | nie | 23 | 6 | litery wypalają się po kolei (rozżarzone → stygną), iskry; 23 = ostatnia litera + rozbłysk całości |
> | `napis_loop_{pl,en}` | 1040×640 | 1 | 11 | 10 | tak | – | 6 | kl. 0 = spoczynek (`durations` 10 tików = 1,0 s), kl. 1–10 połysk ukośny; razem 2,0 s |
> | `podtytul_in_{pl,en}` | 1040×640 | 1 | 8 | 30 | nie | – | 7 | podtytuł wypala się na wstędze od lewej (gorąca krawędź); ostatnia = spoczynek |
> | `podtytul_loop_{pl,en}` | 1040×640 | 1 | 16 | 8 | tak | 8 | 7 | puls: atrament → krew z poświatą (szczyt kl. 8), gaśnie; kl. 0 spokojna |
> | `out_{pl,en}` | 520×320 | 2 | 15 | 30 | nie | 0 | 8 | wyjście: błysk (0), rozsypanie w żarzący popiół od krawędzi do środka, ciemnienie; ostatnia pusta |
> | `static_{pl,en}` (obraz) | 1040×640 | 1 | 1 | – | – | – | RM | „Ogranicz ruch”: całość w spoczynku (oczy płoną, napis, podtytuł) |
>
> Uderzenia liter w `napis_in_*` (`hit_frames` w manifeście, pod dźwięk wbicia): PL [1, 3, 4, 6, 7, 9, 10, 12, 14, 15,
> 17, 18, 20, 21, 23], EN [1, 3, 6, 8, 11, 13, 16, 18, 21, 23]; ostatnie = kulminacja.
>
> **Kolejność warstw (od spodu):** przyciemnienie pola (jak v3: `void-deep`, x 0..field_right, alfa 0 → 90/255 w kl.
> 0–8) → 1 `fala` → 2 `in` / `kartusz` → 3 `zar_loop` → 4 `krew_loop` → 5 oczy L i P → 6 napis → 7 podtytuł.
> Panel boczny nad komunikatem (kartusz mieści się w polu; fala może wejść pod panel). Podczas wyjścia rysuj
> **tylko** przyciemnienie + 8 `out_<lang>`.
>
> **Oś czasu** (t w klatkach 30 fps od startu komunikatu):
>
> | t | co |
> | --- | --- |
> | 0–8 | przyciemnienie pola 0 → 90/255 (bez zmian) |
> | 0 | start `in` (do t 17) |
> | 14 | **uderzenie** (hit `in`): start `fala` (12 kl.); wstrząs całego komunikatu (px): t14 (0, +6), t15 (−4, −3), t16 (+3, +2), t17 (−1, −1), t18 0 – tylko gdy `Settings.screen_shake` |
> | 15 | start `oczy_in` na obu czaszkach (hit kl. 2 = t 17), po nim `oczy_loop` (prawa: indeks pętli + 12 mod 24) |
> | 18 | `in` → obraz `kartusz`; start `zar_loop` i `krew_loop`; start `napis_in_<lang>` |
> | 18 + hit_frames | uderzenia liter; ostatnie t = 41 (1,37 s) – tu ostatnie uderzenie dźwięku (`BANNER_SND_AT` ≈ 1,37 s) |
> | 51 | koniec `napis_in` → `napis_loop_<lang>` |
> | 45 (1,50 s) | start `podtytul_in_<lang>` (8 kl.), potem `podtytul_loop_<lang>`; **od tej chwili można ciągnąć wajchę** (`BANNER_READY_S` = 1,50) |
> | pętle | każda rusza po swoim wejściu, wszystkie mają 2,0 s – nie trzeba synchronizować |
> | wyjście | `out_<lang>` 15 kl. = 0,50 s (`BANNER_OUT_S` bez zmian; hit 0 = błysk), przyciemnienie gaśnie jak w v3 (kl. 5–15 wyjścia). Lot czaszek do maszyny z v3 odpada |
>
> **„Ogranicz ruch”:** zamiast wszystkiego `static_<lang>` w C z przenikaniem alfy 0,2 s (wejście i wyjście,
> `RM_BANNER_S`), bez fali, wstrząsów i taśm; wajcha od razu. Klatka 0 każdej pętli jest czytelnym spoczynkiem.
>
> **Pamięć** (nieskompresowane, na jeden język): ok. 58 MB: wspólne 28,7 + język 22–25 + obrazy 5 (najwięcej `napis_in` 9,5, `krew_loop` 10,9, `out` 8,6,
> `fala` 6,6). Status `placeholder` – czeka na akceptację autora.

> **v2 (17.12.2026, uwagi autora):** taśmy rysuje `gen_v2.py` – pikselowy język UI gry: litery BTSilkscreenPL
> (napis: piksel fontu = 4 lp, dwa wiersze; podtytuł: 3 lp), alfa 0/255, cieniowanie pasami, obrys 1 piksel `void`;
> pas = żelazna belka z ramką void + scab/scab-dark i nitami; ornamenty = zakrwawione kolce; czaszka = ikona 14×12.
> Tylko 21 tokenów (`alarm` wyłącznie w kl. 0 `uderzenie`). Kontrakt (pliki, klatki, fps, hit_frame, zaczepy, oś czasu
> niżej) bez zmian. Grupy liter na uderzenia: PL OS|TA|TE|CZ|NA|P|R|Ó|B|A, EN po jednej literze. `gen.py`, `base.py`,
> `text.py` i opisy malowanej wersji niżej (krój liter, ciernie, żar) = v1, historyczne. Arkusz: `sheet_v2.png`.

Szkic do oceny autora. Wszystko odtwarza `python3 gen.py` (bez podglądów: `--no-preview`); ten plik też jest generowany
(z `README.tpl.md` + danych taśm), te same liczby są w `tasmy.json`.

- `preview.mp4` (PL), `preview_en.mp4` (EN) – 30 fps, w klatce gry z panelem B: wejście 2,2 s → oczekiwanie → wyjście 0,5 s.
  Podgląd jest złożony **z gotowych taśm + ruchów opisanych niżej**, więc pokazuje dokładnie to, co da silnik.
- `sheet.png` – arkusz kluczowych klatek, `statyczne/zlozenie_{pl,en}.png` – całość w spoczynku (480×270 lp).

## Układ i skala

- Taśmy są w **1/3 rozdzielczości: skaluj ×3 NEAREST** (1 piksel grafiki = 3 px ekranu, jak w panelu).
- Płótno komunikatu 480×270 lp = 1440×810 px, lewy górny róg na ekranie **(-20, 105)**; środek napisu ≈ (700, 480).
  Kolumna „zaczep” w tabeli to lewy górny róg klatki **w px ekranu 1920×1080** (po skali ×3).
- Kolejność warstw od spodu: przyciemnienie pola gry → `pas` → ornamenty L/P → czaszki (+ `uderzenie`) → napis → podtytuł.
  Panel boczny rysuj **nad** komunikatem (pas kończy się wygaszeniem przy x≈1400, czaszki przy wyjściu chowają się za panel).
- Środki czaszek na ekranie: lewa {{SKULL_L}}, prawa {{SKULL_R}}; środek czaszki w klatce 64×80 lp = {{SKULL_C}} lp
  (prawa czaszka = ta sama taśma z `flip_h`, środek odbity).

## Taśmy

| plik | klatka lp (na ekranie) | klatek | fps | siatka | zaczep px | hit_frame | czas | pętla | tekstura | co robi |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
{{TASMY}}

Uderzenia liter w `napis_in_*` (klatki taśmy, pod dźwięk „wbicia”): PL {{HITS_PL}}, EN {{HITS_EN}}; ostatnie = kulminacja całości.

## Obrazy statyczne (spoczynek / „ogranicz ruch”)

| plik | rozmiar lp | zaczep px | opis |
| --- | --- | --- | --- |
{{STATYCZNE}}

## Oś czasu i ruchy do zrobienia w silniku (t w klatkach 30 fps od startu komunikatu; 1 lp = 3 px)

| t | co |
| --- | --- |
| 0–8 | przyciemnienie pola gry (prostokąt x 0..1401, kolor `void` #0d0c0f): alfa 0 → 90/255, liniowo |
| 0 | start `pas_in` (8 kl.), potem stoi ostatnia klatka |
| 5 | start `ornament_l_in` + `ornament_r_in` (30 kl.; pełny wzrost w kl. 22 = t 27), po nich pętle `ornament_*_loop` |
| 24–31 | czaszki wlatują z boków (klatka 0 `czaszka_in` = zgaszona): x = cel ∓ 130 lp·(1−u²), y = cel − 26 lp·(1−u)², u = (t−24)/7; za czaszką 2 „duchy” z pozycji t−1 i t−2 (alfa 0,5 i 0,27) |
| 31 | osadzenie czaszek: `uderzenie` (10 kl.) środkiem w punkcie cel ± 18 lp do środka, 4 lp niżej; wstrząs całego komunikatu x: +2, −2, +1, 0 lp; odbicie czaszek do środka: t32 +5 lp, t33 +2 lp, t34 −1 lp, potem 0 |
| 33 | start `czaszka_in` (zapłon oczu, hit w kl. 3 = t 36), potem `czaszka_loop` |
| 36 | start `napis_in_<lang>` (50 kl.); po nim `napis_loop_<lang>` |
| 36+hit | przy każdym uderzeniu litery wstrząs komunikatu y +1 lp na 1 klatkę; przy ostatnim (t = 60) mocny: y +3, −2, +2, −1, +1, 0 i x 0, +2, −2, +1, −1, 0 lp |
| 60 | start `podtytul_in_<lang>` (6 kl.), potem `podtytul_loop_<lang>` |
| 66 (2,2 s) | komunikat gotowy – od t = 60 można już przyjmować pociągnięcie wajchy |
| pętla | wszystkie pętle mają 2,0 s (30 kl. @ 15 fps) i ruszają każda po swoim wejściu – nie trzeba ich synchronizować |

Wyjście (e = klatki od pociągnięcia wajchy, razem 15 kl. = 0,5 s):

| e | co |
| --- | --- |
| 0 | `napis_out_<lang>` (błysk + spłynięcie krwią); `podtytul_in_<lang>` odtwarzany od tyłu (6 kl.) |
| 0 | ornamenty: `ornament_*_in` od klatki 22 wstecz, po 2 klatki na klatkę gry (11 kl.) |
| 2–15 | czaszki lecą w prawo do maszyny i znikają za panelem: x += 3,2 lp·τ² (τ = e−2), y −= 10 lp·sin(π·min(1, τ/9)); przy τ = 0 cofnięcie o 6 lp (zamach); duchy jak przy wlocie |
| 5–15 | przyciemnienie pola gry: alfa 90 → 0 |
| 7–14 | `pas_in` od tyłu (8 kl.) |

Jeśli gracz pociągnie wajchę, zanim `napis_in` dojdzie do końca – można od razu puścić wyjście (zaczyna się białym błyskiem, który maskuje przeskok).

## „Ogranicz ruch”

Bez taśm wejścia i pętli: pokaż od razu `statyczne/pas.png`, `ornament_l.png`, `ornament_r.png`, `czaszka.png` ×2 (prawa `flip_h`),
`napis_<lang>.png`, `podtytul_<lang>.png` (zanikanie alfa 0 → 1 w 0,2 s, bez wstrząsów); wyjście – zanikanie 0,2 s.
To samo co gotowe złożenie `statyczne/zlozenie_<lang>.png`.

## Krój liter (`text.py` – poprawiona kopia)

- Ogonki „Ą/Ę” to teraz osobna, cieńsza kreska zawinięta w prawo (`TAIL`, `TAIL_NIB`) ze światłem na krawędzi; zacieki krwi nie
  powstają w pobliżu ogonka i wychodzą tylko z dolnych krawędzi przy linii bazowej – ogonek nie zlewa się już z zaciekiem.
- Dodane znaki: V, B, F, X, Q, ?, Ć, Ń, Ś, Ź, Ż (było: Ą, Ę, Ł, Ó) + funkcja `letter_masks()` (maska każdej litery osobno).
- EN ma ten sam rozmiar liter, szerszy odstęp (1,75 zamiast 1,4), żeby napis zajął tę samą szerokość – ornamenty i czaszki
  są wspólne dla obu języków. Inne teksty wymagają ponownego wypieku (`Title(...)`, `Sub(...)` w `gen.py`).

## Zależności generatora

`base.py` (kopia) bierze rysowanie czaszki z `scratchpad/mock/symbols/kit.py`; podgląd bierze klatkę gry i panel B z `scratchpad/bonus_art/`.
