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
| start_nests | 2 | 1–9 (krok 1) | szt. | tak | implemented (M2), ROBOCZE (test autora #1, Q6) | gniazda odblokowane na starcie życia |
| nest_slots | 4 | 1–9 (krok 1) | szt. | tak (raczej nie) | implemented (M2), ROBOCZE | wszystkie gniazda w piwnicy (odblokowane + zablokowane); `start_nests ≤ nest_slots` |
| queue_size | 1 | 1–10 (krok 1) | szt. | tak | implemented (M2), ROBOCZE | miejsca w kolejce drzwi |
| victim_interval_s | 20 | 1–600 | s | tak | implemented (M2), ROBOCZE | czas gry między ofiarami (stoi w pauzie i przy pełnej kolejce) |
| soul_sand_value | 40 | 0–600 | s | tak | implemented (M2), ROBOCZE | piasek za sprzedaną Duszę (SELL A SOUL) |
| refund_ratio | 0.5 | 0–1 | × | tak | implemented (M2), ROBOCZE | zwrot części przy rozbiórce: `ceili(ilość × ratio)` – w górę (P-020) |
| trap_durability_bonus | 0 | 0–50 (krok 1) | użycia | tak | implemented (M2), ROBOCZE | + użyć każdej nowo zbudowanej pułapki |
| scar_mult | 1.0 | 1–5 | × | tak (drogi, tier 3) | implemented (M5), ROBOCZE | mnożnik Blizn z czasu (baza 1.5 → 1.0 w M5, patrz `docs/balans/LOG.md`) |
| scars_per_minute | 2.0 | 0–100 | Blizny/min | tak | implemented (M5), ROBOCZE | Blizny za minutę `Hourglass.life_time` (piasek płynie): `floor(min × to × scar_mult)` |
| scars_min_per_life | 1 | 0–100 (krok 1) | Blizny | tak | implemented (M5), ROBOCZE | minimum Blizn z każdego życia (po premiach) |
| scar_bonus_first_convert | 3 | 0–100 (krok 1) | Blizny | tak | implemented (M5), ROBOCZE | premia: w tym życiu co najmniej jeden `helper_joined` |
| scar_bonus_flawless | 2 | 0–100 (krok 1) | Blizny | tak | implemented (M5), ROBOCZE | premia: żaden `trap_broken` w życiu i ≥ 1 ofiara rozstrzygnięta (zabita/ocalona) |
| years_per_life | 1 | 0–100 (krok 1) | lata | nie | implemented (M5), ROBOCZE | Lata za każde zakończone życie |
| years_per_minute | 0.25 | 0–10 | lata/min | nie | implemented (M5), ROBOCZE | + `floor(min × to)` Lat |
| sin_preview_count | 0 | 0–6 (krok 1) | ofiary | tak | implemented (M5), ROBOCZE | podgląd grzechów następnych ofiar (`VictimSystem.upcoming_sins()`) – zamiennik „widocznego grzechu” (D-016) |
| helpers_kept | 0 | 0–5 (krok 1) | szt. | tak | implemented (M5), ROBOCZE | pierwsi pomocnicy z `Run.helpers` przechodzą do następnego życia (`Meta.kept_helpers`, limit `helper_slots`) |
| curse_weight_mult | 1.0 | 0–2 | × | tak | implemented (M5), ROBOCZE | waga Przekleństw w obrębie rzadkości (`EnvelopeSystem.card_weights`); szanse rzadkości bez zmian |
| build_cost_mult | 1.0 | 0.1–2 | × | tak | implemented (M5), ROBOCZE | koszt budowy w piasku `sand_cost × to` (`TrapSystem.build_cost`) |
| sin_match_blood | 0.5 | 0–2 | × | tak | implemented (M3), ROBOCZE | SIN MATCH (`TrapDef.sin_match_kind` BLOOD): Krew × (1 + to) |
| sin_match_survival | 0.2 | 0–0.5 | p | tak | implemented (M3), ROBOCZE | SIN MATCH (`TrapDef.sin_match_kind` SURVIVAL): + szansy przeżycia Próby |
| trial_help_bonus | 0.15 | 0–0.5 | p | tak | implemented (M3), ROBOCZE | + szansy przeżycia za jedno HELP |
| trial_help_cost_s | 20 | 0–600 | s | tak | implemented (M3), ROBOCZE | piasek za jedno HELP (wymaga `sand > koszt`) |
| trial_hinder_bonus | 0.15 | 0–0.5 | p | tak | implemented (M3), ROBOCZE | − szansy przeżycia za jedno HINDER |
| trial_hinder_cost_blood | 5 | 0–100 (krok 1) | Krew | tak | implemented (M3), ROBOCZE | Krew za jedno HINDER |
| trial_chance_min | 0.05 | 0–0.5 | p | nie | implemented (M3), ROBOCZE | dolna granica szansy przeżycia (`< trial_chance_max`) |
| trial_chance_max | 0.95 | 0.5–1 | p | nie | implemented (M3), ROBOCZE | górna granica szansy przeżycia |
| conversion_steps | 3 | 1–10 (krok 1) | kroki | tak | implemented (M3), ROBOCZE | kroki paska nawrócenia (+ `VictimDef.convert_extra_steps`) |
| conversion_step_cost_s | 15 | 0–600 | s | tak | implemented (M3), ROBOCZE | piasek za jedną rozmowę (wymaga `sand > koszt`) |
| helper_slots | 2 | 0–10 (krok 1) | szt. | tak | implemented (M3), ROBOCZE | miejsca na pomocników (HELPERS x / n) |
| mood_step | 0.1 | 0–1 | – | nie | implemented (M3), ROBOCZE | przesunięcie nastroju demona za zabicie (−) / ocalenie (+) |
| hand_size | 3 | 1–10 (krok 1) | sloty | tak | implemented (M4), ROBOCZE | sloty ręki na Karty Losu (HAND); nadmiar przepada |
| envelope_cost_mult | 1.0 | 0.1–5 | × | tak | implemented (M4), ROBOCZE | mnożnik ceny Kopert (`EnvelopeSystem.price`; Krew w górę do całych) |
| card_rare_threshold | 4 | 1–7 (krok 1) | rzadkość | nie | implemented (M4), ROBOCZE | od tej rzadkości zapowiedź „rzadka karta” (`EnvelopeSystem.is_next_rare`) |
| years_goal | 100 | 1–1000 (krok 1) | lata | nie | implemented (M5), ROBOCZE | cel misji (`Meta.is_mission_complete()`; Lata liczą się dalej) |
| executioner_action_s | 1.5 | 0.1–60 | s | tak | implemented (M6), ROBOCZE | odstęp między akcjami Kata (dźwignia Wyroku); mult < 1 = szybszy Kat |
| confessor_action_s | 4.0 | 0.1–60 | s | tak | implemented (M6), ROBOCZE | odstęp między akcjami Spowiednika (prowadzenie/wprowadzenie do Próby, rozmowa) |
| confessor_survival_bonus | 0.1 | 0–0.5 | szansa | tak | implemented (M6), ROBOCZE | + szansy przeżycia Próby prowadzonej przez Spowiednika (w `trial_chance`) |
| helper_upkeep_mult | 1.0 | 0–3 | × | tak | implemented (M6), ROBOCZE | mnożnik utrzymania (`HelperDef.upkeep_per_min`: Kat 2 Krwi/min, Spowiednik 6 s/min – ROBOCZE w `data/helpers/`) |
| imbalance_threshold | 2 | 0–10 (krok 1) | szt. | tak | implemented (M6), ROBOCZE | o ilu pomocników jedna klasa może przewyższać drugą bez kary demona |
| imbalance_bored_soul_mult | 0.75 | 0.1–1 | × | nie | implemented (M6), ROBOCZE | znudzony demon (za dużo Katów): `soul_sand_value` × to (źródło `demon:bored`) |
| imbalance_angry_curse_mult | 1.5 | 1–3 | × | nie | implemented (M6), ROBOCZE | rozzłoszczony demon (za dużo Spowiedników): `curse_weight_mult` × to (źródło `demon:angry`) |
| automation_repair | 0 | 0–1 (krok 1) | flaga | tak (add 1) | implemented (M6), ROBOCZE | etap 4 Mechanik: auto-naprawa zepsutych pułapek |
| automation_build | 0 | 0–1 (krok 1) | flaga | tak (add 1) | implemented (M6), ROBOCZE | etap 6 Konstruktor: auto-budowa wg `Meta.auto_build` |
| automation_queue | 0 | 0–1 (krok 1) | flaga | tak (add 1) | implemented (M6), ROBOCZE | etap 7 Kolejka: ofiary same do wolnych gniazd (najpierw SIN MATCH) |
| repair_parts_ratio | 0.5 | 0–1 | × | tak | implemented (M6), ROBOCZE | naprawa: `floori(części schematu × to)` na część |
| repair_sand_ratio | 0.5 | 0–2 | × | tak | implemented (M6), ROBOCZE | naprawa: `build_cost × to` s piasku |
| workshop_craft_s | 30 | 1–600 | s | tak | implemented (M6), ROBOCZE | odstęp między wyrobami Warsztatu (koszt w Krwi: `PartDef.craft_blood`) |
| chute_interval_s | 450 | 1–3600 | s | tak | implemented (M6), ROBOCZE | odstęp zrzutów zsypu demona (czas gry bez pauz; wagi `PartDef.chute_weight`) |
| chute_parts | 1 | 0–10 (krok 1) | szt. | tak | implemented (M6), ROBOCZE | części w jednym zrzucie (jedna losowa część × ilość) |
| upkeep_unit | 1 | 1–10 (krok 1) | Krew / s | nie | implemented (M7, Q-045), ROBOCZE | jednostka płatności utrzymania pomocników (dawna stała `UPKEEP_UNIT` w `helper_system.gd`) |
| roulette_edge | 0.05 | 0.01–0.3 | × | tak | implemented (M7), ROBOCZE | marża demona w Ruletce: mnożnik = `floor2(uczciwy × (1 − to))`; EV = 1 − to (`gamble.md`) |
| trial_bet_edge | 0.05 | 0.01–0.3 | × | tak | implemented (M7), ROBOCZE | marża w Zakładzie o Próbę („lepsze kursy w Zakładzie” = add < 0; min 0.01 → nigdy pewniak) |
| demon_game_edge | 0.1 | 0.01–0.5 | × | tak | implemented (M7), ROBOCZE | marża w Grze z Demonem (Kość Demona) |
| gamble_stake_min | 10 | 1–600 (krok 1) | s | tak | implemented (M7), ROBOCZE | minimalna stawka (przy mniejszym piasku – cały piasek) |
| gamble_stake_max_ratio | 1.0 | 0.1–1 | × | nie | implemented (M7), ROBOCZE | maks. stawka = `floor(piasek × to)`; 1.0 = stawka może zabić (D-065) |
| gamble_stake_step | 5 | 1–60 (krok 1) | s | nie | implemented (M7), ROBOCZE | krok −/+ stawki w UI |
| black_redraws | 0 | 0–3 (krok 1) | szt. | tak | implemented (M7), ROBOCZE | przelosowania Czarnej Koperty na życie (perk `second_draw`: add 1) |
| black_redraw_cost_ratio | 1,5 | 0,5–10 | × cena Czarnej | tak | implemented (M7), ROBOCZE | koszt przelosowania (minimum) = to × cena Czarnej; faktyczny koszt ≥ podłogi uczciwości (`EnvelopeSystem.redraw_cost_for`) |
| black_redraw_edge | 0,05 | 0,01–0,3 | ułamek | tak (ostrożnie) | implemented (M7), ROBOCZE | marża Czarnej z przelosowaniem: EV przy optymalnej strategii ≤ (1 − to) × cena; min 0,01 = perki nie zejdą do EV 1 (D-065) |
| demon_game_interval_s | 60 | 1–600 | s | tak | implemented (M7), ROBOCZE | czas gry między rzutami na ofertę Gry z Demonem |
| demon_game_chance | 0.35 | 0–1 | p | tak | implemented (M7), ROBOCZE | szansa oferty w jednym rzucie |
| demon_game_offer_s | 15 | 1–120 | s | tak | implemented (M7), ROBOCZE | jak długo oferta czeka (czas gry, bez pauzy) |
| demon_game_min_life_s | 45 | 0–600 | s | tak | implemented (M7), ROBOCZE | oferty dopiero po tylu s życia |
| demon_game_per_life | 2 | 0–10 (krok 1) | szt. | tak | implemented (M7), ROBOCZE | maks. ofert na życie |
| last_chance_win_chance | 0.3 | 0.05–0.33 | p | tak | implemented (M7), ROBOCZE | Ostatnia Szansa: szansa wygranej (uczciwie 1/3 przy ×2 / ×0.5; max 0.33 → EV Blizn ≤ 1) |
| last_chance_win_scar_mult | 2.0 | 1–3 | × | nie | implemented (M7), ROBOCZE | wygrana „Blizny”: Blizny życia × to (D-067) |
| last_chance_loss_scar_mult | 0.5 | 0–1 | × | nie | implemented (M7), ROBOCZE | przegrana: Blizny życia × to (D-067) |
| last_chance_win_sand | 300 | 0–1800 | s | tak | implemented (M7), ROBOCZE | wygrana „czas”: + s piasku (D-067: +5 min) |
| sacrifice_sand_mult | 1.0 | 0.1–3 | × | tak | implemented (M8), ROBOCZE | mnożnik piasku z Pokoju Ofiary (`rooms.md`) |
| sacrifice_sand_per_part | 0.0 | 0–1 | × | tak | implemented (M8), ROBOCZE | + do mnożnika Pokoju za każdą część oddaną wcześniej w tym życiu (cel perka „Okaleczony zysk”) |

Pola `Balance` poza rejestrem statów (bez `@export_range`, nie do perkowania przez `Run.stat`):

| Pole | Baza | Typ | Status | Opis |
| --- | --- | --- | --- | --- |
| start_parts | `{chain: 4, rusty_spring: 1, wire: 2}` | `Dictionary[StringName, int]` | implemented (M2), ROBOCZE | części na starcie życia (`_validate` sprawdza `data/parts/<id>.tres`) |

Propozycje statów z paczki agentów do rozważenia przy kolejnych kamieniach (nazwy przetłumaczyć na konwencję `Balance`): `decision_pause_s`, `build_cost_mult`, `repair_cost_mult`, `sand_per_victim_mult`, `soul_value_mult`, `blood_mult`, `trial_survival_bonus`, `sin_match_bonus_mult`, `conversion_speed_mult`, `helpers_kept_on_death`, `hand_slots`, `envelope_cost_mult`, `curse_chance_mult`, `bet_odds_bonus` (twardy limit 0.25 – uczciwość hazardu), `scars_mult`.

## Perki a staty (M5)

`PerkDef.modifiers` = `{stat: {"add": float, "mult": float}}`; klucz musi być polem `Balance` z `@export_range` i nie może być na liście `Balance.NON_PERKABLE` (`_validate` = błąd harnessu): `debug_sand_step`, `time_mult_min`, `time_mult_max`, `trial_chance_min`, `trial_chance_max`, `mood_step`, `card_rare_threshold`, `years_goal`, `years_per_life`, `years_per_minute`, `nest_slots`, `imbalance_bored_soul_mult`, `imbalance_angry_curse_mult` (M6), `upkeep_unit`, `gamble_stake_max_ratio`, `gamble_stake_step`, `last_chance_win_scar_mult`, `last_chance_loss_scar_mult` (M7). Perki działają od startu następnego życia (źródło `perk:<id>`, bez wygasania).

Sugerowane staty na gałęzie (KONCEPT §10):

| Gałąź (`PerkDef.Branch`) | Staty |
| --- | --- |
| HOURGLASS (0) | `start_sand`, `sand_rate` (mult < 1), `soul_sand_value`, `alarm_threshold`; tier 3: `scar_mult` / `scars_per_minute` |
| TRAPS (1) | `start_nests` (do `nest_slots`), `trap_durability_bonus`, `build_cost_mult`, `refund_ratio`; schematy: `PerkDef.grants_schematics` |
| VICTIMS (2) | `queue_size`, `victim_interval_s` (mult < 1), `sin_preview_count`, `sin_match_blood` |
| HELPERS (3) | `helper_slots`, `conversion_steps` (add −1), `conversion_step_cost_s`, `helpers_kept`, `scar_bonus_first_convert` |
| ENVELOPES (4) | `envelope_cost_mult`, `hand_size`, `curse_weight_mult` |
| GAMBLE (5) | tier 1–2: `trial_help_bonus`, `trial_help_cost_s`, `trial_hinder_cost_blood`, `sin_match_survival`; M7: `trial_bet_edge` / `roulette_edge` / `demon_game_edge` (add < 0, „lepsze kursy”), `last_chance_win_chance`, tier 3 `second_draw` = `black_redraws` add 1 |
| KEYS (6) | M8: `PerkDef.grants_keys` (klucz zamiast statu, `rooms.md`); odnogi spoza siatki przez `requires_perk` (np. „Okaleczony zysk” → `sacrifice_sand_per_part`) |
| AUTOMATION (7, M6) | T1 `automation_repair`, T2 `automation_build`, T3 `automation_queue` (add 1); ulepszenia pomocników: `executioner_action_s`, `confessor_action_s`, `confessor_survival_bonus`, `helper_upkeep_mult`, `imbalance_threshold` |
