# WIELKI STRZAŁ v2 – nowy napis i nowe wejście (szkic do oceny)

> **W grze (16.12.2026, Animator):** taśmy w `assets/anim/reels_bigshot2/`, wpisy `reel_bigshot2_*` w `data/assets.json`,
> `SpriteFrames`: `reels_bigshot2.tres` (wspólne: promienie, tabliczka, cyfry, strugi, `banner_hit` z v1),
> `reels_bigshot2_intro.tres` (`seed`), `reels_bigshot2_intro_{pl,en}.tres` (`impact`, `slam`), `reels_bigshot2_{pl,en}.tres`
> (`logo_loop`, `logo_bump`, `melt`, `sub_in`, `sub_out`). Zastąpione wpisy v1 mają pole `superseded_by`.
> W repo są tylko źródła i `out/meta.json`; `python3 gen.py --no-preview` odtwarza taśmy bajt w bajt (sprawdzone),
> potem `python3 art/anim_v3/reels_bonus_wnies.py --groups=reels_bigshot2`. Podglądy: `art/previews/reels_bonus/strzal_v2__*`.
> `in/base_*.png` i taśmy przemiany (`assets/anim/reels_morph/`, albo `BT_MORPH_TAPES`) są potrzebne tylko do podglądu.

Co się zmienia względem v1 (`art/anim_v3/reels_bonus_src/strzal/`): **krój napisu** (gruby, pochylony, potrójny kontur,
płynące pasy kość → złoto → krew, kolce zamiast zaokrągleń) i **sekwencja**: zaciemnienie → zalążek-kropla → cisza →
2 klatki uderzeniowe → wbicie napisu na środku → uniesienie na górę → liczenie → finał → topnienie napisu w krew i
3 strugi do czaszki w łuku panelu (= start przemiany maszyny w bonusową). Efekty maszyny i sceny z v1 **zostają**.

Podgląd: `preview.mp4` (PL), `preview_en.mp4` (EN) – 1920×1080, 60 kl./s, 0,5 s ciszy + 5,6 s pokazu + 0,4 s ogona; końcówka
(czaszka w łuku + pęknięcia) to początek taśm z `bonus_anim/przemiana/` doklejony dla kontekstu. Arkusze: `sheet.png`, `sheet_en.png`
(24 klatki). Odtworzenie: `python3 gen.py` (ok. 4 min; `--no-preview` = same taśmy, kilka sekund; `--lang=pl` = jeden podgląd).
Pliki: `gen.py` (taśmy → `out/`, oś czasu, podgląd), `tapes.py` (generatory taśm), `font.py` (krój: litery z wielokątów +
styl), `old/` (kopia `fxlib.py`, `banner.py`, `lib/text.py` z v1 – iskry, pierścienie, tabliczka kwoty), `in/base_{pl,en}.png`
(klatka gry z nagrania `gra_v4`). Liczby maszynowo: `out/meta.json` (`_timeline`, `_anchors`).

## Nowe taśmy (`out/`)

PNG z alfą, klatki wierszami od lewej-górnej. Wszystkie na siatce 3 px – w grze **skaluj ×3 NEAREST**. Pozycje w px ekranu
1920×1080. Środek pola gry `S = (699, 429)`, środek napisu po uniesieniu `G = (699, 180)`.

