# fx_coin_line – efekty automatu w skórce monet (25.12.2026)

Taśmy poziome, komórka 2 px gry, Nearest, alfa 0/255, tylko `void`, `gold-dark`, `gold`, `bone-shade`, `bone`.
Moneta (bryła, shader, znak) ta sama co w `../anim_coin/`. Kotwica = środek klatki. Pliki: `assets/sprites/v3/roj/`.

| Plik | Klatka | Klatki | Tempo | hit | „Ogranicz ruch” |
| --- | --- | --- | --- | --- | --- |
| `fx_coin_line_slash.png` | 600×84 | 8, bez pętli | 20/s | 2 | klatka 4, zanik |
| `fx_coin_line_flood.png` | 420×328 | 10, bez pętli | 15/s | 9 (okno pełne) | klatka 9, zanik |
| `fx_coin_line_burst.png` | 200×200 | 8, bez pętli | 20/s | 1 | klatka 3, zanik |
| `fx_coin_line_rain.png` | 240×320 | 8, pętla | 12/s | – | klatka 0 |

## Co zastępują
Żaden dzisiejszy efekt krwi nie jest taśmą o tych rozmiarach, więc nie ma podmiany samego pliku 1:1:

| Nowa taśma | Dzisiejszy efekt | Podpięcie |
| --- | --- | --- |
| slash | nie taśma: shader `reel_winfx_slash` (`ReelWinFxSlash`, prostokąt 130 px wzdłuż linii A→B, barwy alarm/blood/scab) | środek klatki = środek linii. Ostrze ma 400 px (środki pól ~200 px + wystające końce); reszta klatki to pusty zapas. Skos wymaga obrotu węzła – piksele się wtedy przekoszą |
| flood | rysowane kodem w `ReelPowerLegacy.draw_butcher_norm` (dziś wyłączone); pokrewna `reel_morph_kurtyna_we` 173×360 ×3 (kurtyna całego panelu, inna skala – nie zastępuje) | środek okna bębnów, PRZYCIĄĆ do okna (~292×325 px); wysokość 328 zamiast 320, żeby zakryć je całe. Zejście: taśma wstecz |
| burst | `reel_bigshot_cell_burst` 112×112 ×2 = 224 px, 16 klatek (błysk pola; Wielki Strzał wyłączony) | środek pola; 200 px z zadania, 8 klatek |
| rain | brak osobnej taśmy; deszcz krwi jest wrysowany w `reel_drum_prize_jackpot` (220×160 ×6), a `skill_rain_*` to umiejętność | kafelkuje się w pionie bez szwu (co 320 px); w poziomie brzegi są puste |

Taśmy symboli `reel_win_blood*` / `reel_idle_blood` / `reel_drum_prize_big_blood` mają odpowiedniki w `../anim_coin/`.

## Render
`THREE_DIR=<pakiet three> sh run.sh <katalog roboczy> [slash,flood,burst,rain]` – render, taśmy, usunięcie surowych, podgląd.
