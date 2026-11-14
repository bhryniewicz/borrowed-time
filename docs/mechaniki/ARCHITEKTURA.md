# Architektura kodu gry

**Stan na:** 08.11.2026 · **Kamień:** M0–M12 (zaimplementowane: M0–M12 – logika; M12 – §M12 na końcu) · **Kanon:** `../DECYZJE.md` F2, F3, F11, F12, D27, D33, D45, D50, D51
**Źródło:** `../kamienie_milowe/00_przeglad.md` §3–5 (ten plik to stan kodu, przegląd to plan). Kontrakty: `API.md`; symulacja: `symulacja.md`.

---

## 1. Zasada

Logika żyje w autoloadach i systemach `RefCounted` bez węzłów; liczy czas w tickach; losuje tylko przez `Rng`; zmienia stan wyłącznie w odpowiedzi na `GameAPI.decide()` albo `Run.tick()`; każdy skutek ogłasza przez `EventBus.emit()`. UI (Grafik) tylko czyta `Run`/`Meta`/`snapshot()`, słucha `EventBus` i woła `GameAPI.decide()`. Ta sama logika działa z ekranem (`main.tscn` + `GameLoop`) i bez (`headless_runner.gd` + `GameAPI.advance`).

```
           gracz (UI)      pomocnicy / samouczek       bot (scripts/sim)
                \                 |                      /
                 +------ GameAPI.decide(action) --------+
                                  |
     GameLoop (_process, delta)   |   GameAPI.advance(n) (headless)
                \                 |                /
                 +---------- Run.tick() ----------+
                                  |
     Hourglass -> Years -> Chute -> Machine -> Resolve -> Survivor -> Helper -> Backroom
       -> Counter -> Envelope -> Schematic -> Demon -> Tutorial -> Life      (systemy RefCounted)
                                  |
                        EventBus.emit(name, payload) --> sygnał (UI, systemy)
                                                     --> dziennik JSONL (--log-events)
```

## 2. Foldery (stan M0)

| Folder | Zawartość | Właściciel |
| --- | --- | --- |
| `scripts/autoload/` | `pal.gd` (generowany), `rng.gd`, `event_bus.gd`, `db.gd`, `settings.gd`, `meta.gd`, `run.gd`, `hourglass.gd`, `save.gd`, `game_api.gd` | Mechanik (`pal.gd` – Grafik) |
| `scripts/resources/` | `balance.gd` (`Balance`); M2: `machine_def.gd` (`MachineDef`), `victim_def.gd` (`VictimDef`), `sin_def.gd` (`SinDef`); M3: `perk_def.gd` (`PerkDef`, dane `data/perks/` – Projektant) | Mechanik |
| `scripts/systems/` | M1: `stat_layer.gd` (`StatLayer`), `effect_system.gd` (`EffectSystem`), `demon_system.gd`, `tutorial_system.gd`, `life_system.gd`; M2: `floor_system.gd`, `victim_system.gd`, `chute_system.gd`, `machine_system.gd`, `resolve_system.gd`, `streak_system.gd`, `run_profile.gd` (`RunProfile`), `survivor_system.gd` (zaślepka Chóru); M3: `scar_tree_system.gd` (`ScarTreeSystem` – statyczny, stan w `Meta`, poza `Run.systems`; wołany tylko przez `GameAPI` między życiami) (`class_name XSystem extends RefCounted`) | Mechanik |
| `scripts/main/` | `boot.gd`, `main.gd`, `game_loop.gd` (`GameLoop`), `screen_router.gd` (`ScreenRouter`), `debug_overlay.gd` | Mechanik |
| `scripts/sim/` | `headless_runner.gd`, `sim_session.gd`, `bot_base.gd` (`BotBase`), `bot_random.gd` (`BotRandom`), `event_log.gd` (`EventLog`); `bots/bot_*.gd` – Analityk (D50) | Mechanik / Analityk |
| `scenes/main/` | `boot.tscn` (scena startowa), `main.tscn` | Mechanik (M0) |
| `data/` | `balance.json`; `stats.json`, `effects_catalog.json` (rejestry); `<kategoria>/*.tres` | wg `ZESPOL.md` |
| `locale/strings.csv` | `key,en,pl` | Mechanik (komunikaty), Grafik (etykiety), Projektant (zawartość) |
| `tests/` | `run.gd`, `unit/`, `stats/`, `sim/`, `fixtures/` | Mechanik |

## 3. Autoloady

