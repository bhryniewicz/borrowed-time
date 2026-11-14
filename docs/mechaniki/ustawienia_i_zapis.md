# Ustawienia, menu, zapis życia w toku, dźwięk i efekty ekranu

**Stan na:** 08.11.2026 · **Kanon:** `../DECYZJE.md` F4, F12, F13, C1, D8j, D11, D27, D29, D83, D133, T1, T2, W2
**Źródła:** kamień `../kamienie_milowe/M12_samouczek_menu_szlif.md` §2, §5–7, §12–14; brief `../briefy/2026-11-08-m12.md`
**Liczby robocze** – `data/balance.json → save`, `audio`, `tutorial`, `ui` (`shake_max_px`, `shake_frames`, `fx_triggers`, `hit_stop_s`); `data/audio.json`.
**Kamień:** M12 (zaimplementowane: M12 – logika · status: zaimplementowana; ekrany menu, ustawień, intro, pauzy i ostrzeżenia – Grafik po Mechaniku)

---

## 1. Idea w jednym akapicie

Gracz może w każdej chwili życia nacisnąć Esc: piasek staje (pauza `menu`), a z menu pauzy wraca do gry, wychodzi do menu głównego (życie zapisuje się i czeka na `CONTINUE`) albo zamyka grę. Ustawienia (krew, ruch, wstrząsy, język, okno, głośności, samouczek, Krąg) działają od razu i zapisują się od razu. Dźwięk i wstrząsy są czystą warstwą wyglądu: słuchają zdarzeń, nigdy nie zmieniają logiki. Decyzja gracza w tej mechanice to tylko „gram dalej / wychodzę / wracam” – mechanika tła; nie ma w niej ceny ani szansy.

---

## 2. Ustawienia (`Settings`, `user://settings.cfg`)

### 2.1 Klucze

| Klucz | Typ / wartości | Domyślnie | Kto czyta | Uwagi |
| --- | --- | --- | --- | --- |
| `blood_mode` | `full` / `reduced` | `full` | UI (`BloodStain`, warianty `_reduced`) | F4, D51 – systemy nie czytają |
| `reduce_motion` | bool | false | UI (pierwsza klatka), `ScreenFX` (off) | |
| `screen_shake` | bool | true | `ScreenFX` | off = bez wstrząsu i hit-stopu |
| `volume_master/music/sfx/voice` | 0–1 | 1 | `Settings.apply_audio()` → szyny `Master/Music/SFX/Voice` | 0 = wyciszona szyna; `voice` = blipy demona |
| `locale` | `en` / `pl` | `en` | `TranslationServer` | nieznany = `en` (F13) |
| `fullscreen` | bool | false | okno | F11 |
| `scale_mode` | `fractional` / `integer` | `fractional` | okno (D27) | integer = pasy |
| `window_size` | `1280x720` / `1280x800` / `1600x900` / `1920x1080` / `2560x1440` (Z01) | `1920x1080` (`DEFAULT_WINDOW_SIZE`) | okno (tylko w oknie) | spoza listy = 1920×1080; **Z01:** okno (z belką tytułową) przycinane do `DisplayServer.screen_get_usable_rect()` (bez belki systemu i Docka) z zachowaniem proporcji wybranego rozmiaru i wyśrodkowane – `Settings.fit_window_rect(want, usable, deco)` (czysta funkcja, `test_settings.gd`); rozmiar większy niż ekran = przycięty; pełny ekran bez zmian |
| `vsync` | bool | true | okno | |
| `tutorial_skip` | bool | false | `TutorialSystem` | TUTORIAL OFF – kwestie nie padają **i flagi się nie zapisują** (kamień §5) |
| `content_warning_seen`, `intro_seen` | bool | false | `scripts/main/main.gd` | raz na instalację |
| `circle` | int ≥ 0 | 0 | `GameAPI.default_circle()` | D133: Krąg kolejnych żyć; 0 albo > `Meta.circle_unlocked` = najwyższy odblokowany |
| `debug_log` | bool | false | `main.gd` | dziennik JSONL w grze z ekranem |

