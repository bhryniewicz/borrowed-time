# Symulacja · gra bez ekranu

**Stan na:** 02.11.2026 · **Kamień:** M0–M2 (zaimplementowane: M0, M1, M2) · **Kanon:** `../DECYZJE.md` F12, D45, D50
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
| 7 | Nadpisywanie | `--override`, `--overrides`, `--override-def` (M1), `DB.balance.override`, `DB.override_def` / `try_override_def` – tylko pamięć | `test_override_in_memory_only` (md5 pliku), `test_override_def.gd` (M1) |
| 8 | Stan meta z wejścia | `--meta=plik.json` → `Meta.load_from_file` → `load_from_dict` | `test_meta_roundtrip.gd` |

## 2. Uruchomienie

```
godot --headless --path . -s scripts/sim/headless_runner.gd -- --sim --seed=42 --lives=3 --bot=random \
  --log-events=out.jsonl --override=time.tick_seconds=0.1 --overrides=f.json --meta=profile.json \
  --override-def=machines/sand_cage.work_time_s=4 --character=condemned --circle=1 [--bot-seed=N] \
  [--max-ticks=24000] [--verbose] [--allow-debug]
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
| `--override-def=kat/id.pole=v` | – | nadpisanie pola definicji `.tres` w pamięci (M1, Q-019a; wielokrotnie). **Ścisłe:** nieznana kategoria (`DB.CATEGORIES`), id albo pole → komunikat na stderr i kod wyjścia 2 (nic nie jest cicho pomijane). Kolejność: plik → `--override` → `--override-def` |
| (wyjście) `clamped` | – | M2, Q-034a: nadpisania `balance.json`, które trafiają w bazę statu (pole `balance` w `stats.json`) poza jego `min`/`max` – `{"hourglass.start_sand": [1200, 600]}` (żądane, użyte); dodatkowo linia `UWAGA …` na stderr. Kod wyjścia bez zmian – gra i tak przycina (`StatLayer`), więc sweep poza zakresem jest płaski |
| `--allow-debug` | off | bot widzi akcje `kind: debug` (`debug_end_life`, `debug_add_sand`…). Domyślnie `BotBase.legal()` je pomija – życie kończy piasek (Q-019b) |
| `--meta=path` | świeże konto | `Meta` z pliku (sam słownik `Meta.to_dict()` albo zapis `{"meta": …}`) |
| `--character=id`, `--circle=n` | `condemned`, 1 | przekazywane do `start_life` |
| `--max-ticks=N` | 24 000 (`# ROBOCZE`, 20 min gry przy 0,05 s) | strażnik: koniec życia powodem `max_ticks` |
| `--verbose` | off | zdarzenie `tick_1s` co sekundę gry (tylko z dziennikiem) |

Pętla: `Save.enabled = false`, `GameAPI.sim_mode = true`; dla każdego życia `GameAPI.start_life({seed, character, circle})`, potem `while Run.is_alive: GameAPI.advance(s_to_ticks(1 s)); bot.step()`. Bot decyduje **raz na sekundę gry** (przy 0,05 s = `advance(20)`), więc zmiana `time.tick_seconds` zmienia liczbę ticków, a nie tempo decyzji.

Wynik: **ostatnia linia stdout** to JSON (wcześniej Godot drukuje baner):

```json
{"ok": true, "seed": 1, "bot": "random", "bot_seed": 1, "tick_seconds": 0.05, "overrides": {}, "clamped": {},
 "def_overrides": {}, "allow_debug": false, "max_ticks": 24000, "ticks_total": 10800,
 "lives": [{"life": 1, "seed": 1, "character": "condemned", "circle": 1, "ticks": 3600, "seconds": 180.0,
            "life_time_s": 180.0, "reason": "sand_out", "scars_gained": 0, "kills": 4, "spared": 1,
            "blood_total": 75, "souls_total": 40, "machines_built": 2, "streak_max": 1, "survivors": 0,
            "trophies": 1, "scales": "bloody"}, …],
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

## 5. Co jest w M0

Akcje `noop`, `end_life` (debug); zdarzenia `life_started`, `life_ended`, `life_settled`, `tick_1s`, `settings_changed`, `action`. Życie kończy tylko akcja `end_life` albo `--max-ticks` – bot losowy kończy życie po kilku sekundach gry. Klepsydra (koniec życia przez `sand_out`) – M1.

## 6. Co jest w M1

Akcje: `noop` (`kind: wait`), `dismiss_speech` (`ui`), `debug_add_sand`, `debug_remove_sand`, `debug_pause`, `debug_end_life` (`debug` – bot ich nie widzi). Bot losowy nie ma czym skrócić ani wydłużyć życia: **każde życie trwa dokładnie `start_sand`** (3600 ticków = 180 s, `reason: sand_out`), `alarm_started` raz na życie, `sand_changed` z `reason: flow` co 0,25 s (720 na życie). Zdarzenia M1 i payloady: `API.md` §3. Dźwignie do sweepów: `--override=hourglass.start_sand=…` (stat `start_sand`, min 60), `hourglass.rate`, `hourglass.alarm_threshold_s`, `hourglass.tick_display_hz`.

## 7. Co jest w M2

Posadzka, Maszyny tier I, Zsyp, rozstrzyganie, Passa, Waga, Chór-zaślepka. Akcje `build_machine`, `dismantle`, `place_victim` (+ `open_build`/`close_screen`, `kind: screen` – bot ich nie widzi). Zdarzenia i payloady: `API.md` §3 (M2). Bot bezczynny (`--bot=idle`) nadal żyje dokładnie 180 s (Skrzynia Kluczy stoi, ofiary czekają, `FULL_FLOOR` po 30 s); bot losowy buduje i rozbiera Maszyny i umiera wcześniej (seed 1: 54 s). Boty strategii: `--bot=<nazwa>` ładuje `scripts/sim/bots/bot_<nazwa>.gd` (Analityk: `krwawy`, `duszny`).

Dźwignie do sweepów (balance → stat): `chute.wave_interval_s` (stat `wave_interval_s` 5–30), `chute.wave_size` (1–4), `chute.rings` (`rings_start` 2–8), `floor.slots_start` (1–15), `machines.cooldown_s` (0,25–3), `machines.dismantle_refund`, `streak.window_s` (2–6), `resolve.trial_mult` (1,5–3), `resolve.sin_match_loot`; bez statu: `chute.start_count`, `victims.progress_mult`, `victims.progress_every_s`, `resolve.round_mode` (`nearest`/`up`/`down`), `resolve.min_loot`, `streak.step`, `streak.max_level`, `survivors.*`, `profile.scales_threshold`. Definicje: `--override-def=machines/sand_cage.work_time_s=5`, `machines/key_chest.trial_base_survive=40`, `victims/heavy.weight_share=…` (suma ≠ 1 – `DB.validate` tego nie sprawdza w runnerze).

Metryki z dziennika (M2 §11 p. 7): `blood_total`/`souls_total` (summary albo Σ `currency_changed.delta > 0` po `currency`), `victims_processed` (`victim_placed`), `streak_max` (summary), `trial_survive_rate` vs średnie `trial_resolved.p_survive`, `machines_built` (`machine_built` z `free: false`), `wrong_currency_count` (`victim_died`/`victim_spared` z `reason: wrong_currency`), `chute_full_s` (Σ `chute_drained.waited_s` + otwarty `chute_full` do końca życia), `sand_net_rate_60s` (`sand_added`/`sand_removed`), `idle_share` (`machine_state_changed`).
