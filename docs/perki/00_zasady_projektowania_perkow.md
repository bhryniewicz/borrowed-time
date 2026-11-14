# Zasady projektowania perków, rejestr statów i katalog efektów

> Dla agentów (projektant perków, mechanik, analityk). Kanon: `../DECYZJE.md`. Gdy ten plik mówi co innego niż `DECYZJE.md`, obowiązuje `DECYZJE.md`. Wszystkie liczby robocze; żyją w danych (`data/*.tres`, `data/stats.json`, `data/effects_catalog.json`), nie w kodzie (F11).

Stan na 29.10.2026 (po drugiej rundzie decyzji D1, D13b, D14b, D17b, D22b). Pliki tej sekcji: `00` (ten), `01_drzewo_blizn.md`, `02_drzewko_maszyny.md`, `03_laski_pakty_i_modyfikatory.md`.

---

## 1. Pięć warstw ulepszeń – co jest czym

| Warstwa | Waluta | Trwałość | Gdzie w grze | Plik danych | Ekran | Właściciel |
| --- | --- | --- | --- | --- | --- | --- |
| **Drzewo Blizn** (34 perki) | Blizny | **na zawsze** (do resetu drzewa, zawsze darmowego) | między życiami | `data/perks/*.tres` (`PerkDef`) | `ScreenScarTree` | projektant perków |
| **Drzewko Maszyny** (ok. 70 zębatek) | piasek | **na to życie**, reset po śmierci | w życiu, pauza decyzyjna | `data/upgrade_nodes/*.tres` (`MachineNodeDef`) | `ScreenUpgradeTree` | projektant perków (treść zatwierdzona D3, liczby robocze) |
| **Schematy** (12 Maszyn) | waluta rodziny + piasek + Złom tier II–III (+ kryształ); tier I bez Złomu (D14) | na to życie, reset co życie; wiedza (sylwetki) zostaje | Stół kreślarski | `data/schematics/*.tres` | `ScreenSchematics` | projektant perków |
| **Łaski, Wzmocnienia, Pakty z kart** | karty z Kopert (Krew / Dusze / piasek) | Łaska: do końca życia; Wzmocnienie: na czas; Pakt: daje, potem krótko zabiera | Koperty, Ręka | `data/fate_cards/*.tres` (`FateCardDef`) | stół otwierania, `HAND` | projektant perków |
| **Modyfikatory postaci** | – (odblokowanie) | całe życie, od startu | wybór postaci | `data/characters/*.tres` (`CharacterDef.modifiers[]`) | `ScreenCharacterSelect` | mechanik + projektant |

Dodatkowo „ujemne perki”: **Kajdany** (Lata, do końca życia), **kary z Kaplicy** (do końca życia), **klauzule Popielatej** i **Przekleństwa** (jednorazowe albo ≤ 1:00). Wszystkie korzystają z tego samego rejestru statów i katalogu efektów – zebrane w `03_laski_pakty_i_modyfikatory.md`.

**Rozgraniczenie Maszyna / Schematy (U1):** drzewko Maszyny = jak Maszyny pracują (premie); Schematy = jakie Maszyny wolno zbudować. Drzewo Blizn nie robi żadnego z tych dwóch wprost – daje start (zasoby, miejsca, flagi) i mnożniki.

---

## 2. Zasady twarde (nie negocjuje ich agent)

1. **Perk zmienia tylko staty z rejestru** (sekcja 4) i składa się tylko z efektów z katalogu (sekcja 5). Brakuje statu lub typu → wpis w `docs/KOLEJKA.md` do mechanika, perk zapisany ze statusem `waiting_for_effect`, projekt trzymany w `docs/perki/`, nie w `data/`.
2. **Nigdy nie zamienia hazardu w pewniak** (F9, zasada 6 skilla): `trial_survive_add` sumuje się do twardego limitu `trial_survive_cap = 0.95`; szansa na Ocalonego ≤ 0.90; nic nie ukrywa szans ani nie zmienia ich po pokazaniu liczby. Pakt „Dwie Strony Monety” ustawia szansę na dokładnie 50% – to jawna liczba, więc wolno.
3. **Nigdy nie odblokowuje schematów na start** (S5). Perk może: dać kryształ na start, spełnić cel tier II, obniżyć cenę, dać pierwszy schemat tier I za darmo – ale **zakup na Stole zawsze następuje w tym życiu**.
4. **Nie dotyka zasad** (co robi Klepsydra, rodzina Maszyny, Zsyp). To mechanik. Projektant modyfikuje liczby i flagi.
5. **Jedno zdanie z liczbą** w opisie EN i PL. Bez „trochę”, „nieco”.
6. **Nie zabiera trwałego postępu** bez wyboru gracza („Śmierć to postęp”). Pakty Drzewa Blizn mają cenę, ale gracz wybiera, czy je wyryć (i od Kręgu V – który jest aktywny).
7. **Nie odwołuje się do rzeczy wycofanych**: zakładów w Próbach, Celi, Wypuszczenia, Nawrócenia, kolejki przy drzwiach, wytrzymałości, 7 części, plam krwi do zbierania (K6), Sali Prób, Archiwum. Lista zamienników w `DECYZJE.md` sekcja 3.
8. **Szanuj obie ścieżki**: na 2 perki pod Krew ≥ 1 pod Dusze i odwrotnie; sprawdzane per gałąź i per warstwa.
9. **Mnożniki blisko 1** (0,85–1,15 na poziom); wartości dodawane w wielokrotnościach 5 dla walut (F8), sekund dla piasku.
10. **Teksty**: EN w grze, PL przez `tr()` i `locale/strings.csv` (klucze `PERK_<ID>_NAME/_DESC`, `CARD_…`, `NODE_…`).

