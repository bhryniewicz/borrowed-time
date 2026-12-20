# Animacje wygranej „na jedno pole”: `scar` (Blizna) i `jackpot` (Złota Czaszka) – szkic do oceny

Wszystko rysowane i animowane kodem (klatka po klatce), na siatce piksela panelu (1 piksel grafiki = 3 px źródła
`panel_B.png` = 1,79 px gry). Nic nie jest w repo; `gen.py` odtwarza całość od zera (ok. 1–2 min, 4 rdzenie).

- `preview.mp4` – 30 fps, 12,8 s, klatka gry 1920×1080 z panelem B: po prawej panel w skali gry, po lewej to samo ×2.
  Cztery ujęcia po kolei, za każdym razem trzy pola środkowego rzędu grają naraz: `win_scar`, `win_scar_big`,
  `win_jackpot`, `win_jackpot_big`. Przed i po każdym ujęciu 0,6 s spoczynku (grają pętle `idle_*`).
- `sheet.png` – arkusz kontaktowy: 4 wiersze × 9 klatek kluczowych (numery klatek w nagłówku wiersza).
- `sym_scar.png`, `sym_jackpot.png` – nowe symbole statyczne w px źródła (jak `bonus_art/sym_*.png`; w grze ×519/869).
- `strips/` – taśmy + `strips/meta.json` (dla każdej taśmy: `regions` = [region w atlasie, margin] na klatkę, `durations`,
  `fps`, `anchor`, `size`, `scale`, `filter`, `hit_frame`).

## Format taśm

Jak istniejące taśmy symboli (`art/anim_v3/reels_win.py`): płótno **420×480 px gry**, środek okna pola w **(210, 210)**,
**30 fps, 60 tików = 2,0 s**, bez pętli; klatki przycięte i spakowane w atlas półkowy (≤ 2048 px szer.), powtórzone
klatki scalone (`durations`), `AtlasTexture.region` + `margin` odtwarza pełne płótno. Układ `meta.json` jest taki sam
jak `reels_meta.json` generatora w repo, więc `write_tres()` / `write_assets()` z `reels_win.py` przyjmą go po dodaniu
nazw warstw.

**Jedno odstępstwo, żeby zmieścić się w pamięci:** duże, rzadkie efekty (promienie, cząstki, mgła) są zapisane
w **połowie rozdzielczości – płótno 210×240, środek pola (105, 105), w grze skala ×2 z filtrem NEAREST**. Piksel takiej
warstwy ma 2 px gry (reszta grafiki 1,79 px), więc wygląda jak ta sama siatka, a tekstura jest 4× lżejsza. Bez tego
`win_jackpot_big_over` miał 44 MB i 5416 px wysokości; teraz największy atlas to 9,2 MB.