**Q-266 (14.11.2026):** proces testowy (`Settings.is_test_args(args)` – skrypt/scena z `tests/`, `tests/run.gd`, `--sim`, `--no-persist`) ma `Settings.test_process = true` i `persist = false`; `save_settings()` nie zapisuje wtedy pliku gracza `user://settings.cfg` (sondy z `reduce_motion` nie wyłączają graczowi ruchu).

### 2.2 Reguły dla kodu

1. UI zmienia ustawienie wyłącznie `Settings.set_value(key, value)` (to nie decyzja gry – wyjątek od `GameAPI.decide`, kamień §2). `set_value` przypisuje (z walidacją), woła `apply()` (język, szyny audio, okno – w headless okno pomijane), zapisuje plik od razu (`persist`) i emituje `settings_changed {key, value}`.
2. Wyjątki przez akcje (bo zmieniają stan gry): `select_circle {circle}` → `Settings.circle`; `skip_tutorial` → `tutorial_skip = true` + czyszczenie kolejki samouczka; `reset_tutorial` → flagi samouczka wyczyszczone + `tutorial_skip = false`.
3. Plik czyta `boot.gd` (`load_settings()` → `apply()`); testy i symulacja nie dotykają pliku gracza (`persist = false`, osobna ścieżka).
4. Logika gry czyta z ustawień tylko `tutorial_skip` i `circle`. Symulacja (domyślne ustawienia) zachowuje się jak przed M12.

---

## 3. Zapis życia w toku (D29)

### 3.1 Format (`user://run.json`, wersja 1)

```
{"version": 1, "life", "tick", "seed", "character", "circle", "sand_s", "life_time_s", "meta_schema",
 "rng": Rng.state(),
 "state": JSON.from_native({"run": pola Run, "hourglass": pola Hourglass (bez pauzy menu),
                            "game_api": {"paused_screens"}, "systems": {nazwa pola Run: pola systemu}})}
```

Osobny plik (`save_meta()` go nie nadpisuje). `save_run()` zapisuje też Meta, więc `save.json` i `run.json` są spójne. `JSON.from_native` zachowuje `int`/`float`, `StringName`, tablice typowane – po wczytaniu dziennik zdarzeń jest bajt w bajt taki sam jak w ciągłym przebiegu.

### 3.2 Koder (`SaveCodec`, `scripts/systems/save_codec.gd`)

1. Pola = zmienne skryptu obiektu (`PROPERTY_USAGE_SCRIPT_VARIABLE`). Stała klasy `SAVE_SKIP: Array[StringName]` pomija pola odtwarzane z danych (`StatLayer.defs`, `TutorialSystem._by_event`, `Hourglass.sand_ticks`). Pole z `Callable`/`Signal` w środku (podłączenia z `_init`) jest pomijane automatycznie.
2. Korzenie = systemy życia (pola `Run` z obiektem `RefCounted`: `effects`, `machines`, `tutorial`, …; `Save.run_roots()`). Odwołanie do korzenia → `{"__sys": nazwa}`; `Resource` z pliku (definicje `.tres`) → `{"__res": ścieżka}`; inny obiekt (`MachineInst`, `VictimInst`, `SurvivorInst`, `TrophyInst`, `HelperInst`, `Cauldron`, `StatLayer`) → `{"__obj": id, "cls", "f"}` przy pierwszym wystąpieniu, `{"__ref": id}` przy kolejnych (tożsamość zachowana – ta sama ofiara na pierścieniu i w Maszynie).
3. Nowe pole w systemie = zapisuje się samo. Pole, którego nie da się zakodować (obiekt `Node`, klasa wewnętrzna spoza systemów), trafia do `codec.errors` → ostrzeżenie (test round-trip je łapie).
4. **Odtwarzanie** (`Save.apply_run_dict`, wołane z `GameAPI.resume_from_save`): `EventBus.mute()` → `Rng.set_seed(seed)` → `Hourglass.reset()` → `Run.start({seed, life_index, character, circle})` (świeże systemy z podłączeniami z `_init`) → pola Run, Hourglass i systemów nałożone w tej samej kolejności co przy zapisie → `after_load()` obiektów (`EffectSystem` podłącza hooki ze stanu) → `Rng.restore(rng)` → `EventBus.unmute()`. **Nie** woła `apply_life_start`, `start_floor`, `life_started` – efekty startu są już w stanie.