---

## 3. Proces projektanta perków (skill `projekt-perkow`, dostosowany)

1. **Diagnoza luki** – raport Analityka (`sim/`), `docs/KOLEJKA.md`, puste fazy gry, styl bez wsparcia. Jedno zdanie: „Między życiem 6 a 10 gracz kupuje tylko…”.
2. **Kandydaci 8–12** w tabeli: nazwa EN, warstwa/gałąź, archetyp, fantazja (pół zdania), efekt (stat + wartość), koszt, ryzyko.
3. **Odsiew** checklistą (niżej). Odrzuceni do `docs/perki/<data>-<temat>.md` z powodem.
4. **Wybór 2–4** z jednozdaniowym uzasadnieniem. Powyżej 5 perków albo nowa gałąź → najpierw pytanie do autora (F15).
5. **Zapis danych** (`.tres` wg sekcji 6) + `strings.csv` + ikona jako `missing` w `data/assets.json` + jedna zbiorcza prośba do grafika.
6. **Symulacja** – Analityk (`godot --headless`, scenariusz z nadpisaniem wartości). Projektant **nie** uruchamia własnego modelu w Pythonie (A2).
7. **Raport**: tabela id / nazwa / warstwa / efekt / koszt / wynik symulacji; ostrzeżenia; prośby; pytania do autora.

### Checklista odsiewu

- [ ] Składa się z efektów z katalogu, zmienia tylko staty z rejestru.
- [ ] Nie dubluje istniejącego perka/karty/Łaski pod inną nazwą (sprawdź `03_…`).
- [ ] Opis: jedno zdanie, liczba, jednostka.
- [ ] Ma sens w konkretnej fazie gry (wpisz: życie 1–3 / 4–10 / 10+; minuta życia 0–5 / 5–15 / 15+).
- [ ] Hazard: nie przekracza limitów (`trial_survive_cap`, `survivor_chance_cap`), nie ukrywa szans.
- [ ] Nie odwołuje się do rzeczy wycofanych (zasada 7).
- [ ] Nie odblokowuje schematu na start.
- [ ] Symulacja: poziom 1 nie wydłuża życia > 60%; 0% → wiesz dlaczego.
- [ ] Nazwa nie koliduje ze `SLOWNIK.md`, nie kopiuje „Piły”, nie jest korporacyjna.
- [ ] Jeśli dotyczy otwartego pytania (Q12) albo liczby roboczej z decyzji D (DECYZJE.md 2.16) → oznaczone `# ROBOCZE` i wpis w `KOLEJKA.md`.

### Archetypy (żeby nie powtarzać „+10%”)

| Archetyp | Przykład w grze | Efekt |
| --- | --- | --- |
| Kręgosłup | Sand Reserve | `add` na stat bazowy |
| Skala | Fifth Slot, Longer Queue (+1 pierścień) | `add` na liczbę miejsc |
| Start | Scrap Stash, Quartz Seed | `grant_on_life_start` |
| Odblokowanie | Chapel Key, Master's Workshop | `flag` |
| Ratunek | Borrowed Minute | `once_per_life` + `trigger` |
| Kompromis | Pakty Drzewa Blizn, karty Pakt | dwa efekty, jeden ujemny |
| Synergia | Clockwork Heart (Maszyna → piasek) | `trigger on_event` |
| Wiedza | (Sin Revealed usunięty – D17; zamiennik zapisuje od razu w danych projektant perków – D17b) | `flag` |

---

## 4. Rejestr statów (`data/stats.json`) – propozycja pełnej listy

Konwencja: `snake_case`, końcówki `_mult` (mnożnik, domyślnie 1.0), `_add` (dodawane punkty/sztuki), `_pct` (udział 0–1), `_s` (sekundy), `_start` (wartość na start życia), `_cap` (twardy limit). Typy: `float`, `int`, `bool`, `enum`. „Kto czyta” = system w kodzie (F12: logika bez ekranu). Wzór wyliczenia statu – sekcja 5.3.

### 4.1 Klepsydra i czas

