# Tabliczka wygranej na maszynie bonusowej (17.12.2026, Animator)

Zastępuje płaską `ReelPlaque` (`scripts/ui/j4/reel_plaque.gd`) na maszynie bonusowej: żelazno-kościana tabliczka
przykuta łańcuchami do spodu nadproża nad bębnami. Tekst (kwota, mnożnik, ikona zasobu) składa kod z arkusza glifów.
Status: `placeholder`. Animacje rysuje `gen.py` (kod, 21 tokenów, alfa 0/255, obrys 1 lp void).

- Generator: `python3 gen.py [--sheet <png>]` → `assets/anim/reels_plaque/*.png` + `out/meta.json`.
- Wniesienie: `python3 art/anim_v3/reels_bonus_wnies.py --only-plaque --assets` (tylko .tres i wpisy `reel_plaque_`).
- Paleta: `python3 art/anim_v3/reels_bonus_paleta.py --check` (grupa jest w NATIVE – bez przetwarzania).

## Skala i miejsce

- 1 lp = 2 px ekranu: `display_scale 2`, NEAREST (ziarno jak rama `assets/ui/side_panel/bonus/side-panel-top.png`).
- Zaczep każdej tabliczki = `(szer_płótna/2, 0)` = **spód nadproża, środek: px panelu (259, 221)** = ekran (1660, 221).
  Górna krawędź płótna leży na spodzie nadproża – to, co jest wyżej, jest ucięte (tabliczka „wychodzi” z nadproża).
- Warstwa: nad bębnami i ramą (`BonusHud`), pod napisami ekranowymi.

## Rodzaje (wymiary w lp płótna; ×2 = px)

| rodzaj | kiedy | płótno | płyta (x, y, w, h) | zaczepy łańcuchów (y=0) | prostokąty tekstu |
| --- | --- | --- | --- | --- | --- |
| `narrow` | pojedynczy bęben: „+360 [kropla]” | 112×80 | 14, 11, 84, 25 | x 31, 80 | line 21, 17, 70, 13 |
| `wide` | schemat (tytuł/nazwa) i suma | 164×96 | 14, 11, 136, 41 | x 41, 122 | title 22, 16, 120, 14 · line 22, 33, 120, 13 |
| `triple` | trójka: korona cierni, czaszki z boków | 182×99 | 19, 12, 144, 43 | x 48, 133 | title 31, 18, 120, 14 · line 31, 35, 120, 13 |
| `jackpot` | jackpot: czaszka-zwieńczenie z oczami, kostna lamówka | 190×104 | 19, 15, 152, 45 | x 49, 140 | title 35, 22, 120, 14 · line 35, 39, 120, 13 |

Pojemność linii: 120 lp ≈ 15 cyfr; `narrow` 70 lp ≈ 8 cyfr + ikona. Dłuższy tekst → rodzaj szerszy.
Tekst schematu (nazwa Maszyny) – Label `BTSilkscreenPL` wewnątrz prostokąta (glifów liter nie ma).

## Taśmy (`reels_plaque.tres`; tytuły w `reels_plaque_{pl,en}.tres`)

| animacja | kl. | fps | pętla | hit | opis |
| --- | --- | --- | --- | --- | --- |
| `plate_<rodzaj>_in` | 18 | 30 | nie | 6 | opada (0–5), kl. 6 brzdęk łańcuchów (iskry, krople, obręcz kością), odbicie 7–11; `next` = loop |
| `plate_<rodzaj>_loop` | 24 | 12 | tak | – | kołysanie ±1 lp, krew kapie z 2 zgrubień, błysk po zaciekach, nity żarzą się; kl. 0 = „ogranicz ruch” |
| `plate_<rodzaj>_out` | 24 | 30 | nie | 0 | kl. 0 łańcuchy pękają (iskry), spada 2–6, pęka 4–6, od kl. 7 rozpad na odłamki → pył |
| `flash_<rodzaj>` | 10 | 30 | nie | 0 | koniec liczenia: obręcz i nity kością (0–1), ukośny połysk (2–9); nakładka NAD tekstem |
| `glyph_pop` | 7 | 30 | nie | 0 | iskry przy zmianie cyfry; płótno 20×20, zaczep (10, 10) = środek rdzenia cyfry |
| `title_triple` / `title_jackpot` | 2 | 2,5 | tak | – | „TRÓJKA!/TRIPLE!”, „JACKPOT!”: kl. 0 zwykły, kl. 1 zapalony; płótno 120×14 = prostokąt title |

**Ruch tekstu:** każda klatka in/loop/out ma w wpisie `plate_offset[i] = [dx, dy]` (lp) – tekst i tytuł rysować
w `text_rects + plate_offset[klatka]`. W `_in` tekst pokazać od `text_from` (= 5), w `_out` schować od `text_hide`
(= 7; tam `plate_offset` = null). Tytuł: wyśrodkowany w prostokącie title (taśma ma już 120 lp; `ink_w` = szer. napisu).

## Glify (`glyphs.png`, wpis `reel_plaque_glyphs`)

- Komórki 16×16 lp; kolumny: `0–9 + × :` oraz ikony `blood souls sand schematic` (mapa w polu `glyphs`: `col`, `advance`).
- Wiersze (`rows`): `bone` (zwykła kwota, kość na ciemnym), `blood` (wybite w krwi – opcjonalnie tytułowe), `hot`
  (zapalony glif: kość + obrys blood).
- Rysowanie: komórkę w `(pen_x − 1, baseline − 12)`, gdzie baseline = dół prostokąta line − 1; `pen_x += advance`
  (cyfry, +, × = 7; `:` = 3; ikony = 12; spacja = 4). Wyśrodkować: szerokość = Σ advance + 1.
- Format kwoty: `+360 [blood]`, trójka `×3 +1080 [souls]`, piasek `+1:30 [sand]`, schemat `[schematic]` + nazwa.

## Zalecana oś czasu (silnik)

1. Uderzenie wyniku bębna → `plate_<rodzaj>_in` (0,60 s), w kl. 6 hit-stop ~0,08 s i wstrząs ≤ 1 px.
2. Od kl. 5 tekst; liczenie kwoty od 0 przez ~0,5 s: każda zmiana cyfry → glif z wiersza `hot` przez 2 tiki @30 +
   `glyph_pop` na tej cyfrze (nie częściej niż co 2 tiki na pozycję).
3. Koniec liczenia → wszystkie glify `hot` 3 tiki + `flash_<rodzaj>` (z `plate_offset` bieżącej klatki pętli).
4. `plate_<rodzaj>_loop` do uderzenia następnej wygranej → `plate_<rodzaj>_out` (0,80 s); nowa tabliczka może
   wejść od kl. 7 wyjścia.

„Ogranicz ruch”: bez in/out/flash/pop – od razu `_loop` klatka 0 z gotową kwotą, `title_*` klatka 0.
