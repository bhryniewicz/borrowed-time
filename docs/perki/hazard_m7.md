# Hazard M7: schematy Ruletki, Czarna i Lakowa Koperta, Drugie Losowanie

Data: 2026-10-27 · Projektant perków · Q-048 · Źródła: `docs/mechaniki/gamble.md`, `envelopes.md`, `EFEKTY.md` (`AddSandScaled`), D-064…D-072, decyzje autora 2026-10-27 (Bęben startowy, Fiolki i Koło z Kart Schematu, ofiara po Ruletce odchodzi wolna).

**Wszystkie liczby ROBOCZE** (do testu autora #3 i balansu M9).

## Luka
Ruletka, Czarna i Lakowa działały w logice, ale bez danych gracz ich nie widział: brak schematów Ruletki, Czarna bez kart skalowanych, Lakowa bez kart Legendarnych pod gwarancję, `second_draw` „wkrótce”.

## Schematy Ruletki (`data/schematics/`)

| id | pułapka | części | piasek | startowy | skąd |
| --- | --- | --- | --- | --- | --- |
| `drum_1` | Bęben | łańcuch 1, zardzewiała sprężyna 1, kolczasty drut 1 | 30 s | tak | od początku |
| `vials_1` | Trzy Fiolki | łańcuch 1, fiolka 1, kolczasty drut 1 | 35 s | nie | karta `schem_vials_1` (rzadkość 3) |
| `wheel_1` | Koło Demona | łańcuch 2, mechanizm zegarowy 1, kolczasty drut 1 | 40 s | nie | karta `schem_wheel_1` (rzadkość 4) |

- Bęben jest startowy, więc nie może wymagać rzadkiej części (start = 0 `clockwork`/`vial`). Z `start_parts` (łańcuch 4, sprężyna 1, drut 2) da się zbudować Bęben **albo** Wahadło I – oba chcą jedynej sprężyny: pierwszy wybór „pewny łup czy hazard”.
- Fiolki i Koło wymagają rzadkiej części (KONCEPT §7: fiolka → Ruletka, mechanizm → Ruletka), więc przychodzą później: zsyp (waga 0,5), Warsztat albo Koperty.
- Karty Schematu: Fiolki rzadkość 3 (Czerwona ≈ 4,4% na kartę, ≈ 13% na Kopertę; Lakowa), Koło rzadkość 4 (Czerwona ≈ 2,6% na kartę, ≈ 7,6% na Kopertę; Lakowa). Czarna nie ma schematów (patrz niżej).

## Czarna Koperta (`data/envelopes/black.tres`)

`price_ratio 0.5` (90 s przy `start_sand` 180), `gamble = true`, `allowed_types` = CZAS, KLĄTWA, KLUCZ (bez schematów i paktów – czysta gra „czas / klątwa / klucz”), wagi rzadkości 5 / 6 / 7 = 50 / 30 / 20.

| rzadkość | karta | efekt | przy 180 s | szansa |
| --- | --- | --- | --- | --- |
| 5 | `time_sand_from_below` PIASEK Z DNA | `AddSandScaled` +0,5 | +90 s | 16,7% |
| 5 | `curse_demon_debt` DŁUG DEMONA | `AddSandScaled` −0,33 | −59 s | 16,7% |
| 5 | `curse_bleeding_glass` (istniejąca) | `AddSand` −300 | −300 s | 16,7% |
| 6 | `time_second_glass` DRUGA KLEPSYDRA | `AddSandScaled` +1,0 | +180 s | 10% |
| 6 | `time_stolen` (istniejąca) | `AddSand` +600 | +600 s | 10% |
| 6 | `key_archive` (istniejąca) | klucz | – | 10% |
| 7 | `time_demon_hourglass` KLEPSYDRA DEMONA | `AddSandScaled` +2,0 | +360 s | 5% |
| 7 | `time_stilled_sand` ZASTYGŁY PIASEK | `SandSpeedMult` 0 × na 60 s | ≈ +60 s | 5% |
| 7 | `curse_debt_collected` EGZEKUCJA DŁUGU | `AddSandScaled` −1,5 | −270 s | 5% |
| 7 | `key_workshop` (istniejąca) | klucz | – | 5% |

Wynik (sprawdzone w Godocie 2026-10-27 po Q-052, `rarity_chances` / `outcome_chances` / `card_chances`): rzadkość 5/6/7 = 50/30/20%, **DOBRA 61,7% / ZŁA 38,3%** (oba klucze posiadane: 60 / 40). EV piasku przy 180 s ≈ 38 s bez kluczy (+15% szansy na klucz), ≈ 78 s z kluczami – zawsze < cena 90 s (demon ma przewagę). Przy wyższym `start_sand` EV/cena spada (stałe +600/−300 ważą mniej) – do obserwacji w M9.

Wyłączność (Q-051/Q-052, pole `FateCardDef.envelopes`): `time_sand_from_below`, `curse_demon_debt`, `time_second_glass`, `curse_debt_collected` mają `envelopes = [&"black"]` – trafiają tylko do Czarnej. `time_demon_hourglass` i `time_stilled_sand` celowo bez ograniczenia: Czarna i Lakowa (CZAS rz. 7, Czerwona/Szara mają wagę 0). Czerwona i Szara bez zmian względem M4 poza schematami Ruletki: klątwy w Czerwonej 19,3%, w Szarej 24,2% (cel 15–25%).

## Lakowa Koperta (`data/envelopes/wax.tres`)

`guaranteed_rarity 7`, wagi bez zmian (rz. 3–7 = 30/30/20/14/6). Pula rz. 7: `key_workshop`, `time_demon_hourglass`, `time_stilled_sand` – gwarancja nie spada do fallbacku nawet po zdobyciu Klucza do Warsztatu (`guaranteed_chances` = 100% rz. 7). Rz. 6: `key_archive`, `time_stolen` (po 7% na kartę). Rz. 5: tylko `pact_three_verdicts` (20% na kartę – do rozbudowy w Q-039). Schematy Ruletki: `schem_vials_1` 6%, `schem_wheel_1` 7,5% na kartę (5 kart). Bez klątw.

## Perk `second_draw` (GAMBLE III, 45 Blizn)

Zdjęte `coming_soon`; `modifiers = {black_redraws: +2}` (D-082, Q-059, 2026-10-27 – wcześniej +1; opis „2 razy na życie”, reszta bez zmian). Opis (Q-058 + D-065, 2026-10-27): „Raz na życie zapłacisz piaskiem (koszt widać przed decyzją, co najmniej 1,5× ceny Koperty), by odrzucić kartę z Czarnej Koperty bez jej efektu i wylosować nową z tymi samymi szansami – tę musisz przyjąć, nawet klątwę.” Zgodnie z `gamble.md` reg. 16–16a: odrzucona karta trafia do Kroniki bez efektu, nowa z tej samej puli i z tymi samymi szansami, 1 przelosowanie na życie (nie na Kopertę), koszt `redraw_cost()` = ⌈max(`black_redraw_cost_ratio` 1,5 × cena, podłoga uczciwości)⌉, wymaga piasku > koszt. Liczba „1,5×” w opisie jest powiązana z `black_redraw_cost_ratio` – zmiana statu = zmiana tekstu.

### Wartość przelosowania (Q-058 po D-065, ROBOCZE)
Policzone w Pythonie z danych (`black.tres`, karty z tabeli wyżej, `sand_value()`: ZASTYGŁY PIASEK i klucze = 0 s, `start_sand` 180 s, cena 90 s, `black_redraw_edge` 0,05) wzorem z reg. 16a (V_1 = E[max(v, E[v] − c)]); koszt zgadza się z liczbą podaną przez Mechanika (≈ 135 s / ≈ 338 s). EV = średni piasek z karty po odjęciu kosztu przelosowania.

| stan | koszt (podłoga) | jedno losowanie: ZŁA / EV | „przelosuj każdą klątwę”: ZŁA / EV | optymalnie (tylko −300 i −270): ZŁA / EV |
| --- | --- | --- | --- | --- |
| bez kluczy | 135 s (110 s) | 38,3% / ≈ +38 s | 14,7% / ≈ +74 s | 25,0% / ≈ +80 s |
| oba klucze posiadane | 338 s (338 s) | 40,0% / ≈ +78 s | 16,0% / ≈ +52 s | 26,0% / ≈ +85,5 s |

- Optymalna strategia: przelosować tylko KRWAWIĄCE SZKŁO (−300 s) i EGZEKUCJĘ DŁUGU (−270 s); DŁUG DEMONA (−59 s) przyjąć – przelosowanie go traci średnio 38 s (z kluczami 200 s).
- Zysk z perka w jednej Czarnej na życie: bez kluczy ≈ +42 s EV, z kluczami ≈ +7 s. Przelosowanie −300 s daje średnio +203 s (bez kluczy) albo tylko +40 s (z kluczami); −270 s: +173 s / +10 s.
- EV z opcją ≤ 0,95 × ceny (80 / 85,5 s < 90 s) – demon zawsze ma przewagę, perk to ubezpieczenie od katastrofy, nie zarobek. Wymóg piasku > koszt oznacza, że z kluczami (338 s) perk zwykle nie zadziała w alarmie, czyli wtedy, gdy klątwa boli najbardziej.

### Ocena ceny (rekomendacja, decyzja autora)
45 Blizn (tier 3) za ≈ +7–42 s średnio raz na życie i ochronę przed −300 s, która po zdobyciu kluczy prawie znika – perk jest dziś **za drogi**. Rekomendacja: obniżyć `cost_scars` do ok. 20 i przenieść do tieru 2 (HAZARD II) albo zostawić 45 i podnieść `black_redraws` do 2 (wtedy podłoga rośnie sama i EV dalej ≤ 0,95 × ceny). Do czasu decyzji bez zmian w danych.

## Perk „lepsze kursy” – decyzja autora 2026-10-27

Wybrany wariant bez zmiany struktury: `both_scales` (NA OBIE SZALE, HAZARD II, 15 Blizn) dostaje `trial_bet_edge` add −0,02 (marża Zakładu o Próbę 5% → 3%; stat ma minimum 0,01, więc EV < 1 zawsze). Opis: „HELP kosztuje 5 s piasku mniej, HINDER 2 Krwi mniej, a marża demona w Zakładzie o Próbę spada o 2 pkt proc.”

Odłożeni do rozbudowy drzewka po MVP:

| nazwa | efekt | uwagi |
| --- | --- | --- |
| ZNACZONE KOŚCI | `trial_bet_edge` −0,03, `roulette_edge` −0,03 | marża 5% → 2%, nigdy < 1% (stat) |
| PAKT Z KRUPIEREM | `demon_game_edge` −0,05 | Kość Demona: EV 0,90 → 0,95 |
| OSTATNI ODDECH | `last_chance_win_chance` +0,03 | 30% → 33% (max, EV Blizn = 1,0) |

## Odrzucone

| kandydat | powód |
| --- | --- |
| Karta Schematu Koła rzadkości 7 | dostępna tylko w Lakowej (zdarzenie) – w teście #3 prawie nieosiągalna |
| Klątwa „psuje N pułapek” w Czarnej | brak efektu w katalogu; autor: bez BreakTraps |
| Czarna z paktami/schematami | rozmywa „DOBRA/ZŁA” i `expected_sand` (efekty o wartości 0 s) |
| Klątwa −1,0 × w rzadkości 6 Czarnej | ZŁA ≈ 50% – za dużo jak na kartę za połowę piasku startowego |

## Propozycja dla Mechanika (pole `start_parts`, nie zmieniam)
`clockwork`/`vial` = 0 na starcie, a Warsztat wybiera część o najmniejszym zapasie, więc zacznie od rzadkich części (12/10 Krwi). Propozycja: `start_parts` + `vial: 1` (pierwsze Fiolki bez czekania) albo reguła Warsztatu „najmniejszy zapas wśród części potrzebnych znanym schematom”.