| Stat | Typ | Domyślnie | Zakres | Kto czyta | Źródła zmian |
| --- | --- | --- | --- | --- | --- |
| `start_sand` | float | 180 | 60–600 | `Hourglass` | Sand Reserve +30, Deep Reserve +60, Pact of Hours −60 |
| `sand_rate_mult` | float | 1.0 | 0.5–2.0 | `Hourglass` | Slow Grains ×0.95, Okup/Cichy Piasek (do `sand_slow_cap`), Hazardzista ×1.05, Pact of Flesh ×1.10, Kajdany ×1.2/×1.5, Pośpiech ×2 (0:15) |
| `sand_slow_cap_pct` | float | 0.15 | stałe | `DemonCounter` | limit Okupu (C6); Cichy Piasek ma własny limit (D8c) |
| `quiet_sand_cap_pct` | float | 0.04 | stałe | `Blessings` | limit Cichego Piasku: 2 Łaski × −2% (D8c) |
| `kill_bonus_s` | float | 1.0 | 0–3 | `Hourglass` | C3 (d. `kill_sand_add_s`; nazwa z rejestru, M1) |
| `kill_bonus_cap_s_per_min` | float | 15 | 0–30 | `Hourglass` | C3 (d. `kill_sand_cap_per_min_s`; nazwa z rejestru, M1) |
| `alarm_threshold_s` | float | 30 | 15–90 | `Hourglass`, HUD | Kajdany „Krótszy Lont” 60 |
| `last_chance_uses` | int | 1 | 0–2 | `YearsSystem` | One More Chance 2 |
| `last_chance_sand_s` | float | 60 | 30–60 | `YearsSystem` | „Krótszy Lont” ×0.5 |
| ~~`borrowed_minute_available`~~ | – | – | – | – | niepotrzebny: Borrowed Minute to typ efektu `extra_life_minute_once` (M3), nie stat |
| `build_sand_refund_s` | float | 0 | 0–15 | `BuildSystem` | Clockwork Heart +10 |
| `survivor_sand_add_s` | float | 0 | 0–5 | `SurvivorSystem` | Odkupienie +3 (klauzula +6) |
| `souls_sand_mult` | float | 1.0 | 0.5–1.0 | `DemonCounter` (Okup), `SurvivorSystem` | Oko (Kaplica) # ROBOCZE: ×0.75 |
| `years_from_time_mult` | float | 1.0 | 0.5–1.5 | `YearsSystem` | Kręgi, przyszłe perki |
| `curse_floor_s` | float | 5 | 0–30 | `Hourglass` | E2: złe karty nie schodzą poniżej 0:05 (nie zmieniać efektem zawartości) |

W `data/stats.json` od M1: `start_sand`, `sand_rate_mult`, `alarm_threshold_s`, `kill_bonus_s`, `kill_bonus_cap_s_per_min`, `last_chance_sand_s`, `curse_floor_s`. Reszta tej tabeli – przy kamieniu systemu-właściciela (przegląd: `klepsydra.md`).

### 4.2 Maszyny, budowa, części, kryształy

| Stat | Typ | Domyślnie | Zakres | Kto czyta | Źródła zmian |
| --- | --- | --- | --- | --- | --- |
| `slots_start` | int | 4 | 1–12 | `FloorSystem` | Fifth Slot +1 |
| `slots_total` | int | = `slots_start` + dodatki | do 15 | `FloorSystem` | perki; **Klucz użyty jako `slot` +1** (D1 – może przekroczyć limit perków, nie 15 miejsc posadzki) |
| `max_machines` | int | 15 | stałe | `FloorSystem` | M1 |
| `scrap_start` | int | 0 | 0–20 | `Inventory` | Scrap Stash +6 |
| `crystal_start_quartz` | int | 0 | 0–3 | `Inventory` | Quartz Seed +1 (tag `machines_only`) |
| `salvage_return_pct` | float | 0.5 | 0–1 | `BuildSystem` | Careful Hands 0.75 |
| `machine_cycle_mult` | float | 1.0 | 0.5–1.5 | `MachineSystem` | drzewko SPEED, Pact of Hours ×0.85, Naoliwione Tryby ×0.8 (0:20), Szał ×0.5 (jedna Maszyna, 0:30) |
| `machine_cycle_mult_verdict` / `_penance` / `_trial` | float | 1.0 | 0.5–1.5 | `MachineSystem` | Ostrzałka (Wyrok ×0.75), Kajdany „Tępe Ostrza” ×1.3 |
| `machine_cooldown_s` | float | 1.0 | 0.25–3 | `MachineSystem` | drzewko COOLDOWN |
| `double_cycle_chance_pct` | float | 0 | 0–0.15 | `MachineSystem` | drzewko DOUBLE |
| `build_cost_mult_verdict` / `_penance` / `_trial` | float | 1.0 | 0.7–1.3 | `BuildSystem` | Rzeźnik 0.85/1.15, Pokutnik 1.15/0.85 |
| `build_sand_mult` (kanon nazwy; dawne `build_cost_sand_mult` = to samo pole) | float | 1.0 | 0.6–1.5 | `BuildSystem` | **Warsztat otwarty ×0.85 (D14b)**, Palec ×1.25 (składają się mnożąco), drzewko BUILD (−s przez `build_cost_sand_add_s`) |
| `build_cost_sand_add_s` | float | 0 | −30–0 | `BuildSystem` | drzewko BUILD |
| `manual_action_time_mult` | float | 1.0 | 0.8–1.5 | `MachineSystem` | **nieużywany** – dźwignia zawsze 1,0 (D158, D160); dawny minus Zegarmistrza „ręczne akcje 20% wolniej” wycofany, minus = `helper_upkeep_mult_executioner` ×3 (`characters.clockmaker_upkeep_mult`, Q-215) |
| `start_helper` | enum | none | none/executioner/confessor | `HelperSystem` | Zegarmistrz `executioner` przy Maszynie startowej Skrzynia Kluczy (D22, D22b) – stat nie powstał, plus Zegarmistrza to efekt `start_with_helper {class: executioner}` (`perki/03`) |
| `crystal_find_mult` | float | 1.0 | 1.0–1.5 | `AlembicSystem` | drzewko CRYSTAL FIND (D3, liczby robocze) |

