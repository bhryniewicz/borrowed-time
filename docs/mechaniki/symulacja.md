# Symulacja · gra bez ekranu

**Stan na:** 02.11.2026 · **Kamień:** M0–M5 (zaimplementowane: M0–M5) · **Kanon:** `../DECYZJE.md` F12, D45, D50
**Źródło:** `../kamienie_milowe/00_przeglad.md` §4, `../agenci/Analityk – plan.md` §6, §9. Kontrakty: `API.md`.
**Właściciel:** Mechanik (runner, `bot_base.gd`, ten plik); boty strategii `scripts/sim/bots/bot_*.gd`, `tools/sim/`, `sim/` – Analityk (D50).

---

## 1. Osiem wymagań jako zasady kodu

| # | Wymaganie | Jak w kodzie (M0) | Test |
| --- | --- | --- | --- |
| 1 | Logika bez ekranu | autoloady i systemy `RefCounted` bez węzłów; runner nie ładuje `main.tscn` | `tests/sim/test_headless_life.gd::test_life_runs_without_scenes` (`ScreenRouter.instances_created == 0`); harness `gd` |
| 2 | Stały krok | `TICK` z `balance.json`, `Run.tick()`, `GameAPI.advance(n)` | `test_fixed_step_independent_of_delta` |
| 3 | Powtarzalność | `Rng` – strumień per system; boty z własnym RNG | `test_rng.gd`, `test_determinism_same_seed` |
| 4 | Interfejs decyzji | każda decyzja = `GameAPI.decide({id, params})` | `test_game_api.gd` |
| 5 | Lista akcji | `available_actions()` w pełnym kształcie; `decide` odrzuca resztę (`not_available`) | `test_decide_rejects_unlisted/disabled`, `test_every_enabled_action_succeeds` |
| 6 | Dziennik zdarzeń | `EventBus.emit` → JSONL (`--log-events`) | `test_event_bus.gd` |
| 7 | Nadpisywanie | `--override`, `--overrides`, `--override-def` (M1), `DB.balance.override` (pole elementu listy: `a.lista.<indeks|id>.pole` – Q-139 d), `DB.override_def` / `try_override_def` – tylko pamięć | `test_override_in_memory_only` (md5 pliku), `test_override_def.gd` (M1) |
| 8 | Stan meta z wejścia | `--meta=plik.json` → `Meta.load_from_file` → `load_from_dict` | `test_meta_roundtrip.gd` |

## 2. Uruchomienie

```
godot --headless --path . -s scripts/sim/headless_runner.gd -- --sim --seed=42 --lives=3 --bot=random \
  --log-events=out.jsonl --override=time.tick_seconds=0.1 --overrides=f.json --meta=profile.json \
  --override-def=machines/sand_cage.work_time_s=4 --character=condemned --circle=1 [--bot-seed=N] \
  [--max-ticks=24000] [--verbose] [--allow-debug] [--allow-locked] [--tutorial=skip|modal|legacy]
```