Kolejność (`project.godot`): `Pal, Rng, EventBus, DB, Settings, Meta, Run, Hourglass, Save, GameAPI`. Żaden autoload nie ma `class_name` (M0 §14). Autoloady nie wczytują plików gracza w `_ready()` – robi to `boot.gd` (`Settings.load_settings()`, `Save.load_meta()`), dzięki czemu testy i symulacja nie dotykają `user://save.json`.

Zakazy (harness `gd`, wymagania 1–3): w `scripts/systems/` i autoloadach poza `save.gd`, `settings.gd`, `db.gd`, `rng.gd` – bez `get_node`, `get_tree`, `$`, `await`, `Timer`, `Tween`, `_process`, `Time.`, `OS.get_ticks`. Globalne `randi/randf/shuffle/RandomNumberGenerator.new()` tylko w `rng.gd` i botach (`scripts/sim/bot*.gd`).

## 4. Czas – stały krok

- `TICK = DB.balance.tick_seconds` (`balance.json → time.tick_seconds` = 0,05 s, 20 ticków/s). Konwersje tylko `DB.balance.s_to_ticks(s)` (najbliższy tick, połówki w górę) i `ticks_to_s(t)`.
- Gra: `GameLoop._process(delta)` akumuluje `delta`, woła `Run.tick()` w `while acc >= TICK`, maks. 10 ticków na klatkę (`MAX_TICKS_PER_FRAME`, nadwyżka odrzucana – ochrona przed spiralą śmierci).
- Headless: `GameAPI.advance(n)` woła `Run.tick()` n razy bez czekania. `advance(100)` = 10 × `advance(10)` (test).
- `Run.tick()`: `tick_count += 1` → `Hourglass.tick()` → `for s in systems: s.tick(1)` (przerywa, gdy życie się skończyło) → `tick_1s` (tylko `EventBus.verbose`). Kolejność systemów jak w diagramie §1; system z przyszłego kamienia po prostu nie jest na liście. M1: `Hourglass` → `effects` (EffectSystem – wygaszanie efektów na czas, poza listą z przeglądu) → `demon` → `tutorial` → `life`. **M2:** `Hourglass` → `effects` → `chute` (krok postępu wyceny, fala) → `machines` (cykle; koniec cyklu woła `ResolveSystem.resolve` – `Resolve` nie tickuje sam) → `survivors` (Chór-zaślepka) → `streak` (wygaszanie Passy) → `demon` → `tutorial` → `life`. **M4:** po `streak` → `backroom` (produkcja Złomowiska) → `counter` (odnowienie oferty Lady); `effects` wygasza też boosty Maszyn (Szał). `floor_sys`, `victims`, `resolve`, `profile` nie są na liście (wołane przez inne systemy). W tym samym ticku: fala spada przed pracą Maszyn; zabójstwo w ticku N odnawia Passę przed jej wygaszeniem w tym ticku.
- **Między życiami (M3):** `GameAPI.state = between_lives` (`Run.is_alive == false`), `Run.tick()` nic nie robi, systemy starego życia żyją do następnego `Run.start()` (wtedy `dispose()` rozłącza hooki `EffectSystem`, źródła Blizn `LifeSystem`, samouczek). Zmiany `Meta` między życiami – tylko akcje `buy_perk`/`reset_tree` (`ScarTreeSystem`) i rozliczenie (`LifeSystem.settle`).
- **Pauza (decyzja M1 §7.4, obowiązuje od M2):** gdy `Hourglass.is_paused()` na początku ticku, `Run.tick()` woła tylko systemy z `runs_in_pause() == true` – w M1 `DemonSystem` (dialogi znikają; oferty same stoją) i `TutorialSystem` (samouczek nie czeka – T2). Wszystkie pozostałe (Maszyny, Zsyp, efekty na czas, Lata, Życie) stoją: ekran decyzji = gra logicznie stoi. `tick_count` płynie zawsze, `Run.life_time_ticks` (czas życia bez pauz – fale, wycena, efekty na czas, okno +1 s) tylko poza pauzą.
- **Zatrzymana Klepsydra** (`Hourglass.stop_for_ticks`) to nie pauza: stoi piasek i Lata (D54, `Hourglass.years_flowing()`), reszta płynie razem z `life_time_ticks`.
- Systemy żyją jedno życie: `Run.start()` woła `dispose()` starych (odłączenie od `EventBus`) i buduje nowe. Wyjątek: dymki demona po śmierci `sand_out` przechodzą na nowe życie (`DemonSystem.carry_over()`).

## 5. Losowość