### 4.3 Schematy i Zaplecze

| Stat | Typ | Domyślnie | Zakres | Kto czyta | Źródła zmian |
| --- | --- | --- | --- | --- | --- |
| `schematic_cost_currency_mult` | float | 1.0 | 0.7–1.3 | `SchematicSystem` | Cheaper Ink 0.85 |
| `schematic_goal_tier2_met_family` | enum | none | verdict/penance/trial | `SchematicSystem` | Remembered Drawing |
| `schematic_goal_tier2_progress_add` | int | 0 | 0–10 | `SchematicSystem` | Torn Corner +10 dla rodziny z `Meta.last_life_top_family` (cel tier II = 30 – D5b; ROBOCZE) |
| `schematic_offer_reroll_cost_years` | int | 3 | 1–10 | `SchematicSystem` | L3 |
| `all_prices_mult` | float | 1.0 | 0.8–1.5 | wszystkie sklepy | Kajdany „Lichwa” 1.25, Demon Pamięta 1.25 (1:00) |
| `backroom_upgrade_price_mult` | float | 1.0 | 0.7–1.3 | `BackroomSystem` | Master's Workshop 0.7 (ROBOCZE) |
| `room_scrapyard_built_at_start` | bool | false | – | `BackroomSystem` | Master's Workshop |
| ~~`room_chapel_open_at_start`~~ | – | usunięty (D249) | – | – | Chapel Key używa teraz `sacrifice_first_sand_mult` |
| `room_workshop_open_at_start` | bool | false | – | `BackroomSystem` | (kandydat, Z4) |
| `workshop_build_sand_mult` | float | 0.85 | 0.7–0.95 | `BackroomSystem` → nakłada na `build_sand_mult` po otwarciu Warsztatu | Warsztat: koszt budowy Maszyn w piasku −15% do końca życia (D14b); zastępuje `workshop_scrap_per_min` |
| `scrapyard_scrap_per_min` | float | 5 | 1–10 | `BackroomSystem` | – |
| `hooks_start` / `hooks_max` | int | 2 / 5 | – | `HooksSystem` | Z1 |
| `trophy_hook_bonus_pct` | float | 0.05 | 0.05–0.1 | `LootSystem` | Z1 |
| `trophy_tray_max` | int | 4 | – | `HooksSystem` | Z1 |
| `trophy_burn_sand_s` | float | 20 | – | `HooksSystem` | Z1 |

### 4.4 Ofiary i Zsyp

| Stat | Typ | Domyślnie | Zakres | Kto czyta | Źródła zmian |
| --- | --- | --- | --- | --- | --- |
| `rings_start` | int | 4 | 2–8 | `ChuteSystem` | Longer Queue +1, Pact of the Flock −1 (drzewko Maszyny nie dodaje pierścieni – D220; pierścienie kuje się w Ladzie) |
| `wave_size` | int | 2 | 1–4 | `ChuteSystem` | Tłum |
| `wave_interval_s` | float | 15 | 5–30 | `ChuteSystem` | O1 |
| `wave_interval_mult` | float | 1.0 | 0.5–1.5 | `ChuteSystem` | Open Door ×0.85, Pact of Flesh ×0.8, Tłum/Sito (mnożą się), drzewko WAVES |
| `valuation_mult` | float | 1.0 | 0.5–2.0 | `LootSystem` | Tłum (niżej), Sito (wyżej), postęp życia ×1.25 / 5 min |
| `valuation_mult_masked` | float | 1.0 | 1.0–1.5 | `LootSystem` | Richer Damned 1.2 (`mask`, `sack`) |
| `rare_chance_add` | float | 0 | 0–0.1 | `ChuteSystem` | Sito |
| `marked_chance_pct` | float | 0.06 | 0–0.15 | `ChuteSystem` | O6, Krąg VI ×0.75 |
| `heavy_weight_add` / `light_weight_add` | float | 0 | 0–0.1 | `ChuteSystem` | poza MVP (Heavy Hearts, Penitent Queue) |
| ~~`sin_match_bonus_pct`~~ | – | – | – | – | **usunięty (D206/D218, 14.11)** – grzechy wycofane z gry; żaden perk ani węzeł go nie używał |

