# Rejestr statów (pola `Balance`)

Właściciel: Mechanik. Każdy stat to pole `@export_range(min, max)` w `scripts/resources/balance.gd`, wartość bazowa w `data/balance.tres`. Perki i karty modyfikują wyłącznie pola z tej tabeli, przez warstwę modyfikatorów (nie przez zapis do `.tres`). Wartość końcowa: `(baza + Σ add) × Π mult`, przycięta do `[min, max]`. Odczyt: `Run.stat(&"pole") -> float` (pola całkowite też jako float, krok 1).

| Pole | Baza | Min–max | Jednostka | Modyfikowalny perkami | Status | Opis |
| --- | --- | --- | --- | --- | --- | --- |
| start_sand | 180 | 1–3600 | s | tak | implemented (M1), ROBOCZE | piasek na starcie życia |
| sand_rate | 1.0 | 0–10 | s/s | tak | implemented (M1), ROBOCZE | tempo upływu piasku |
| alarm_threshold | 30 | 0–600 | s | tak | implemented (M1), ROBOCZE | alarm, gdy piasek < progu |
| time_mult_min | 0.0 | 0–1 | × | nie | implemented (M1), ROBOCZE | dolna granica iloczynu mnożników czasowych (klątwy) |
| time_mult_max | 3.0 | 1–10 | × | nie | implemented (M1), ROBOCZE | górna granica iloczynu mnożników czasowych |
| debug_sand_step | 60 | 1–600 | s | nie | implemented (M1, debug) | krok F1/F2 w buildzie debug |
| start_nests | 1 | 1–9 (krok 1) | szt. | tak | planned (M2), ROBOCZE | gniazda na starcie |
| queue_size | 1 | 1–10 (krok 1) | szt. | tak | planned (M2), ROBOCZE | miejsca w kolejce drzwi |
| scar_mult | 1.5 | 1–5 | × | tak | planned (M5), ROBOCZE | mnożnik Blizn |
| sin_match_blood | 0.5 | 0–2 | × | tak | planned (M3), ROBOCZE | bonus Krwi przy zgodnym grzechu |
| sin_match_survival | 0.2 | 0–0.5 | p | tak | planned (M3), ROBOCZE | bonus przeżycia przy zgodnym grzechu |
| years_goal | 100 | 1–1000 (krok 1) | lata | nie | planned (M5), ROBOCZE | cel misji |

Propozycje statów z paczki agentów do rozważenia przy kolejnych kamieniach (nazwy przetłumaczyć na konwencję `Balance`): `decision_pause_s`, `trap_durability`, `build_cost_mult`, `repair_cost_mult`, `victim_interval_s`, `sand_per_victim_mult`, `soul_value_mult`, `blood_mult`, `trial_survival_bonus`, `sin_match_bonus_mult`, `helper_slots`, `conversion_speed_mult`, `helpers_kept_on_death`, `hand_slots`, `envelope_cost_mult`, `curse_chance_mult`, `bet_odds_bonus` (twardy limit 0.25 – uczciwość hazardu), `scars_mult`.