`Rng.set_seed(seed)` tworzy strumienie `victims, trials, loot (M2), alembic, envelopes, marked, offers, shackles, upgrade, scars, flavor (M3)` z `hash(str(seed) + nazwa)`. Losowanie w jednym strumieniu nie przesuwa innego (test). Seed życia ustawia `GameAPI.start_life`; bez seeda (gra z ekranem) – `Rng.random_seed()` z zegara. Stan wszystkich strumieni: `Rng.state()` / `restore()` (zapis). Boty mają własny `RandomNumberGenerator` z seedem z argumentów i nie ruszają `Rng`.

## 6. Dane i nadpisania

- `DB._ready()` → `reload()`: `Balance.from_json("res://data/balance.json")`, rejestry `stats.json` / `effects_catalog.json` (brak pliku = pusta lista), `scan()` każdej kategorii z `DB.CATEGORIES` po **posortowanych** nazwach plików (`.remap` obsłużone), potem nadpisania definicji.
- Nadpisania tylko w pamięci: `DB.balance.override(path, v)`, `DB.override_def("kategoria/id", pole, v)` (pole może być ścieżką `effects.0.value`; listy typowane z JSON – Q-078), `GameAPI.start_life({overrides})`, runner `--override` / `--overrides`. Pliki nigdy nie są zapisywane (test: md5 `balance.json` bez zmian). `DB.reload()` przywraca wartości z plików. Słuchacze `EventBus` w systemach: jedno podłączenie na sygnał i lista odbiorców (Godot 4.7 uznaje `metoda.bind(x)` i `metoda.bind(y)` za ten sam callable – drugi `connect` zawodzi, Q-077).
- `DB.validate()` → lista błędów (`UWAGA:` = ostrzeżenie): w M0 `balance.json` parsuje się i ma `time.tick_seconds > 0`, plus `_validate()` każdej definicji. Harness: `tools/harness/validate_data.gd`.

## 7. Przepływ scen (M0)

`boot.tscn` (`boot.gd`: ustawienia, `Save.load_meta()`) → `main.tscn`:

```
Main (Node, main.gd)          – otwiera Piwnicę, startuje życie (M0: bez menu), F11 = Settings.fullscreen
├─ GameLoop (Node)            – stały krok
├─ ScreenRouter (Node)        – rejestr {cellar → res://scenes/cellar/cellar.tscn}, stos, Esc = back()
├─ Screens (CanvasLayer 0)    – ekrany (dzieci tworzy ScreenRouter)
├─ Overlay (CanvasLayer 10)   – nakładki (M1+)
└─ Debug (CanvasLayer 100)
   └─ DebugLabel              – „tick · seed · fps”, tylko build debug
```

D237 (14.11.2026, czas leci zawsze): ekrany decyzji (Budowa, Lada, Stół, oferta, drzewko Maszyny, Koperta) **nie** pauzują – `GameAPI.decide(open_*)` / `close_screen` zmieniają tylko stos `Run.screens` i emitują `screen_opened`/`screen_closed`; `ScreenRouter` nie ma listy `PAUSING_SCREENS`. Pauzę robią tylko menu (`GameMenu`), nakładki Lat (`YearsSystem`), modal samouczka i debug. `ScreenRouter.instances_created` liczy instancje ekranów (test headless: 0).

## 8. Okno (D27)

1920×1080, `stretch/mode = canvas_items`, `aspect = expand` (pełny ekran bez pasów i bez obcinania), filtr Nearest, snap 2D do pikseli. Skala całkowita jako opcja: `Settings.set_value(&"scale_mode", &"integer")` → `root.content_scale_stretch = INTEGER`. F11 (`toggle_fullscreen`) → `Settings.fullscreen`.

## M10 – drzewko Maszyny

**M11 – postacie:** `CharacterSystem` statyczny (jak `ScarTreeSystem`, stan w `Meta`, bez ticku). Kolejność startu życia (`GameAPI.start_life`): `Run.start` (nowy `EffectSystem`) → `CharacterSystem.apply(effects, character)` (źródło `character:<id>`) → `EffectSystem.apply_life_start()` (perki → Pakty + ceny wg `ScarTreeSystem.active_pacts`) → `LifeSystem.on_life_start` (piasek) → `life_started` → `Run.start_floor()` (Maszyna startowa z `CharacterSystem.start_machine`, `HelperSystem.start_life` – pomocnik postaci pierwszy) → `after_life_started`. Rozliczenie: `LifeSystem.settle` → `CharacterSystem.settle` (odblokowania) → `Save` → `life_settled`. Przepływ między życiami – `GameAPI.between_screen` (`character_unlock` → `life_summary` → `scar_tree` → `next_life` → `pact_choice` → `character_select`), router w `scripts/main/main.gd` tylko pokazuje ekrany (`screen_opened/closed`).

