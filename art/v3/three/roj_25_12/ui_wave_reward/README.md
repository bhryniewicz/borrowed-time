# ui_wave_reward – karteczka zapłaty za falę

`THREE_DIR=<…>/node_modules/three sh run.sh <katalog roboczy> <kadr gry 1920x1080.png>` – render, pakowanie, podgląd; surowe rendery kasuje.
`scene.js` = bryły i światło, `pack.py` = tony z tokenów, druk, odcisk i skład klatek. Piksel 2 px, filtr Nearest, skala 1.
Taśmy poziome w `assets/sprites/v3/roj/`; napisy i liczby wpisuje gra.

| Plik | Klatka | Klatek | fps | Pętla | `hit_frame` | „Ogranicz ruch” |
| --- | --- | --- | --- | --- | --- | --- |
| `ui_wave_reward_slip.png` | 360×200 | 1 | – | – | – | – |
| `ui_wave_reward_in.png` | 408×306 | 6 | 12 | nie | 4 (odcięcie kwitu) | od razu klatka 5 |
| `ui_wave_reward_coin.png` | 160×160 | 8 | 12 | tak | 3 i 7 (moneta wpada) | klatka 0 |
| `ui_wave_reward_stamp.png` | 192×200 | 5 | 12 | nie | 1 (uderzenie) | od razu klatka 4 |

## Pola kwitu (px, względem lewego górnego rogu `slip`)
| Pole | `Rect2` | Tekst |
| --- | --- | --- |
| nagłówek | (64, 14, 276, 26) | do lewej, `scab-deep`, Silkscreen 16 |
| opis kwoty (ikona monety z lewej) | (48, 54, 178, 28) | do lewej, Pixelify Sans 20 |
| kwota | (236, 54, 104, 28) | do prawej, margines 6, Silkscreen 16 |
| opis premii za zapas czasu (ikona klepsydry) | (48, 88, 178, 28) | jak wyżej |
| premia | (236, 88, 104, 28) | jak wyżej |
| suma | (22, 132, 156, 46) | środek, `scab`, Silkscreen 32 |
| miejsce na stempel | (192, 122, 148, 64) | taśma `stamp` |

## Składanie
- **in:** w klatce 5 kwit jest piksel w piksel jak `slip`, lewy górny róg w (24, 100). Szczelina zostaje na miejscu
  (skrzynka 408×96 u góry); kwit wychodzi z wylotu na wysokości 68 px. Lampka gaśnie w klatce 5.
- **stamp:** odcisk leży w klatce w (22, 124, 148, 64), więc taśmę połóż w (170, -2) względem kwitu
  (w kadrze `in`: (194, 98)). Pole na „WYPŁACONO” względem klatki: (34, 156, 124, 24), Silkscreen 16, kolor `blood`;
  napis pokaż od klatki 4. Klatki 0, 2 i 3 mają półprzezroczysty cień pod stemplem.
- **coin:** kotwica = środek dołu (80, 154), dno sakiewki.
