# Klepsydra – przegląd zawartości pod staty i efekty M1

Właściciel: Projektant perków. Zadanie kontrolne M1 (`kamienie_milowe/M1` §11.2, Q-026). Bez `.tres` – dane powstają w M3 (perki), M8 (karty), M9 (Kajdany), M11 (postacie). Liczby z `perki/01`, `perki/03`, `mechaniki/10` (ROBOCZE).

Staty M1 (`data/stats.json`, owner `hourglass`): `start_sand`, `sand_rate_mult`, `alarm_threshold_s`, `kill_bonus_s`, `kill_bonus_cap_s_per_min`, `last_chance_sand_s`, `curse_floor_s`. Efekty M1: `stat_mod` (✓), `add_sand_instant` (✓); `sand_rate_mult_timed`, `stop_sand_timed` (P M8), `extra_life_minute_once` (P M3).

## Wyrażalne już w M1 (stat + efekt `implemented`)

| Pozycja | Warstwa | Efekt w danych | Uwaga |
| --- | --- | --- | --- |
| Sand Reserve | Drzewo Blizn, hourglass I | `stat_mod start_sand add 30` | |
| Slow Grains | hourglass II | `stat_mod sand_rate_mult mult 0.95` | poza limitem Okupu |
| Deep Reserve | hourglass IV | `stat_mod start_sand add 60` | z Sand Reserve 4:30 (≤ max 600) |
| Pact of Hours – cena | Pakt | `stat_mod start_sand add -60` | reszta Paktu – niżej |
| Pact of Flesh – cena | Pakt | `stat_mod sand_rate_mult mult 1.10` | |
| A Few Grains / Handful of Sand / Borrowed Hour | karta `time` | `add_sand_instant` 10 / 30 / 180 | |
| Loose Sand / Demon's Hunger | karta `curse` | `add_sand_instant` −10 / −60 | floor `curse_floor_s` 5 (E2) |
| Haste | karta `curse` | `stat_mod sand_rate_mult mult 2.0 duration_s 15` | clamp max 2.0; skrót `sand_rate_mult_timed` (P M8) może zostać aliasem |
| Quiet Sand | Łaska | `stat_mod sand_rate_mult mult 0.98` | **brak statu limitu** `quiet_sand_cap_pct` 4% (D8c) – patrz niżej |
| Heavy Sand / Cracked Glass | Kajdany | `stat_mod sand_rate_mult mult 1.2` / `1.5` | |
| Short Fuse | Kajdany | `stat_mod alarm_threshold_s add 30`; `stat_mod last_chance_sand_s mult 0.5` | 60 s i 30 s – w zakresach rejestru |
| Hazardzista (bane) | postać | `stat_mod sand_rate_mult mult 1.05` | liczby dla Mechanika (`data/characters/`) |

## Brak typu efektu (stat jest)

| Pozycja | Potrzebny typ | Kamień |
| --- | --- | --- |
| Borrowed Minute (+1:00 przy 0:00, raz) | `extra_life_minute_once` (P) | M3 |
| Stilled Glass (piasek stoi 0:45) | `stop_sand_timed` (P) | M8 |
| Pact of Hours (pierwsze zabójstwo Maszyny → piasek stoi 15 s) | `event_hook` + `stop_sand_timed` | M3 hook / M8 typ – Pakt `waiting_for_effect` do M8 albo `stop_sand_timed` wcześniej (Q-029) |
| Clockwork Heart (Maszyna zbudowana → +0:10) | `event_hook` → `add_sand_instant` | M3/M4 |
| Demon's Loan (+2:00, po 3:00 −2:30) | `add_sand_instant` + `delayed` | M8 |

## Brak statu (zamówić przy kamieniu właściciela)

| Stat (`perki/00` §4.1) | Pozycja | Kamień |
| --- | --- | --- |
| `quiet_sand_cap_pct` (stały 0.04) | Quiet Sand – własny limit | M8 |
| `sand_slow_cap_pct` (stały 0.15) | Okup (Lada), nie perk | M4 |
| `survivor_sand_add_s` | Atonement | M6 |
| `build_sand_refund_s` | Clockwork Heart (alternatywa dla `event_hook`) | M4 – wybrać jedno, nie oba |
| `souls_sand_mult` | Oko (Kaplica) | M7 |
| `last_chance_uses` | One More Chance | M9 |
| `years_from_time_mult` | Kręgi | M9 |

Wniosek: perki gałęzi Klepsydry I, II, IV i 8 kart czasu/przekleństw da się zapisać w M3/M8 bez nowych statów; Borrowed Minute czeka na M3, zatrzymania (Stilled Glass, Pact of Hours) na `stop_sand_timed`.