`Run.upgrades: UpgradeTreeSystem` – tworzony w `Run.start`, **poza** `Run.systems` (nie tickuje, jak `Run.hand`); `start_life()` wołane w `Run.start_floor()` przed Stołem kreślarskim (reset U1 → `upgrade_tree_reset`). Zakup (`GameAPI.decide(buy_upgrade)`) nakłada efekty `upgrade_stat_mod` ze źródłem `node:<id>` w `Run.effects`; systemy czytają staty na żywo (`03_maszyny.md` §12). Definicje `data/upgrade_nodes/*.tres` generuje `tools/data/gen_upgrade_nodes.py` (D39) z `docs/perki/02_drzewko_maszyny.md`; `python3 tools/data/gen_upgrade_nodes.py --check` = brak diffu (test GUT `test_generated_data_matches_table`).

## M12 – menu, zapis życia w toku, dźwięk, efekty ekranu

**Nowe pliki:** `scripts/systems/save_codec.gd` (`SaveCodec` – generyczny koder pól obiektów), `scripts/systems/game_menu.gd` (`GameMenu` – logika akcji menu i zapisu, statyczny, wydzielony z `GameAPI` – limit 1500 linii), `scripts/main/audio.gd` (`AudioHub`), `scripts/main/screen_fx.gd` (`ScreenFX`); dane `data/audio.json` (`DB.audio`), `data/intro.json` (`DB.intro`, Projektant – Q-217). Opis zasad: `ustawienia_i_zapis.md`.

**Audio i ScreenFX nie są autoloadami** (dodanie autoloadu = zmiana `project.godot`, domena Reżysera za zgodą autora). `main.gd` tworzy w `_ready()` dzieci `Main/Audio` (`AudioHub`) i `Main/ScreenFX`; dostęp statyczny (`AudioHub.play(id)`, `ScreenFX.shake_now(px)`), brak instancji (testy scen, headless) = nic się nie dzieje. Oba tylko słuchają `EventBus` i czytają stan; własne `RandomNumberGenerator` (kosmetyka) poza strumieniami `Rng`; `Engine.time_scale` nigdy. Jeśli autor zgodzi się na autoload `Audio` – przeniesienie bez zmiany API (Q-221).

```
Main (main.gd, grupa "main")
├─ GameLoop, ScreenRouter (+ screen_changed, esc_locked, back_to_base)
├─ Screens / Overlay / Debug (CanvasLayer)
├─ Audio (AudioHub – pula 16 AudioStreamPlayer, Music, MusicOld; szyny Master/Music/SFX/Voice tworzone w ensure_buses)
└─ ScreenFX (shake całymi pikselami na target; hit-stop = speed_scale 0 w grupie "hit_stop")
```

**Przepływ:** `boot.tscn` (Settings, Meta) → `main.tscn` → `content_warning` (raz) → `intro` (raz) → `main_menu` (`GameAPI.enter_main_menu()`; stan `menu`) → `next_life`/`begin_life` albo `continue_run` → Piwnica. Esc w życiu → `open_menu` (pauza `menu`) → `pause_menu`; `main_menu` → zapis + `suspend()`. Brak scen menu (przed Grafikiem) = przepływ M11 (od razu życie).

**Zapis życia w toku:** `Run.tick()` kończy się `Save.on_tick()` (licznik autosave poza pauzą; zapis `call_deferred` w `Save` – I/O poza tickiem i poza systemami). `Save.run_to_dict()` koduje pola `Run`, `Hourglass`, `GameAPI._paused_screens` i każdego systemu (`Save.run_roots()` = pola `Run` z obiektem `RefCounted`). Odtworzenie (`Save.apply_run_dict`): `EventBus.mute()` → `Rng.set_seed` → `Hourglass.reset()` → `Run.start()` (świeże systemy i ich podłączenia z `_init`) → nałożenie pól → `after_load()` (`EffectSystem` podłącza hooki) → `Rng.restore` → `unmute()`. Kolejność podłączeń do `EventBus` jest taka jak w ciągłym przebiegu (najpierw `_init` systemów, potem hooki efektów), więc dziennik po wczytaniu jest identyczny. Nowe pole systemu zapisuje się samo; pole odtwarzane z danych – stała `SAVE_SKIP`; podłączenia (`Callable`) pomijane automatycznie.

**Stany `GameAPI.state`:** `in_life`, `game_won`, `between_lives`, **`menu`** (menu główne `main_menu_open` albo pauzy `menu_open`) – w menu `available_actions()` zwraca tylko akcje menu (`GameMenu`).

**Release:** akcje `debug_*` tylko w buildzie debug albo z `--sim`; F1–F9 w `main.gd` za `OS.is_debug_build()`.