| Plik | Klatka | Klatek | fps | Siatka | Zaczepienie | hit_frame | Czas | Pętla | MB |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `seed.png` | 240×240 | 26 | 30 | 13×2 | środek klatki (120,120) → `S`; róg (339, 69) | 23 (kropla bieleje = pęknięcie); 24–25 = cisza (biały punkt) | 0,87 s | nie | 6,0 |
| `impact_pl.png` / `impact_en.png` | 640×360 | 2 | 30 | 2×1 | cały ekran, róg (0,0); nieprzezroczyste | 0 (STRZAŁ) | 0,07 s | nie | 1,8 |
| `slam_pl.png` / `slam_en.png` | 400×240 | 26 | 30 | 10×3 | środek klatki (200,120) → środek napisu (najpierw `S`, od 1,50 s jedzie do `G`) | 0 (wbicie) | 0,87 s | nie; po niej `logo_*_loop` od klatki 0 | 11,5 |
| `logo_pl_loop.png` / `logo_en_loop.png` | 304×120 | 54 | **15** | 9×6 | środek napisu = punkt (152,59) klatki → `G`; róg (243, 3) | – | 3,6 s | tak | 7,9 |
| `logo_bump_pl.png` / `logo_bump_en.png` | 336×136 | 6 | 30 | 6×1 | nakładka NAD pętlą; środek (168,67) → środek napisu; róg (195, −21) | 0 | 0,2 s | nie | 1,1 |
| `rays_logo.png` | 360×200 | 32 | 15 (finał 30) | 8×4 | POD napisem; środek (180,100) → środek napisu (jedzie z napisem) | – | 2,13 s / 1,07 s | tak | 9,2 |
| `sub_pl.png` / `sub_en.png` | 132×21 | 2 | – | 2×1 | środek (66,10) → środek napisu + (0, 186) px. Kl. 0 = sylwetka w kości (2 klatki błysku przy wejściu i wyjściu), kl. 1 = właściwa | – | – | – | 0,0 |
| `sub_digits.png` | 14×18 | 4 | – | 4×1 | cyfry 2, 3, 4, 5 (klatka = liczba linii − 2); róg cyfry w lp klatki podpisu: PL (29, 2), EN (23, 2) | – | – | – | 0,0 |
| `plate.png` | 400×50 | 1 | – | – | tabliczka kwoty z ornamentami (z v1, bez napisu); róg (102, 375); wnętrze 321×78 px od (540, 414), środek kwoty (700, 453) | – | – | – | 0,1 |
| `plate_in.png` | 400×50 | 7 | 30 | 7×1 | jw.; wyjście = ta sama taśma od tyłu | 2 | 0,23 s | nie | 0,6 |
| `plate_loop.png` | 400×50 | 60 | 30 | 10×6 | jw. (biegnące błyski ramy, połysk ornamentów) | – | 2,0 s | tak | 4,8 |
| `melt_pl.png` / `melt_en.png` | 304×190 | 16 | 30 | 8×2 | zamiast pętli; ten sam róg co pętla (243, 3) – klatka jest wyższa w dół | 0 (błysk); strugi startują w kl. 5, 6, 7 | 0,53 s | nie | 3,7 |
| `stream_head.png` | 17×17 | 4 | 20 | 4×1 | głowa strugi, środek (8,8); ruch w silniku | – | – | tak | 0,0 |
| `stream_splash.png` | 56×56 | 10 | 30 | 10×1 | środek (28,28) → cel strugi (oczodół / nos czaszki) | 0 | 0,33 s | nie | 0,0 |
| `logo_pl_static.png` / `logo_en_static.png` | 304×120 | 1 | – | – | jak pętla | – | – | „ogranicz ruch” | 0,1 |
| `rays_logo_static.png` | 360×200 | 1 | – | – | jak `rays_logo` | – | – | „ogranicz ruch” | 0,3 |

Największe: `slam_*` 4000×720 (11,5 MB), `rays_logo` 2880×800 (9,2 MB), pętla 2736×720 (7,9 MB). Razem nowych ok. 70 MB na
jeden język (ładować tylko bieżący język; `seed`, `impact`, `slam` można zwolnić po 2,0 s).

Uwagi do napisu:
- Pętla ma **15 kl./s** (pasy płyną w górę o 1 piksel co 2 klatki pętli = co 4 klatki gry; okres pasów 27 lp = cała pętla;
  połysk co 18 klatek = 1,2 s; oddech = litery falują o 1 piksel; poświata pulsuje co 1,2 s).
- Drganie dwóch losowych liter przez pierwsze 0,5 s jest wpisane w `slam_*` (klatki 6–20), nie w pętlę.
- Litery: „WIELKI” / „BIG” 60 px (20 lp – przy 45 px małe słowo było nieczytelne), „STRZAŁ!” / „SHOT!” 135 px (45 lp).

## Co zastępuje co (wpisy `reel_bigshot_*` z `assets/anim/reels_bigshot/`)

| Stara taśma | Los |
| --- | --- |
| `banner_pl_intro`, `banner_en_intro` | **zastąpione** przez `seed` + `impact_*` + `slam_*` (+ `plate_in`, bo tabliczka była wrysowana w baner) |
| `banner_pl_loop`, `banner_en_loop` | **zastąpione** przez `logo_*_loop` + `plate_loop` + `rays_logo` + `sub_*` |
| `banner_pl_outro`, `banner_en_outro` | **zastąpione** przez `melt_*` (+ `plate_in` od tyłu) |
| `banner_pl_static`, `banner_en_static` | **zastąpione** przez `logo_*_static` + `plate` + `rays_logo_static` |
| `banner_hit` | **zostaje**, zmienia się tylko zaczepienie: róg (102, 243) zamiast (102, 0) (środek fali = środek tabliczki (700, 453)) |
| `spire_sheaf`, `window_burst`, `cell_burst`, `rays_loop`, `floor_wave`, `frame_glow`, `coin_spin`, `blood_drop`, `blood_splat`, `glint` | **zostają bez zmian** (te same pozycje i hit_frame) |