### 4.5 Krew, Dusze, Passa, Próby

| Stat | Typ | Domyślnie | Zakres | Kto czyta | Źródła zmian |
| --- | --- | --- | --- | --- | --- |
| `blood_mult` | float | 1.0 | 0.5–2.0 | `LootSystem` | drzewko BLOOD, Haki (+0.05 każdy), Kat +0.15 (swoja Maszyna), Pełna Garść, Rzeźnicki Hak |
| `blood_mult_verdict` | float | 1.0 | 0.5–1.5 | `LootSystem` | Kajdany „Wyschnięte Żyły” 0.75 |
| `souls_mult` | float | 1.0 | 0.5–2.0 | `LootSystem` | drzewko SOULS |
| `souls_mult_penance` | float | 1.0 | 0.5–1.5 | `LootSystem` | Żałobny Welon 1.1 (×2 z klauzulą) |
| `trial_loot_mult` | float | 2.0 | 1.5–3 | `LootSystem` | K1; Kajdany Krzywy Bęben ROBOCZE 1.6 (`perki/03`) – rozjazd z `mechaniki/11` (`extra_loot_add` −10), do ujednolicenia po D9; Dwie Strony Monety ×2; Ostatnia Próba ×3 Krwi |
| `streak_window_s` | float | 8.0 | 2–10 | `StreakSystem` | Ucho ×0,75 → 6 s (D74) |
| `streak_step_pct` / `streak_max_pct` | float | 0.05 / 1.0 | – | `StreakSystem` | K2 |
| `streak_frozen` | bool (timed) | false | – | `StreakSystem` | Gorąca Passa (0:30) |
| `trial_survive_add` | float (pkt) | 0 | −30–+30 | `TrialSystem` | Spowiednik +10, Kat −10 (jego Maszyna; D16), Kwarc +10, Łaska Prób +5, Hazardzista w Chórze +5, Łaska (Lada) +20 (0:30), Łut Szczęścia +20 (1 Próba), Zatwardziałość −20 (3 Próby) (tag Grzech +20 usunięty – D218; Kajdany „Twarde Serca” −10 usunięte – D31) |
| `trial_survive_cap` | float | 0.95 | stałe | `TrialSystem` | nigdy nie zmieniany perkiem |
| `trial_survive_floor` | float | 1.0 | 0.3–1.0 | `TrialSystem` | Ostatnie Kajdany „Głusi Grzesznicy” 0.40 |
| `trial_fixed_chance` | float | −1 (brak) | 0–1 | `TrialSystem` | Dwie Strony Monety 0.5 (3 Próby) |
| `trophy_chance_add` | float (pkt) | 0 | 0–30 (pkt) | `LootSystem` | Kat w Próbie +10, drzewko TROPHY % (D3) |
| `survivor_chance_add` | float (pkt) | 0 | 0–30 (pkt) | `SurvivorSystem` | Mercy Ledger +10, Hazardzista (postać) +5, drzewko SURVIVOR % (D3) |
| `survivor_chance_mult` | float | 1.0 | 1–2 | `SurvivorSystem` | Pact of the Flock ×1.5, Opal (Próba) ×2 |
| `survivor_chance_cap` | float | 0.90 | stałe | `SurvivorSystem` | twardy limit |

### 4.6 Ocaleni, Chór, Alembik, pomocnicy

| Stat | Typ | Domyślnie | Zakres | Kto czyta | Źródła zmian |
| --- | --- | --- | --- | --- | --- |
| `choir_slots_start` | int | 3 | 2–7 | `ChoirSystem` | Ciepły Chór (d. Ciepła Cela) +1 |
| `choir_special_slots_start` | int | 1 | 1–3 | `ChoirSystem` | przyszłe perki |
| `choir_income_per_member` | float | 5 | – | `ChoirSystem` | P2 (Niewinny 15) |
| `choir_tick_s` | float | 20 | – | `ChoirSystem` | P2 |
| `choir_income_mult` | float | 1.0 | 0.5–1.5 | `ChoirSystem` | Kajdany „Zimny Chór” (d. Zimne Cele) 0.7 |
| `alembic_time_mult` | float | 1.0 | 0.5–1.0 | `AlembicSystem` | drzewko ALEMBIC TIME |
| `alembic_cauldrons_start` | int | 1 | 1–3 | `AlembicSystem` | P3 |
| `recruit_cost_sand_s` | float | 15 | 0–30 | `HelperSystem` | P4 |
| `recruit_cost_mult` | float | 1.0 | 0–1.5 | `HelperSystem` | Quick Recruit 0.8, Szczerość 0.8, Kapłan w Chórze 0 |
| `survivor_auto_choir_delay_s` | float | 15 | 5–30 | `SurvivorSystem` | P1 |
| `helper_slots_start` | int | 2 | 1–4 | `HelperSystem` | Third Hand +1, Dłoń −1 |
| `helper_speed_mult` | float | 1.0 | 0.5–1.5 | `HelperSystem` | dźwignia techniczna (tylko `fetch_s` > 0 z `--override`) – zawartość jej nie używa (D224) |
| `helper_machine_speed_mult` | float | 1.0 | 0.5–2.0 | `MachineSystem.speed` | D224: tempo Maszyny z aktywnym pomocnikiem – Steady Hand 1.1, drzewko HELPER SPEED (+30%), `hook_rg_1` +3% |
| ~~`helper_speed_mult_executioner` / `_confessor`~~ | – | – | – | – | usunięte (D224); Kajdany Głuchy Kat / Ślepy Spowiednik od P-059 A = utrzymanie ×2 (`helper_upkeep_mult_<klasa>`) |
| `helper_upkeep_blood_per_30s` | float | 5 | 0–10 | `HelperSystem` | P6 |
| `hire_cost_mult` | float | 1.0 | 0.7–1.5 | `DemonCounter` | – |
| `helper_carryover` | bool | false | – | `Meta` → `HelperSystem` | One Stays |
| `start_helper_class` | enum | none | executioner/confessor | `HelperSystem` | Pact of the Flock |
| `helpers_disabled` | bool | false | – | `HelperSystem` | Ostatnie Kajdany „Bunt” |

