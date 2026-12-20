# Animacje wygranej na jedno pole – `big_blood` (kielich krwi) i `big_souls` (latarnia dusz)

Szkic do oceny autora. Wszystko rysowane kodem (`gen.py`), na siatce piksela panelu (1 piksel grafiki = 3 px źródła
`panel_B.png`), bez gradientów. Format taśm **identyczny z istniejącymi taśmami symboli** (`art/anim_v3/reels_win.py` –
`gen.py` używa jego `pack`, `_merge_runs`, `write_tres`, `_unpack`).

## Podglądy
| Plik | Co pokazuje |
| --- | --- |
| `preview.mp4` | 1920×1080, 30 fps, 7 s: klatka gry z panelem B; środkowy rząd (3 pola) gra naraz – najpierw krew, potem dusze; przed i po każdej wygranej pętla spoczynku |
| `preview_zblizenie.mp4` | to samo, kadr automatu ×2 (NEAREST) |
| `preview_zblizenie_3x_wolniej.mp4` | zbliżenie 3× wolniej (do oceny faz) |
| `sheet.png` | arkusz 16 kluczowych klatek na symbol (klatki 0, 4, 7, 9, 10, 12, 15, 19, 24, 30, 36, 42, 47, 51, 55, 59) |
| `sheet_big_blood_duze.png`, `sheet_big_souls_duze.png` | 4 klatki w pełnej rozdzielczości (9, 14, 22, 34) |

## Taśmy (`tapes/`)
Wspólne dla wszystkich: płótno **420×480 px gry**, środek okna pola w **(210, 210)**, rozdzielczość gry (skala 519/869 już
w pliku, `display_scale` 1, filtr liniowy jak pozostałe `reel_*`). Klatki przycięte i spakowane w atlas półkowy
(szer. ≤ 2048) – pełne płótno odtwarza `AtlasTexture.margin`; regiony, marginesy i czasy klatek są w
`tapes/reels_bonus_meta.json` (ta sama struktura co `reels_meta.json` z `reels_win.py`) oraz gotowe w
`tapes/reels_bonus.tres` (SpriteFrames, ścieżki `res://assets/anim/reels/…`). Powtórzone klatki scalone – czas klatki
w `durations` (w tikach = 1/fps).

| Animacja | Plik | Atlas | Klatek (tików) | fps | Czas | Pętla | `hit_frame` (indeks klatki / tik) | Tekstura |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `win_big_blood` | `reel_win_big_blood.png` | 1970×281 | 60 (60) | 30 | 2,0 s | nie | 9 / 9 | 2,2 MB |
| `win_big_blood_over` | `reel_win_big_blood_over.png` | 2037×1615 | 51 (60) | 30 | 2,0 s | nie | 2 / 9 | 13,2 MB |
| `idle_big_blood` | `reel_idle_big_blood.png` | 828×90 | 19 (24) | 10 | 2,4 s | tak | – | 0,3 MB |
| `win_big_souls` | `reel_win_big_souls.png` | 1970×279 | 59 (60) | 30 | 2,0 s | nie | 9 / 9 | 2,2 MB |
| `win_big_souls_over` | `reel_win_big_souls_over.png` | 2036×1539 | 57 (60) | 30 | 2,0 s | nie | 7 / 9 | 12,5 MB |
| `idle_big_souls` | `reel_idle_big_souls.png` | 846×86 | 14 (20) | 10 | 2,0 s | tak | – | 0,3 MB |

Warstwy (jak w zwykłych symbolach):
- `win_<id>` = płytka pola (przyciemnienie, zalanie / wir – przycięte do ośmiokąta wnętrza płytki panelu B) + symbol.
  Gra chowa statyczny symbol pola na czas pokazu. Klatka 0 i klatka 59 = symbol w spoczynku (= klatka 0 `idle_<id>`).
- `win_<id>_over` = wszystko, co wychodzi poza pole; rysować **nad wszystkimi polami**, start razem z `win_<id>`.
  Pierwsze 8 klatek (krew) / 3 klatki (dusze) i ostatnie 2–3 są puste.
- `idle_<id>` = pętla spoczynku; start w losowym miejscu pętli, żeby pola nie mrugały razem.

Punkt zaczepienia: lewy górny róg płótna = środek pola − (210, 210). Zasięg efektów od środka pola (px gry, zmierzone):
krew ±112 w bok, 205 w górę, 159 w dół; dusze – główna masa ±130 w bok, 196 w górę, 166 w dół, pojedyncze odłamki szkła
dolatują do krawędzi płótna (±210) i tam znikają – przy polu w górnym rzędzie gejzer/chmara wchodzi
na ramę nad bębnami (tak jak snop klucza w zwykłych taśmach).