| Plik | Warstwa | Płótno | Klatek | fps | Pętla | Atlas · pamięć | hit (indeks klatki w taśmie) | Zaczep (środek pola) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `strips/reel_win_scar.png` | body | 420×480 | 58 (60 tików) | 30 | nie | 2028×338 · 2.7 MB | 27 | (210, 210) |
| `strips/reel_win_scar_over.png` | over | 210×240 ×2 NEAREST | 52 (60 tików) | 30 | nie | 2026×467 · 3.8 MB | 20 | (105, 105) |
| `strips/reel_win_scar_big.png` | body | 420×480 | 58 (60 tików) | 30 | nie | 2028×336 · 2.7 MB | 27 | (210, 210) |
| `strips/reel_win_scar_big_over.png` | over | 210×240 ×2 NEAREST | 52 (60 tików) | 30 | nie | 2048×592 · 4.8 MB | 20 | (105, 105) |
| `strips/reel_win_jackpot.png` | body | 420×480 | 58 (60 tików) | 30 | nie | 2002×278 · 2.2 MB | 9 | (210, 210) |
| `strips/reel_win_jackpot_rays.png` | rays | 210×240 ×2 NEAREST | 47 (60 tików) | 30 | nie | 2044×434 · 3.5 MB | 1 | (105, 105) |
| `strips/reel_win_jackpot_over.png` | over | 420×480 | 53 (60 tików) | 30 | nie | 1998×327 · 2.6 MB | 4 | (210, 210) |
| `strips/reel_win_jackpot_coins.png` | coins | 210×240 ×2 NEAREST | 57 (60 tików) | 30 | nie | 2014×687 · 5.5 MB | 8 | (105, 105) |
| `strips/reel_win_jackpot_big.png` | body | 420×480 | 58 (60 tików) | 30 | nie | 2002×278 · 2.2 MB | 9 | (210, 210) |
| `strips/reel_win_jackpot_big_rays.png` | rays | 210×240 ×2 NEAREST | 47 (60 tików) | 30 | nie | 2030×970 · 7.9 MB | 1 | (105, 105) |
| `strips/reel_win_jackpot_big_over.png` | over | 420×480 | 53 (60 tików) | 30 | nie | 2010×403 · 3.2 MB | 4 | (210, 210) |
| `strips/reel_win_jackpot_big_coins.png` | coins | 210×240 ×2 NEAREST | 57 (60 tików) | 30 | nie | 2004×1141 · 9.2 MB | 8 | (105, 105) |
| `strips/reel_idle_scar.png` | idle | 420×480 | 21 (30 tików) | 10 | tak | 1298×93 · 0.5 MB | — | (210, 210) |
| `strips/reel_idle_jackpot.png` | idle | 420×480 | 15 (30 tików) | 10 | tak | 680×88 · 0.2 MB | — | (210, 210) |

Łącznie 51 MB nieskompresowanej tekstury (scar 7 MB, scar_big 8 MB, jackpot 14 MB, jackpot_big 22 MB); pliki PNG razem ok. 1,5 MB.
`reel_win_jackpot.png` i `reel_win_jackpot_big.png` (płytka) są identyczne – można trzymać jedną teksturę.

### Kolejność warstw (od dołu)

| Symbol | Na poziomie pola (statyczny symbol schowany) | Nad wszystkimi polami, po kolei |
| --- | --- | --- |
| `scar` | `win_scar[_big]` – płytka, znak-drzewo, żar na ramce okna, zacieki, symbol | `win_scar[_big]_over` (×2 NEAREST) |
| `jackpot` | `win_jackpot[_big]` – płytka z promieniami, symbol w spoczynku (tiki 0–8 i 56–59) | `…_rays` (×2 NEAREST) → `…_over` (czaszka, płomienie w oczach, błyski korony) → `…_coins` (×2 NEAREST) |

Wszystkie warstwy jednego pola startują w tym samym tiku. Przy trzech polach w linii: najpierw wszystkie `_rays`,
potem wszystkie `_over`, na końcu wszystkie `_coins` (tak jest w podglądzie).
Efekty `over` wychodzą poza panel o ok. 50 px w lewo (pole lewej kolumny) – nie przycinać do panelu.

## Oś czasu (tiki 30 fps) – pod dźwięk

**scar** – `hit_frame` = tik **27** (0,90 s): rozerwanie rany.
- 0–7 zapowiedź: płytka ciemnieje, rana pulsuje, szwy drżą;
- 8, 12, 16, 19, 22 – pęka kolejny szew (trzask + rozprysk krwi, połówki szwu odlatują);
- 24–26 wdech: rana puchnie, żar pod skórą;
- **27** rozerwanie: biały błysk, cięcie światła wzdłuż rany daleko poza pole, 2 fale uderzeniowe (big: 3);
- 27–47 żar: w płytce wypala się znak-drzewo (pęknięcia rosną od dziurek po szwach), iskry lecą w górę, krwawa mgła
  wokół pola, zacieki ściekają na ramę;
- 48–55 rana stygnie i zamyka się; 50–54 szwy wracają po jednym (błysk igły); 56–59 symbol w spoczynku.

