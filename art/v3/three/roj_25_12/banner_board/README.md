# banner_board – tablica grafiku zmian z klapkami (25.12.2026)

three.js = aparat poza grą. `scene.js` buduje tablicę z parametrów stanu (szerokość, wysokość, kąt płyt i klapek),
`pack.py` sprowadza render do piksela sztuki 2×2 px i ramp z tokenów. Znaki fal to mapy 24×24 w `pack.py` (bez 3D).

    THREE_DIR=<pakiet three> node render.mjs <surowe> && python3 pack.py <surowe> <podgląd>

Wynik: `assets/sprites/v3/roj/banner_board_*.png`. Współrzędne w px ekranu od lewego górnego rogu pliku (x, y, szer., wys.).

## big 900×360
- nazwa piętra: 112, 74, 676×216; oś klapki (ciemna szczelina) y = 178–181
- numer piętra: 402, 14, 96×56
- łańcuchy: wycinki 176, 0, 28×20 i 696, 0, 28×20 powtarzają się w górę co 20 px

## small 760×96 (góra pliku = góra ekranu)
- numer piętra: 16, 22, 52×52
- klapka i (0–5): x = 86 + 100·i, y = 14, 88×72; oś (ciemna szczelina) y = 46–49
- znak 48×48 na klapce: x = 106 + 100·i, y = 26

## morph 7200×360 – 8 klatek 900×360, kotwica góra-środek
Klatka 0 = big, klatka 7 = small wklejony w (70, 0). Ok. 12 kl./s. Nazwę schować przed klatką 1 (dolna płyta już się
składa), numer i znaki pokazać po klatce 7. Przesunięcie ze środka ekranu do góry robi kod; pole gry ma środek x = 702.
Środek okienka numeru w klatkach 0–7: patrz `num` w `scene.js`.

## flip 528×72 – 6 klatek 88×72
Kąt opadającego listka: 0, 28, 62, 104, 146, 180°. Klatka 0 = klatka 5 = klapka z `small`. Znak składany z połówek:
| klatka | listek niesie | skala Y listka | pod spodem |
| --- | --- | --- | --- |
| 1, 2 | górną połowę starego znaku (nad osią) | 0,88 · 0,47 | u góry nowy, u dołu stary |
| 3, 4 | dolną połowę nowego znaku (pod osią) | 0,24 · 0,83 | u góry nowy, u dołu stary |

Wzór składania: `flip_marked()` w `pack.py`. „Ogranicz ruch”: od razu `small` i klatka 5.

## wave_<normal|miniboss|boss>_<done|now|next> 48×48
normal = romb, miniboss = rogata czaszka, boss = czaszka z koroną i kłami; done = ciemny, przekreślony,
now = jasny z żarową obwódką, next = przygaszony.