### Kulminacja pod dźwięk
- `big_blood`: tik 9 (0,30 s) – wybuch gejzeru z czaszy (biała płytka, promienie, korona kropel). Dodatkowe punkty:
  tik 16 (0,53 s) fala uderza w prawą ścianę pola (chlust za ramę), tik 23 (0,77 s) odbita fala w lewą;
  tik 46 (1,53 s) słup opada.
- `big_souls`: tik 9 (0,30 s) – szybka pęka (błysk-gwiazda, odłamki, daszek odstrzelony). Dodatkowe punkty:
  tiki 3 / 5 / 7 – kolejne pęknięcia szkła (ciche „tik”); tik 42 (1,40 s) – daszek spada z brzękiem na latarnię i dusi
  ogień; tik 53 (1,77 s) – szybka się zrasta (krótki błysk).

### Przebieg
**Kielich krwi (2,0 s)** – inny niż `win_blood` (tam kropla pęka i zalewa płytkę):
0–8 krew wzbiera w czaszy, kielich drży, zacieki rosną, pole czerwienieje → 9 wybuch → 10–37 słup krwi bije ok. 135 px
gry nad pole (dwa boczne strumienie, grzyb u szczytu, wstęgi opadające parasolem, krople lecące wysoko), w polu fala
wpada z lewej, odbija się od ścian, poziom rośnie do połowy płytki, strugi przelewają się przez brzeg czaszy, krew ścieka
spod pola po ramie → 38–56 słup opada, poziom spływa, zacieki zsuwają się → 57–59 kropla nad kielichem wraca.

**Latarnia dusz (2,0 s)** – inna niż `win_soul` (tam jedna dusza i kilka smug):
0–8 płomyk rośnie i krzyczy, szybka pęka w trzech krokach, światło bije przez pęknięcia, iskry wciągane do środka →
9 szybka wybucha, daszek z uchem odstrzelony → 10–41 słup zielonego ognia (ok. 140 px gry), chmara 14 dusz wyrywa się
dwuramienną spiralą-lejem w górę (dusze z tyłu spirali ciemniejsze), 4 wielkie krzyczące dusze wylatują łukami na boki,
w płytce kręci się wir, daszek koziołkuje w górze → 42 daszek spada na latarnię i dusi ogień → 53–56 szybka się zrasta.

## Do zrobienia w silniku (nie ma w taśmach)
- Efekty łączące trzy pola / linię (np. wspólna fala krwi przez rząd, wspólny wir) – taśmy są na jedno pole.
- Kolejność rysowania: `win_<id>` na poziomie pola, `win_<id>_over` na wspólnej warstwie nad polami (i nad ramą bębnów).
- Opcjonalnie rozsunięcie startu pól o 2–3 tiki (lewe → prawe); w podglądzie wszystkie trzy startują razem.
- Wstrząs panelu 2–3 px w tiku 9 (krew) – niezrobiony w taśmie.
- Przy kilku wygranych naraz: `speed_scale` 1,333 (pokaz 1,5 s) jak dla zwykłych symboli.

## „Ogranicz ruch”
Pominąć obie taśmy `win_*`; pole pokazuje klatkę 0 `idle_<id>` (symbol w spoczynku) i od razu wynik. Pętla spoczynku –
stała klatka 0.

## Treści
`win_big_blood*` – gore „full” (krew). `big_souls` – bez gore.

## Odtworzenie
`python3 gen.py` (ok. 2,5 min, 4 rdzenie) – taśmy, meta, `.tres`, podglądy, arkusze. `python3 gen.py tapes` / `preview`
osobno. `python3 dbg.py big_blood 9 14 22` – szybki podgląd roboczy wybranych klatek w rozdzielczości źródła
(`tmp/dbg_<id>.png`). Wejścia: `../../bonus_art/panel_B.png`, `frame_end.png`, `best/*`, `sym_*.png` (tylko podgląd),
`art/anim_v3/reels_win.py` i `reels_src/symbols/kit.py` z repo (tylko odczyt).

## Znane słabości szkicu
- Gra skaluje piksel grafiki ×0,6 (jak wszystkie symbole bębnów), więc najdrobniejsze iskry i odłamki szkła są ledwo
  widoczne w 1080p.
- Krew na czerwonym panelu B ma mniejszy kontrast niż na szarym panelu zwykłej maszyny – słup i wstęgi czytają się
  dobrze na ciemnych polach, słabiej na tle czerwonych chorągwi po bokach.
- Trzy pola grające naraz nakładają się u góry (gejzery / spirale) – wygląda bogato, ale gęsto; rozsunięcie startu
  w silniku by to rozluźniło.
- Obrót daszka latarni jest liczony NEAREST co 22,5° – w zwolnieniu widać schodki.
- Symbol w taśmie to odrysowany na nowo kielich/latarnia (te same funkcje co `bonus_art/symbols.py`); po zmniejszeniu
  może różnić się o pojedyncze piksele od statycznego `sym_*.png` (inna kolejność zmiękczenia) – statyczny symbol
  bębna najlepiej wziąć z klatki 0 `idle_<id>`.
