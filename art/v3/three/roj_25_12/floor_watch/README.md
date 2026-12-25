# floor_watch – zegarek piętra (główny czas)

`THREE_DIR=<…/three> sh run.sh <katalog roboczy> <zrzut walki 1920x1080>` → render, PNG, `podglad.png` (surowe kasuje).
`scene.js` bryły, `pack.py` komórki 110x130 → x2 (Nearest), `podglad.py` złożenie stanów (wzór dla sceny w grze).

Kolejność warstw: `frame` (albo `low`) → `ring` → `drain` → `hand` → cyfry. `ring` i `low` leżą w (0,0) obudowy.

| `assets/sprites/v3/roj/floor_watch_*.png` | Rozmiar | Uwagi |
| --- | --- | --- |
| `frame` | 220x260 | oś wskazówki **(110, 132)**; pole cyfr x 50–170, y 218–250 (120x32), środek (110, 234); Special Elite 34 |
| `hand` | 24x80 | oś w pliku **(12, 56)**; 0° = XII, zgodnie z zegarem; kąt = (1 − zostało/całość)·360° |
| `ring` | 5280x260, 24 klatki 220x260 | klatka i = min(23, int(24·(1 − zostało/całość))): zostało 24−i pól; czas 0 = warstwa ukryta |
| `drain` | 1152x192, 6 klatek 192x192 | środek klatki (96, 96) na osi (110, 132); narysowany przy XII, obracaj o i·15°; 8 kl./s; „ogranicz ruch" = klatka 2 |
| `drain_24` | 1152x4608, 6 x 24 wiersze | to samo bez obracania: wiersz = klatka `ring` (piksele zostają w siatce, wycinek nie wychodzi za XII) |
| `low` | 1320x260, 6 klatek 220x260 | zastępuje `frame`; `ring` z `modulate = Pal.ALARM`; 6 kl./s = 1 uderzenie/s, najwyżej 18 kl./s (3 błyski/s); „ogranicz ruch" = klatka 2 |

Łańcuch wchodzi w górną krawędź; dalszy ciąg w górę = powtórzony wycinek `frame` x 98–122, y 0–24 (okres 24 px).
Czerwony łuk na tarczy = ostatnie 2 z 24 pól. Bez złota (`gold` to tylko monety).