| Argument | Domyślnie | Znaczenie |
| --- | --- | --- |
| `--sim` | – | znacznik trybu symulacji (boot go respektuje) |
| `--seed=N` | 1 | seed życia *i* = `N + i` (i od 0) |
| `--lives=N` | 1 | liczba żyć w jednym procesie (Meta płynie między nimi) |
| `--bot=name` | `random` | `random` (`BotRandom`), `idle`/`none` (`BotBase`, nic nie robi), inaczej `res://scripts/sim/bots/bot_<name>.gd` albo `res://scripts/sim/bot_<name>.gd` (klasa dziedziczy `BotBase`, konstruktor `_init(bot_seed)`) |
| `--bot-seed=N` | = `--seed` | seed RNG bota (jeden bot na cały proces) |
| `--log-events=path` | brak | dziennik JSONL (ścieżka względna = od katalogu roboczego) |
| `--override=a.b=v` | – | nadpisanie `DB.balance` (wielokrotnie; `v` parsowane jako JSON, inaczej tekst). Klucz z `/` (`kat/id.pole=v`) działa jak `--override-def` |
| `--overrides=f.json` | – | płaski słownik `{"a.b": v, "machines/sand_cage.work_time_s": 4}`; klucze z `/` → definicje (`DB.override_def`), reszta → `DB.balance`; stosowany przed `--override` |
| `--override-def=kat/id.pole=v` | – | nadpisanie pola definicji `.tres` w pamięci (M1, Q-019a; wielokrotnie). **Ścisłe:** nieznana kategoria (`DB.CATEGORIES`), id albo pole → komunikat na stderr i kod wyjścia 2 (nic nie jest cicho pomijane). Kolejność: plik → `--override` → `--override-def`. **Pole-lista** (np. `effects`, `price_effects` perka) – wartość jako lista JSON w apostrofach: `'--override-def=perks/turned_glass.effects=[{"type":"event_hook","event":"victim_died","where":{"trial":true,"reason":""},"effect":{"type":"add_sand_instant","value":3}}]'` (elementy przepisywane do typu listy; zły typ = błąd). **Ścieżka do wnętrza pola** (Q-078): `perks/turned_glass.effects.0.effect.value=3` – indeksy list i istniejące klucze słowników (literówka klucza = błąd z listą kluczy). Nadpisanie definicji perka działa od najbliższego `start_life` (`apply_life_start` czyta definicje z `DB`) |
| (wyjście) `clamped` | – | M2, Q-034a: nadpisania `balance.json`, które trafiają w bazę statu (pole `balance` w `stats.json`) poza jego `min`/`max` – `{"hourglass.start_sand": [1200, 600]}` (żądane, użyte); dodatkowo linia `UWAGA …` na stderr. Kod wyjścia bez zmian – gra i tak przycina (`StatLayer`), więc sweep poza zakresem jest płaski |
| `--allow-debug` | off | bot widzi akcje `kind: debug` (`debug_end_life`, `debug_add_sand`…). Domyślnie `BotBase.legal()` je pomija – życie kończy piasek (Q-019b) |
| `--meta=path` | świeże konto | `Meta` z pliku (sam słownik `Meta.to_dict()` albo zapis `{"meta": …}`) |
| `--character=id`, `--circle=n` | `condemned`, 0 | przekazywane do `begin_life {character, circle}`; M9: `--circle=0` (domyślnie) = Krąg z `Meta.circle_unlocked` (po wygranej – następny, Q-166 p. 14); M11: postać zablokowana w Meta → `begin_life` odrzucone (kod 2), chyba że `--allow-locked`; `--circle=n` ustawia też `GameAPI.forced_circle` (wybór Paktu liczony dla tego Kręgu) |
| `--allow-locked` | off | M11: `GameAPI.allow_locked = true` – dowolna postać, także zablokowana (macierz postać × bot); `character_selected.locked = true`, `Meta.last_character` bez zmian |
| `--tutorial=skip\|modal\|legacy` | `skip` | **D250:** `skip` – wszystkie flagi samouczka ustawione przed pierwszym życiem (`TutorialSystem.mark_all_seen()`; samouczek nie pada, dziennik bez `tutorial_*`); `modal` – okna samouczka (pauza `tutorial_modal`), runner/bot zamyka je `tutorial_next` (`BotBase.tutorial_step()` po każdym `advance` i w `between_step`); `legacy` – kwestie jak przed D250 (dymki demona bez okna, `TutorialSystem.modal_enabled = false`) – do porównań z wcześniejszymi przebiegami. Wynik JSON: pole `tutorial` |
| `--max-ticks=N` | 24 000 (`# ROBOCZE`, 20 min gry przy 0,05 s) | strażnik: koniec życia powodem `max_ticks` |
| `--verbose` | off | zdarzenie `tick_1s` co sekundę gry (tylko z dziennikiem) |

Pętla: `Save.enabled = false`, `GameAPI.sim_mode = true`; dla każdego życia `GameAPI.decide({id: begin_life, params: {seed: seed + i, character, circle}})` (M3; wcześniej `start_life`), potem `while Run.is_alive: GameAPI.advance(s_to_ticks(1 s)); bot.years_step() (M9 – nakładki Lat: Kajdany, Scena, koniec gry, Ostatnia Szansa, Danina, Pieczęć); bot.step(); bot.envelope_step(); bot.economy_step(); bot.schematic_step(); bot.helper_step(); bot.trophy_step(); bot.upgrade_step()` (M4–M10; M10: drzewko Maszyny – `buy_upgrade` wg `upgrade_policy`), potem `bot.on_life_settled(summary)` (M3 – zakupy na Drzewie Blizn; także po ostatnim życiu). Meta (Blizny, perki, `lives_played`) płynie między życiami w jednym procesie. Bot decyduje **raz na sekundę gry** (przy 0,05 s = `advance(20)`), więc zmiana `time.tick_seconds` zmienia liczbę ticków, a nie tempo decyzji.

Wynik: **ostatnia linia stdout** to JSON (wcześniej Godot drukuje baner):

```json
{"ok": true, "seed": 1, "bot": "random", "bot_seed": 1, "tick_seconds": 0.05, "overrides": {}, "clamped": {},
 "def_overrides": {}, "allow_debug": false, "max_ticks": 24000, "ticks_total": 10800,
 "lives": [{"life": 1, "seed": 1, "character": "condemned", "circle": 1, "ticks": 3600, "seconds": 180.0,
            "life_time_s": 180.0, "reason": "sand_out", "scars_gained": 0, "kills": 4, "spared": 1,
            "blood_total": 75, "souls_total": 40, "machines_built": 2, "streak_max": 1, "survivors": 0,
            "trophies": 1, "scales": "bloody", … pola M3 (API.md §4.5): "scars_total", "scar_rows", …,
            "perks": [], "perks_bought": ["sand_reserve"], "scars_left": 2}, …],
 "meta": { Meta.to_dict() po ostatnim życiu }}
```

