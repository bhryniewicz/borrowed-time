# M3 – Śmierć, Blizny, Drzewo Blizn

**Szacunek:** 2 dni · **Gałąź:** `m03-blizny` · **Zależy od:** M2 · **Test z autorem:** **#2 (30 min)** – po tym kamieniu jest **pionowy wycinek**

---

## 1. Cel

Zamknięcie pętli meta: piasek się kończy → `LifeSystem` rozlicza życie (Blizny za przeżyty czas i zebrane Lata – Lata w M3 = 0, więc wzór działa tylko na minutach + premiach) → `ScreenLifeSummary` (czerwone tło, latające klepsydry, źródła Blizn, saldo, 4 kafelki) → `ScreenScarTree` (pełnoekranowa mapa do przeciągania, 6 gałęzi promieniście, 34 perki z danych, zbiegi, Pakty, Druga Szansa, tooltipy, reset darmowy, +1 za każdy wyryty) → `BEGIN LIFE n` → nowe życie z perkami nałożonymi przez `EffectSystem`. `Meta`/`Save` trwałe. Po M3 autor gra trzy życia z rzędu i widzi, że perki działają.

## 2. Zakres

**Wchodzi:**
- `LifeSystem` pełny: `before_death()` hook (Borrowed Minute: raz na życie +1:00 przy 0:00 – perk z Drzewa Blizn, więc działa od M3), rozliczenie `summary` (czas, minuty, zabici, ocaleni, Ocaleni, Maszyny, Próby wygrane, premie „pierwszy raz w tym życiu”, Blizny znalezione `+1`, suma), `Meta.scars += gained`, `Meta.totals`, `Meta.machines_known` (sylwetki w drzewku M5), `life_settled`, kolejność ekranów: `[CharacterUnlock ×n – M11] → LifeSummary → (ScarTree) → start_life`.
- `ScarTreeSystem`: zakup (`base_cost + perks_owned.size()`), warunki (`requires` all / `requires_any` n), reset całego drzewa z pełnym zwrotem (`perks_paid`), Pakt: efekt + cena zawsze (od Kręgu V jeden aktywny – pole `Meta.active_pact`, UI w M11), Druga Szansa.
- `PerkDef` + **34 perki jako dane** (`data/perks/*.tres`) z efektami z katalogu – te, których efekt nie jest jeszcze zaimplementowany, mają `status: waiting_for_effect` i w drzewie są widoczne, kupowalne, ale z plakietką `NOT YET` w tooltipie (**ROBOCZE**: lepiej niż ukrywać – gracz widzi plan; decyzja do potwierdzenia).
- `EffectSystem` dojrzały: `apply_perks()` na start życia (stat_mod z `source = perk:<id>`), `apply_once` efekty startowe (`add_sand_start`, `add_scrap_start`, `add_crystal_start` – M4, `start_with_helper` – M6), hooki zdarzeniowe (`on_machine_built → add_sand 10s` Clockwork Heart).
- `ScreenLifeSummary` i `ScreenScarTree` wg makiet HD (Perki §2–3, §6).
- `Save`: zapis po `life_settled`, przy zakupie perka, przy resecie, przy wyjściu; wczytanie na starcie; `Meta.schema_version` 2 (perki).
- Blizny w trakcie życia: zdarzenie `scar_found(amount, source)` + krótki `+1` nad miejscem (bez licznika w HUD, B4). **D6: bardzo rzadko** – źródła docelowe to spalenie specjalnego Trofeum (M7) i wynik Alembiku Onyks/Opal (M6), liczby ROBOCZE; w M3 systemów jeszcze nie ma, więc `balance.json → life.scar_sources` zostaje **pusty** (hook i UI gotowe, test na fixture). Wzór Blizn za życie dobiera **Analityk po M3** (D6) – w M3 wzór roboczy `minuty × 1 + lata × 0,5 + premie`.
- Debug: F6 „zakończ życie z rozliczeniem”, F7 +50 Blizn (debug build).
- Akcje: `buy_perk`, `reset_tree`, `begin_life`, `open_scar_tree`, `close_scar_tree`; snapshot `meta.perks_owned`, `scars`.
- Headless: `--lives=N` przechodzi przez rozliczenie; bot ma `on_life_settled()` z prostą strategią zakupu perków (profil: `krwawy` kupuje Klepsydra→Maszyny→Ofiary, `duszny` Klepsydra→Pomocnicy→Kreślarz).

