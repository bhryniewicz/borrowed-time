# Rejestr statów (pola `Balance`)

Właściciel: Mechanik. Każdy stat to pole `@export_range(min, max)` w `scripts/resources/balance.gd`, wartość bazowa w `data/balance.tres`. Perki i karty modyfikują wyłącznie pola z tej tabeli, przez warstwę modyfikatorów (nie przez zapis do `.tres`). Wartość końcowa: `(baza + Σ add) × Π mult`, przycięta do `[min, max]`.

| Pole | Baza | Min–max | Jednostka | Modyfikowalny perkami | Status | Opis |
| --- | --- | --- | --- | --- | --- | --- |
| _(powstaje w M1: `start_sand` 180, `sand_rate` 1.0, `alarm_threshold` 30… – lista startowa w PLAN §1 „Balance”)_ | | | | | | |

Propozycje statów z paczki agentów do rozważenia przy kolejnych kamieniach (nazwy przetłumaczyć na konwencję `Balance`): `decision_pause_s`, `trap_durability`, `build_cost_mult`, `repair_cost_mult`, `victim_interval_s`, `sand_per_victim_mult`, `soul_value_mult`, `blood_mult`, `trial_survival_bonus`, `sin_match_bonus_mult`, `helper_slots`, `conversion_speed_mult`, `helpers_kept_on_death`, `hand_slots`, `envelope_cost_mult`, `curse_chance_mult`, `bet_odds_bonus` (twardy limit 0.25 – uczciwość hazardu), `scars_mult`.