Kody wyjścia: 0 OK, 1 błąd skryptu sesji, 2 złe argumenty (komunikat na stderr), 3 błąd pliku (`--meta`, `--overrides`, dziennik).

Implementacja: `headless_runner.gd` (`extends SceneTree`) czeka jedną klatkę i ładuje `sim_session.gd` przez `load()` – skrypt `-s` nie widzi nazw autoloadów przy kompilacji, sesja ładowana po starcie autoloadów już tak.

## 3. Dziennik JSONL

Jedna linia na zdarzenie, klucze posortowane:

```json
{"e":"life_started","life":1,"p":{"character":"condemned","circle":1,"life":1,"seed":1,"tick_seconds":0.05},"sand":0,"seed":1,"t":0}
```

| Pole | Znaczenie |
| --- | --- |
| `t` | `Run.tick_count` w chwili zdarzenia |
| `sand` | `Run.sand_ticks` (piasek w tickach) |
| `life` | `Run.life_index` |
| `seed` | seed życia |
| `e` | nazwa zdarzenia (`API.md` §3) |
| `p` | payload |

Bufor 256 linii; zapis przy `life_settled`, `disable_log()` i zamknięciu. Ten sam seed + ten sam bot = bajt w bajt ten sam plik (test, regresja Analityka).

## 4. Jak napisać bota

```gdscript
# scripts/sim/bots/bot_greedy.gd  (Analityk, D50)
extends BotBase

func _init(bot_seed: int = 0) -> void:
	super(bot_seed)
	bot_name = &"greedy"

func step() -> void:
	var actions := legal()                 # available_actions() z enabled = true
	var snap := GameAPI.snapshot()         # {run, meta, actions}
	# … wybór na podstawie snap i kosztów akcji; losowość tylko przez self.rng
	if not actions.is_empty():
		decide(actions[0])                 # GameAPI.decide({id, params})
```

Pomocniki `BotBase` (M2): `legal_of(&"place_victim")` – legalne akcje o danym id; `state()` – `Run.snapshot()` bez listy akcji (tańsze niż `GameAPI.snapshot()`); `allow_screens` (domyślnie `false`) – `legal()` pomija `kind: screen` (`open_build`/`close_screen` – pauza), bo `build_machine` działa bez ekranu. Akcja `place_victim` ma `preview` z łupem tej pary teraz (`blood`/`souls`, `nothing`, `sin_match`, `p_survive`) – bot nie liczy łupu sam.

Zasady: bot widzi grę wyłącznie przez `available_actions()`, `snapshot()` i zdarzenia `EventBus` (może się podłączyć do sygnałów); nie pisze do `Run`/`Meta`; nie używa `Rng` gry. `BotRandom.act_chance = 0.3` (`# ROBOCZE`). `legal()` pomija `kind: debug`, chyba że `allow_debug = true` (`--allow-debug`).

Polityka Lat `BotBase.years_step()` (M9; `params.years` profilu albo `DEFAULT_YEARS[bot_name]`): `last_chance`, ~~`tribute_mult`~~ (D223 – ignorowany), `seal_from_stage`, `seal_first`, `prefer_tags`, `break_tags`, `years_reserve`; **Q-179:** `break_ids: [shackle]` (Zerwanie po id, przed `break_tags`), `reroll_offer_max: n` (reroll oferty demona za Lata – akcja `reroll_offer` – najwyżej n razy na życie, gdy oferta nie ma karty z pierwszej rodziny `schematics.offer`; po rerollu zostaje `years_reserve`; wołane w `schematic_step()` przed wyborem karty), `key_year: true` (`use_key {target: year}`, gdy żaden cel z `economy.keys` nie jest dostępny). Bot **`greedy`** (`chciwy`, `scripts/sim/bots/bot_greedy.gd`, kamień M9 §7 p. 10): profil `sim/boty/chciwy.json` (Analityk); dopóki go nie ma – trasa krwawego z `DEFAULT_YEARS.greedy` = Ostatnia Szansa, Danina ×2, Pieczęć od etapu 1, rezerwa 0, reroll ≤ 3, Klucz na rok (ROBOCZE). Test: `tests/unit/test_bot_years_policy.gd`.

Pamięć podręczna odczytów `BotBase` (M9, wydajność): `cache_reads` (domyślnie `true`) – `all_actions()` (= `GameAPI.available_actions()`), `legal()`, `legal_of()` i `state()` liczone raz na stan; klucz `[Run.tick_count, Run.life_index, Run.is_alive, EventBus.emitted]` (każda decyzja emituje `action`, każdy tick zmienia `tick_count`). Wynik identyczny jak bez pamięci (ten sam JSONL – sprawdzone dla `bloody`, `soulful`, `random`), kroki bota ok. 10× szybsze. Wynik tylko do odczytu; `cache_reads = false`, gdy kod zmienia `Run`/`Meta` wprost (bez zdarzenia) między krokami bota w tym samym ticku.