### 4.7 Koperty, Ręka, Lada, Lata

| Stat | Typ | Domyślnie | Zakres | Kto czyta | Źródła zmian |
| --- | --- | --- | --- | --- | --- |
| `envelope_price_blood_mult` | float | 1.0 | 0.7–1.5 | `EnvelopeShop` | Cheap Envelopes 0.9, Pact of the Flock 1.25 |
| `envelope_next_price_mult` | float | 1.0 | 1–2 | `EnvelopeShop` | Zdzierstwo (karta `usury`, PRICE GOUGE – Q-186) 1.5 na następną |
| `envelope_bad_add` | int | 0 | 0–1 | `EnvelopeSystem` | Kajdany „Fałszywe Koperty” +1 |
| `envelope_reroll_uses` | int | 0 | 0–1 | `EnvelopeSystem` | Free Reroll 1 |
| `black_first_safe` | bool | false | – | `EnvelopeSystem` | Wax Seal |
| `envelopes_disabled` | bool | false | – | `EnvelopeShop` | Ostatnie Kajdany „Demon nie gra” |
| `hand_slots` | int | 2 | 2–3 | `HandSystem` | Deeper Pockets +1 (max 3, D18) |
| `years_price_mult` | float | 1.0 | 1–1.5 | `YearsSystem` | Krąg VI 1.25 |
| `years_on_marked_kill` | int | 4 | 2–6 | `YearsSystem` | O6 |
| `years_drain_per_2min` | int | 0 | 0–5 | `YearsSystem` | Kajdany „Złodziej Lat” 2 |
| `scars_mult` | float | 1.0 | 1.0–1.5 | `Meta` | **brak w MVP** (zasada 8 skilla: meta ostrożnie) |

---

## 5. Katalog efektów (`data/effects_catalog.json`)

### 5.1 Typy

Kolumna „Typ” to **semantyka** (jak projektant myśli o efekcie). W danych (`effects: [{"type": …}]`) obowiązuje **id z `data/effects_catalog.json`** (D44 – typy zatwierdza Mechanik); nazwy z tej tabeli są aliasami. Uzgodnione w M1 (Q-012, Q-026). Status: ✓ = `implemented`, P = `planned` w katalogu, – = brak wpisu (prośba Q-029, kamień wg pliku kamienia).

