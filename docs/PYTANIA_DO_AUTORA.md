# PYTANIA DO AUTORA – otwarte decyzje

> Stan na 02.11.2026 (po M1). **Otwarte: Q15, Q16** (drobne, wygląd; nie blokują M2). Q13 = D54 (A), Q14 = D55 (A), zamknięte 31.10.2026. Q12 = D12, po MVP; rozjazdy w paczce – `DECYZJE.md` §7 Propozycje. Trzy rundy odpowiedzi są w `DECYZJE.md` §2.16 (D1–D31, D13c, D17c…). Rzeczy odłożone: `POZA_MVP.md`.

## Otwarte pytania

| Nr | Pytanie | Opcje | Dziś robimy | Kiedy |
| --- | --- | --- | --- | --- |
| Q15 | Paski `TIME PAUSED`: system designu ma kilka okresów (18/18, 6/2, 8/8, 12/4, 14/14), gra używa 18/6 z M0. Który wzór? | A) wzór z makiety `ScreenCellar` w systemie designu (D56) B) zostaje 18/6 z M0 C) inny okres wskaże autor | A (D56: system = źródło prawdy o wyglądzie) – wartość ROBOCZA; Grafik ujednolica w M2 | do testu po M2 |
| Q16 | Klepsydra w stanie `empty` (0 piasku, ułamek sekundy przed nowym życiem): piasek `flesh` czy `alarm`? | A) `alarm` (ciągłość z alarmem) B) `flesh` (jak normalny stan) | A – ROBOCZE | do testu po M2 |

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