### 3.3 Kiedy wolno zapisać (`GameAPI.run_save_block()`)

| Warunek | Powód blokady |
| --- | --- |
| brak życia / `Run.machines == null` | `no_life` |
| wygrana na ekranie, nakładka Lat (Kajdany, Scena, koniec gry) | `decision_open` |
| stół Koperty (`envelopes.busy()`) | `decision_open` |
| otwarty ekran (`Run.screens` – Budowa, Lada, Stół, Zaplecze, drzewko; od D237 żaden z nich nie pauzuje) | `decision_open` |
| pauza z innym powodem niż `menu` | `decision_open` |

**Wybór (D29 „bez zapisu w pauzach decyzyjnych”):** w pauzie decyzji zapis się **nie** odbywa – zostaje poprzedni zapis (stan sprzed decyzji). Pauza `menu` nie trafia do pliku: po `CONTINUE` gra idzie od razu.

### 3.4 Kiedy zapisuje / kasuje

| Moment | Działanie |
| --- | --- |
| co `save.autosave_every_s` (60 s) czasu gry poza pauzą | `Save.on_tick()` z `Run.tick()`; zapis `call_deferred` (poza tickiem); zablokowany – próba w kolejnych tickach |
| `main_menu` (z menu pauzy; tylko gdy wolno) | `save_run(main_menu)` → `suspend()` → menu główne |
| `quit`, zamknięcie okna | `save_run` jeśli wolno, inaczej zostaje ostatni autosave; zawsze `save_meta` |
| koniec życia (każdy powód) | `clear_run(life_ended)` |
| nowe życie przy zapisanym (BEGIN w menu) | `clear_run(abandoned)` – **ROBOCZE: porzucenie bez rozliczenia** (UI powinno zapytać) |
| symulacja, testy | `Save.enabled = false` – żadnego pliku, autosave wyłączony; testy (`tests/run.gd`) dodatkowo podmieniają `Save.path`, `Save.run_path`, `Settings.path` na `user://test_*` (Q-228) – test, który włącza `Save.enabled`, nie czyta ani nie kasuje `user://run.json`/`save.json` gracza |

Zapis jest **nieaktualny** (`run_dict_problem`: `stale`), gdy `life ≠ Meta.lives_played + 1` (np. awaria po śmierci przed skasowaniem) – `has_run()` = false. Nowsza wersja pliku / schematu Meta – `version` / `meta_schema` (nie wczytujemy).

### 3.5 Kontynuacja = ciągły przebieg

Ten sam seed + te same decyzje: przebieg A (N ticków ciągle) i B (N/2 → `run_to_dict` → JSON → `resume_from_save` → N/2) dają identyczny dziennik zdarzeń (poza `run_suspended`/`run_loaded`/`run_saved`) i identyczny `Run.snapshot()` (test `test_save_run_roundtrip.gd::test_continue_deterministic`). Warunek: `save.resume_greeting = false` (kwestia demona `DEMON_RESUME` po `CONTINUE` to nowy dymek – w grze włączona, w porównaniu Analityka `--override=save.resume_greeting=false`).

---

## 4. Menu (stan `menu`)

### 4.1 Stany

| Stan (`GameAPI.state`) | Kiedy | Akcje (`kind: menu`, chyba że zaznaczono) |
| --- | --- | --- |
| `menu` – menu główne (`main_menu_open`) | start gry (`enter_main_menu()` z `main.gd`), po `main_menu` | `continue_run` (gdy `Save.has_run()`; `preview` = nagłówek zapisu), `next_life` / `begin_life` / `pact_choose` (`meta` – jak między życiami), `open_scar_tree` (`screen`; zamknięcie wraca do menu), `select_circle {circle}` (1..`circle_unlocked`), `quit`, `skip_tutorial`, `reset_tutorial` |
| `menu` – menu pauzy (`menu_open`, pauza `menu`) | `open_menu` w życiu | `resume`, `main_menu` (tylko gdy `run_save_block() == ""`; `why_disabled decision_open` – ROBOCZE kamienia), `quit`, `skip_tutorial`, `reset_tutorial` |
| `in_life` | życie | + `open_menu` (zawsze, także na nakładce Lat i przy stole Koperty) |
| `between_lives` | po rozliczeniu | + `select_circle`, `main_menu`, `quit`, `skip_tutorial`, `reset_tutorial` |

