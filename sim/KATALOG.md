# Katalog kontroli – nowa pętla piętra

Właściciel: Analityk. Zaczęty od nowa 25.12.2026 (poprzedni katalog i boty usunięte 22.12; starego gameplayu nie porównujemy).
Pomiar: `python3 tools/sim/petla.py --out <katalog> --boty budowniczy,hazardzista,zrownowazony --wariant "baza:"` (flaga `phase.enabled` włącza się sama). Jeden bieg z dziennikiem: `tools/sim/bots_runner.gd` – argumenty jak `scripts/sim/headless_runner.gd`, `--bot=<profil>`.

## Boty (`scripts/sim/bots/bot_floor.gd` + profil `sim/boty/<profil>.json`)

| Profil | Styl | Maszyny | Udział zegara: budowa / wajcha | Krew | Automat bitewny | Zejście |
| --- | --- | --- | --- | --- | --- | --- |
| `budowniczy` | Maszyny i ulepszenia | do 8 | 45% / 5% | Kwarc, Granat, Szał przed hordą | tylko gdy żyje boss i zostaje 100 Krwi | koniec piętra |
| `hazardzista` | wszystko w automat | 2 | 10% / 50% | nic w Sklepie | całą hordę, do zera | pierwsza okazja |
| `zrownowazony` | stały podział | do 5 | 25% / 25% | Kwarc, gdy zostaje 150 Krwi | całą hordę, zostawia 20 Krwi | pierwsza okazja |
| `zrownowazony-zostaje` | drugi próg zejścia | jak wyżej | jak wyżej | jak wyżej | jak wyżej | koniec piętra |

Wspólne pola: `attention_s` (ile sekund gry zajmuje czynność: ręce 3, wajcha 4, kręcenie w walce 2 – założenie, nie pomiar gracza), `reserve_per_wave_s` i `wave_margin` (czas zostawiany na każdą falę: większe z 45 s i najdłuższej fali × 1,3), `wait_breaks` (czeka do końca przerwy), `order` (kolejność czynności), `perks`, `survivor`, `buy`, `build`, `lever_reserve` (monety, których bot nie wydaje na wajchę; od 27.12 kręci za monety, a w walce za Dusze w każdej fali, nie tylko w hordzie).
Kontrole przez `BT_BOT_PARAMS` albo `--param`: `{"pull_when":"never"}` = bez automatu bitewnego; dodatkowo `"clock_share":{"build":0.45,"lever":0}` = bez obu automatów.

## Kontrole

Progi są robocze. „699ebe4” = pomiar 25.12.2026, 20 seedów na bota (1000–1019); kontrola `bez_obu` 11 seedów, warianty hp 8 seedów. Maszyny dawały jeszcze Krew – po zmianie na zapłatę za falę pomiar od nowa.

| Element | Co sprawdzać | Metryka (`petla.py`) | Alarm, gdy | Status |
| --- | --- | --- | --- | --- |
| Automat jako rdzeń | bot bez obu automatów nie kończy biegu | `won` w wariancie `bez_obu` | > 10% wygranych | **alarm** (699ebe4: 30/33 wygranych; przy `phase.boss.main_hp` 36 albo 48 – 0/24) |
| Opór bossa głównego | walka zajmuje sensowną część zegara | `bosses_log[main].killed_s` / `limit_s` | < 30% zegara | **alarm** (699ebe4: mediana 13–14 s ze 125–150 s; przy hp 48 – 42–49 s, przy wolniejszym kręceniu 64–81 s) |
| Opór mini-bossa | jak wyżej, na zegarze piętra | `bosses_log[mini].killed_s` | < 15 s | **alarm** (699ebe4: 10–17 s; przy `phase.boss.mini_hp` 15 – 19–24 s) |
| Style | żaden nie wygrywa wyraźnie | `won`, `time_s`, `hordes` per bot | różnica wygranych > 25 pp | bez wyniku, dopóki wszyscy wygrywają |
| Zaklęcia w próżnię | rzut bez skutku (`applied` false albo 0 cykli w czasie działania) | `void` / `spells` | > 10% jednego zaklęcia | **alarm**: Piętno, Wybuch |
| Czas z automatu | małe ilości | `sand_in` (`reels`, `spell:overtime`) vs `sand_out.reels_spin` | dolewka > 10% zegara piętra | aktywne, w normie |
| Zapas zegara piętra | zegar ma naciskać | `floors[].left_s` | > 25% zegara przy zejściu | **alarm** (bot bez dużej gry na wajsze) |
| Przerwa 15 s | ile czynności się mieści | `breaks[].used`, `options` | < 2 czynności | aktywne |
| Podział Krwi | kręcenie vs Sklep, co zostaje | `blood_out`, `blood_left` | zostaje > 30% zarobku | nieaktualne po decyzji „Maszyny nic nie produkują” – zmierzyć od nowa |
| Trzy stawki kręcenia, życie Maszyn, zapłata za falę | – | – | – | czeka na Mechanika; boty trzeba rozszerzyć |

## Losowe trasy i oferty obcych firm (26.12.2026)

Pomiar: `python3 tools/sim/trasy.py --plan sim/scenariusze/trasy_oferty.json --gra <kopia gry> --out <katalog> --etap A,B,C,D,E,F`, tabele: `python3 tools/sim/trasy_raport.py <katalog>`, sam generator: `tools/sim/trasy_gen.gd`. Bot: `tools/sim/trasy_bot.gd` (`deals`: never | nimbus | sulphur | all, naprawia pułapki, wybiera najłagodniejsze rozporządzenie); profil `nowicjusz` = `zrownowazony` z dwa razy wolniejszymi rękami, bez napraw. Punkt odniesienia: 30 seedów 1000–1029, kopia drzewa roboczego z 26.12 (HEAD 4c179f1 + zmiany niezacommitowane).

| Element | Co sprawdzać | Alarm, gdy | Status |
| --- | --- | --- | --- |
| Martwy druk `extra_desk` (+1 Gniazdo przy `floor.slots_block` false) | czy efekt cokolwiek robi | brak skutku | **alarm** (z kodu) |
| Nimbus jako całość | wygrane „zawsze NIMB” vs „nigdy” | gorzej niż bez ofert | **alarm** (27/30 i 28/30 vs 30/30) |
| Druk oczywisty | zysk druku vs najlepszy pozostały | > 10% dochodu Krwi za darmo | **alarm**: `advance` (+300 Krwi = 17%) |
| Podejrzenie | dodatkowe wizyty kontrolera na życie | < 0,3 | **alarm** (+0,1–0,2) |
| Losowa trasa | rozrzut stworów p5–p95, wygrane per seed | > ±15% | w normie (±5%) |
| Czas piętra (losowy) | przegrane z zegara wolnego gracza | > 0 | **alarm** (nowicjusz 2/30, oba przy 605–649 s) |