Pomocniki `BotBase` (M3): `on_life_settled(summary) -> Array` (runner woła po każdym życiu; domyślnie `buy_perks(perk_priority_list())`), `buy_perks(priority) -> Array` (po kolei: wyryty/zablokowany pomija, `no_scars` przerywa – bot oszczędza na następny z listy), `perk_priority` (lista id) albo pole `perk_priority` w `params` profilu bota strategii (`sim/boty/<profil>.json`); `BotRandom.on_life_settled` kupuje losowe dostępne perki.

Pomocniki `BotBase` (M4): `economy_step()` – Lada, Zaplecze, kryształy, Klucze **tylko przez akcje** (`buy_counter`, `build_room`, `insert_crystal`, `use_key`) wg polityki `economy()` = pole `economy` w `params` profilu bota strategii (Analityk) albo `BotBase.DEFAULT_ECONOMY[bot_name]` (`bloody`: Upust gdy piasek < 60 s i Krew ≥ 2 × cena (M4 §7 p. 12), Szał na pracującą Maszynę przy Krwi ≥ 150, Kwarc z oferty (tylko pod wolny slot), wkładanie kryształów, Klucze `workshop` → `slot` → `chapel`; `soulful`: Okup jak najwcześniej, Łaska przy Próbie i Duszach ≥ 120, Granat z oferty (tylko pod wolny slot); oba bez Złomowiska do M5 – Q-090 b). Klucze polityki: `discount_below_sand_s`, `discount_blood_mult`, `ransom`, `scrapyard`, `frenzy_min_blood`, `grace_min_souls`, `crystals [id]`, `crystals_for_slots` (bool: kupuj, tylko gdy zapas `crystals` + `crystals_machines_only` < wolne sloty kryształu w `machines[]`), `insert [id]`, `keys [cel]`. Pusta polityka = bot nie używa Lady (`random` wybiera akcje `counter`/`backroom`/`crystal` losowo). Dźwignie M4: `counter.*` (np. `--override=counter.discount_pct=0.15`), `backroom.scrapyard_cost.blood`, `backroom.workshop_build_sand_mult`, `backroom.sacrifice.<part>.sand_s` / `.value` / `.count` (Lombard Ciała, D249 – Q-090), `crystals.*`, `floor.debug_crystal_tier1` (tier I ze slotem – tylko build debug, do M5). Pola summary M4: `API.md` §4.5.

**Q-294 / Q-295 (b) – nowe pozycje Lady i rezerwa na Daninę (15.11.2026, feedback 14.11).** `economy_step()` na końcu woła `counter_extra_step(eco)`. Wszystkie klucze **domyślnie wyłączone** (brak klucza = zachowanie sprzed Q-294; headless seed 1 `random`/`bloody`/`balanced` bajt w bajt jak przed zmianą). Tylko akcje z `available_actions()`:

| Klucz `economy` | Wartość | Co robi bot |
| --- | --- | --- |
| `floor_slot` | `true` \| n | `buy_counter {item: floor_slot}` (+1 SLOT), gdy Krew ≥ cena × `floor_slot_mult` (domyślnie 2); n = najwyżej tyle zakupów w życiu (`run.backroom.bought_slots`), `true` = do `floor_full` |
| `bloodletting` | `true` \| n | Upust Krwi, gdy Krew ≥ cena × `bloodletting_mult` (2); n = najwyżej tyle poziomów (`run.counter.items[].uses`), `true` = do `counter.bloodletting_limit` |
| `press_when_blood_over` | n | Prasa Krwi, gdy Krew ≥ n (i ≥ cena); jedna na krok; działa po odblokowaniu węzłem (why `locked`) |
| `temper` | `true` \| n | Hartowanie jednej Maszyny na krok: najniższy `machines[].temper`, remis – wyższy tier, potem mniejsze id; Krew ≥ cena × `temper_mult` (2); n = najwyższy poziom, `true` = do końca `counter.temper_prices`; po odblokowaniu |
| `fill_slots` | `[machine]` | gdy jest wolne miejsce (`build_machine` enabled), buduje pierwszą dostępną Maszynę z listy, gdy piasek ≥ koszt + `fill_reserve_sand_s` (0); jedna budowa na krok – tak bot zajmuje miejsca z +1 SLOT (sam `build_list` stawia 1–3 Maszyny) |
| `tribute_reserve_s` | n | rezerwa na Daninę: gdy `run.tribute.enabled` i (`next_in_s` ≤ n albo `announced`/`demanded`), `BotBase.decide()` odrzuca akcję z kosztem Krwi/Dusz (`{ok: false, reason: bot_reserve}`, bez wywołania gry), jeśli po zapłacie ani Krew nie pokrywa kwoty Krwi, ani Dusze kwoty Dusz (× `tribute_reserve_mult`, domyślnie 1). Kwota: `run.tribute.blood/souls` w trakcie żądania, inaczej `run.tribute.quote`. `pay_tribute` nigdy nie jest blokowane |