Nowe wpisy: `seed`, `impact_{pl,en}`, `slam_{pl,en}`, `logo_{pl,en}_loop`, `logo_bump_{pl,en}`, `rays_logo`, `sub_{pl,en}`,
`sub_digits`, `plate`, `plate_in`, `plate_loop`, `melt_{pl,en}`, `stream_head`, `stream_splash`, `logo_{pl,en}_static`, `rays_logo_static`.
Kwota: Label jak w v1, tylko `PLAQUE_OFF` – tabliczka 321×78 px od (540, 414) (v1: (540, 171)).

## Oś czasu (sekundy od startu pokazu; 3 linie co 0,65 s)

Kulminacje pod dźwięk **pogrubione**.

| t | Co |
| --- | --- |
| 0,00 | zamarcie: trafione pola 1 klatkę w kości `#f3e6d8`; pole gry (x < 1401) ciemnieje `#0d0c0f` do 55% w 0,2 s |
| 0,20 | `seed` (zalążek): kropla rośnie 24 → 96 px coraz szybciej, 3 pierścienie zbiegają się (docierają w kl. 9, 16, 23 = **0,50 / 0,73 / 0,97 s** – narastające „tyknięcia”), drżenie od 0,6 s |
| **0,97** | kropla bieleje i pęka (kl. 23 `seed`) |
| 1,00–1,07 | cisza: sam biały punkt, nic się nie rusza (tu wyciszyć dźwięk) |
| **1,07** | **STRZAŁ**: `impact_*` kl. 0 (tło kość, napis czarną sylwetką ×2,6), 1,10 – kl. 1 (tło czerń, napis w kości ×1,6, 24 linie pędu). Cały ekran, tylko kość i czerń |
| **1,13** | **wbicie**: `slam_*` na środku pola gry (skala 0,92 → 1,08 → 1,06 → 0,98 → 1,00, przechył 7° → 4°), błysk ekranu kością 30% → 0 w 0,1 s, wstrząs 9 px / 0,25 s; `rays_logo` wchodzi do alfy 0,75 w 0,2 s (15 kl./s); `rays_loop` panelu do 0,55 w 0,3 s, `frame_glow` 0,8 |
| 1,30 | podpis `sub_*` + cyfra pod napisem (2 klatki sylwetki w kości, potem właściwy) |
| 1,50–1,75 | uniesienie: napis, promienie i podpis jadą z `S` do `G` (y 429 → 180, wygładzone `smoothstep`, pozycja do siatki 3 px) |
| 1,60 | `plate_in` (tabliczka kwoty), potem `plate_loop` |
| 2,00 | koniec `slam_*` → `logo_*_loop` |
| 1,75 / 2,40 / 3,05 | linia 1 / 2 / 3. Od startu linii: +0,03 `spire_sheaf` (1: lewa, 2: prawa, 3: obie); **+0,05 / +0,11 / +0,17** `cell_burst` na polach (minus 1 klatka), wstrząs 3 px, 9 monet + 3 krople z pola; +0,25 → +0,50 kometa do tabliczki; **+0,50** dolot: `banner_hit`, `logo_bump_*` (napis 106% na 2 klatki), wstrząs 3 px, doliczanie kwoty 0,30 s |
| **3,70** | **finał** (= 1,75 + liczba linii × 0,65): `window_burst` (start 2 klatki wcześniej), `logo_bump_*`, `banner_hit`, błysk kością 34%, wstrząs 12 px / 0,5 s, `rays_logo` alfa 1,0 i 30 kl./s, `rays_loop` alfa 1,0 i 24 kl./s, `frame_glow` 1,0, `spire_sheaf` ×2 (i powtórka +0,30), `floor_wave` +0,03, 90 monet + 55 kropli |
| **4,40** | **przekazanie**: `melt_*` zamiast pętli (kl. 0 = błysk), podpis 2 klatki sylwetki i znika, `plate_in` od tyłu, `rays_logo` gaśnie do 4,65, `rays_loop` do 4,70, przyciemnienie 4,55 → 4,90 |
| 4,57 / 4,60 / 4,63 | start 3 strug (kl. 5, 6, 7 `melt_*`) |
| **4,87 / 4,90 / 4,93** | strugi wpadają w lewy oczodół, nos, prawy oczodół → `stream_splash`; **4,90 = czaszka rozbłyska**: start przemiany od jej „hit 1” (`luk_czaszka` 1 klatkę wcześniej, `pekniecia` od 4,90, dalej wg README przemiany od t = 0,50; `czaszka_oczy` i `zar_lot` pomijamy – zastępują je strugi) |

