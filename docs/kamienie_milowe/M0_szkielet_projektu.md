# M0 – Szkielet projektu

**Szacunek:** 1 dzień · **Gałąź:** `m00-szkielet` · **Zależy od:** niczego · **Test z autorem:** nie

---

## 1. Cel

Pusty, ale **kompletny architektonicznie** projekt Godot 4 w Full HD, w którym od pierwszego dnia stoi wszystko, czego wymaga „gotowość do symulacji” (8 wymagań z `00_przeglad.md` §4): autoloady, rejestr danych `DB`, szkielet `GameAPI`, `EventBus` z dziennikiem do pliku, `Rng` per strumień, stały krok czasu, tryb headless `--headless --sim`, nadpisywanie wartości, stan meta z wejścia. Do tego: paleta `Pal` z tokenów, Theme HD, fonty, harness, struktura `docs/`, pierwsza (pusta) regresja Analityka. Po M0 gra uruchamia się do pustej ramy Piwnicy 1920×1080 i da się odpalić headless życie, które… natychmiast się kończy (brak Klepsydry), ale przechodzi całą pętlę `start_life → tick → life_settled` i zapisuje dziennik.

## 2. Zakres

**Wchodzi:**
- `project.godot` 1920×1080, `stretch/mode="canvas_items"`, `aspect="expand"` (D27: pełny ekran bez obcinania i bez pasów; integer scale jako opcja w ustawieniach; test na 1440p i 4K), filtr Nearest, snap do pikseli, okno 1920×1080 (okno domyślnie okienkowe, F11 pełny ekran).
- Autoloady: `Pal`, `Rng`, `EventBus`, `DB`, `Settings`, `Meta`, `Run`, `Hourglass` (pusty stub), `Save`, `GameAPI`.
- `Balance` (klasa) + `data/balance.json` z sekcją `time` i pustymi sekcjami per przyszły system.
- `data/stats.json`, `data/effects_catalog.json` – puste rejestry z nagłówkiem i schematem wpisu.
- `GameLoop` (stały krok), `Run.tick()` z pustą listą systemów, `GameAPI` z `start_life/end_life/advance/available_actions/decide/snapshot`.
- `scripts/sim/headless_runner.gd` + parsowanie argumentów (`--sim`, `--seed`, `--lives`, `--bot`, `--log-events`, `--override`, `--overrides`, `--meta`, `--character`, `--circle`).
- `scripts/sim/bot_base.gd` + `bot_random.gd` (losowa legalna akcja z `available_actions()` albo `noop`).
- `EventBus` z `emit()` i dziennikiem JSONL; zdarzenia M0: `life_started`, `life_ended`, `life_settled`, `tick_1s` (co 20 ticków, tylko gdy log włączony i `--verbose`).
- `Save` (wersja formatu 1, Meta), `Settings` (`settings.cfg`).
- `Pal` generowany `tools/sync_palette.py` z `docs/grafika/tokens.json` (17 tokenów), paleta `.gpl`/`.hex`.
- Theme HD `assets/theme/main_theme.tres`: fonty (Silkscreen z fallbackiem Pixelify Sans), style `hd-timer 64`, `hd-plaque 32`, `hd-title 24`, `hd-label 16` (Silkscreen), `hd-body 22` (Pixelify); `PanelContainer`, `Button` primary/secondary/disabled, `ProgressBar` sand/blood, `TabBar` – wg `_INDEKS.md` §2–4 (krawędzie `ink` 3–4 px, twardy cień 4 px, bez zaokrągleń).
- Scena `main.tscn` z `ScreenRouter` i pustym `cellar.tscn`: rama (prostokąt `panel` z obrysem), prawy panel 372 px (pusty `PanelContainer`), tablica (Label `hd-plaque` „THE DEMON”), pole gry 1512×1056.
- Harness: `tools/harness/harness.py` z częściami `dane` (walidacja JSON/tres), `grafika` (paleta PNG), `gd` (gdlint + grep zakazanych wywołań), `testy` (GUT headless), `sym` (uruchamia headless runner 1 życie).
- GUT w `addons/gut/`, `tests/run.gd`, pierwsze testy.
- Pipeline animatora: `tools/art/anim.py` (taśma PNG + json → `SpriteFrames .tres`), przetestowany na zębatce `gear_16_flesh` z systemu designu.
- `docs/`: `STAN.md`, `KOLEJKA.md`, `DECYZJE.md` (kanon + dziennik; sekcja 7 Propozycje), `SLOWNIK.md`, `mechaniki/ARCHITEKTURA.md`, `mechaniki/API.md`, `mechaniki/symulacja.md`, `balans/LOG.md`.
- Analityk: `tools/sim/sim_run.py` (uruchamia N procesów Godota headless, zbiera JSON ze stdout), `sim/KATALOG.md` (nagłówek + wpisy „czeka” dla wszystkich elementów z `DECYZJE.md`), `sim/stan_silnika.json`, `sim/scenariusze/regresja/m0_pusty.yaml`.
- `CLAUDE.md` przepisany pod HD i nową architekturę (krótki: zasady + link do `00_przeglad.md`).