**jackpot** – `hit_frame` = tik **9** (0,30 s): błysk i skok czaszki.
- 0–8 zapowiedź: złoty pył zbiega się do pola, czaszka drży i przysiada, oczy migoczą, korona podskakuje;
- **9** uderzenie: biały błysk, 2 pierścienie (big: 3), odpryski złota; 9–14 czaszka rośnie ×1,45 (big ×1,8),
  oczy zapalają się, korona wzlatuje i zaczyna wirować (6 obrotów o 72°, big 10), promienie rozwijają się;
- 9–19 ryk: szczęka otwarta, pierwsza fala monet i klejnotów;
- kłapnięcia – szczęka zamyka się w tikach **20, 26, 31, 36, 41, 43, 45** (klik), otwiera w 22, 27, 32, 37
  (kolejna porcja monet + pierścień);
- 46–55 osiadanie: czaszka maleje, promienie gasną, korona spada (iskra w tiku 55); 56–59 spoczynek.
- tylko big: słup światła z góry, drugi wieniec cienkich promieni w przeciwną stronę, deszcz monet z góry
  (tiki 13–55), orbita 8 klejnotów wokół czaszki, promienie do krawędzi płótna.

Przy kilku liniach (pokaz 1,5 s) – `speed_scale` 1,333, jak w istniejących taśmach.

## Pętle spoczynku

`idle_scar` (3,0 s, 10 fps): rana dwa razy pulsuje, kropla krwi rośnie, odrywa się i spada.
`idle_jackpot` (3,0 s, 10 fps): cztery iskierki wokół czaszki błyskają po kolei, na końcu oczy rozżarzają się na 0,3 s.
Klatka 0 = symbol bazowy. Start w losowym miejscu pętli, żeby pola nie mrugały razem.

## „Ogranicz ruch”

Klatka 0 `idle_<id>` (= symbol statyczny), bez taśm wygranej – od razu wynik. Jeśli ma zostać akcent: sam tik
`hit_frame` warstwy pola przez 0,2 s (scar: tik 30 – otwarta rana z żarem; jackpot: tik 12 – złota płytka).

## Do zrobienia w silniku (nie ma w taśmach)

- Efekty łączące linię / całą planszę (jak przy 7 gotowych symbolach – gra rysuje je natywnie).
- Przy 3× jackpot w linii warto opóźnić start pól o 2 tiki (lewe → prawe), żeby fontanny nie biły idealnie razem;
  w podglądzie startują równo.
- Wstrząs panelu: scar tik 27 (4 px, 0,15 s), jackpot tik 9 (6 px, 0,2 s) i po 2 px przy każdym kłapnięciu.
- Dźwięk: tiki wyżej.

## Co zmienione w symbolach

- **Blizna**: zamiast różowej „poduszki” – ukośna rana z pięcioma szwami w kolorze kości, obrzęk skóry tylko wąskim
  pasem wokół rany, kropla krwi na dolnym końcu. Ten sam motyw co `icon_scar` w grze.
- **Złota Czaszka**: czaszka ma osobną żuchwę z zębami (kłapie), korona to bryła 3D z zestawu `crown`
  (`art/anim_v3/reels_src/symbols/kits/crown/sym.py`, tylko raster; rubiny zamiast białych klejnotów), więc naprawdę się
  obraca. Złoto jaśniejsze niż rama panelu, żeby symbol się od niej odcinał.

## Pliki źródłowe

`gen.py` (budowa taśm, podglądu, arkusza), `px.py` (warstwy, siatki, atlas), `scar.py`, `jackpot.py` (rysunek + animacja),
`kit.py` (kopia `reels_src/symbols/kit.py`), `dbg.py` (podgląd pojedynczych klatek). Zależności spoza katalogu:
`bonus_art/` (panel B, symbole pozostałych pól – tylko podgląd), klatka z `gra_v3/probny_spin_z_wygrana.mp4`,
zestaw `crown` i font z repo.