Przy 4 / 5 liniach finał i wszystko po nim przesuwa się o 0,65 / 1,30 s; cyfra w podpisie = liczba linii.

## Elementy do zrobienia w silniku

1. **Przyciemnienie** pola gry 55% (v1: 32%), **zamarcie** pól (1 klatka kości), **błysk ekranu w kości** (nie w bieli), wstrząs – wg osi.
   Pod `impact_*` dać ColorRect na cały viewport w kolorze tła klatki (`#f3e6d8`, potem `#0d0c0f`) – przy szerszym oknie
   (`aspect = expand`) taśma 1920×1080 nie zakryje boków.
2. **Uniesienie**: jeden węzeł-rodzic (napis + promienie + podpis), `position.y` 429 → 180 w 0,25 s, `smoothstep`, zaokrąglane do 3 px.
3. **Strugi krwi** (3 szt.): krzywa Béziera 2. stopnia. Start = punkty (60,66), (152,50), (246,44) lp klatki `melt_*` →
   ekran (423, 201), (699, 153), (981, 135); cel = (1639, 118), (1660, 138), (1682, 118) (lewy oczodół, nos, prawy oczodół;
   w panelu (238,118), (259,138), (281,118)); punkt kontrolny = (środek x, −32 / −72 / −112). Lot 0,30 s, postęp `u^1.5`
   (przyspiesza). Głowa = `stream_head` (20 kl./s, bez obracania). Ogon = 40 próbek toru co 4 ms wstecz: kwadraty 21 px
   (próbki 1–11, `#b01d1d`), 15 px (12–25, `#8c181b`), 9 px (26–40, `#5e1418`), pod nimi te same kwadraty o 6 px większe
   w `#1b1a1d` (obrys); pozycje do siatki 3 px. Przy dolocie `stream_splash` w celu.
4. **Kometa linia → tabliczka**, **monety**, **krople**, `frame_glow`, `rays_loop` – jak w v1; zmiany liczb: kometa +0,25 → +0,50
   (było +0,35 → +0,70), doliczanie 0,30 s (było 0,45), cel monet y 560..1000 (było 480..1000, żeby nie leżały pod tabliczką),
   druga powtórka snopów w finale wypada (finał trwa 0,7 s).
5. **Kwota** – Label jak w v1, środek (700, 453).

## „Ogranicz ruch”

Bez zalążka, klatek uderzeniowych, wbicia, wstrząsu i błysku. Od razu: `logo_*_static` w `G`, `rays_logo_static` alfa 0,55,
`plate` + kwota wpisana bez doliczania, podpis kl. 1 + cyfra; maszyna jak w v1 (`frame_glow` 0,5, klatka 0 `rays_loop`).
Przekazanie: napis gaśnie alfą w 0,3 s, bez strug – czaszka od razu w wariancie statycznym przemiany.

## Czego nie udało się zrobić dobrze / do decyzji

- Wyglądu „Anime Card Clash” nie dało się sprawdzić – napis i wejście są zrobione wg wzorca gatunku z wytycznych, nie wg zrzutów.
- Zestaw napis + podpis + tabliczka zajmuje górne ~530 px pola gry (v1: ~250 px) i zasłania górne plakietki maszyn na czas pokazu.
- Klatka uderzeniowa 1 po polsku nie mieści całego napisu (skala ×2,6 – „WIELKI S…” ucięte z lewej); to celowy kadr na 1 klatkę.
- Topnienie to przesuwanie kolumn gotowego napisu (bez osobnej symulacji cieczy) – czytelne w ruchu, na stopklatce poszarpane.
- W podglądzie trafione pola są tylko obrysowane (w grze grają tam animacje symboli), a kwota jest rysowana zastępczo.
- Strugi lecą do 2 oczodołów i nosa (czaszka ma 2 oczodoły, a strugi mają być 3).
