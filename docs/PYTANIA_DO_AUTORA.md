# PYTANIA DO AUTORA – otwarte decyzje

> Stan na 10.11.2026 (zamknięcie wdrożenia v3: dodano Q34–Q37) / 07.11.2026 (po M8: dodano Q31–Q33) / 05.11.2026 (po M7: dodano Q26–Q30) / 03.11.2026 (po M4; dodano Q25) / 02.11.2026 (po M2; test #1 odłożony – D59). Otwarte: Q17 (sprawdza Analityk), Q18, Q21 (analiza Analityka, P-021), Q24. Zamknięte 03.11.2026: Q25 = D83 (decyzja Reżysera za zgodą autora z góry; Kustosz przenosi do DECYZJE): odbicie Onyksu **nie zabija** – próg `curse_floor_s` 0:05 jak przekleństwo (opcja B, wdrożone: `ResolveSystem`, test `test_onyx_backfire_does_not_kill`, `mechaniki/04` §3); reszta Q25 bez zmian (A: Onyks w Próbie = przeżycie, 1 − (1 − p)², cap 95%; Oko połowi także Okup kupiony wcześniej; Granat w Próbie 25% drugiej waluty). Zamknięte 02.11.2026: Q19 = D63 (najbliższe 5), Q20 = D64 (nie podnosi), Q22 = D60 (Próba: jedna waluta, mniejszy mnożnik), Q23 = D65 (oba), Q-050 b = D61 (kierunek). Zamknięte wcześniej: Q15 = D57 A, Q16 = D58 A (02.11.2026). Q13 = D54 (A), Q14 = D55 (A), zamknięte 31.10.2026. Q12 = D12, po MVP; rozjazdy w paczce – `DECYZJE.md` §7 Propozycje. Trzy rundy odpowiedzi są w `DECYZJE.md` §2.16 (D1–D31, D13c, D17c…). Rzeczy odłożone: `POZA_MVP.md`.

## Otwarte pytania

| Nr | Pytanie | Opcje | Dziś robimy | Kiedy |
| --- | --- | --- | --- | --- |
| Q17 | Start życia: **0 Złomu** (D14: tier I bez części; `mechaniki/04`) czy `SCRAP 6` z AC M2 (6 to perk Scrap Stash, M3)? | A) 0 B) 6 na starcie | A – kod: `SCRAP 0` (rek.: A, zgodne z D14) | Analityk sprawdza 0 vs 6 (D62) |
| Q18 | Napis `PULL!` – od razu, gdy Maszyna stoi, a ofiary czekają, czy dopiero po 15 s bezczynności (z pulsem)? | A) od razu (dziś) B) po 15 s (AC10) | A (rek.: B – AC10 mówi „15 s”, mniej szumu; do oceny wrażeniem) | następny test (odłożony, D59) |
| Q21 | **P-021:** rytm fal Zsypu 15 s → 12 s (2 ofiary). Maszyny ~50% bezczynne, łup/min +43–48%, Zsyp pełny 0%. | A) 12 s B) zostaje 15 s C) fala 3 co 15 s | 15 s do testu (rek.: A po teście, jeśli klikanie 12 s jest wygodne) | analiza Analityka (D61) |
| Q24 | Pasek fali przy pełnej posadzce: stoi (dziś, `wave_timer_stops_when_full`), czy odlicza i rynna rośnie (zmienia balans Tłumu M7)? | A) stoi B) odlicza | A (rek.: A do M7) | przed M7 |
| Q26 | Szczególni „Hazardzista” i „Zegarmistrz” (ofiary) mają nazwy jak grywalne postacie (`THE GAMBLER`, `THE CLOCKMAKER`) – zmienić nazwy ofiar? (Q-137 c) | A) bez zmian B) ofiary `CARDSHARP / SZULER` i `WATCHMAKER / ZEGARMISTRZ` | A – bez zmian (rek.: B, żeby nie mylić ofiary z postacią; zmiana tylko `strings.csv` i SLOWNIK) | przed M11 (Postacie) |
| Q27 | Polski dopisek przy uciętym Piecu: `LIMIT` czy `MAX` (EN: `· CAP`, `KILL LIMIT n LEFT`)? | A) `LIMIT` B) `MAX` | A (rek.: A – spójne z „limit zabójstw”) | M12 (lokalizacja) |
| Q28 | Podesty 2 i 4 Gniazd (Seria): więcej detalu na bryle czy Maszyny postawione wyżej? | A) więcej detalu B) Maszyny wyżej | bryły statyczne, placeholdery (Q-132 c) | przy teście zbiorczym |
| Q29 | Placeholdery M7 do akceptacji: ikona Tłumu, Różaniec, 5 specjalnych Trofeów, animacje `furnace_flare` / `trophy_pop` / `parchment_burn`; ogień Pieca w pętli jest prawie statyczny. | A) zatwierdź B) poprawki (jakie) | placeholdery (Q-132 d, Q-146) | przy teście zbiorczym |
| Q30 | Krwawy gracz widzi przy ucięciu `+0:00 · CAP` – czy to nie wygląda jak błąd? (68% spaleń krwawego daje 0 s, bo limit zapychają zabójstwa) | A) zostaje (liczba = prawda, F9) B) inny napis, np. `CAP REACHED` | A (rek.: A; sprawdzić przy grze) | przy teście zbiorczym |
| Q31 | Wiersz Koperty w sklepie (zakładka ENVELOPES) pokazuje obok ceny **regułę**: `3 CARDS` / `PICK 1 OF 3` / `1 CARD`. To reguła zakupu, nie zawartość (D106 nietknięte) – ale czy ma zostać? | A) zostaje B) tylko cena, kolor i nazwa | A – decyzja Reżysera wg D83 (D119); rek.: A (gracz wie, ile kart dostanie i czy wybiera) | przy teście zbiorczym |
| Q32 | Do akceptacji (placeholdery M8): **klauzula Popielatej z liczbami na karcie** (`CLAUSE · HASTE ×2 · 0:15`) i `IF NONE: …` w podpowiedzi (D117); podglądy animacji kart i Kopert: rozerwanie, odsłanianie rzadkości 1–7, wahanie 5–7, pieczęć, palenie (zrzuty `art/previews/m8_faza_b/`); 26 brakujących ilustracji kart | A) zatwierdź B) poprawki (jakie) | placeholdery (lista „Do narysowania” w `STAN.md`) | przy teście zbiorczym |
| Q33 | Informacja (nie wymaga decyzji): Mac na baterii usypia procesy mimo `caffeinate` – długie symulacje (np. regresja m7: ok. 21 h zegara przy ok. 0,5 min CPU) trwają bardzo długo. Czy symulacje uruchamiać z zasilaczem / innym sposobem? | A) tylko na zasilaczu B) bez zmian | B – bez zmian, Analityk podaje szacunek czasu przed startem | M9 (kampanie do wygranej) |
| Q34 | **Samouczek – za dużo kwestii w życiu 1 (Q-251).** Pomiar: 19,5–25 kwestii w życiu 1 (próg Q-225: ≤ 15), a do życia 3 tylko 26–31 z 73 flag (mechaniki/14 §7: 35–60). Dwa progi się wykluczają; `queue_max` nie pomaga. | A) zostaje ≤ 15 w życiu 1 → część kwestii przesunąć na „od życia 2” (`delay_s`/`from_life`), cel 35–60 do życia 3 obniżyć B) zostaje 35–60, próg 15 znosimy C) decyzja po playteście | brak zmian (Q-251; czucia „demon gada za dużo” symulacja nie mierzy) | po playteście / M13 |
| Q35 | **Spowiednik ×0,88 (P-082).** Spowiednik skraca życie o ok. 12% także u gracza z opóźnieniami; „czekanie pomocnika” (P-041 B) tego nie naprawi. | A) bez zmian; Spowiednik wraca razem z ujściem Dusz w czas dla dusznego (Q-113, D95) w M13 B) P-041 B mimo wszystko | A (rek. Analityka: A) | M13 |
| Q36 | **238 siatek `art/src/*.json` po usuniętych PNG** (sprzątanie v3, 332 PNG usuniętych) – źródła pixel artu bez wyjścia. | A) przenieść do archiwum `art/archiwum/` (rek.) B) usunąć | A – do decyzji, nic nie ruszamy | przed commitem v3 |
| Q37 | **Publikacja 609 plików v3 w systemie designu** (artefakt) po commicie. | A) opublikować po commicie (rek.) B) bez zmian (system designu zostaje na obecnej wersji) | A po zgodzie autora | po commicie v3 |
| Q38 | **Demon v7 – wartości domyślne Reżysera do potwierdzenia (ROBOCZE, 10.11).** (a) `look_*`/`pleased` zostają na 4 fps (nie 160 ms z GIF v7); (b) faza 3 bez `_reduced` w taśmach (blade dziąsła), statyczne p3 mają `_reduced`; (c) `demon_death_beam` v7 zostaje `placeholder` do obejrzenia (D200 dotyczyło wersji v6); (d) sceny Warsztatu złożone z zakryciem demona v6 – zamawiamy czyste rendery v7 (Q-253). | A) zatwierdzić (a)–(d) (rek.) B) zmiany punktowe | A robocze; wygląd `placeholder` | po obejrzeniu zrzutów `~/Downloads/v3-zrzuty/demon-v7/` |