Boty (`BotBase.legal()`) domyślnie nie widzą `kind: menu` (`allow_menu = false`) – symulacja nie wchodzi do menu.

### 4.2 Reguły

1. `open_menu` → `menu_open = true`, `Hourglass.push_pause(&"menu")`, `menu_opened {kind: pause, source, can_save, why_no_save}`. W menu pauzy samouczek czeka (nie wychodzi), dymki demona tickują jak w każdej pauzie.
2. `resume` → `pop_pause(&"menu")`, `menu_closed {kind: pause}`.
3. `main_menu` w życiu → `save_run(main_menu)` → `suspend()` (systemy odłączone **bez rozliczenia**, `Run.is_alive = false`, `end_reason = suspended`, `run_suspended {life, tick, sand_s}`) → `menu_opened {kind: main, source: pause_menu, has_run}`. Między życiami → od razu menu główne.
4. `continue_run` → `Save.load_run()` → `resume_from_save` → `run_loaded {life, tick, sand_s, character, circle, codec_ok}` (+ dymek `DEMON_RESUME`, gdy `save.resume_greeting`). Nieudane → `{ok: false, reason: load_failed}`, menu zostaje.
5. `quit` → zapis (jeśli wolno) + Meta → `quit_requested {saved_run, in_life}` → `main.gd` zamyka grę (headless nikt nie słucha).
6. Drzewo Blizn przy zapisanym życiu: `buy_perk` i `reset_tree` wyłączone (`why run_in_progress`) – Blizny wydaje się między życiami (kamień §2: `CARVE` disabled w trakcie życia).
7. Krąg (D133): `next_circle()` = `forced_circle` (runner `--circle`) > `Settings.circle` (1..`circle_unlocked`) > `circle_unlocked`. `begin_life` bez `circle` bierze `default_circle()`.

### 4.3 Przepływ ekranów (`scripts/main/main.gd`)

Start: `content_warning` (gdy `!content_warning_seen` i scena istnieje) → `intro` (gdy `!intro_seen`) → `main_menu` (`GameAPI.enter_main_menu()`). Ekran ostrzeżenia/intro kończy się `Settings.set_value(&"content_warning_seen"/&"intro_seen", true)` – `main.gd` słucha `settings_changed` i idzie dalej. Brak sceny menu (przed Grafikiem) = jak M11: od razu życie. `menu_opened {kind: main}` → router do bazy + `main_menu`; `{kind: pause}` → `pause_menu`; `menu_closed` → zdjęty. `life_started`, `run_loaded` → router do Piwnicy. Esc: router zdejmuje ekrany poza `ESC_LOCKED` (`content_warning`, `intro`, `main_menu`, `pause_menu`); na ekranie bazowym w życiu Esc = `open_menu`, w menu pauzy = `resume`. Ekrany pomocnicze (ustawienia, credits) z UI: `get_tree().call_group(&"main", &"show_screen", &"settings")` / `close_screen`. Router emituje `screen_changed {id, from, depth}` przy każdej zmianie szczytu stosu (muzyka per ekran).

---

## 5. Dźwięk (`AudioHub`, `scripts/main/audio.gd`)

**Nie autoload** (bez zmiany `project.godot`): węzeł `Main/Audio` tworzony przez `main.gd`; dostęp `AudioHub.play(id, opts)` (statycznie, brak instancji = nic), `AudioHub.instance.play_music(id)`, `music_for(screen)`, `stop_music()`.