| Typ | Pola | Działa | Id w katalogu (status, kamień) | Przykład (format danych) |
| --- | --- | --- | --- | --- |
| `add` | `stat`, `value: float` | do końca życia (perk, Łaska, postać) | `stat_mod` `op: add` (✓ M1) | `{"type":"stat_mod","stat":"start_sand","op":"add","value":30}` |
| `mult` | `stat`, `value: float` | jw. | `stat_mod` `op: mult` (✓ M1; odchylenia sumowane – 5.3) | `{"type":"stat_mod","stat":"sand_rate_mult","op":"mult","value":0.95}` |
| `flag` | `flag: StringName`, `value: bool` | jw.; tylko `max_level: 1` | `flag_set` (– M3) | `{"type":"flag_set","flag":"room_chapel_open_at_start","value":true}` |
| `grant_on_life_start` | `item: StringName`, `count: int`, `tags[]` | przy `life_started` | `add_scrap_start` (– M3), `add_crystal_start` (– M4), `start_with_helper` / `start_helper` (– M6/M11). Piasek na start = `stat_mod start_sand`, nie osobny typ | `{"type":"add_crystal_start","crystal":"quartz","machines_only":true}` |
| `instant` | `resource`, `value` | natychmiast (karty) | sand: `add_sand_instant` (✓ M1; ujemny = floor `curse_floor_s`); blood/souls/scrap/crystal: `add_blood`, `add_souls`, `add_scrap`, `add_crystal` (– M8); years: `add_years` (– M7/M8) | `{"type":"add_sand_instant","value":30}` |
| `timed` | `stat`, `op: add/mult`, `value`, `duration_s` | przez czas; licznik stoi w pauzie (E6) | `stat_mod` + `duration_s` (✓ M1); skrót `sand_rate_mult_timed` (P M8) | `{"type":"stat_mod","stat":"sand_rate_mult","op":"mult","value":2.0,"duration_s":15}` |
| zatrzymanie piasku | `duration_s` | piasek stoi, Maszyny i fale pracują, Lata stoją (D54); **nie** pauza, **nie** `sand_rate_mult` ×0 | `stop_sand_timed` (P M8) → `Hourglass.stop_for_ticks` | `{"type":"stop_sand_timed","duration_s":45}` |
| `charges` | `stat`, `op`, `value`, `charges: int`, `event_filter` | na następne N pasujących zdarzeń | `stat_mod` + `charges` (– M8) i typy `next_n_*`, `next_trial_points` (P M2 / ✓ M8) | Rzeźnicki Hak: `blood_mult_verdict` ×1.5, 5× `victim_killed{family=verdict}` |
| `once_per_life` | `trigger: event`, `effect: {…}`, `uses: int` | raz (lub `uses`) na życie | Borrowed Minute: `extra_life_minute_once` (P M3; hak `LifeSystem.before_death`); ogólny `once_per_life` (– M3) | `{"type":"extra_life_minute_once","value":60}` |
| `trigger` | `event`, `effect`, `condition` (opcjonalnie), `cooldown_s` | przy każdym zdarzeniu | `event_hook` (– M3) | Clockwork Heart: `{"type":"event_hook","event":"machine_built","effect":{"type":"add_sand_instant","value":10}}` |
| `delayed` | `delay_s`, `effect` | po czasie (Pożyczka u Demona) | `delayed` (– M8; kamień M8 ma tylko `pact:demons_loan`) | `{"type":"delayed","delay_s":180,"effect":{"type":"add_sand_instant","value":-150}}` |
| `set` | `stat`, `value` | nadpisanie (Dwie Strony Monety, Ostatnie Kajdany) | `set` (– M8/M9; kamień M8: `pact:two_faced_coin`) | `{"type":"set","stat":"trial_fixed_chance","value":0.5}` + `charges` |

Zdarzenia (czas przeszły, `EventBus`; nazwy M1 wg `mechaniki/API.md`): `life_started`, `life_settled`, `wave_dropped`, `victim_placed`, `victim_killed{family,tier,weight}` (pole `sin` usunięte – D218), `victim_spared`, `survivor_created`, `survivor_decided{choice}`, `machine_built`, `machine_salvaged`, `schematic_bought`, `envelope_opened{kind}`, `card_played`, `trophy_gained`, `trophy_hung`, `trophy_burnt`, `helper_recruited`, `helper_hired`, `sand_out` (d. `sand_reached_zero`), `alarm_started` / `alarm_ended` (d. `alarm_entered`), `sand_added`, `sand_removed`, `effect_added` / `effect_removed`, `anxiety_stage{n}`, `scar_found{amount,source}`, `body_part_given{part}`.

### 5.2 Zasady składania

- Perk/karta = lista efektów. Każdy efekt odnosi się do **jednego** statu.
- Zdarzenie `once_per_life` ma licznik w `LifeState.once_used[]`, zerowany na `life_started`.
- `timed` i `charges` z **tej samej karty** odświeżają licznik, nie sumują się (E6). Z **różnych** źródeł – sumują się wg 5.3.
- Każdy aktywny `timed`/`charges`/`blessing`/`pact`/`shackle`/`sacrifice` ma swój `EffectChip` w HUD (patrz `03_…` §8).

### 5.3 Wzór wyliczenia statu (jednoznaczny, dla mechanika i Analityka)

```
value(stat) = (base + Σ add) × (1 + Σ pct_bonus) × Π layer_mult
```

- `base` – z `data/stats.json` (lub `CharacterDef`, jeśli nadpisuje).
- `Σ add` – wszystkie efekty `add` (perki, Łaski, drzewko, Kajdany, kary).
- `Σ pct_bonus` – wszystkie efekty `mult` zamienione na odchylenie od 1 (×0.95 → −0.05, ×1.2 → +0.2) **dodane do siebie** (E6: „mnożniki się dodają”). Dotyczy to też Haków (+0.05 każdy), Kata (+0.15), Passy (+0.05 × stopień), Granatu (+0.5), stałej premii Maszyny (`loot_bonus_pct`, np. Żelazna Panna +0.07 – D218, zamiast dopasowania grzechu +0.5).
- `Π layer_mult` – tylko mnożniki **warstwowe**, wymienione z nazwy: Próba ×2 (`trial_loot_mult`), postęp życia ×1.25 co 5 min, Tłum × Sito (O2: „mnożniki się mnożą”), Niewinny/Szczególny czas pracy ×1.5/×2.
- Wynik przycinany do `min`/`max` statu z rejestru; `*_cap` są poza wzorem i obowiązują zawsze.
- Przykład Krwi (po D218 – bez Grzechu): Ciężki (15) w Żelaznej Pannie (premia +0.07), 2 Haki, Kat, Passa 4 stopnie, 7. minuta: `15 × (1 + 0.07 + 0.10 + 0.15 + 0.20) × 1.25 = 28.5` → zaokrąglenie do 5 wg `resolve.round_to` / `round_mode` (przed D218: `15 × (1 + 0.5 + …) = 36.6 → 35`). Łup Maszyny (`loot_mult` ×1.6) w przykładzie pominięty jak wcześniej.