**NIE wchodzi:** żadna mechanika (piasek nie spada – to M1), żadne sprite'y gry poza placeholderami ramy, żadne ekrany poza pustą Piwnicą, lokalizacja PL (klucze są, `strings.csv` ma tylko EN + puste PL), dźwięk, Steam.

## 3. Zależności

Brak. Potrzebne narzędzia: Godot 4.x standard (zapisać numer w `docs/SETUP.md`), Python 3.10+ z Pillow i PyYAML, GUT z AssetLib, `gdtoolkit` (`gdlint`), Git.

## 4. Mechaniki

Żadnych. Odsyłacze: `../DECYZJE.md` F2, F3, F11, F12, F13; `00_przeglad.md` §3–4; `Analityk_plan.md` §6 (8 wymagań), §9 (rozwój silnika).

## 5. Pliki do utworzenia

| Ścieżka | Zawartość |
| --- | --- |
| `project.godot` | nazwa „Borrowed Time”, `display/window/size/viewport_width=1920`, `viewport_height=1080`, `stretch/mode="canvas_items"`, `stretch/aspect="expand"` (D27), `rendering/textures/canvas_textures/default_texture_filter=0` (Nearest), `rendering/2d/snap/snap_2d_transforms_to_pixel=true`, `snap_2d_vertices_to_pixel=true`, `gui/theme/custom="res://assets/theme/main_theme.tres"`, autoloady w kolejności z §3.2 przeglądu, `input` akcje: `ui_cancel`, `toggle_fullscreen` (F11), `debug_f1`–`debug_f3`, `pause_menu` (Esc) |
| `.gitignore` | `.godot/`, `sim/wyniki/`, `*.tmp`, `user://` nie dotyczy |
| `CLAUDE.md` | twarde zasady (Godot 4, GDScript, 2D, Full HD, Pal, bez HTML), kolejność źródeł (`docs/DECYZJE.md` kanon → `kamienie_milowe/` → `mechaniki/`), konwencje, 8 wymagań symulacji w skrócie, polecenia (F5, testy, harness, headless), zespół agentów `@docs/agenci/ZESPOL.md` |
| `scripts/autoload/pal.gd` | GENEROWANY: `const VOID := Color("#1b1a1d")` … 17 tokenów; słowniki `FAMILY_FRAME = {&"verdict": BLOOD, &"penance": BONE_SHADE, &"trial": FLESH}`, `RARITY_FRAME = [null, ASH_LIGHT, FLESH_DARK, FLESH, BONE_SHADE, BLOOD, ALARM, BONE]`, `CRYSTAL = {&"quartz": FLESH_DARK, &"garnet": FLESH, &"onyx": BLOOD, &"opal": ALARM}`, `BRANCH = {hourglass: FLESH, machines: ASH_LIGHT, draftsman: BONE_SHADE, victims: BLOOD, helpers: GRACE, gamble: BONE}` |
| `scripts/autoload/rng.gd` | `var _master_seed: int`, `var _streams: Dictionary[StringName, RandomNumberGenerator]`; `set_seed(seed)` tworzy strumienie z `hash(str(seed) + name)`; `stream(name) -> RandomNumberGenerator` (tworzy leniwie, nazwa musi być w `STREAM_NAMES`), `roll(name, p: float) -> bool`, `randf(name)`, `randi_range(name, a, b)`, `pick_weighted(name, items: Array, weights: Array[float]) -> Variant`, `shuffle(name, arr)`; `state() -> Dictionary` i `restore(state)` dla save. Zakaz używania globalnych `randi()` itd. poza tym plikiem |
| `scripts/autoload/event_bus.gd` | sygnały: `life_started(life: int, seed: int)`, `life_ended(reason: StringName)`, `life_settled(summary: Dictionary)`, `tick_1s(t: int)`, `settings_changed(key)`; `func emit(name: StringName, payload: Dictionary = {}) -> void` – `emit_signal` jeśli sygnał istnieje (inaczej push_warning w debug) + `_log(name, payload)`; `enable_log(path: String)`, `disable_log()`, `flush()`; wpis JSONL: `{"t": Run.tick_count, "sand": Run.sand_ticks, "life": Meta.lives_played + 1, "e": name, "p": payload}`; bufor 256 linii, `FileAccess` |
| `scripts/autoload/db.gd` | `var balance: Balance`, `var defs: Dictionary[StringName, Dictionary]` (kategoria → id → Resource); `_ready()`: `load_balance()`, `scan("res://data/machines", &"machines")`… lista kategorii w stałej (na razie wszystkie, foldery mogą być puste); `get_def(category, id)`, `all(category) -> Array`; `override_def(path, field, value)` (zmienia pole załadowanej instancji w pamięci); `validate() -> Array[String]` (błędy) – w M0 sprawdza tylko, że `balance.json` parsuje się i ma `time.tick_seconds` |
| `scripts/resources/balance.gd` | `class_name Balance extends Resource`; `var data: Dictionary`; `static func from_json(path)`; `func get_value(path: String, default = null)` (`"time.tick_seconds"`), `func override(path, value)`, `func s_to_ticks(s: float) -> int`, `func ticks_to_s(t: int) -> float`; `var tick_seconds: float` cache |
| `data/balance.json` | `{"_note":"Wszystkie liczby ROBOCZE. Źródło: DECYZJE.md §4", "time":{"tick_seconds":0.05}, "hourglass":{}, "floor":{}, "machines":{}, "chute":{}, "victims":{}, "resolve":{}, "survivors":{}, "helpers":{}, "trophies":{}, "backroom":{}, "counter":{}, "schematics":{}, "envelopes":{}, "years":{}, "life":{}, "scar_tree":{}, "upgrade_tree":{}, "characters":{}, "tutorial":{}}` |
| `data/stats.json` | `{"_schema":{"id":"string","default":"number","min":null,"max":null,"kind":"mult|add|flag","owner":"system","note":"string"},"stats":[]}` |
| `data/effects_catalog.json` | `{"_schema":{"id":"string","kind":"stat_mod|instant|event_hook|flag","params":[],"status":"planned|implemented","owner":"system","milestone":"M?","note":""},"effects":[]}` |
| `scripts/autoload/settings.gd` | `blood_mode: StringName = &"full"`, `reduce_motion := false`, `screen_shake := true`, `volume_master/music/sfx`, `locale := "en"`, `fullscreen := false`; `load()`/`save()` do `user://settings.cfg` (ConfigFile); `set_value(key, v)` emituje `EventBus.emit(&"settings_changed", {key, value})` |
| `scripts/autoload/meta.gd` | pola: `scars: int`, `lives_played: int`, `perks_owned: Array[StringName]`, `perks_paid: Dictionary`, `characters_unlocked: Array[StringName] = [&"condemned"]`, `character_goals: Dictionary`, `machines_known: Array[StringName]`, `tutorial_flags: Dictionary`, `circle_unlocked: int = 1`, `totals: Dictionary` (kills, spared, survivors, lives, time_s); `to_dict()`, `load_from_dict(d)`, `reset()`; `SCHEMA_VERSION = 1` |
| `scripts/autoload/run.gd` | pola M0: `tick_count: int`, `sand_ticks: int` (stub), `seed: int`, `life_index: int`, `is_alive: bool`, `systems: Array` (puste), `character: StringName = &"condemned"`, `circle: int = 1`; `start(opts: Dictionary)` zeruje stan, `tick()` → `tick_count += 1`, `for s in systems: s.tick()`, emituje `tick_1s` co `int(1.0 / Balance.tick_seconds)`; `snapshot() -> Dictionary` (kopia stanu bez systemów) |
| `scripts/autoload/hourglass.gd` | stub: `push_pause(reason: StringName)`, `pop_pause(reason)`, `is_paused() -> bool`, `tick()` pusty, `sand_s() -> float` zwraca 0; pełna logika w M1 |
| `scripts/autoload/save.gd` | `SAVE_PATH = "user://save.json"`, `save_meta()`, `load_meta() -> bool`, `migrate(dict, from_version)`, `has_save()`; zapis zawiera `{"version":1,"meta":{...},"rng":Rng.state(),"settings_hash":...}`; przy `--sim` zapis wyłączony (`Save.enabled = false`) |
| `scripts/autoload/game_api.gd` | `func start_life(opts := {}) -> Dictionary` (seed, character, circle, overrides) → `Run.start`, `EventBus.emit(&"life_started")`; `func end_life(reason := &"sand_out")` → `Run.is_alive = false`, `life_ended`, `_settle()` → `life_settled` z `summary`; `func advance(ticks: int)` (assert headless lub debug) → `Run.tick()` ×n; `func available_actions() -> Array[Dictionary]` – M0 zwraca `[{id:"noop", kind:"debug", cost:{}, enabled:true}, {id:"end_life", kind:"debug", enabled:true}]`; `func decide(action: Dictionary) -> Dictionary` – sprawdza, czy `action.id` jest na liście i `enabled`, inaczej `{ok:false, reason:"not_available"}`; dispatch przez `match action.id`; każda wykonana akcja → `EventBus.emit(&"action", {id, params, ok})`; `func snapshot()` → `{run: Run.snapshot(), meta: Meta.to_dict(), actions: available_actions()}` |
| `scripts/main/game_loop.gd` | `extends Node`; `var acc := 0.0`; `_process(delta)`: jeśli `Run.is_alive and not headless`: `acc += delta; while acc >= tick: Run.tick(); acc -= tick`; max 10 ticków na klatkę (spiral of death) |
| `scripts/main/screen_router.gd` | rejestr ekranów `{id: PackedScene}`, `show(id, args)`, `back()`, stos; ekrany z pauzą z listy `PAUSING_SCREENS` wołają `Hourglass.push_pause(id)`; M0: tylko `cellar` |
| `scenes/main/boot.tscn` + `boot.gd` | wczytuje `Settings`, `Save.load_meta()`, parsuje argumenty (`OS.get_cmdline_user_args()`): jeśli `--sim` → nie zmienia sceny, to robi runner; inaczej `change_scene_to_file("res://scenes/main/main.tscn")` |
| `scenes/main/main.tscn` | `Main (Node)` → `GameLoop`, `ScreenRouter`, `CanvasLayer/Screens`, `CanvasLayer/Overlay`, `CanvasLayer/Debug` |
| `scenes/cellar/cellar.tscn` + `scripts/ui/cellar.gd` | `Control` 1920×1080: `Frame` (NinePatch/ColorRect `panel` z obrysem `ink` 4 px), `Plaque` (Label `hd-plaque`, tekst `tr("HUD_PLAQUE_DEFAULT")`), `PlayField` (Control 1512×1056 od (24,12)), `RightPanel` (PanelContainer 372 px, x=1524), `BottomBar` (Control 80 px). Skrypt: tylko `EventBus` connect i odświeżanie labeli |
| `assets/theme/main_theme.tres` | wg §2 zakresu; `FontFile` Silkscreen z `fallbacks=[PixelifySans]`, `antialiasing=None`, `hinting=None`, `subpixel_positioning=Disabled`; `theme_type_variation`: `LabelTimer`, `LabelPlaque`, `LabelTitle`, `LabelLabel`, `LabelBody`, `ButtonPrimary`, `ButtonSecondary`, `PanelPermanent`, `MeterSand`, `MeterBlood` |
| `assets/theme/9p_panel.png`, `9p_panel_permanent.png`, `9p_button_primary.png`, `9p_button_secondary.png`, `9p_button_disabled.png` | tekstury w palecie (rozmiar NinePatch ustala Grafik w M0 przy Theme – D53; roboczo 12×12): zewnętrzna krawędź `ink` 4 px, wewnętrzna ramka 2 px (`panel` / `scab` / blik `alarm` góra + `scab` dół) |
| `assets/fonts/Silkscreen-Regular.ttf`, `PixelifySans-Variable.ttf`, `OFL_*.txt` | z paczki startowej |
| `tools/sync_palette.py` | czyta `tokens.json` systemu designu (ścieżka w argumencie), pisze `pal.gd`, `assets/palette/borrowed_time.gpl`, `.hex`, `art/palette.json`; sprawdza, że 17 tokenów |
| `tools/harness/harness.py` | `all|dane|grafika|gd|testy|sym [-q]`; `dane`: JSON parsuje się, schematy rejestrów, `.tres` ładuje `godot --headless -s tools/harness/validate_data.gd`; `grafika`: każdy PNG w `assets/sprites`, `assets/anim`, `assets/theme` używa tylko kolorów z `art/palette.json` (+ alfa 0/255), `data/assets.json` wpisy mają pliki; `gd`: `gdlint`, grep zakazów: w `scripts/systems/`, `scripts/autoload/` (poza save/settings/db) – `get_node|get_tree|await |Timer|Tween|randi\(|randf\(|\.shuffle\(`; w `scripts/ui/` – wywołania systemów bezpośrednio (`Run\.systems|_system\.`) i `Run\.[a-z_]+ = ` (zapis); literały balansu: ostrzeżenie dla liczb ≥ 2 poza `const` w `scripts/systems/`; `testy`: `godot --headless -s tests/run.gd`; `sym`: headless 1 życie seed 1 |
| `tools/harness/validate_data.gd` | skrypt headless: `DB.validate()`, wypisuje błędy, exit code |
| `tools/art/anim.py` | `anim.py build art/anim/<rzecz>/<id>.json` → taśma PNG + `assets/anim/<rzecz>/<rzecz>.tres` (SpriteFrames: animacje, fps, czasy w tikach, `loop`, meta `hit_frame`); test na `gear_16_flesh` (64×16, 4 klatki) z systemu designu |
| `tools/art/grid_to_png.py`, `tools/art/ds_sync.py` | z paczki grafika (bez zmian funkcjonalnych, ścieżki pod nową strukturę) |
| `scripts/sim/headless_runner.gd` | `extends SceneTree`; `_init()`: parsuje args; `Save.enabled=false`; `--overrides` (JSON) i `--override=a.b=val` → `DB.balance.override`; `--meta` → `Meta.load_from_dict(JSON)`; `--log-events` → `EventBus.enable_log`; pętla: `for life in lives: GameAPI.start_life({seed: seed+life, character, circle}); while Run.is_alive: GameAPI.advance(20); bot.step()`; po każdym życiu zbiera `summary`; na końcu `print(JSON.stringify({seed, lives:[...], ok:true}))`; `quit(0)`; ochrona: max `--max-ticks` (domyślnie 20 min gry = 24 000 ticków) → `life_ended(&"max_ticks")` |
| `scripts/sim/bot_base.gd` | `class_name BotBase`; `var rng: RandomNumberGenerator` (osobny, seed z args, NIE z `Rng` gry); `func step() -> void` abstract; `func legal() -> Array` = `GameAPI.available_actions().filter(enabled)` |
| `scripts/sim/bot_random.gd` | `step()`: z prawdopodobieństwem `act_chance` (0.3) bierze losową akcję z `legal()` i woła `GameAPI.decide` |
| `scripts/sim/event_log.gd` | pomocnik do czytania JSONL w testach (`load(path) -> Array[Dictionary]`, `count(name)`) |
| `tests/run.gd` | uruchamia GUT headless na `tests/`, exit code |
| `tests/unit/test_rng.gd`, `test_event_bus.gd`, `test_balance.gd`, `test_game_api.gd`, `test_meta_roundtrip.gd`, `test_save.gd` | patrz §12 |
| `tests/sim/test_headless_life.gd` | patrz §12 |
| `locale/strings.csv` | `key,en,pl` + `HUD_PLAQUE_DEFAULT,THE DEMON,DEMON`, `UI_BACK,BACK,WRÓĆ` |
| `data/assets.json` | `{"assets":[{"id":"theme_9p_panel","file":"assets/theme/9p_panel.png","category":"Interfejs","status":"placeholder"} …]}` |
| `docs/STAN.md` | sekcje: Zrobione (M0 …), W toku, Następne (M1), Znane braki, Dziennik (data, agent, jedna linia) |
| `docs/KOLEJKA.md` | tabela `Q-001 …`: od kogo, do kogo, co, status; na start prośby M0 do grafika (rama docelowa) i do analityka (pierwsza regresja) |
| `docs/DECYZJE.md` | „Kanon + dziennik w jednym pliku (D-pivot 31.10)”, sekcja 7 Propozycje (pusta), sekcja Pytania do autora (otwarte: Q12; reszta rozstrzygnięta – DECYZJE.md §2.16, w tym druga runda 29.10) |
| `docs/SLOWNIK.md` | start: machine, family (verdict/penance/trial), tier, slot (Gniazdo), chute (Zsyp), ring (pierścień), weight (Ciężar), sin, blood, souls, scars, years, crystal (quartz/garnet/onyx/opal), part (scrap), choir, alembic, trophy, hook, furnace, counter (Lada), backroom (Zaplecze), schematic, drafting table (Stół kreślarski), envelope, fate card, hand, shackle (Kajdany), unrest (Niepokój), circle (Krąg), marked (Naznaczony), special (Szczególny), innocent, helper (executioner/confessor), survivor (Ocalony), streak (Passa), upgrade tree (Maszyna), scar tree (Drzewo Blizn), tick |
| `docs/mechaniki/ARCHITEKTURA.md` | §3 przeglądu przepisany + diagram ticku |
| `docs/mechaniki/API.md` | sekcje: Autoloady, Akcje `GameAPI.decide` (tabela id → params → koszt → zdarzenia), Zdarzenia `EventBus` (nazwa → payload), Snapshot (pola); M0 wypełnione tym, co jest |
| `docs/mechaniki/symulacja.md` | 8 wymagań jako zasady kodu, argumenty headless, format JSONL, jak pisać bota |
| `docs/balans/LOG.md` | nagłówek, pierwszy wpis „M0: silnik pusty, runner działa” |
| `docs/SETUP.md` | narzędzia, wersja Godota, polecenia |
| `tools/sim/sim_run.py` | `sim_run.py scenariusz.yaml [--jobs N] [--mode szybki|dokladny]`: czyta YAML, buduje listę przebiegów (seedy, nadpisania, meta), odpala `godot --headless … --sim` w puli procesów (max 10, domyślnie `cpu_count-1`), zbiera JSON ze stdout i dzienniki do `sim/wyniki/<data>-<nazwa>/`, liczy metryki (M0: `lives_ok`, `ticks`, `events_total`), pisze `podsumowanie.md`, porównuje z poprzednim wynikiem tej samej nazwy |
| `tools/sim/metrics.py` | rejestr metryk: nazwa → funkcja(dziennik, summary); M0: `life_length_ticks`, `events_total` |
| `tools/sim/bots.md` | opis profili (9) ze statusem: M0 tylko `losowy` działa (w Godocie), reszta „czeka” |
| `sim/KATALOG.md` | tabela z `Analityk_plan.md` §9 „Katalog kontroli” przepisana pod kanon (rodziny Wyrok/Pokuta/Próba, Zsyp, Chór, Trofea, Lata…) – każdy wpis status `czeka`, pole „kamień, w którym wchodzi” |
| `sim/stan_silnika.json` | `{"commit": "", "data_hashes": {}, "actions_known": ["noop","end_life"], "events_known": [...], "elements": {}}` |
| `sim/scenariusze/regresja/m0_pusty.yaml` | `nazwa: m0-pusty, typ: regresja, boty: [losowy], seedy: [1,2,3], zycia_na_sesje: 1, metryki: [life_length_ticks, events_total], cele: []` |
| `sim/profile_meta/nowe.json` | `Meta.to_dict()` świeżego konta |

