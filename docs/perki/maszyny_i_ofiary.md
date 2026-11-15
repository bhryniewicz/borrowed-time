# Maszyny i Ofiary – przegląd zawartości pod staty i efekty M2

Właściciel: Projektant perków. Zadanie kontrolne M2 (`kamienie_milowe/M2` §11 p. 2, Q-044). Bez `.tres` – perki powstają w M3, karty w M8, zębatki w M10. Liczby z `perki/01`, `perki/02`, `perki/03`, `mechaniki/03`, `mechaniki/10` (ROBOCZE).

Staty M2 (`data/stats.json`): `slots_start`, `scrap_start`, `machine_cycle_mult[_verdict|_penance|_trial]`, `machine_cooldown_s`, `salvage_return_pct`, `build_sand_mult`, `build_cost_mult_<rodzina>`, `rings_start`, `wave_size`, `wave_interval_s`, `wave_interval_mult`, `valuation_mult`, `valuation_mult_masked`, `sin_match_bonus_pct`, `blood_mult[_verdict]`, `souls_mult[_penance]`, `trial_loot_mult`, `trial_survive_add`, `trial_survive_cap` (stały), `trophy_chance_add`, `survivor_chance_add`, `survivor_chance_cap` (stały), `streak_window_s`. **`trial_survive_add`, `trophy_chance_add`, `survivor_chance_add` są w punktach procentowych (0–30)**, nie ułamkach – `perki/00` §4.5 poprawione.

Nazwy statów wg `perki/00` §4 (kod M2). Tabela perków w `kamienie_milowe/M3` §6 używa starych nazw (`slots_total`, `dismantle_refund`, `rings_bonus`, `loot_mult_masked`, `machine_speed_mult`) – przy zapisie `.tres` w M3 obowiązują nazwy z kolumny „Efekt w danych” niżej (Q-046).

## Wyrażalne już w M2 (stat + `stat_mod` `implemented`)

| Pozycja | Warstwa | Efekt w danych | Uwaga |
| --- | --- | --- | --- |
| Fifth Slot | Drzewo Blizn, machines I (10; było 5 – P-080) | `stat_mod slots_start add 1` | 5 Gniazd; Klucz `+1 SLOT` (M8) osobno |
| Scrap Stash | machines II (14; było 9 – P-080) | `stat_mod scrap_start add 6` | zamiast typu `add_scrap_start` (Q-029) – stat wystarcza; typ niepotrzebny |
| Careful Hands | machines IV (24) | `stat_mod salvage_return_pct add 0.25` | 0.5 → 0.75; zaokr. w dół (2 → 1, 3 → 2); `set` niepotrzebny |
| Longer Queue | victims I (8; było 4 – P-080) | `stat_mod rings_start add 1` | nie zmienia ceny pierścieni Tłumu (D28) |
| Ripe Sinners | victims II (14; było 9 – P-080) | `stat_mod valuation_mult mult 1.15` | P-027 (było 1.1 – zaokr. do 5 zjadało premię); wszystkie ofiary |
| Richer Damned | victims III (16) | `stat_mod valuation_mult_masked mult 1.2` | tylko `look` mask/sack (O7); zakres 1.0–1.5 |
| Open Door | victims IV (24) | `stat_mod wave_interval_mult mult 0.85` | 12 s → 10,2 s (D66) |
| Mercy Ledger | zbieg Ofiary + Pomocnicy (28) | `stat_mod survivor_chance_add add 10` | pkt; cap 0.90 nietknięty; Ocalony z Pokuty dopiero tier II+ (M6) |
| Pact of Hours – część | Pakt (60) | `stat_mod machine_cycle_mult mult 0.85` (+ cena `start_sand add -60`) | mnożnik **czasu** (< 1 = szybciej); M3 pisze `machine_speed_mult mult 1.15` – nieaktualne |
| Pact of Flesh – część | Pakt (60) | `stat_mod wave_interval_mult mult 0.8` (+ cena `sand_rate_mult mult 1.10`) | z Open Door wg §5.3: 1 − 0,15 − 0,2 = 0,65 → 9,75 s (≥ min 0.5) |
| Pact of the Flock – cena | Pakt (60) | `stat_mod rings_start add -1` | z Longer Queue = 4 |
| Kajdany Wyschnięte Żyły | Kajdany (M9) | `stat_mod blood_mult_verdict mult 0.75` | |
| Kajdany Tępe Ostrza | Kajdany (M9) | `stat_mod machine_cycle_mult_verdict mult 1.3` | |
| Żałobny Welon | Łaska (M8) | `stat_mod souls_mult_penance mult 1.1` | |
| Ucho (Lombard Ciała) | kara Lombardu (dawniej Kaplicy; D249) (M4, `data/sacrifices.json`) | `stat_mod streak_window_s mult 0.75` | 8 → 6 s (D74) |
| Rzeźnik / Pokutnik (postać) | modyfikator (M11, dane Mechanika) | `stat_mod build_cost_mult_verdict mult 0.85` / `_penance 1.15` i odwrotnie | |
| Warsztat / Palec | pokój / kara Lombardu Ciała (D249) | `stat_mod build_sand_mult mult 0.85` / `layer 1.25` (razem ×1,0625) | nie dotyczy zębatek |
| Zębatki SPEED, BLOOD, SOULS, TROPHY %, SURVIVOR %, WAVES, COOLDOWN | drzewko Maszyny (M10) | `stat_mod machine_cycle_mult[_trial]`, `blood_mult`, `souls_mult`, `trophy_chance_add`, `survivor_chance_add`, `wave_interval_mult`, `machine_cooldown_s` | liczby z `perki/02` §3 (ROBOCZE) |

## Brak typu efektu (stat jest albo niepotrzebny)