1. Dane: `data/audio.json` (`DB.audio`): `buses` (`Master, Music, SFX, Voice` – tworzone w `ensure_buses()`, bez `default_bus_layout.tres`), `sounds` (60: id → `{file, bus, volume_db, pitch_var, status}`), `music` (4 pętle), `screen_music` (id ekranu → pętla; brak wpisu = bez zmiany), `triggers` (zdarzenie → spec), `ui_sounds` (grane przez UI/Audio wprost: klik, hover, back, blipy, tykanie).
2. Spec triggera: `"id"` | `{sound, where}` | `{template: "machine_{def}_work"}` (pola payloadu) | `{by: pole, map: {wartość: id}, default?, where?}` | lista (grają wszystkie pasujące). `AudioHub.resolve(event, payload)` – czysta funkcja (testy).
3. Pula `audio.pool_size` (16) odtwarzaczy SFX po kolei; ten sam id najwyżej co `audio.throttle_ms` (50 ms, czas rzeczywisty – Tłum 4).
4. Wariacja wysokości: własny `RandomNumberGenerator` (seed techniczny) – **nie** strumień `Rng` (test: `Rng.state()` bez zmian).
5. Brak pliku (`status: missing`) = cisza bez błędu (`silent += 1`). Pliki robi Animator (Q-216): ścieżki `res://assets/sfx/<id>.wav`, `res://assets/music/<id>.ogg`; po dodaniu pliku – `status: ok`.
6. Tykanie: co `audio.tick_s` (1 s), w alarmie co `audio.alarm_tick_s` (0,5 s), stoi w pauzie i bez życia. Muzyka: zmiana pętli skokami głośności w `audio.crossfade_steps` (4) krokach przez `audio.crossfade_s` (1 s), bez krzywych.
7. Głośności: szyny z `Settings.volume_*` (`Settings.apply_audio()` przy każdej zmianie).
8. Krzyk w `machine_hit_kill` bez wariantu `_reduced` (krew to obraz – ROBOCZE kamienia).
9. **Pętle SFX (Q-226, D83)** – `audio.json → loop_triggers`: id dźwięku → `{start: [zdarzenia], stop: [zdarzenia], recheck: [zdarzenia], while, stop_on_pause}`. Każda pętla ma **własny** `AudioStreamPlayer` (`Main/Audio/Loop_<id>`) poza pulą 16 (pula nie traci slotu). `start` → gra, gdy `AudioHub.loop_wanted(id)`; `stop` → cisza; `recheck` → gra albo cisza wg `loop_wanted`. `loop_wanted`: `while: "alarm"` = `Run.is_alive and Hourglass.alarm`; `stop_on_pause: true` = cisza przy niepustym stosie pauz. Plik zapętla import (`loop_mode=2`, Animator). `alarm_loop`: start `alarm_started`; stop `alarm_ended`, `life_ended` (śmierć – nie `sand_out`, bo ratunek `before_death` może przedłużyć alarm), `run_suspended`, `menu_opened` (pauza i menu główne); recheck `pause_changed`, `menu_closed`, `life_started`, `run_loaded` (wczytany zapis w alarmie). **Pauza:** muzyka na pauzę nie reaguje (zmienia ją tylko `screen_changed`), ale pętla alarmu stoi w każdej pauzie (menu i ekrany decyzji) jak tykanie (p. 6) – alarm to dźwięk płynącego piasku; po zdjęciu pauzy wraca, jeśli alarm trwa (Krąg III bez pauzy przy Stole = pętla gra dalej). `DB.validate()`: id w `sounds`, zdarzenia z sygnałem, `while ∈ {"", alarm}`. API: `start_loop(id) -> bool`, `stop_loop(id)`, `stop_all_loops()`, `is_loop_playing(id)` (stan logiczny), `static loop_wanted(id)`.

## 6. Wstrząs i hit-stop (`ScreenFX`, `scripts/main/screen_fx.gd`)

Węzeł `Main/ScreenFX` tworzony przez `main.gd`; `ScreenFX.shake_now(px)`, `ScreenFX.hit_stop_now()`, `ScreenFX.enabled()`; `instance.target` ustawia UI (Camera2D Piwnicy / CanvasLayer / Node2D w (0,0)).