## 6. Dane

`balance.json` (M0): tylko `time.tick_seconds = 0.05`. Reszta sekcji pusta, żeby ścieżki istniały.

`stats.json`, `effects_catalog.json`: puste listy ze schematem (projektant perków dopisuje schemat i pierwsze pola w M1).

`assets.json`: tekstury Theme ze statusem `placeholder`.

## 7. Logika krok po kroku

1. **Boot.** `boot.gd` → `Settings.load()`, `Save.load_meta()` (brak pliku = świeże Meta), argumenty. Bez `--sim` → `main.tscn` → `ScreenRouter.show(&"cellar")`.
2. **Start życia** (`GameAPI.start_life(opts)`): `seed = opts.seed ?? Rng master z czasu`; `Rng.set_seed(seed)`; `Run.start({seed, character, circle})`; `Run.systems = []` (M1+ dokłada); `Run.is_alive = true`; `EventBus.emit(&"life_started", {life, seed, character, circle})`.
3. **Tick.** `GameLoop._process` albo `GameAPI.advance(n)` → `Run.tick()`. W M0 nic się nie dzieje poza licznikiem.
4. **Koniec życia.** Tylko przez akcję `end_life` (debug) albo `--max-ticks`. `GameAPI.end_life(reason)` → `Run.is_alive=false` → `life_ended` → `_settle()` buduje `summary = {life, ticks, reason, scars_gained: 0}` → `Meta.lives_played += 1` → `Save.save_meta()` (jeśli enabled) → `life_settled(summary)`.
5. **available_actions (M0):** `noop`, `end_life`. Struktura akcji: `{id: StringName, kind: StringName, params: Dictionary, cost: Dictionary, enabled: bool, why_disabled: StringName, label_key: String}` – od M0 wszystkie pola, żeby boty i UI miały stały kontrakt.
6. **decide:** waliduje przez porównanie `id` + `params` z listą (params porównywane po kluczach podanych w akcji), loguje `action`, wykonuje, zwraca `{ok, reason, result}`.
7. **Dziennik:** JSONL do ścieżki z `--log-events` albo `user://logs/<seed>.jsonl` gdy `Settings.debug_log`. Zamykany w `life_settled` i przy `NOTIFICATION_WM_CLOSE_REQUEST`.
8. **Nadpisania:** `--override=time.tick_seconds=0.1` → `DB.balance.override`; `--overrides=f.json` → każdy klucz; `DB.override_def("machines/sand_cage","work_time_s",4)` – zapis do słownika nadpisań zastosowany po `scan()`. Pliki nigdy nie są zapisywane.
9. **Meta z wejścia:** `--meta=path` → `Meta.load_from_dict(JSON.parse_string(FileAccess.get_file_as_string(path)))` przed pierwszym `start_life`.