| Pozycja | Potrzebny typ | Status | Kamień |
| --- | --- | --- | --- |
| Clockwork Heart (Maszyna zbudowana → +0:10) | `event_hook machine_built → add_sand_instant 10` | brak wpisu (Q-029) | M3 |
| Pact of Hours (pierwsze zabójstwo Maszyny → piasek stoi 15 s) | `event_hook` + `stop_sand_timed` (P M8) | Q-029 | M3/M8 |
| Pact of Flesh (+5 Dusz za zabójstwo, +5 Krwi za ocalenie) | `event_hook` + `add_souls`/`add_blood` | Q-029 | M3 |
| Naoliwione Tryby / Szał | `machine_speed_timed` (P) | ✓ planned | M8 |
| Ostrzałka | `verdict_speed_timed` (P) | ✓ planned | M8 |
| Pełna Garść / Rzeźnicki Hak | `next_n_loot_mult` / `next_n_verdict_kills_blood_mult` (P) | ✓ planned | M8 |
| Łut Szczęścia / Zatwardziałość | `next_trial_points` (P) | ✓ planned | M8 |
| Gorąca Passa / Krzepnięcie | `streak_freeze_timed` / `streak_reset` (P) | ✓ planned | M8 |
| Zacięcie | `machine_stall_timed` (P) | ✓ planned | M8 |
| Wezwij Ciężkiego / Niewinnego, Przetasuj Kolejkę | `summon_next_victim`, `shuffle_rings` (P; D220: przetasowanie na pierścieniach – stare ofiary znikają, na każdy pierścień nowa) | ✓ implemented | M8 |
| Master's Workshop (flaga); Chapel Key od D249 to `stat_mod sacrifice_first_sand_mult` | `flag_set` | Q-029 | M3 (flaga) / M4–M7 (pokoje) |

## Brak statu (zamówić przy kamieniu właściciela – Q-047)

| Stat (`perki/00` §4) | Pozycja | Kamień |
| --- | --- | --- |
| `crystal_start_quartz` albo typ `add_crystal_start` (Q-029) | Quartz Seed (`machines_only`) | M4 – wybrać jedno |
| `survivor_chance_mult` (1–2) | Pact of the Flock ×1,5, Opal ×2 | M6 |
| `trial_survive_floor`, `trial_fixed_chance` | Głusi Grzesznicy, Dwie Strony Monety | M8/M9 |
| `double_cycle_chance_pct` (0–0.15) | zębatka DOUBLE | M10 |
| `build_cost_sand_add_s` (−30–0) | zębatka BUILD | M10 |
| `wave_size_every_nth` | NOTABLE DRAGNET | M10 |
| `trophy_chance_cap` (stały 0.9, propozycja) | złożenie TROPHY % + Kat + tier III | M6/M10 |
| `rare_chance_add`, `marked_chance_pct` | Sito, O6 | M7 |
| `backroom_upgrade_price_mult`, `room_scrapyard_built_at_start`, `room_chapel_open_at_start` (martwa po D249) | Master's Workshop, Chapel Key | M4–M7 |
| `manual_action_time_mult` (nieużywany, 1,0 – D158), `start_with_helper` | Zegarmistrz (postać; minus = `helper_upkeep_mult_executioner` ×3, D158) | M6/M11 |

Rozjazdy zakresów (do decyzji Mechanika/Analityka, Q-047): `machine_cycle_mult` min **0.5** w rejestrze vs „min 0.25” w `perki/02` §5 (SPEED −43% + Kwarc + Szał); `rings_start` max **8** – RINGS +2 + Longer Queue + baza 4 = 7, mieści się; `slots_start` max 15 w rejestrze vs 1–12 w `perki/00` §4.2 (rejestr wygrywa).

Nazwy w `perki/02`: `rings_add` = `rings_start`, `build_cost_sand_mult` = `build_sand_mult` (do ujednolicenia przy M10).

## Opisy Maszyn (`MACHINE_*_DESC`, przegląd M2)

Jedno zdanie, liczba szansy i mnożnik łupu (F9); liczby = `data/machines/*.tres` i `mechaniki/03` §2.2. Ekran budowy pokazuje osobno koszt, cykl i `TRIAL n%` z bieżącymi modyfikatorami – opis podaje bazę.

| Klucz | EN | PL |
| --- | --- | --- |
| `MACHINE_KEY_CHEST_DESC` | One key fits, they guess: 50% they walk out for Souls ×2, 50% they bleed for Blood ×2. | Pasuje jeden klucz, oni zgadują: 50% wychodzą za Dusze ×2, 50% wykrwawiają się za Krew ×2. |
| `MACHINE_SAND_CAGE_DESC` | Sand from the demon's glass buries them: 100% death, Blood ×1. | Piasek z klepsydry demona ich zasypuje: 100% śmierci, Krew ×1. |
| `MACHINE_GLASS_WALK_DESC` | They walk the glass, ringing at every step: 100% live, Souls ×1. | Idą po szkle i dzwonią przy każdym kroku: 100% przeżywa, Dusze ×1. |

Zmiany względem wersji Mechanika: dopisane liczby (50% / 100%, ×1 / ×2); „my own glass” → „the demon's glass” (nie sugeruje, że Klatka zużywa piasek gracza). Szanse Trofeum/Ocalonego Skrzyni (30/30) – dopiero gdy działają (M6/M7), wtedy w podglądzie, nie w opisie.

Wniosek: 6 z 7 perków gałęzi Maszyny i Ofiary (bez Quartz Seed; `victims_2` wolny – D17b, M3) oraz Mercy Ledger da się zapisać w M3 samym `stat_mod`. Typy `add_scrap_start` i `set` dla tych perków są zbędne.