Włączanie: profil (`sim/boty/<profil>.json → economy`, `economy_patch` w `BT_BOT_PARAMS`) albo **nadpisanie w pamięci dla każdego bota** – `BotBase.economy()` nakłada na politykę słownik `sim_bot.economy` z `DB.balance` (`--override=sim_bot.economy.floor_slot=true`, `--override=sim_bot.economy.bloodletting=2`, `--override=sim_bot.economy.tribute_reserve_s=40`; listy przez `--overrides=plik.json`, np. `{"sim_bot.economy.fill_slots": ["sand_cage"]}`). Sekcji `sim_bot` nie ma w `data/balance.json` – istnieje tylko w pamięci; wynik runnera pokazuje ją w `overrides`. Test: `tests/sim/test_bot_counter_extra.gd`.

Dziennik dla metryk (Q-295 a – payloady wystarczają, `API.md` §4.13): `counter_bought {item, currency, price, uses, machine, life_time_s, …}` (floor_slot/bloodletting/press/temper – wydatek Krwi; `machine` przy temper), `floor_slot_added {slots_total, source, bought, max, life_time_s}`, `machine_tempered {machine, def, family, level, speed, source}`, `trial_death_souls {machine, def, victim, souls, pct, value_souls}`, `tribute_demanded {n, blood, souls, deadline_s, income_per_s, miss_streak, can_blood, can_souls}`, `tribute_paid {currency, amount, …}`, `tribute_missed {sand_lost, streak, …}`; summary: `counter_uses`, `counter_spent`, `tribute_paid/missed`.

## 5. Co jest w M0

Akcje `noop`, `end_life` (debug); zdarzenia `life_started`, `life_ended`, `life_settled`, `tick_1s`, `settings_changed`, `action`. Życie kończy tylko akcja `end_life` albo `--max-ticks` – bot losowy kończy życie po kilku sekundach gry. Klepsydra (koniec życia przez `sand_out`) – M1.

## 6. Co jest w M1

Akcje: `noop` (`kind: wait`), `dismiss_speech` (`ui`), `debug_add_sand`, `debug_remove_sand`, `debug_pause`, `debug_end_life` (`debug` – bot ich nie widzi). Bot losowy nie ma czym skrócić ani wydłużyć życia: **każde życie trwa dokładnie `start_sand`** (od D238: 12 000 ticków = 600 s, wcześniej 3600 = 180 s; `reason: sand_out`), `alarm_started` raz na życie, `sand_changed` z `reason: flow` co 0,25 s (2400 na życie). Zdarzenia M1 i payloady: `API.md` §3. Dźwignie do sweepów: `--override=hourglass.start_sand=…` (stat `start_sand`, min 60), `hourglass.rate`, `hourglass.alarm_threshold_s`, `hourglass.tick_display_hz`.

## 7. Co jest w M2

Posadzka, Maszyny tier I, Zsyp, rozstrzyganie, Passa, Waga, Chór-zaślepka. Akcje `build_machine`, `dismantle`, `place_victim` (+ `open_build`/`close_screen`, `kind: screen` – bot ich nie widzi). Zdarzenia i payloady: `API.md` §3 (M2). Bot bezczynny (`--bot=idle`) nadal żyje dokładnie 180 s (Skrzynia Kluczy stoi, ofiary czekają, `FULL_FLOOR` po 30 s); bot losowy buduje i rozbiera Maszyny i umiera wcześniej (seed 1: 54 s). Boty strategii: `--bot=<nazwa>` ładuje `scripts/sim/bots/bot_<nazwa>.gd` (Analityk: `krwawy`, `duszny`).

Dźwignie do sweepów (balance → stat): `chute.wave_interval_s` (stat `wave_interval_s` 5–30), `chute.wave_size` (1–4), `chute.rings` (`rings_start` 2–8), `floor.slots_start` (1–15), `machines.cooldown_s` (0,25–3), `machines.dismantle_refund`, `streak.window_s` (2–6), `resolve.trial_mult` (1,5–3), `resolve.sin_match_loot`; bez statu: `chute.start_count`, `victims.progress_mult`, `victims.progress_every_s`, `resolve.round_mode` (`nearest`/`up`/`down`), `resolve.min_loot`, `streak.step`, `streak.max_level`, `survivors.*`, `profile.scales_threshold`. Definicje: `--override-def=machines/sand_cage.work_time_s=5`, `machines/key_chest.trial_base_survive=40`, `victims/heavy.weight_share=…` (suma ≠ 1 – `DB.validate` tego nie sprawdza w runnerze).

## 8. Co jest w M3