**NIE wchodzi:** Lata (M9 – w podsumowaniu wiersz `YEARS` ukryty), postacie i plansza odblokowania (M11), Ostatnia Szansa (M9), efekty perków, których systemów nie ma (Torn Corner, Remembered Drawing, Cheaper Ink – M5; Quick Conversion, Steady Hand, One Stays, Third Hand, Mercy Ledger, Pact of the Flock – M6; Cheap Envelopes, Deeper Pockets, Free Reroll, Wax Seal – M8; Chapel Key, Master's Workshop – M4; Quartz Seed – M4; Pact of Flesh – M2 częściowo (dusza za zabójstwo – można), Pact of Hours – częściowo), Druga Szansa (M9), wybór aktywnego Paktu – ekran `ScreenPactChoice` (M11, D13), ikony docelowe (makieta ma 41 ikon `ICON24` – używamy ich), animacja ostrza przy wyryciu (później).

## 3. Zależności

M2 (działające życie z łupem). Makiety: `ScreenLifeSummary.html`, `ScreenScarTree.html` (HD, koncept), ikony 24×24 z makiety (`ICON24`), `Resources/scar`, `hourglass`.

## 4. Mechaniki

- `../DECYZJE.md`: F6, B1–B6, D2/D17 (4 węzły wolne), D17b (projektant perków zapisuje 4 zamienniki od razu do danych, bez pokazywania kandydatów), D18 (Deeper Pockets), D20 (Pact of Flesh +5/+5), D6 (wzór Blizn – Analityk po M3), 2.7 S5 (perki nie odblokowują schematów), 3 „Nawrócenie” (Quick Conversion → koszt rekrutacji), L5 (aktywny Pakt od Kręgu V).
- `../mechaniki/00_przeglad_petla_gry.md` (koniec życia, Blizny), `../perki/01_drzewo_blizn.md` (34 perki) – istnieją, mechanik uzupełnia (w repo: `docs/mechaniki/00_przeglad_petla_gry.md`) (z `Perki_Drzewo_Blizn.md` §1, §4, §7 + D6).

## 5. Pliki do utworzenia / zmiany

| Ścieżka | Zawartość |
| --- | --- |
| `scripts/resources/perk_def.gd` | `class_name PerkDef`: `id`, `name_key`, `desc_key`, `branch` (hourglass/machines/draftsman/victims/helpers/gamble/junction/pact/capstone), `tier` (1–4, zbieg 0, pakt 0), `base_cost: int`, `requires: Array[StringName]`, `requires_any: int` (0 = wszystkie), `effects: Array[Dictionary]` (`[{effect:"stat_mod", stat:"start_sand", kind:"add", value:30}]`), `price_effects: Array[Dictionary]` (Pakty), `icon: Texture2D`, `pos: Vector2` (px świata drzewa 720×700), `shape` (circle/octagon/diamond/pact/capstone), `status` (implemented/waiting_for_effect), `note` |
| `data/perks/*.tres` (34) | §6 |
| `scripts/systems/scar_tree_system.gd` | `class_name ScarTreeSystem`; `price(id) -> int` = `def.base_cost + Meta.perks_owned.size()`; `can_buy(id) -> {ok, why}` (`owned`, `locked` (requires), `no_scars`); `buy(id)`: `Meta.scars -= price; perks_owned.append; perks_paid[id] = price; Save.save_meta(); emit perk_carved {id, price}`; `reset()`: `Meta.scars += sum(perks_paid.values()); clear; emit tree_reset {count, refund}`; `is_unlocked(id)` (requires spełnione: all albo ≥ requires_any); `state(id) -> StringName` (carved/open/poor/locked); `active_pacts() -> Array` (Krąg < V: wszystkie wyryte; ≥ V: `[Meta.active_pact]`) |
| `scripts/systems/effect_system.gd` (zmiana) | `apply_life_start()`: dla każdego perka z `perks_owned` (i aktywnych Paktów + ich `price_effects`) → `apply_effect(e, source)`; typy: `stat_mod` (do `StatLayer`), `add_sand_start`, `add_scrap_start`, `flag_set` (`sin_hidden=false`…), `event_hook` (rejestruje `{event, effect}` w słowniku hooków; `on_event(name, payload)` wołane przez `EventBus` connect w `_init`), `once_per_life` (Borrowed Minute: `extra_life_minute_once` → `LifeSystem.before_death` sprawdza flagę); `remove_all(source_prefix)`; `has_flag(f)` |
| `scripts/systems/life_system.gd` (zmiana) | `before_death() -> bool`: iteruje hooki `&"before_death"` (Borrowed Minute → `Hourglass.add_sand(60 s)`, oznacz zużyte, emit `borrowed_minute_used`; M9: Ostatnia Szansa); `settle()`: `summary = {life, time_s, minutes, kills, spared, survivors, machines_built, trials_won, trials_total, first_bonuses: [...], scars_found, scars_time, scars_years (0), scars_bonus, scars_total, scars_before, scars_after}`; `Meta.scars += total; Meta.lives_played += 1; Meta.totals.*`; `Meta.machines_known` ∪ zbudowane; `Save.save_meta()`; `emit life_settled(summary)`; `ScreenRouter` (UI) reaguje: `show(&"life_summary", summary)`; `scar_sources`: hooki na `trial_resolved(survived && first)`, `survivor_appeared(first)`, `victim_died(kills==10)`, `tick_1s(life_time % 300 == 0)` → `Run.scars_found += 1`, emit `scar_found {amount, source, pos_hint}` |
| `scripts/autoload/meta.gd` (zmiana) | `perks_owned`, `perks_paid`, `active_pact`, `machines_known`, `totals {kills, spared, survivors, lives, time_s, trials_won}`, `best_life_s`; `SCHEMA_VERSION = 2`; migracja 1→2 (dodaje pola) |
| `scripts/autoload/game_api.gd` (zmiana) | akcje: `buy_perk {perk}`, `reset_tree`, `begin_life` (dostępne tylko w stanie `between_lives`), `open_scar_tree`, `close_scar_tree`; `state: StringName` (`&"in_life"`, `&"between_lives"`); `available_actions()` zależne od stanu; `start_life` = `begin_life`; bot: `BotBase.on_life_settled(summary)` domyślnie nic; profile kupują wg listy priorytetów z `sim/boty/<profil>.json → perk_priority` |
| `scenes/screens/life_summary/life_summary.tscn` + `.gd` | wg Perki §2: tło `blood` z ditherem `scab/ink` na brzegach, 3 warstwy klepsydr (`hourglass_rain.gd`: sylwetki `scab`, czarne, kolorowe ×2; obrót skokami 90°; 12 fps; przy `reduce_motion` stoi), ziarna; karta 1424×880 `void-2` ramka `scab/ink`: `LIFE n · ENDED`, `THE SAND RAN OUT` (64 px `alarm`, cień `scab`), `TIME SURVIVED 12:40`; lewa: demon (×3) + kwestia `DEMON_DEATH_n`; środek: „Where the scars came from” lista (ikona, opis, wartość): `12 minutes × 1`, `First survivor +1`, `Trials won 4 × 0.5`?? – **wzór ROBOCZE (D6 – Analityk po M3): `scars = floor(minutes × 1) + floor(years × 0.5) + premie + found`**; suma `alarm`; prawa: `+86`, `SCARS 34 > 120` (ramka `scab`), 4 kafelki (zabici `blood`, ocaleni `grace`, Ocaleni `grace-dark`, Maszyny `ash-light`); dół: `SCAR TREE · 120 to spend` (secondary), `BEGIN LIFE n` (primary) |
| `scenes/screens/scar_tree/scar_tree.tscn` + `.gd` | `Camera2D`-like przez `Control` z `position` świata 2160×2100 (720×700 ×3); przeciąganie myszą, strzałki, `C` środek, minimapa klik; tło: skóra `void/void-2` z ziarnem, kręgi poziomów `wall-seam` przerywane, tarcza zegara 60 kresek, dither do `ink` na zewnątrz; 6 znaków kierunku (klepsydra/zębatka/pióro/maska/kaptur/kość) przerywaną linią w ciemnym odcieniu gałęzi; węzły `perk_node.tscn` z `PerkDef.pos × 3`; linie `scar_line.gd` (wyryta: rana `scab` + rdzeń `blood` + blik `alarm` + obrys `ink` + szwy w kolorze gałęzi; otwarta: szew `flesh-dark`; zablokowana: kreski `panel`); górny pasek `< MENU`, tytuł, `PERKS n / 34`, saldo (`scab`), `RESET TREE`; dół: podpowiedzi + minimapa; tooltip 520 px `perk_tooltip.tscn`; okno resetu `KEEP` / `RESET ALL` z `10 perks · refund +114`; animacja wyrycia 0,5 s (rana dorasta – 10 klatek długości linii skokowo), błysk `bone`; `reduce_motion` → stan od razu; krew ograniczona → linia bez `blood` |
| `scenes/ui/components/perk_node.tscn` + `.gd` | kształt wg `shape`, stany (carved: pierścień `blood` + pierścień gałęzi; open: obrys `bone`, kropki, pigułka ceny; poor: obrys `flesh-dark`, cena `alarm`; locked: obrys `panel`), ikona ×2 (52 px) z przezroczystością 100/60/28/50% (jedyny wyjątek – `modulate.a`), zbieg: pierścień w 2 kolorach, Pakt: 8 kolców + obwódka `scab`; nazwy tylko Paktów i Drugiej Szansy; `hover` → poświata `bulb-glow` + tooltip; klik → `GameAPI.decide({id:"buy_perk", perk})` |
| `scenes/ui/components/perk_tooltip.tscn` | pasek gałęzi (1/2/3 kolory), ikona ×3, nazwa 32 px, rodzaj i poziom (`tier III · strong`, `junction · two paths meet`, `pact · three paths bound`), efekt `bone` 22/30, cena Paktu w ramce `scab` + nota o jednym aktywnym od Kręgu V, wymagania z kwadracikami, koszt `16 base + 10 carved = 26` + saldo, pasek akcji `CLICK TO CARVE` / `NEED n MORE SCARS` / `CARVED · YOURS FOREVER` / `REQUIRES …` / `NOT YET IN GAME` (waiting_for_effect); zawsze w ekranie |
| `scenes/ui/components/scar_pop.tscn` | `+1` nad miejscem zdarzenia (ikona Blizny 16 px + Label), 1 s, bez licznika w HUD |
| `scripts/ui/screen_router.gd` (zmiana) | stan `between_lives`: `life_summary` → `scar_tree` (pełny ekran, z powrotem do summary przez `< MENU`? – w M3 `< MENU` wraca do podsumowania; menu główne w M12) → `begin_life` → `cellar` |
| `assets/sprites/scar_tree/icons_24.png` (atlas 41 ikon z makiety `ICON24`), `signs_6.png` (znaki kierunku), `node_shapes.png` (koło/ośmiokąt/romb/pakt/capstone × stany), `clock_face.png`, `skin_tile.png`; `assets/sprites/life_summary/hourglass_rain_*.png` (3 warstwy), `grain.png`, `scar_32.png` | grafik (z makiety; ikony docelowe później) |
| `assets/anim/scar_tree/carve.tres` (rana dorasta 10 kl.), `assets/anim/life_summary/hourglass_tumble.tres` (4 kl. obrotu 90°) | animator |
| `data/balance.json` (zmiana) | `life: {scars_per_minute: 1.0, scars_per_year: 0.5, scar_sources: [{id:"first_trial_won", amount:1}, {id:"first_survivor", amount:1}, {id:"tenth_kill", amount:1}, {id:"every_5_min", amount:1}], first_bonuses: [{id:"first_survivor", scars:2}, {id:"no_wrong_currency", scars:2}, {id:"three_machines", scars:2}]}`, `scar_tree: {price_step_per_perk: 1, reset_cost: 0, second_chance_pacts: 2, one_active_pact_from_circle: 5}` – wszystko ROBOCZE, wzór dobiera Analityk po M3 (D6); `scar_sources` docelowo tylko Trofeum/Alembik |
| `data/stats.json` (zmiana) | dopisane staty pod perki (lista w §6) |
| `data/effects_catalog.json` (zmiana) | `implemented`: `stat_mod`, `add_sand_start`, `add_scrap_start`, `extra_life_minute_once`, `event_hook:machine_built→add_sand` (Clockwork Heart), `flag_set`; `planned` z właścicielem i kamieniem: reszta (patrz §6) |
| `data/tutorial.json` (zmiana) | `FIRST_SUMMARY` (na ekranie podsumowania – kwestia demona w lewej kolumnie, nie dymek), `FIRST_SCAR_TREE` („Carve wisely. Scars don't heal, but they do come back if you ask.”), `FIRST_PERK` (po pierwszym zakupie), `FIRST_SCAR_FOUND` (pierwsze `+1` w życiu) |
| `locale/strings.csv` (zmiana) | `PERK_<ID>_NAME/DESC` ×34 (EN z Perki §4, PL projektant), `UI_SCAR_TREE`, `UI_RESET_TREE`, `UI_KEEP`, `UI_RESET_ALL`, `UI_BEGIN_LIFE_FMT,BEGIN LIFE {n}`, `UI_TIME_SURVIVED`, `UI_SAND_RAN_OUT,THE SAND RAN OUT`, `UI_WHERE_SCARS`, `UI_CLICK_TO_CARVE`, `UI_NEED_MORE_FMT`, `UI_CARVED_FOREVER`, `UI_NOT_YET_IN_GAME`, `UI_PERKS_FMT,PERKS {n} / {max}`, `UI_REFUND_FMT,{n} perks · refund +{r}`, `SUMMARY_MINUTES,{m} minutes × {k}`, `SUMMARY_FOUND,Found in the cellar`, `DEMON_DEATH_1,"Three minutes. My cat lasted longer."`… ×5 wariantów losowanych z `Rng.stream(&"flavor")` |
| `tests/unit/test_scar_tree_system.gd`, `test_effect_system.gd` (rozszerzenie), `test_life_system.gd`, `test_meta_migration.gd`; `tests/sim/test_three_lives.gd` | §12 |
| `docs/mechaniki/00_przeglad_petla_gry.md`, `drzewo_blizn.md`, `API.md`; `docs/perki/01_drzewo_blizn.md` (projektant: tabela 34 perków ze statusem efektu) | spec |

## 6. Dane

**34 perki** (`data/perks/`), ceny bazowe z Perki §4; pole `effects` mapuje na staty/efekty. Status `implemented` w M3 oznaczono ✓, reszta `waiting_for_effect` z kamieniem:

| id | gałąź | tier | koszt | efekt (dane) | status |
| --- | --- | --- | --- | --- | --- |
| sand_reserve | hourglass | I | 4 | `stat_mod start_sand add 30` | ✓ |
| slow_grains | hourglass | II | 8 | `stat_mod sand_rate_mult mult 0.95` | ✓ |
| borrowed_minute | hourglass | III | 16 | `extra_life_minute_once 60` | ✓ |
| deep_reserve | hourglass | IV | 24 | `stat_mod start_sand add 60` | ✓ |
| fifth_slot | machines | I | 5 | `stat_mod slots_total add 1` | ✓ |
| scrap_stash | machines | II | 9 | `add_scrap_start 6` | ✓ |
| quartz_seed | machines | III | 16 | `add_crystal_start quartz 1 {machines_only}` | M4 |
| careful_hands | machines | IV | 24 | `stat_mod dismantle_refund set 0.75` | ✓ |
| draftsman_1 (d. kept_sketch – **USUNIĘTY D17**) | draftsman | I | 5 | węzeł wolny – **projektant perków wpisuje zamiennik od razu do danych w tym kamieniu** (D17b): nowe `id`, `effects`, teksty; do czasu wpisu `status: placeholder`, `effects: []` | – |
| torn_corner | draftsman | II | 9 | `schematic_goal_progress {family: last_life_most, amount: 3}` (ROBOCZE: strzępy nie istnieją → +3 do celu) | M5 |
| remembered_drawing | draftsman | III | 16 | `schematic_goal_met {tier:2, family: choice}` | M5 |
| cheaper_ink | draftsman | IV | 22 | `stat_mod schematic_cost_mult mult 0.85` | M5 |
| longer_queue | victims | I | 4 | `stat_mod rings_bonus add 1` | ✓ (ChuteSystem czyta stat) |
| victims_2 (d. sin_revealed – **USUNIĘTY D17**) | victims | II | 9 | węzeł wolny – zamiennik od razu do danych (D17b); do czasu wpisu `status: placeholder`, `effects: []` | – |
| richer_damned | victims | III | 16 | `stat_mod loot_mult_masked mult 1.2` (ofiary mask/sack) | ✓ |
| open_door | victims | IV | 24 | `stat_mod wave_interval_mult mult 0.85` | ✓ |
| quick_conversion | helpers | I | 5 | `stat_mod recruit_cost_mult mult 0.8` | M6 |
| steady_hand | helpers | II | 9 | `stat_mod helper_speed_mult mult 1.1` | M6 |
| one_stays | helpers | III | 38 | `carry_helper_next_life` | M6 |
| third_hand | helpers | IV | 26 | `stat_mod helper_slots add 1` | M6 |
| cheap_envelopes | gamble | I | 4 | `stat_mod envelope_blood_cost_mult mult 0.9` | M8 |
| deeper_pockets (zastępuje loaded_help – D18) | gamble | II | 9 | `stat_mod hand_slots add 1` (Ręka 2 → 3) | M8 |
| free_reroll | gamble | III | 16 | `envelope_reroll_per_life 1` | M8 |
| wax_seal | gamble | IV | 24 | `flag_set first_black_safe true` | M8 |
| clockwork_heart | junction | – | 28 | `event_hook machine_built → add_sand 10` | ✓ |
| masters_workshop | junction | – | 28 | `room_prebuilt scrapyard` + `stat_mod room_build_cost_mult mult 0.7` | M4 |
| chapel_key | junction | – | 30 | `room_open_start chapel` | M4 |
| mercy_ledger | junction | – | 28 | `stat_mod survivor_chance_add add 10` | ✓ |
| junction_helpers_gamble (d. demons_wager – **POZA MVP D2**) | junction | – | 28 | zbieg wolny – zamiennik od razu do danych (D17b; bez zakładów); do czasu wpisu `status: placeholder`, `effects: []` | – |
| junction_gamble_hourglass (d. double_or_nothing – **POZA MVP D2**) | junction | – | 28 | zbieg wolny – zamiennik od razu do danych (D17b; bez zakładów); do czasu wpisu `status: placeholder`, `effects: []` | – |
| pact_of_hours | pact | – | 60 | `event_hook machine_first_kill → stop_sand 15` + `stat_mod machine_speed_mult mult 1.15`; cena `stat_mod start_sand add -60` | częściowo ✓ (cena i speed ✓; first-kill hook ✓ – `MachineInst.kills==1`) |
| pact_of_flesh | pact | – | 60 | `event_hook victim_died → add_souls 5`, `victim_spared → add_blood 5` (D20), `stat_mod wave_interval_mult mult 0.8`; cena `sand_rate_mult mult 1.1` | ✓ |
| pact_of_the_flock | pact | – | 60 | `start_with_helper choice` + `stat_mod survivor_chance_mult mult 1.5`; cena `envelope_blood_cost_mult 1.25`, `rings_bonus add -1` | M6/M8 (rings ✓) |
| one_more_chance | capstone | – | 80 | `stat_mod last_chance_per_life add 1`; `requires_any: 2` z 3 Paktów | M9 |

`requires`: gałąź liniowa (II wymaga I…); zbiegi wymagają III obu sąsiednich gałęzi (krąg: hourglass–machines–draftsman–victims–helpers–gamble–hourglass); Pakty IV trzech sąsiednich: Hours (hourglass, machines, draftsman), Flesh (draftsman, victims, helpers), Flock (helpers, gamble, hourglass). Pozycje `pos` promieniście wg makiety (projektant perków przepisuje z `ScreenScarTree.html` dane węzłów; jeśli brak – kąty 90°, 30°, −30°, −90°, −150°, 150°, promienie 90/150/210/270, zbiegi na połowie kąta przy promieniu 240, Pakty 330, capstone 390 nad hourglass).

Nowe staty (`stats.json`): `recruit_cost_mult`, `helper_speed_mult`, `helper_slots` (2), `envelope_blood_cost_mult`, `counter_grace_cost_mult`, `schematic_cost_mult`, `room_build_cost_mult`, `survivor_chance_mult` (1.0), `last_chance_per_life` (1), `trial_extra_loot_pts` (0). Flagi: `sin_hidden`, `first_black_safe`.

## 7. Logika krok po kroku

1. **0:00 piasku:** `Hourglass` → `sand_out` → `LifeSystem.on_sand_out()`: `if before_death(): return` (Borrowed Minute: `Hourglass.add_sand(60 s, &"borrowed_minute")`, flaga `used_this_life`, emit, dymek demona `DEMON_BORROWED_MINUTE`); inaczej `GameAPI.end_life(&"sand_out")`.
2. **end_life:** `Run.is_alive = false`; `emit life_ended`; `TutorialSystem.trigger(FIRST_DEATH)` (dymek nie zdąży – wyświetli się na ekranie podsumowania jako kwestia demona); `settle()`.
3. **settle:** liczy `summary` (§5); `scars_time = floor(minutes × scars_per_minute)`; `scars_years = floor(years × scars_per_year)` (0); `scars_bonus = Σ first_bonuses spełnione`; `scars_found = Run.scars_found`; `total`; `Meta.scars += total`; `lives_played += 1`; `totals`; `machines_known`; `Save.save_meta()`; `GameAPI.state = &"between_lives"`; `emit life_settled(summary)`.
4. **UI:** `ScreenRouter` na `life_settled` → `show(&"life_summary", summary)` (ukrywa Piwnicę). `SCAR TREE` → `decide({id:"open_scar_tree"})` → `show(&"scar_tree")`. `BEGIN LIFE` → `decide({id:"begin_life"})` → `GameAPI.start_life()` → `state = in_life`, `show(&"cellar")`.
5. **start_life (zmiana):** przed systemami `EffectSystem.reset()`; `EffectSystem.apply_life_start()` (perki + Pakty + ceny); potem `LifeSystem.on_life_start()` czyta `stat("start_sand")` (180 + 30 + 60 − 60…), `scrap_start`, `slots_total`, `rings_bonus` → `ChuteSystem.rings_count = base + bonus`.
6. **Zakup perka:** `decide({id:"buy_perk", perk})` → `ScarTreeSystem.can_buy` → `buy` → `Save`; UI animuje. `available_actions()` w `between_lives`: `buy_perk` per perk (`enabled` + `why_disabled`: owned/locked/no_scars/not_yet – `not_yet` NIE blokuje zakupu), `reset_tree` (enabled gdy `perks_owned` niepuste), `begin_life`, `open/close_scar_tree`.
7. **Reset:** zwrot `sum(perks_paid)`; `active_pact = &""`; `tree_reset`.
8. **Hooki zdarzeniowe** (`EffectSystem`): `machine_built` → Clockwork Heart `Hourglass.add_sand(10 s, &"perk:clockwork_heart")` (tylko płatne budowy, nie `free`); `victim_died` → Pact of Flesh `Run.earn_souls(5)`; `victim_spared` → `earn_blood(5)` (D20); `machine_cycle_finished` z `inst.kills == 1` → Pact of Hours `Hourglass.stop_for_ticks(15 s)`.
9. **Blizny w życiu:** hooki `scar_sources` → `Run.scars_found += amount`, `emit scar_found {amount, source, machine?}` → UI `scar_pop` nad Maszyną/klepsydrą.
10. **Determinizm:** `Rng.stream(&"flavor")` do kwestii demona w podsumowaniu (nie zaburza gry).
11. **Headless:** runner po `life_settled` woła `bot.on_life_settled(summary)` → bot kupuje perki wg priorytetu, dopóki stać; potem `decide(begin_life)`. `--lives=3` → 3 pełne życia z rosnącymi perkami. `--meta` z gotowymi perkami działa.

## 8. UI / ekrany

- Makiety: `ScreenLifeSummary.html`, `ScreenScarTree.html` (Perki §2–3, §5–6 kolory i kształty).
- Komponenty → sceny: `PerkNode`, `PerkTooltip`, `ScarLine` (rysowany `_draw` pikselowo – linie segmentowe z szwami co 12 px, bez antyaliasingu: `draw_rect` kwadratami 3×3), `Minimap`, `HourglassRain`.
- Pokazać: oba ekrany w pełni; wyrycie na żywo; reset z oknem; tooltipy dla każdego węzła; `NOT YET IN GAME` dla waiting.
- Zaślepki: wiersz Lat w podsumowaniu ukryty (`visible = false` gdy `years == 0` – M9 odsłoni), pasek wyboru postaci (M11), `< MENU` wraca do podsumowania (M12 → menu).

## 9. Grafika i animacje

- **W systemie designu:** makiety obu ekranów ze zrzutami, 41 ikon `ICON24` w makiecie (źródło w HTML – grafik eksportuje do atlasu PNG przez `grid_to_png` albo ręcznie), `Resources/scar`, `hourglass`, zasady kolorów gałęzi (§5 Perki).
- **Grafik dorabia:** atlas ikon 24×24 (41), znaki kierunku 6 (duże, przerywane), kształty węzłów × stany (koło 40, ośmiokąt 48, romb 48, Pakt 72 z kolcami, capstone 60), tarcza zegara, kafel skóry, 3 warstwy klepsydr (sylwetka `scab` 16 px, czarna 16 px, kolorowa 32 px), ziarna, ikona Blizny 32 px, demon ×3 na podsumowaniu (`Characters/demon` HD), tła kart. Aktualizuje system designu (Ekrany: oba „w grze M3”; Interfejs: `PerkNode` HD stany, `PerkTooltip`).
- **Animator:** `carve` (10 kl. dorastania rany – realizowane proceduralnie przez `ScarLine.progress` skokami co 1/10, więc animator daje tylko tabelę czasów i błysk węzła 3 kl.), `hourglass_tumble` 4 kl. (90° skoki) 12 fps, `scar_pop` 4 kl. (skok 3 px i zanik przez podmianę na mniejszą ikonę – bez alfa), reset: szwy pękają 6 kl. (ROBOCZE, może zostać na później – minimalnie: linie przełączają stan).
- `reduce_motion`: tło stoi, wyrycie od razu, pop 1 klatka.

## 10. Samouczek

`FIRST_SUMMARY` (kwestia w lewej kolumnie podsumowania – to samo API `DemonSystem.say(&"screen", key)` z `target = life_summary`), `FIRST_SCAR_TREE`, `FIRST_PERK`, `FIRST_SCAR_FOUND`, `DEMON_BORROWED_MINUTE` (nie samouczek – komentarz zdarzenia, zawsze). Pierwsze życie (ok. 3 min) + podsumowanie uczy pętli: śmierć → Blizny → perk (T2).

## 11. Zadania per agent

1. **Mechanik:** `PerkDef`, `ScarTreeSystem`, `EffectSystem` (typy ✓ z §6), `LifeSystem` pełny, `Meta` v2 + migracja, akcje/stan `GameAPI`, hooki, `scar_sources`, bot `on_life_settled`, testy, `zycie_i_blizny.md`, `drzewo_blizn.md`, `API.md`; dopisuje do `effects_catalog.json` wszystkie typy z §6 (`planned` z kamieniem).
2. **Projektant perków:** 34 pliki `.tres` z `effects` wg §6, pozycje z makiety, teksty EN/PL `PERK_*`, `status`; **4 wolne węzły (Kreślarz I, Ofiary II, zbieg Pomocnicy+Hazard, zbieg Hazard+Klepsydra): projektuje i zapisuje od razu 4 najlepsze zamienniki do danych** (`data/perks/<nowe_id>.tres`, ikony `icon_perk_<id>` jako prośba do grafika), **bez pokazywania kandydatów autorowi** (D17b); warunki: bez zakładów (D2), bez schematów na start (S5), lista kontrolna `perki/00` §3, ceny 5/9/28/28 zostają; po wpisie aktualizuje tabele w `perki/01_drzewo_blizn.md` (§ gałęzi, §8) i zgłasza kustoszowi nowe id do słownika; `docs/perki/01_drzewo_blizn.md` (tabela + uwagi, Torn Corner bez strzępów), prośby do mechanika o brakujące staty (`KOLEJKA`). Pokazuje tabelę autorowi tylko informacyjnie (>5 perków = wymaga akceptacji – kustosz dodaje do testu #2; zamienniki z D17b nie wymagają osobnej akceptacji).
3. **Grafik:** oba ekrany, komponenty, atlasy, `docs/grafika/ekrany/life_summary.md`, `scar_tree.md` (geometria świata 720×700, promienie), `assets.json`, system designu.
4. **Animator:** `carve`, `hourglass_tumble`, `scar_pop`, błysk węzła; Animacje w systemie designu.
5. **Recenzent:** czy `ScarTreeSystem` liczy cenę z danych; czy perki `waiting` nie wywołują błędów (efekt nieznany → `push_warning` raz, nie crash); czy przezroczystość tylko na ikonach perków; `Save` round-trip z perkami; czy UI drzewa nie zapisuje do `Meta`; `docs/recenzje/M3.md`.
6. **Kustosz:** `STAN.md` („pionowy wycinek gotowy”), słownik (scar, carve, junction, pact, capstone, settle, between_lives), `DECYZJE.md` (Propozycje: `NOT YET` widoczne; wzór Blizn → Analityk, D6; zamienniki 4 węzłów – już w danych, D17b, tylko odnotować), słownik: 4 nowe id perków, **test z autorem #2**: 30 min, 3+ życia, pytania: czy Blizny przychodzą w dobrym tempie (cel: dobre życie = kilka perków), czy mapa drzewa jest czytelna bez legendy, czy chce widzieć perki „not yet”; wyniki → Propozycje → decyzje.
7. **Analityk:** metryki `scars_per_life`, `perks_bought_per_life`, `lives_without_purchase`, `life_length_by_index` (krzywa L1..Ln), `power_jump` (stosunek długości życia po zakupie / przed); profile meta `sim/profile_meta/konto-srednie.json` (10 żyć, ~12 perków z gałęzi Klepsydra+Maszyny) i `konto-pozne.json` (25 żyć, 2 Pakty); scenariusz `kampania` 10 żyć × 3 boty × 3 seedy; regresja `m3_blizny.yaml` (3 życia, sprawdza, że `perks_bought ≥ 1` do 3. życia i `scars_after ≥ 0`); sweep `life.scars_per_minute ∈ {0.5, 1, 2}` → życia do pierwszego zbiegu; **po M3 Analityk proponuje wzór Blizn** (D6: `scars_per_minute`, `scars_per_year`, premie) tak, by cele D7 (≤ 2 życia bez zakupu, skok ≤ 1,8×, całe drzewo w ok. 15–17 dobrych żyć) się domykały → `DECYZJE.md` Propozycje. Katalog: „Drzewo Blizn” aktywny: alarm gdy `lives_without_purchase > 2` z rzędu albo `power_jump > 1.8`; „Klepsydra” uzupełniony o `life_1_s` cel 180–240 (D7); dopisuje w `KATALOG.md` listę perków `waiting_for_effect` jako „nie do zmierzenia”. `LOG.md`.

## 12. Testy

- `test_scar_tree_system.gd`: `test_price_base_plus_owned`, `test_requires_all`, `test_requires_any_2_of_3`, `test_buy_deducts_and_saves_paid`, `test_reset_full_refund_free`, `test_cannot_buy_twice`, `test_state_names`, `test_active_pacts_below_circle_5_all`, `test_active_pact_circle_5_one`.
- `test_effect_system.gd`: `test_apply_perks_on_start` (Sand Reserve → start_sand 210), `test_pact_price_applied`, `test_event_hook_machine_built_adds_sand`, `test_event_hook_ignores_free_build`, `test_unknown_effect_warns_not_crashes`, `test_remove_all_on_reset`.
- `test_life_system.gd`: `test_settle_scars_formula` (12 min → 12 + premie), `test_borrowed_minute_once`, `test_first_bonuses`, `test_scar_found_sources`, `test_machines_known_union`, `test_state_between_lives_actions`.
- `test_meta_migration.gd`: `test_v1_to_v2_adds_perks`, `test_roundtrip_v2`.
- `tests/sim/test_three_lives.gd`: `test_three_lives_bloody_bot_buys_perks` (po 3 życiach `perks_owned.size() ≥ 1`, życie 3 ≥ życie 1), `test_meta_input_with_perks` (`--meta` konto-srednie → `start_sand` w snapshot = 180+30+60), `test_determinism_three_lives`.
- Statystyczne: brak nowych (zakupy deterministyczne); `flavor` stream nie wpływa na stan (test: hash snapshotu bez `flavor`).

## 13. Kryteria akceptacji

- [ ] 0:00 → ekran podsumowania z poprawnymi liczbami (czas, minuty × 1, premie, found, suma, saldo); demon mówi.
- [ ] `SCAR TREE` → mapa; przeciąganie, strzałki, `C`, minimapa działają; wszystkie 34 węzły + korzeń widoczne; tooltip na każdym (także zablokowanym).
- [ ] Zakup: saldo spada o `base + wyryte`, rana dorasta, węzeł błyska; kolejny perk droższy o 1; zbieg otwiera się po III obu gałęzi; Pakt po IV trzech; Druga Szansa po 2 Paktach.
- [ ] `RESET TREE` → okno z liczbą i zwrotem → pełny zwrot, drzewo puste, bez kosztu.
- [ ] `BEGIN LIFE 2` → nowe życie: Sand Reserve daje 3:30, Fifth Slot `SLOTS 1/5`, Longer Queue 5 pierścieni, Clockwork Heart +0:10 przy budowie, Borrowed Minute ratuje raz.
- [ ] Zamknięcie gry i ponowne uruchomienie: Blizny, perki, liczba żyć zachowane.
- [ ] Perki `waiting_for_effect` widoczne z `NOT YET IN GAME`, kupowalne, nie psują gry.
- [ ] `+1` Blizny w życiu pojawia się przy źródłach, bez licznika w HUD; suma w podsumowaniu jako `Found in the cellar`.
- [ ] Krew ograniczona: linie bez `blood`; `reduce_motion`: tło i wyrycie statyczne.
- [ ] Headless 10 żyć bota krwawego: długość życia niemalejąca w trendzie; regresja `m3_blizny` zielona; profile meta działają.
- [ ] Test z autorem #2 przeprowadzony; decyzje zapisane. **Pionowy wycinek: autor zagrał 3 życia z rzędu bez pomocy.**

## 14. Ryzyka i pułapki

- **Rysowanie drzewa 2160×2100** – `_draw` całości co klatkę jest ciężkie; rysować linie raz do `SubViewport`/teksturę i odświeżać tylko przy zmianie stanu.
- **Przezroczystość ikon** – jedyny wyjątek; nie rozlewać na inne elementy.
- **Perki waiting** – `EffectSystem.apply_effect` musi ignorować nieznane typy z jednym `push_warning` (nie co tick).
- **Save przy każdym zakupie** – OK (plik mały). W headless wyłączone.
- **Kolejność hooków** – Pact of Flesh dodaje Duszę przy zabójstwie **po** policzeniu łupu; nie wpływa na Passę.
- **Cena resetu 0** – gracz może resetować w kółko; to decyzja B3.
- **Pozycje węzłów** – jeśli makieta nie ma danych liczbowych, projektant używa wzoru z §6 i grafik koryguje ręcznie w `.tres` (pole `pos` jest daną, nie kodem).

## 15. Co zostawiamy na później

Efekty perków z innych kamieni (M4–M9), Druga Szansa i Ostatnia Szansa (M9), wybór aktywnego Paktu (M11), menu z Drzewem Blizn (M12), animacja ostrza i pękających szwów (szlif), docelowe ikony (grafik po MVP), Lata w podsumowaniu (M9), plansza odblokowania postaci (M11), źródła Blizn w życiu (Trofeum – M7, Alembik – M6; D6), wzór Blizn – Analityk po M3 (D6).