## Robocze liczby, które stroi Analityk (nie wymagają decyzji autora)

| Co | Wartość robocza | Kiedy |
| --- | --- | --- |
| Klepsydra M1: `hourglass.rate` 1.0, `alarm_hysteresis_s` 1, `kill_bonus_window_s` 60, `tick_display_hz` 4, `tutorial.speech_ttl_s` 5, `demon.speech_ttl_s` 5, `FIRST_SAND delay_s` 1, zakresy statów (`sand_rate_mult` 0.5–2.0, `curse_floor_s` 0–30, `start_sand` 60–600), `BotRandom.act_chance` 0.3; decyzje w danych: alarm 30 s, limit 15 s/min, start 180 s, floor 5 s | po M1 (regresja `m1-klepsydra` zielona; stroi Analityk) |
| Złom w kosztach tier II (1 Gn. / 2 Gn.) i tier III | 3 / 6 / 10 | po M5 |
| Cele schematów | 30 / 60 | po M5 |
| Wzór Blizn za życie | – | po M3 |
| Szansa na +1 Bliznę ze specjalnego Trofeum / Onyksu-Opalu z Alembiku | 50% | po M7 |
| Drzewko Maszyny: ceny `10 × 1,6^k` i wartości premii | – | po M10 |
| Zamienniki 4 wolnych węzłów Drzewa Blizn | – | projektant perków po M3 |

## Jak dodać nowe pytanie

Agent, który trafia na decyzję poza swoją domeną, dopisuje ją tutaj (numer, kontekst, opcje, „dziś robimy") i do `docs/KOLEJKA.md`. Autor odpowiada na czacie, kustosz przenosi do `DECYZJE.md`.