Rozliczenie życia (Blizny – wzór ROBOCZE D6), Drzewo Blizn, perki nakładane na start, Borrowed Minute, hooki perków. Akcje między życiami (`kind: meta` – bot je widzi): `begin_life`, `buy_perk {perk}`, `reset_tree`; `open_scar_tree`/`close_scar_tree` (`kind: screen` – pomijane). Zdarzenia: `perk_carved`, `tree_reset`, `scars_changed`, `scar_found`, `borrowed_minute_used`, `effect_triggered`, `life_started.perks`, rozszerzone `life_settled` (API.md §3, §4.5). `--meta=plik.json` z `perks_owned` – perki działają od pierwszego życia (np. `["sand_reserve", "deep_reserve"]` → `start_sand_s` 270 w `life_started`). Perk bez definicji w `data/perks/` – jedno ostrzeżenie, pominięty.

Dźwignie (M3): `life.scars_per_minute` (2,0 do M9 – P-025), `life.scars_per_year` (0,5 – Lata od M9), `life.first_bonuses` (lista `{id, scars, label_key, when: {pole summary: [min, max]}}` – `--overrides` plikiem JSON), `life.scar_sources` (pusta – D6), `scar_tree.price_step_per_perk` (1), `scar_tree.one_active_pact_from_circle` (5), `run.scrap_start` (stat `scrap_start`, 0–20), ceny perków `--override-def=perks/<id>.base_cost=…`, wartości efektów `--override-def=perks/<id>.effects.<i>[.effect].value=…` (Q-078), `hourglass.kill_capped_events` (`["victim_died"]` – P-026; `[]` = perki poza limitem), wycena bez perka `victims.valuation_mult` / `victims.valuation_mult_masked` (baza statów, 1,0 – Q-078). Metryki: `scars_per_life` (`life_settled.scars_total` / Σ `scars_changed {source: life}`), `perks_bought_per_life` (`perk_carved` między `life_settled` a `life_started`; runner: `lives[].perks_bought`), `lives_without_purchase`, `life_length_by_index` (`life_settled.time_s`), `power_jump` (`time_s` po zakupie / przed), `rescues_per_life` (`borrowed_minute_used`), wkład perka-hooka (`effect_triggered {source}` + następne `sand_added`/`currency_changed` z tym `source`).

Metryki z dziennika (M2 §11 p. 7): `blood_total`/`souls_total` (summary albo Σ `currency_changed.delta > 0` po `currency`), `victims_processed` (`victim_placed`), `streak_max` (summary), `trial_survive_rate` vs średnie `trial_resolved.p_survive`, `machines_built` (`machine_built` z `free: false`), `wrong_currency_count` (`victim_died`/`victim_spared` z `reason: wrong_currency`), `lost_per_min` (Σ `wave_lost.n` – Z07/D204; dawne `chute_full_s` z `chute_full`/`chute_drained` – zdarzenia usunięte razem z rynną) (było: Σ `chute_drained.waited_s` + otwarty `chute_full` do końca życia), `sand_net_rate_60s` (`sand_added`/`sand_removed`), `idle_share` (`machine_state_changed`).

## 9. Co jest w M5

Stół kreślarski (`SchematicSystem`), 12 Maszyn, Seria, reguły szczególne, oferta demona (5:00, potem co 10:00). Runner po `bot.economy_step()` woła **`bot.schematic_step()`** (`BotBase`): polityka `params.schematics` profilu (Analityk) → `DEFAULT_SCHEMATICS[bot_name]` (`bloody`: Wyrok, `soulful`: Pokuta) → inaczej kup schematy z `params.build_list`. Klucze: `buy: [id]` (kolejność zakupu; gdy jedynym brakiem jest kryształ – kup z Lady wg `crystals: [id]` i od razu wydaj na schemat), `build: [id]` (po jednej sztuce), `offer: [rodzina]` (kolejność wyboru karty; pusta = `decline_offer`), `make_room: true` (rozbiórka najniższego tieru `idle`/`cooldown` – najpierw darmowa startowa – gdy budowa z `build` ma `no_slots`/`no_place`; rozebranych nie odbudowuje w tym życiu), `build_reserve_sand_s`, `buy_reserve_sand_s` (schemat tylko, gdy po zapłacie zostaje tyle piasku – liczone od bieżącego piasku przed każdym zakupem; domyślnie 30; najwyżej jeden schemat tier II+ na krok – Q-114 b). `DEFAULT_ECONOMY.scrapyard: true` (tier II/III kosztują Złom). Uwaga: tier I też wymaga schematu (15 waluty; piasek 0 od P-032, wcześniej 0:30) – zmienia punkty odniesienia M2–M4 (bot nie zbuduje Klatki bez 15 Krwi).

