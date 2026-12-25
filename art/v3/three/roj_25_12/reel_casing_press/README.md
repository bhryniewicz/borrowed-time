# reel_casing_press – obudowa automatu „prasa urzędowa" (propozycja, nie w grze)

`THREE_DIR=<pakiet three> sh run.sh <katalog roboczy> <zrzut gry 1920×1080>` → `assets/sprites/v3/roj/reel_casing_press_{calm,battle,start}.png`
i podglądy w katalogu roboczym. `scene.js` – bryła w px panelu 519×1080, `pack.py` – kratka 2 px, tokeny, żar, para, otwory.

- Otwory (px panelu, ścięte rogi): bębny 110–408 × 242–570, zegar 166–354 × 616–668, waluty 112–408 × 700–798, zakładki 130–390 × 830–962.
- `start`: 8 klatek 519×1080 w rzędzie, 10 kl./s, bez pętli; klatka 0 = `calm`, klatka 7 = `battle`.
- Kaptur, wajcha (drążek i gałka) i przycisk menu NIE są w pliku – rysuje je gra w dzisiejszych miejscach; obsada wajchy (oś 463,517) jest.