1. `shake(px, frames)`: |przesunięcie| ≤ `ui.shake_max_px` (2), **całe piksele** (`Vector2i`), przez `ui.shake_frames` (6) klatek, potem 0.
2. `hit_stop(s)`: węzły z grupy `hit_stop` (`AnimatedSprite2D`, cząsteczki, `AnimationPlayer` – właściwość `speed_scale`) dostają 0 na `ui.hit_stop_s` (0,08 s) czasu rzeczywistego. **`Engine.time_scale` nigdy** – `GameLoop`/`Run.tick` idą dalej (test determinizmu z FX włączonymi: dziennik identyczny, `Engine.time_scale == 1`).
3. Off: `Settings.screen_shake == false` albo `Settings.reduce_motion`.
4. Wyzwalacze: `balance.json → ui.fx_triggers`: `victim_died` (1 px + hit-stop), `machine_backfired` (2 px + hit-stop), `card_revealed` od rzadkości 6 bez złej (1 px). `ScreenFX.fx_for(event, payload)` – czysta funkcja.

## 7. Debug i release

F1–F4, F6–F9 (`main.gd`) i akcje `debug_*` tylko w buildzie debug (`OS.is_debug_build()`) albo symulacji (`GameAPI.sim_mode`, `--sim`). W release akcji `debug_*` **nie ma** na liście `available_actions()` (wcześniej były wyłączone). Runner `--sim` ustawia `sim_mode = true`, więc `advance()` i boty działają też w buildzie release.

## 8. Co sprawdza Analityk

| Metryka | Z czego | Alarm |
| --- | --- | --- |
| determinizm `save → load → continue` | dziennik A vs B (poza `run_*`), `--override=save.resume_greeting=false` | jakakolwiek różnica |
| `tutorial_flags_seen_by_life` | `tutorial_shown {life, seen}` | > 15 w życiu 1 (zalew) |
| `tutorial_lost_share` | `tutorial_dropped {reason}` / `tutorial_queued` | > 5% (`mechaniki/14` §7) |
| `first_life_s` (bot `nowicjusz`) | `life_settled.seconds` | poza 150–240 |

## 9. Poza MVP

Rebinding klawiszy, pad / Steam Deck (M14), więcej języków (P23), docelowa muzyka i głos demona (D11), chmura zapisów / wiele slotów.

## 10. Testy (Mechanik)

- [x] `tests/unit/test_save_run_roundtrip.gd` – hash pól wszystkich systemów po round-tripie, ciągły przebieg = save/load w środku (dziennik + snapshot), FX nie zmieniają logiki, kasowanie po śmierci, brak zapisu w pauzie decyzji (pauza menu bez zapisu w pliku), migracja (`version`, `stale`), `MAIN MENU` → `CONTINUE`, `LIFE n` po wczytaniu (Q-036), porzucenie, autosave.
- [x] `tests/unit/test_user_isolation.gd` (Q-228) – w testach ścieżki `Save`/`Settings` ≠ pliki gracza, `has_run()` po włączeniu `Save` nie widzi `user://run.json`; sprawdzone z podłożonym `run.json`/`save.json` w osobnym HOME (pliki bez zmian po GUT i headless życiu).
- [x] `tests/unit/test_main_settings_flow.gd` (Q-228) – `main.gd.start_flow_flag`: tylko `content_warning_seen`/`intro_seen` = `true` ruszają przepływ startu; `blood_mode "reduced"`, `locale`, `window_size`, głośności – bez błędu i bez skutku.
- [x] `tests/unit/test_settings.gd` – klucze, krew/ruch/język/okno/głośności na żywo, zapis od razu, `select_circle` w granicach.
- [x] `tests/unit/test_audio_triggers.gd` – triggery → istniejące dźwięki, pliki (`ok`) istnieją, cisza przy braku pliku, throttling, głośności z `Settings`, audio nie rusza `Rng`, muzyka per ekran; pętla `alarm_loop` (Q-226): start w alarmie poza pulą, stop po wyjściu z alarmu, w pauzie (powrót po pauzie), w menu i po śmierci, brak startu w pauzie decyzji.
- [x] `tests/unit/test_tutorial_full.gd`, `tests/unit/test_strings_complete.gd` – `mechaniki/14` §10.2, lokalizacja.