Akcje (`kind: schematic` – bot widzi): `buy_schematic {schematic}` (opcjonalnie `crystals`), `pick_offer {schematic}`, `decline_offer`, `reroll_offer` (disabled do M9); `kind: meta`: `choose_perk_option {perk, option}`; `open_drafting`/`open_offer` (`screen` – pomijane). Zdarzenia: `schematic_bought`, `schematic_goal_met`, `schematic_offer_shown/picked/declined/expired/skipped`, `crystal_spent`, `machine_backfired`, `perk_option_chosen`, pola Serii w `machine_cycle_started` (`full`, `filled`, `waited_s`), `trial_resolved.outcome/role`, `victim_died.series_bonus_pct`. Summary: `schematics_bought`, `schematics_bought_at_s`, `tier2_first_at_s`, `tier3_first_at_s`, `goal_progress`, `offers_shown`, `offers_picked`, `top_family` (API.md §4.5). Meta schemat 3: `perk_choices`, `last_life_top_family` (`--meta` z Torn Corner / Remembered Drawing).

Dźwignie: `schematics.goal_tier2_victims` (30), `goal_tier3_victims` (60), `goal_tier3_loot` (1), `offer_first_s`, `offer_every_s`, `offer_ttl_s`, `offer_count`, `offer_tier2_free`, `cost.<tier1|tier2|tier2_series|tier3>.<currency|other_pct|sand_s|scrap|crystals>`, `crystal_auto_order`; `machines.series_wait_s` (12, P-035); `resolve.jar_backfire_pct` (15), `jar_backfire_s` (5, P-034), `backroom.workshop_schematic_sand_mult` (0.85, P-036 – stat `schematic_sand_mult`), `wheel_series_step`, `cage_slow_mult`, `cage_slow_s`, `breath_survivor_pts`; definicje `--override-def=machines/<id>.cost_scrap=…` (Złom 3/6/10 – D14d), `.work_time_s`, `.loot_mult`, `.trial_base_survive`, `schematics/<id>.cost.currency=…`. Debug: `debug_buy_schematics` (z `--allow-debug`). Metryki (M5 §11 p. 7): `series_fill_rate` (`machine_cycle_started.full` przy `series_size > 1`), `series_wait_avg_s` (`waited_s`), `backfire_rate` (`trial_resolved.outcome == backfire` / Próby Słoja), `tier2_first_at_s` / `tier3_first_at_s` (summary), `offer_pick_rate` (`schematic_offer_picked` / `schematic_offer_shown`), `offer_family_bias` (`schematic_offer_picked.family`), `crystal_to_schematic_ratio` (`crystal_spent` vs `crystal_inserted`), `machine_share_by_id` (`machine_built.def`), `goal_met_share` (`schematic_goal_met.source`), `workshop_sand_saved_s` (Σ `schematic_bought.sand_saved_s` + oszczędność budów – P-036).

Odniesienie (seed 1, `--override=hourglass.start_sand=600`, 1 życie): krwawy 582 s, Żelazna Panna kupiona 4:28, oferta 5:00 → Wielki Kołowrót (cel pominięty, nie kupiony – 3:00 piasku za drogo); duszny 522 s, Krzesło Igieł 4:52. Świeże konto (start 3:00): żaden bot nie dochodzi do tier II (30 ofiar rodziny) ani do oferty (5:00).

## M10 – polityka drzewka Maszyny (`BotBase.upgrade_policy`)

`params.upgrades` profilu bota strategii (Analityk), a gdy go brak – `BotBase.DEFAULT_UPGRADES[bot_name]` (ROBOCZE: `bloody` SPRING → DRIVE, `soulful` HOOK → FLOOR, `automation` DRIVE; `reserve_s` 120, `spend_pct` 0,5). Pusta polityka (`{}`) = bot nie kupuje zębatek (A/B „z drzewkiem / bez”). Klucze: `reserve_s` (piasek zostawiany), `spend_pct` (0–1 – budżet kroku = (piasek − reserve_s) × spend_pct), `branches` (kolejność gałęzi; w gałęzi najtańszy dostępny, remis – mniejsze id; brak = wszystkie), `nodes` (lista id po kolei – przed gałęziami), `max_per_step` (domyślnie 1). Wybór: `BotBase.pick_upgrade(buys, pol, budget)` (statyczny – test). Bot kupuje bez ekranu; `bot_random` losuje też `buy_upgrade` (kind `upgrade`). Dźwignie `--override`: `upgrade_tree.cost_growth` (sweep 1.4/1.6/1.8), `upgrade_tree.keystone_requires` (`any_lane_end`/`all_lane_ends`), `upgrade_tree.notable_cost`, `keystone_cost`, `price_mode`; `--override-def=upgrade_nodes/<id>.value=…` (premie, np. DOUBLE 1–3% vs 2–6%), `chute.dragnet_wave_mult`, `survivors.crystal_find_shift_pts`.

**Bramki (Q-199, P-070 A, D83 08.11 – opcjonalne klucze `upgrades`; bez nich zachowanie jak wyżej, stare scenariusze bez zmian):**

