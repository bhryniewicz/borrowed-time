# PYTANIA DO AUTORA – otwarte decyzje

> Stan na 02.11.2026 (po M2, przed testem autora #1). Otwarte: Q17–Q24 (do rozstrzygnięcia przy teście #1 – formularz w `testy/2026-11-02-test1.md`). Zamknięte: Q15 = D57 A, Q16 = D58 A (02.11.2026). Q13 = D54 (A), Q14 = D55 (A), zamknięte 31.10.2026. Q12 = D12, po MVP; rozjazdy w paczce – `DECYZJE.md` §7 Propozycje. Trzy rundy odpowiedzi są w `DECYZJE.md` §2.16 (D1–D31, D13c, D17c…). Rzeczy odłożone: `POZA_MVP.md`.

## Otwarte pytania

| Nr | Pytanie | Opcje | Dziś robimy | Kiedy |
| --- | --- | --- | --- | --- |
| Q17 | Start życia: **0 Złomu** (D14: tier I bez części; `mechaniki/04`) czy `SCRAP 6` z AC M2 (6 to perk Scrap Stash, M3)? | A) 0 B) 6 na starcie | A – kod: `SCRAP 0` (rek.: A, zgodne z D14) | test #1 |
| Q18 | Napis `PULL!` – od razu, gdy Maszyna stoi, a ofiary czekają, czy dopiero po 15 s bezczynności (z pulsem)? | A) od razu (dziś) B) po 15 s (AC10) | A (rek.: B – AC10 mówi „15 s”, mniej szumu; do oceny wrażeniem) | test #1 |
| Q19 | Zaokrąglanie łupu do wielokrotności 5: do najbliższej (kamień M2 §7/§14) czy w górę (`mechaniki/02` §2.3)? Lekkie z Passą ×1,05: 5 vs 10 Krwi. | A) najbliższa (`nearest`) B) w górę (`up`) | A (rek.: A – wdrożone wg kamienia M2; B daje wyższe łupy i szybciej ożywia Passę – jeśli chcesz, Analityk zmierzy oba) | po teście #1 |
| Q20 | Czy zabójstwo ofiary w złej walucie (`+0`, ⊘) podnosi Passę? | A) tak (`mechaniki/02` §2.2, K2 – dziś) B) nie (kamień M2 §7 p. 4: `return` przed `on_kill`) | A (rek.: A – kanon K2) | test #1 |
| Q21 | **P-021:** rytm fal Zsypu 15 s → 12 s (2 ofiary). Maszyny ~50% bezczynne, łup/min +43–48%, Zsyp pełny 0%. | A) 12 s B) zostaje 15 s C) fala 3 co 15 s | 15 s do testu (rek.: A po teście, jeśli klikanie 12 s jest wygodne) | test #1 |
| Q22 | **Q-050: Próba dominuje** (EV ×2 = Krew + Dusze: 204,7 łupu/min vs 114,8 / 98,8; 3 Ocalonych i 3 Trofea na życie) i Passa martwa przy fali 2/15 s. | A) decyzja po M4 (ceny walut, kryształy, Grzechy zmienią wycenę – Analityk mierzy ponownie) B) Próba daje ×2 tylko jednej waluty C) mniejszy `trial_mult` (poza zakresem statu) D) Próba bez Trofeum/Ocalonego w tier I / dłuższy cykl Skrzyni (koszt) | nic nie zmieniamy (rek.: A) | po M4 |
| Q23 | Sterowanie ofiarą: klik ofiary → klik Maszyny, czy przeciąganie – zostaje jedno czy oba? | A) oba do M5 B) tylko klik C) tylko przeciąganie | oba (rek.: A; decyzja po wrażeniach z testu) | test #1 (M2 AC14) |
| Q24 | Pasek fali przy pełnej posadzce: stoi (dziś, `wave_timer_stops_when_full`), czy odlicza i rynna rośnie (zmienia balans Tłumu M7)? | A) stoi B) odlicza | A (rek.: A do M7) | przed M7 |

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