---

## 6. Format danych

### 6.1 `PerkDef` (`data/perks/<id>.tres`, `class_name PerkDef extends Resource`; źródło prawdy: `scripts/resources/perk_def.gd`)

```gdscript
@export var id: StringName                 # "sand_reserve" (w kodzie i logach: perk.sand_reserve)
@export var branch: StringName             # hourglass | machines | draftsman | victims | helpers | gamble | junction | pact | capstone
@export var tier: int                      # 1–4 w gałęzi; 0 dla zbiegu/Paktu/szczytu
@export var name_key: String               # PERK_SAND_RESERVE_NAME  (EN "Sand Reserve")
@export var desc_key: String               # PERK_SAND_RESERVE_DESC
@export var base_cost: int                 # Blizny; cena w grze = base_cost + Meta.perks_owned.size()
@export var requires: Array[StringName]    # id perków
@export var requires_any: int = 0          # Druga Szansa: 2 (dowolne 2 z requires)
@export var effects: Array[Dictionary]     # efekty z katalogu (sekcja 5)
@export var price_effects: Array[Dictionary]  # tylko Pakty: cena działająca zawsze (od Kręgu V tylko gdy id == Meta.active_pact – wybór na ScreenPactChoice, D13b)
@export var icon_id: StringName            # icon_perk_<id> – ikona 24×24 z data/assets.json
@export var pos: Vector2                   # px świata drzewa 720×700 (na ekranie ×3); dana, grafik może korygować
@export var shape: StringName              # circle | octagon | diamond | pact | capstone
@export var status: StringName             # implemented | waiting_for_effect | placeholder
@export var effect_milestone: String       # kamień, w którym efekt zacznie działać (tylko waiting_for_effect, np. "M6")
@export var note: String                   # źródło, faza gry, # ROBOCZE
```

Zapis meta: `Meta.perks_owned: Array[StringName]`, `Meta.perks_paid: Dictionary[StringName,int]` (`user://save.json`). Reset: `scars += sum(perks_paid.values())`, oba puste. Szczegóły w `01_drzewo_blizn.md` §6.

### 6.2 `MachineNodeDef` (`data/upgrade_nodes/<id>.tres`) – patrz `02_drzewko_maszyny.md` §6.

### 6.3 `FateCardDef` (`data/fate_cards/<id>.tres`)

Pola: `id`, `name_key` (EN na karcie), `kind` (`time|parts|crystal|currency|boon|blessing|summon|pact|key|years|curse`), `rarity 1–7`, `timing` (`instant|hand|life`), `effects[]`, `duration_s` albo `charges`, `pool_tags[]` (`grey|red|ash|black|fine_print`), `is_bad`, `clause_ok`, `clause_effects[]` (kara klauzuli), `max_per_life` (Łaski: 2), `art`. Katalog 48 kart w `../mechaniki/10_koperty_i_karty.md`; modyfikatory z kart zebrane w `03_…`.

### 6.4 `CharacterDef` (`data/characters/<id>.tres`)

`id`, `start_machine: StringName`, `modifiers: Array[Dictionary]` (efekty `add`/`mult`/`flag` z katalogu – dokładnie 1 plus i 1 minus poza Skazańcem), `unlock {lives:int, goal:StringName, mode: any|all}`, `background`, `portrait`. Walidator pilnuje liczby modyfikatorów (H2).

---

## 7. Co sprawdza Analityk przy każdej partii zawartości

- Każdy stat w danych istnieje w `stats.json`, mieści się w zakresie, a `*_cap` nie jest nigdzie zmieniany.
- Suma wszystkich źródeł `trial_survive_add` w najkorzystniejszym buildzie (Spowiednik 10 + Kwarc 10 + Łaska Prób 2×5 + Hazardzista 5 + Łaska 20 = +55 pkt (Grzech +20 usunięty – D218) na bazie 60% tier III) uderza w `cap` 0.95 – OK, bo cap jest twardy; zgłosić, jeśli build osiąga cap **bez** wzmocnień na czas.
- `wave_interval_mult` po złożeniu (Open Door × Pact of Flesh × Tłum IV) nie schodzi poniżej 0.5 (fala co 7,5 s) – inaczej posadzka się zapycha bez kary (O1), co jest nieszkodliwe, ale bezużyteczne.
- Żaden pojedynczy perk poziomu 1 > +60% długości życia; żaden styl > 60% wygranych symulacji (D7).