| Klucz | Działanie | Kod |
| --- | --- | --- |
| `rings_gate: {chute_full_n, crowd_level}` | węzły statu `rings_start` (dawny tor RINGS `hook_rg_*`; w drzewku D269 brak takich węzłów, także przez `branches`) dopiero, gdy w bieżącym życiu było ≥ `chute_full_n` zdarzeń `wave_lost` (Z07/D204 – dawniej `chute_full`; klucz polityki bez zmian) **albo** `snapshot().chute.crowd_level` ≥ `crowd_level` (OR; brak klucza = ten warunek nie otwiera). Węzły z `nodes` zwolnione z bramki. Licznik – bot słucha `EventBus.wave_lost` (jak dziennik); **D220 (Q-268):** żaden węzeł nie ma już `rings_start` (GOLD CHAIN `rare_pct_add`) – bramka martwa, decyzja o usunięciu – Analityk, klucz życia `[seed, life]` | `BotBase.rings_gate_open(pol, chute_full_n, crowd_level)`, `chute_full_count()` |
| `path_whole: true` | węzły z `nodes` dopiero, gdy budżet kroku ((piasek − `reserve_s`) × `spend_pct`) ≥ suma cen **niezainstalowanych** węzłów listy (ceny z `snapshot().upgrades.nodes`); wtedy ścieżka otwarta do końca życia (bez ponownej bramki), a w tym kroku limit = max(`max_per_step`, długość listy) – przy `spend_pct` 1,0 cała ścieżka w jednym kroku. Do otwarcia węzły listy nie są kupowane także z `branches` | `BotBase.path_cost(pol, upgrades)`, `path_whole_open(pol, upgrades, budget)` |

`pick_upgrade(buys, pol, budget, ctx)` – `ctx = {rings_open, path_open}` (brak klucza = otwarte). Profil ścieżki D145 (D269: do ŁAŃCUCHA OKUPU, `hook_dr_1` planowany – przelotowy): `"nodes": ["hook_dr_0", "hook_dr_2", "hook_dr_3"], "path_whole": true, "reserve_s": 120, "spend_pct": 1.0`; gałąź HOOK bez ścieżki: `"rings_gate": {"chute_full_n": 1, "crowd_level": 1}`. Test: `tests/unit/test_bot_upgrade_gates.gd`.

## M12 – menu, zapis życia w toku, samouczek (dla Analityka)

- **Symulacja nie wchodzi do menu.** Akcje `kind: menu` (`open_menu`, `resume`, `main_menu`, `quit`, `continue_run`, `select_circle`, `skip_tutorial`, `reset_tutorial`) są na liście `available_actions()`, ale `BotBase.legal()` je pomija (`allow_menu = false`; bot, który chce testować menu, ustawia `allow_menu = true`). Runner nie woła `enter_main_menu()` – stan `menu` nigdy nie pada. Krąg: `--circle=n` (`forced_circle`) ma pierwszeństwo przed `Settings.circle` (w symulacji 0 = najwyższy odblokowany, jak przed M12).
- **Zapis wyłączony:** `Save.enabled = false` → `save_run`/`clear_run`/autosave nic nie robią, `has_run()` = false, zdarzenia `run_saved`/`run_cleared` nie padają. Zapis i odtworzenie w pamięci działają zawsze: `Save.run_to_dict()` → JSON → `GameAPI.resume_from_save(d)` (test `tests/unit/test_save_run_roundtrip.gd`).
- **Determinizm save → load → continue:** przebieg A (N s) i B (N/2 s → `run_to_dict` → `resume_from_save` → N/2 s, ten sam obiekt bota) dają identyczny dziennik poza `run_suspended`/`run_loaded`/`run_saved`, gdy `--override=save.resume_greeting=false` (w grze po `CONTINUE` demon mówi `DEMON_RESUME` – nowy dymek przesuwa późniejsze dymki). Odtworzenie nie emituje zdarzeń (`EventBus.mute`).
- **Samouczek (`mechaniki/14` §10.2):** kwestie czekają w kolejce z priorytetem, aż demon skończy mówić – `tutorial_shown` pada później niż przed M12 (dziennik dymków się zmienia; logika gry nie, poza botem losowym, który klika `dismiss_speech`). Nowe zdarzenia do metryk: `tutorial_queued`, `tutorial_dropped {reason}`, `tutorial_hint`; `tutorial_shown` + `life`, `seen`, `priority`. `snapshot.run.tutorial {pending, shown_in_life, seen, skip, first_life}`. Dźwignie: `tutorial.queue_max` (3), `tutorial.queue_ttl_s` (30), `tutorial.immediate_priority` (20), `tutorial.default_priority` (10), `tutorial.speech_ttl_s` (5); priorytety per kwestia w `data/tutorial.json` (`DB.tutorial` – zmiana w pamięci w teście).
- **Release:** akcje `debug_*` są na liście tylko w buildzie debug albo z `--sim` (`GameAPI.sim_mode`), więc runner działa w buildzie release.
- Audio i ScreenFX to węzły `main.tscn` – runner ich nie tworzy; nie mają wpływu na logikę (test `test_fx_do_not_change_logic`: dziennik identyczny z FX włączonymi, `Engine.time_scale` = 1).
