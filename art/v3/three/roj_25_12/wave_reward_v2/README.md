# wave_reward_v2 – kwit wypłaty za falę na dzisiejszym papierze gry

`THREE_DIR=<…>/node_modules/three sh run.sh <katalog roboczy> <kadr gry 1920x1080.png>` – render, pakowanie, podgląd; surowe rendery kasuje.
Papier, pasek, kreski i przerywane pole liczy ten sam kod co druki `form_*` (`art/v3/firm_sheet.py`, tylko import). Listwa i pieczątka: three.js.
Taśmy poziome w `assets/sprites/v3/roj/`, skala 1, filtr liniowy, pozycje całkowite. Napisy i liczby wpisuje gra.

| Plik | Klatka | Klatek | fps | Pętla | `hit_frame` | „Ogranicz ruch” |
| --- | --- | --- | --- | --- | --- | --- |
| `wave_reward_v2_slip.png` | 188×56 | 1 | – | – | – | – |
| `wave_reward_v2_in.png` | 212×73 | 6 | 12 | nie | 4 (oderwanie kwitu) | od razu klatka 5 |
| `wave_reward_v2_stamp.png` | 84×100 | 5 | 12 | nie | 1 (uderzenie) | od razu klatka 4 |

188×56 = zmierzona karteczka `PhasePaySlip` z „+50 +1”. Miejsce to samo: lewy górny róg kwitu tam, gdzie dziś
`_slip.position` (środek pola gry, `GAP` 14 px pod paskiem fal). Listwa mieści się dokładnie w tej przerwie.

## Pola (px, względem lewego górnego rogu `slip`)
| Pole | `Rect2` | Tekst |
| --- | --- | --- |
| kwota | (10, 10, 108, 12) | od x 12, Silkscreen 16, `void`, ikony walut 12 px |
| premia za zapas czasu | (24, 24, 94, 12) | jw.; stoper jest wydrukowany w (11, 24, 9, 11) |
| suma | (10, 41, 108, 12) | jw. |
| pole stempla | (120, 12, 62, 38) | kreskowana ramka |
| odcisk | (121, 15, 60, 32) | taśma `stamp`; wolny środek (127, 21, 48, 20) na znak |

Najdłuższa kwota („+150” i „+5”) kończy się na x ≈ 110. Cyfry mają 10 px wysokości – górę cyfr ustaw na y pola + 1.

## Składanie
- **in:** taśmę połóż w (-12, -14) względem kwitu. W klatce 5 kwit w (12, 14) jest taki sam jak `slip`; listwa zostaje, lampka gaśnie. Liczby pokaż od klatki 5. Zębatka: ćwierć zęba na klatkę.
- **stamp:** odcisk leży w klatce w (12, 64), więc taśmę połóż w (109, -49) względem kwitu. W klatkach 0–3 pieczątka zachodzi na pasek fal. Znak w odcisku pokaż od klatki 4.
