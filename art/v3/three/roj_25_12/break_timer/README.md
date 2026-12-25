# break_timer – stoper przerwy między falami

`THREE_DIR=<…/three> sh run.sh <katalog roboczy> <zrzut walki> <zrzut przerwy>` → render, PNG, `podglad.png` (surowe kasuje).
`scene.js` bryły, `pack.py` komórki 100x100 → x2, `podglad.py` złożenie stanów (wzór dla sceny w grze).

Warstwy 200x200 leżą w tym samym (0,0), Nearest; kolejność: obudowa → `fill` → `hand` → liczba.

| Plik `assets/sprites/v3/roj/break_timer_*.png` | Rozmiar | Uwagi |
| --- | --- | --- |
| `frame` | 200x200 | pole liczby: x 64–136, y 154–188 (72x34), środek (100, 171); cyfry Silkscreen 32 |
| `hand` | 24x72 | oś obrotu w pliku **(12, 48)**; na obudowie **(100, 88)**; 0° = godzina 12, obrót zgodnie z zegarem |
| `fill` | 3200x200, 16 klatek | klatka i: zostało (15-i)/15, kąt wskazówki = i*24°; 15 s = 1 klatka/s, 30 s = 1 klatka/2 s |
| `unlimited` | 200x200 | wskazówka i ∞ wtopione (bez `fill` i `hand`); pole napisu 128x34, środek (100, 172), 2 wiersze Silkscreen 16 |
| `alarm` | 1200x200, 6 klatek | zastępuje `frame` w ostatnich 3 s, 8 kl./s; „ogranicz ruch" = klatka 0; szybciej = ponad 3 błyski na sekundę |

Drżenie jest wtopione w `alarm`: `fill`, `hand` i liczbę przesuwaj o (px) `(0,0) (-4,0) (2,-2) (4,2) (-2,2) (2,0)`.