Sygnały EventBus (M0): `life_started`, `life_ended`, `life_settled`, `tick_1s`, `settings_changed`, `action`.

## 8. UI / ekrany

- `cellar.tscn`: pusta rama 1920×1080 wg makiety Piwnicy v4 (`ScreenCellar.html`): rama `panel` z obrysem `ink`, tablica u góry z `THE DEMON`, prawy panel 372 px (pusty PanelContainer z nagłówkiem `hd-title` „SAND”), pole gry `void-2`. Wszystko prostokątami; rury i żarówki – w M1 (grafik).
- Debug overlay (`CanvasLayer/Debug`): Label w rogu `tick: n · seed: s · fps` widoczny przy `OS.is_debug_build()`.
- Zaślepki: brak.

## 9. Grafika i animacje

- **W systemie designu:** tokeny kolorów (17), style typografii HD, zasady krawędzi/cieni, zębatki `Animations/machine/*` (do testu pipeline'u animatora).
- **Grafik robi w M0:** `Pal` z tokenów (uruchamia `sync_palette.py`), Theme HD, tekstury 9-patch, import fontów, pusta rama. Zgłasza w `assets.json` jako `placeholder`.
- **Animator w M0:** `tools/art/anim.py` + `assets/anim/machine/machine.tres` z `gear_16_flesh`, `gear_16_ash`, `gear_24_ash`, `gear_32_panel`, `gear_48_panel`, `node_owned`, `node_next`, `hub` (z systemu designu `Animations/machine/*.png`, czasy z `../grafika/05_animacje.md`). Scena testowa `scenes/game/anim_probe.tscn` pokazująca je w ×3 – tylko do sprawdzenia pipeline'u, nie w grze.
- Placeholdery: rama i panel jako `ColorRect` + `Panel` z Theme.

## 10. Samouczek

Brak kwestii. `Meta.tutorial_flags` istnieje (pusty słownik), `TutorialSystem` jeszcze nie. W `docs/mechaniki/14_samouczki.md` mechanik zakłada plik z nagłówkiem i zasadą T1/T2 (`DECYZJE.md` 2.14) oraz pustą tabelą `flaga → kwestia → kamień`.

## 11. Zadania per agent (kolejność)

1. **Mechanik:** `project.godot`, wszystkie autoloady, `Balance`, `balance.json`, `GameLoop`, `ScreenRouter`, `GameAPI`, headless runner, boty, testy, `docs/mechaniki/ARCHITEKTURA.md`, `API.md`, `symulacja.md`, `CLAUDE.md`. Uruchamia GUT i headless. Wpis w `STAN.md`.
2. **Projektant perków:** zakłada `data/stats.json` i `data/effects_catalog.json` (schemat + komentarz, jak dodawać), `docs/perki/README.md` (proces: najpierw `planned`, potem dane). Sprawdza, że `locale/strings.csv` ma format, w którym będzie dopisywał `PERK_*`.
3. **Grafik:** `sync_palette.py` → `Pal`, paleta `.gpl/.hex`, `art/palette.json`; Theme HD + 9-patche; fonty; `cellar.tscn` pusta rama; `data/assets.json`; `docs/grafika/DESIGN_SYSTEM.md` (link, mapa kategorii), `docs/grafika/ekrany/cellar.md` (specyfikacja z makiety v4 – pozycje w px). `ds_sync.py status` czysty.
4. **Animator:** `tools/art/anim.py`, `assets/anim/machine/machine.tres`, `scenes/game/anim_probe.tscn`, `docs/grafika/05_animacje.md` (rozszerzyć: format JSON taśmy, tiki, `hit_frame` liczony od 0 – D40).
5. **Recenzent:** przegląd pod 8 wymagań: czy systemy są `RefCounted`, czy UI woła tylko `GameAPI`, czy `Rng` jest jedynym źródłem losowości, czy harness `gd` łapie zakazy (recenzent celowo wstawia `randi()` w pliku testowym i sprawdza, że harness krzyczy). Werdykt w `docs/recenzje/M0.md`.
6. **Kustosz:** `STAN.md`, `KOLEJKA.md`, `DECYZJE.md`, `SLOWNIK.md`, `docs/SETUP.md`, `docs/agenci/ZESPOL.md` (zaktualizowany o animatora, analityka, promotora, badacza i własność plików z `00_przeglad.md` §2), `docs/briefy/M1.md` (brief na następny kamień).
7. **Analityk:** `tools/sim/sim_run.py`, `metrics.py`, `bots.md`, `sim/KATALOG.md` (wszystkie elementy z kanonu ze statusem `czeka` i numerem kamienia), `sim/stan_silnika.json`, `sim/scenariusze/regresja/m0_pusty.yaml`, `sim/profile_meta/nowe.json`. Uruchamia regresję (3 seedy × bot losowy × 1 życie), zapisuje `sim/wyniki/<data>-m0-pusty/`, wpis w `docs/balans/LOG.md`. **Progi alarmu M0:** runner kończy się kodem ≠ 0; dziennik pusty; różne seedy dają identyczny dziennik (podejrzenie, że seed nie działa); ten sam seed daje różne dzienniki (niedeterminizm).

## 12. Testy

GUT (`tests/unit/`):
- `test_rng.gd`: `test_same_seed_same_sequence`, `test_streams_independent` (losowanie z `victims` nie zmienia `trials`), `test_pick_weighted_distribution` (10 000 losowań, wagi 70/20/10 → ±1,5 pp), `test_state_roundtrip`.
- `test_event_bus.gd`: `test_emit_calls_signal`, `test_log_writes_jsonl`, `test_unknown_signal_warns_not_crashes`.
- `test_balance.gd`: `test_get_path`, `test_override_in_memory_only` (hash pliku niezmieniony), `test_s_to_ticks_rounding`.
- `test_game_api.gd`: `test_decide_rejects_unlisted`, `test_decide_rejects_disabled`, `test_available_actions_schema` (każda akcja ma wszystkie pola), `test_action_logged`.
- `test_meta_roundtrip.gd`: `test_to_dict_load_from_dict_identity`, `test_load_from_file_arg`.
- `test_save.gd`: `test_save_then_load_meta`, `test_migration_from_v0_stub`, `test_disabled_in_sim`.

`tests/sim/test_headless_life.gd`:
- `test_life_runs_without_scenes` (żadna scena nie została zinstancjonowana – licznik w `ScreenRouter` = 0).
- `test_determinism_same_seed` (dwa przebiegi seed 7, bot losowy z seedem bota 7 → identyczne JSONL).
- `test_fixed_step_independent_of_delta` (advance(100) vs 10×advance(10) → identyczny snapshot).
- `test_max_ticks_guard`.

Statystyczne: `test_pick_weighted_distribution` (10 000).

## 13. Kryteria akceptacji

- [ ] F5 → okno 1920×1080, pusta rama Piwnicy, zero błędów/ostrzeżeń; F11 pełny ekran; przy zmianie rozmiaru okna obraz wypełnia cały ekran bez obcinania i bez czarnych pasów (`aspect=expand`, D27); test na 1440p i 4K – tekst ostry, UI przy krawędziach; opcja „skala całkowita” w ustawieniach (`scale_mode=integer`) działa.
- [ ] Nagłówek Silkscreen pokazuje „ŻĄDŁO” poprawnie (fallback Pixelify dla polskich znaków).
- [ ] `godot --headless --path . -s scripts/sim/headless_runner.gd -- --sim --seed=1 --lives=2 --bot=random --log-events=/tmp/l.jsonl` kończy się kodem 0, drukuje JSON z 2 życiami, JSONL ma `life_started`, `life_ended`, `life_settled` ×2.
- [ ] `--override=time.tick_seconds=0.1` zmienia liczbę ticków w summary; `git status` czysty (pliki nietknięte).
- [ ] `--meta=sim/profile_meta/nowe.json` ładuje się; `Meta.to_dict()` round-trip.
- [ ] Wszystkie testy GUT zielone; `harness.py all` → OK; harness łapie wstrzyknięty `randi()` w `scripts/systems/`.
- [ ] `Pal` ma 17 stałych identycznych z `tokens.json`; żaden PNG w `assets/` nie ma koloru spoza palety.
- [ ] Regresja Analityka `m0-pusty` przechodzi, `sim/wyniki/` ma podsumowanie, `LOG.md` ma wpis.
- [ ] `STAN.md`, `KOLEJKA.md`, `SLOWNIK.md`, `API.md` istnieją i opisują stan M0.

## 14. Ryzyka i pułapki

- **Autoload z `class_name`** – Godot ostrzega przy `class_name` na autoloadzie; `Pal` jako autoload bez `class_name` (dostęp `Pal.X` działa przez autoload). Systemy jako `RefCounted` trzymane w `Run.systems`.
- **`SceneTree` jako runner** – `extends SceneTree` + `_init()` działa headless, ale autoloady są dostępne dopiero po pierwszej klatce; w `_init` użyć `call_deferred("_run")` albo `await process_frame` **tylko w runnerze** (runner to nie system; zakaz `await` dotyczy `scripts/systems/`).
- **Determinizm** – `Dictionary` w Godocie 4 zachowuje kolejność wstawiania, ale iteracja po `Array` wynikającym z `DirAccess` nie jest posortowana → `DB.scan` sortuje nazwy plików.
- **Fonty pixel** – w HD Silkscreen 16/24/32/64 są wielokrotnościami 8, więc ostre; Pixelify 22 nie jest natywny – grafik sprawdza ostrość i może zmienić na 24; decyzja w `docs/grafika/typografia.md`.
- **`stretch/mode=canvas_items`** zamiast `viewport` – tekst ostry przy 1440p, sprite'y skalowane całkowicie przez własne `scale`; `scale_mode=integer` **tylko jako opcja w ustawieniach** (D27: domyślnie pełny ekran > idealne całkowite skale); `aspect=expand` wymaga, by rama Piwnicy i tła ekranów rozciągały się poza 16:9 (NinePatch / kotwice), inaczej na 16:10 pojawią się dziury.
- **Harness grep literałów balansu** – da dużo fałszywych alarmów (indeksy, rozmiary); w M0 ustawić jako ostrzeżenie z białą listą plików, nie błąd.

## 15. Co zostawiamy na później

- Piasek, HUD, pauzy → M1. Lokalizacja PL pełna → M12. Dźwięk → M12. Menu główne i ostrzeżenie o treściach → M12 (w M0 boot idzie prosto do Piwnicy). Zapis `Run` w toku (kontynuacja życia po wyjściu) → M12 lub później (decyzja autora; w M0 `Save` zapisuje tylko Meta). Równoległość 10 procesów i strojenie botów → M13 (w M0 `sim_run.py` ma pulę, ale boty tylko losowe).
