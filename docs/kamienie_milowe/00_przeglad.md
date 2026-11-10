# Kamienie milowe „Borrowed Time” – przegląd i zasady pracy

> Plan implementacji dla agentów Claude Code. Zastępuje stary plan M0–M10 z 23.10.2026 (`../zrodla/Start_i_plan_M.md`). Mechaniki: **`../DECYZJE.md` jest kanonem** – gdy ten plan albo którykolwiek kamień przeczy `DECYZJE.md`, obowiązuje `DECYZJE.md`, a kamień trzeba poprawić. Każdy kamień to osobny plik `Mxx_*.md`, napisany tak, żeby agent mógł go wziąć i zaimplementować bez pytania.

Stan: 28.10.2026. Wszystkie liczby, grafiki, assety i dane w tym planie są **robocze** i będą zmieniane – trzymamy je w danych (`data/`), nie w kodzie.

---

## 1. Jak pracujemy

1. **Pionowy wycinek najpierw.** M0–M3 dają jedno pełne życie: piasek leci → fala z Zsypu → ofiara do Maszyny → Krew/Dusze → piasek się kończy → podsumowanie → Blizny → perk → nowe życie. Dopiero potem szerokość (12 Maszyn, Koperty, Lata, postacie). Nie dodajemy mechanik spoza kamienia, w którym jesteśmy.
2. **Jeden kamień = jedna sesja (albo kilka sesji) = jedna gałąź Git** `m02-posadzka`, `m03-blizny`… Na start sesji agent czyta: `CLAUDE.md`, `docs/STAN.md`, `docs/KOLEJKA.md`, `../DECYZJE.md`, plik kamienia, wskazane `mechaniki/*.md`. Najpierw wypisuje plan plików, potem implementuje, na końcu odhacza kryteria akceptacji.
3. **Placeholdery w docelowym stylu.** Co jest w systemie designu (`docs/grafika/04_assety.md` (lista assetów): ofiary, Kat, Spowiednik, 12 Maszyn seria B, Zaplecze, Lada, karty, postacie, zębatki) bierzemy od razu. Brakujące rysujemy prostokątami w kolorach `Pal.*` z napisem Silkscreen i zgłaszamy grafikowi w `KOLEJKA.md`. Grafika nigdy nie blokuje kodu.
4. **Liczby w danych, nie w kodzie.** Każda wartość balansu (koszt, szansa, czas, limit) siedzi w `data/*.tres` albo `data/balance.json`. W kodzie nie ma literałów balansu – test harnessu `gd` to sprawdza. Wartość nieustalona przez autora = `# ROBOCZE` w danych + wpis w `KOLEJKA.md`.
5. **Po każdym kamieniu:** F5 bez błędów i ostrzeżeń w konsoli → `godot --headless -s tests/run.gd` zielone → `python tools/harness/harness.py all` → `git commit` → kustosz aktualizuje `docs/STAN.md` (sekcja „Zrobione” dostaje wpis `Mxx`), zamyka prośby w `KOLEJKA.md`, dopisuje nowe hasła do `SLOWNIK.md`.
6. **Testy z autorem**: po **M2** (15 min: czy klik-klik i rytm fal są przyjemne), po **M5** (30 min: czy drzewko schematów i 12 Maszyn dają wybór), po **M8** (30 min: czy Koperty i Ręka są czytelne) – ~~obowiązkowy~~ odłożony, bez STOP (D59, D83, D111). Wrażenia autora → kustosz zapisuje w `DECYZJE.md` (sekcja Propozycje → autor zatwierdza) → dopiero potem następny kamień.
7. **Analityk po każdym kamieniu z nową mechaniką – obowiązkowo.** Po zakończeniu kamienia (po recenzencie, przed kustoszem albo równolegle z nim) uruchamiany jest `claude --agent analityk`. Analityk **przepisuje/rozszerza silnik symulacji** o nowy element: dopisuje kontrole do `sim/KATALOG.md`, metryki liczone z dziennika zdarzeń, zachowanie botów dla nowych akcji z `available_actions()`, scenariusz regresji w `sim/scenariusze/regresja/`, robi pierwszy pomiar (sweep głównej liczby + A/B) i zapisuje punkt odniesienia w `sim/stan_silnika.json` i `docs/balans/LOG.md`. To nie jest opcja: kamień **nie jest zamknięty**, dopóki regresja Analityka nie przechodzi, a jego wpis nie jest w `STAN.md`. Analityk nigdy nie zmienia kodu ani danych gry – prośby zgłasza w `KOLEJKA.md`.
8. **Agent nie zgaduje decyzji.** Otwarte pytania są w `DECYZJE.md` §4 (po 29.10 zostało Q12; reszta – w tym Klucz D1, Warsztat D14b, cele schematów D5b, ekran Paktu D13b – rozstrzygnięta w §2.16 jako D-numery, część z liczbami roboczymi). Używa wartości roboczej stamtąd, oznacza `# ROBOCZE`, zgłasza w kolejce. Rzeczy odłożone są w `POZA_MVP.md` – nie implementujemy ich bez decyzji autora.

---

## 2. Zasada używania wszystkich agentów

W każdym kamieniu biorą udział **wszyscy agenci** w stałej kolejności (A3 z `DECYZJE.md`): **mechanik → projektant perków → grafik → animator → recenzent → kustosz → analityk**. Jeśli dany agent w kamieniu nie ma pracy merytorycznej, dostaje zadanie kontrolne (np. projektant perków w M1: przegląd, czy rejestr statów ma pola, których będą potrzebować perki Klepsydry). Każdy agent zmienia tylko własne pliki (własność: `../agenci/ZESPOL.md` + uzupełnienia niżej) i przekazuje pracę przez `docs/STAN.md`, `docs/KOLEJKA.md` i kontrakty (`data/stats.json`, `data/effects_catalog.json`, `docs/mechaniki/API.md`, `data/assets.json`, `docs/SLOWNIK.md`).

Własność plików (uzupełnienie do `../agenci/ZESPOL.md` pod nową architekturę):

| Ścieżka | Właściciel |
| --- | --- |
| `scripts/autoload/`, `scripts/systems/`, `scripts/resources/`, `scripts/sim/` (runner, `bot_base.gd`), `scenes/game/`, `tests/`, `data/balance.json`, `data/stats.json`, `data/effects_catalog.json`, `data/machines/`, `data/crystals/`, `data/parts/`, `data/sins/`, `data/victims/`, `data/helpers/`, `data/rooms/`, `docs/mechaniki/`, klasa `CharacterDef` | mechanik |
| `data/perks/`, `data/fate_cards/`, `data/envelopes/`, `data/upgrade_nodes/`, `data/shackles/`, `data/pacts/`, `data/characters/` (liczby boon/bane), `data/schematics/` (treść celów i ceny), nowe id `missing` w `data/assets.json`, wiersze `PERK_*`, `CARD_*`, `ENV_*`, `NODE_*`, `SHACKLE_*`, `PACT_*`, `SCHEM_*` w `locale/strings.csv`, `docs/perki/` | projektant perków |
| `assets/`, `art/`, `scenes/ui/`, `scenes/cellar/`, `scenes/screens/`, `scripts/ui/`, `shaders/`, `assets/theme/`, `data/assets.json` (właściciel; Projektant dopisuje tylko nowe id `missing`, Animator wpisy animacji), `docs/grafika/`, system designu | grafik |
| `assets/anim/`, `art/anim_v3/`, pliki `SpriteFrames` `*.tres` w `assets/anim/`, sekcja Animacje systemu designu | animator |
| `docs/STAN.md`, `docs/KOLEJKA.md`, `docs/DECYZJE.md`, `docs/SLOWNIK.md`, `docs/briefy/` | kustosz |
| `tools/sim/`, `sim/`, `docs/balans/`, `scripts/sim/bots/bot_*.gd` | analityk |
| `tools/data/gen_upgrade_nodes.py` (tworzy; Projektant uruchamia) | reżyser |
| `tools/harness/`, `.claude/` | tylko za zgodą autora |
| nic (tylko czyta) | recenzent |

### Tabela: kamień → kto co robi, w jakiej kolejności

| Kamień | mechanik | projektant perków | grafik | animator | recenzent | kustosz | analityk |
| --- | --- | --- | --- | --- | --- | --- | --- |
| M0 | autoloady, DB, GameAPI szkielet, tick, headless, Rng, EventBus+dziennik | zakłada `effects_catalog.json`, `stats.json` (puste rejestry z nagłówkami) | Pal z tokenów, Theme HD, fonty, rama Piwnicy 1920×1080 | `anim.py` → `SpriteFrames` pipeline, test na zębatce | przegląd architektury vs 8 wymagań | STAN/KOLEJKA/DECYZJE/SLOWNIK start | runner headless `sim_run.py` na pustym `GameAPI`, pusta regresja |
| M1 | Hourglass, pauzy, alarm, TutorialSystem stub | staty Klepsydry w rejestrze | prawy panel HUD, klepsydra 64 px, tablica, rama alarm | klepsydra: przesypywanie, alarm | AC M1 | słownik: sand, pause reason | metryka `life_length_s`, bot `losowy` żyje do 0:00 |
| M2 | Floor, Machine, Chute, Victim, Resolve, Passa, Krew/Dusze | tabela Ciężarów/grzechów jako dane, `effects_catalog` dla premii | posadzka, ściana, Zsyp, pierścienie, 3 Maszyny ×2, ofiary ×3, plamy, MACHINES tab, ekran Budowy | 3 Maszyny praca/idle, ofiara idzie/spada, krew `_reduced` | AC M2, szansa Próby 10 000 | STAN, słownik Zsyp/pierścień/Passa | boty krwawy/duszny/losowy, metryki łupu, regresja `m2_posadzka` |
| M3 | LifeSystem, ScarTree, Meta/Save | 34 perki jako dane, teksty, status `implemented`/`waiting` | ScreenLifeSummary, ScreenScarTree, 41 ikon z makiety | latające klepsydry, wyrycie rany | AC M3, save round-trip | STAN, decyzje z testu #2 | kampania 3 życia, profil meta z pliku, krzywa Blizn |
| M4 | części, kryształy, rozbiórka, Counter, Backroom, Kaplica | pozycje Lady jako dane, 4 karty Kaplicy, 4 kryształy opisy | CRYSTALS tab, Lada, mapa Zaplecza, Złomowisko, Kaplica, plakietki | kryształ w slocie, kadzidło Kaplicy, mapa animacje | AC M4 | słownik Zaplecze/Lada | bot kupuje na Ladzie; metryki Upust/Okup; kontrola kryształów |
| M5 | SchematicSystem, 12 Maszyn logika, tagi, oferta | cele tier II/III, koszty, teksty 12 schematów | Stół kreślarski HD, 12 Maszyn na posadzce, panel Wnętrze | 12 Maszyn seria B taśmy → `SpriteFrames`, pergamin | AC M5, test #2 z autorem | STAN, decyzje | kontrola każdej Maszyny (martwa <5%), rodzin (>60%), sweep kosztów |
| M6 | Survivor, Choir, Alembic, Helper | efekty Szczególnych w Chórze, tabela Alembiku | karta Ocalonego, Chór, Alembik, HELPERS tab | Kat/Spowiednik HD idle/akcja, kotły, chór | AC M6 | słownik Chór/Alembik | bot `automation`, metryki pomocników, kontrola Alembiku (rozkład) |
| M7 | Trophy, Haki, Piec, Szczególni, Naznaczeni, Tłum/Sito | 5 specjalnych Trofeów, Tłum/Sito tabele | Hakownia, taca, poświata rzadkich, ROOMS pełny | Szczególni glow, piec, haki | AC M7 | STAN | kontrola Trofeów (powieś vs spal), Tłum vs Sito A/B |
| M8 | Envelope, Hand, DemonSystem, Key, efekty kart | ~~48~~ ok. 70 kart (74 w danych, D107) + 5 Kopert jako dane, Drobny Druk | stół otwierania, karty 240×344, dolny pasek, EffectChip | rozerwanie Kopert, odsłonięcia r5–7, palenie | AC M8 (~~test #3~~ – bez testu, D83/D111) | STAN, decyzje | kontrola Kopert (rozkład vs wagi, wartość na walutę), bot `hazardzista` |
| M9 | Years, Shackles, finał, Kręgi | 11 Kajdan (D31) + 6 Ostatnich jako dane | pasek lat, ikony Kajdan, karty Kajdan, Scena, koniec gry | przesypywanie lat do demona | AC M9 | STAN | kampania do finału, życia do finału, profil runu, Niepokój |
| M10 | UpgradeTreeSystem | 70 węzłów z danymi wg `perki/02` (D3, liczby robocze) | ScreenUpgradeTree HD | zębatki, rury z piaskiem | AC M10 | STAN, KOLEJKA (kalibracja) | kontrola węzłów (martwe, obowiązkowe), sweep cen |
| M11 | CharacterSystem, odblokowania | 5 postaci jako dane | wybór postaci, plansza odblokowania | wjazd postaci 7 klatek | AC M11 | STAN | macierz postać × bot, ±10% od Skazańca |
| M12 | TutorialSystem pełny, Settings, lokalizacja | kwestie demona PL/EN | Menu/Ustawienia/Intro/Pauza HD, dźwięk UI | ogranicz ruch warianty | AC M12 | słownik, STAN | bot `nowicjusz` z opóźnieniami, regresja pełna |
| M13 | dostarcza brakujące zdarzenia/akcje, poprawki balansu | strojenie treści wg raportów | wykresy do raportu HTML (styl) | – | przegląd narzędzi sim | LOG, decyzje balansu | **właściciel kamienia**: pełny silnik, 9 botów, kampanie, raport |
| M14 | GodotSteam, eksport, osiągnięcia | osiągnięcia jako dane | kapsułki, zrzuty | trailer klipy | AC M14 | STAN | regresja na buildzie eksportowym |

Dodatkowo **promotor** po M2, M5, M8, M12 (15 s nagrania → wersje robocze), **badacz** przed M8 (Koperty w innych grach) i M13 (metody balansu w incrementalach) – na polecenie autora.

---

## 3. Architektura docelowa

### 3.1 Struktura folderów

```
project.godot
addons/gut/                      testy (GUT)
assets/
  fonts/        Silkscreen, PixelifySans (+ OFL)
  palette/      borrowed_time.gpl / .hex (generowane z tokenów)
  theme/        main_theme.tres, 9p_*.png
  sprites/      cellar/, machines/, victims/, helpers/, ui/, backroom/, counter/, cards/, characters/, trophies/
  anim/         <rzecz>/<id>.png (taśmy) + <rzecz>.tres (SpriteFrames)
  sfx/  music/
data/
  balance.json                 wszystkie parametry (sekcje per system)
  stats.json                   rejestr statów (co mogą zmieniać perki/karty/Kajdany)
  effects_catalog.json         typy efektów: planned / implemented
  machines/  crystals/  parts/  sins/  victims/  helpers/  rooms/  characters/
  schematics/  envelopes/  fate_cards/  perks/  upgrade_nodes/  shackles/
  assets.json                  manifest grafik (grafik)
scenes/
  main/        boot.tscn, main.tscn (ekrany jako dzieci CanvasLayer)
  cellar/      cellar.tscn + floor/, wall/, bottom_bar/
  screens/     build/, counter/, backroom/, choir/, alembic/, hooks/, chapel/, schematics/, envelope/,
               life_summary/, scar_tree/, upgrade_tree/, character_select/, character_unlock/,
               shackle_pick/, demon_scene/, game_end/, menu/, settings/, intro/, pause/
  ui/
    components/  tag, meter, resource_counter, part_tile, crystal_tile, damned, machine_view,
                 blood_stain, envelope, fate_card, hand_slot, effect_chip, perk_node, gear_node, ...
    hud/         right_panel.tscn, hourglass_hud.tscn, plaque.tscn, demon_speech.tscn, hand_button.tscn
  game/        minimalne sceny do testów (bez grafiki)
scripts/
  autoload/    pal.gd rng.gd event_bus.gd db.gd settings.gd meta.gd run.gd hourglass.gd save.gd game_api.gd
  resources/   *_def.gd (klasy Resource), balance.gd
  systems/     *_system.gd (RefCounted, bez węzłów)
  sim/         headless_runner.gd, bot_base.gd (minimalny bot do testów), event_log.gd
  ui/          skrypty scen UI (tylko czytają stan, wołają GameAPI)
shaders/       demonic_holo.gdshader, sand_flow.gdshader, dither_dim.gdshader
locale/        strings.csv (key, en, pl)
tests/         unit/, stats/ (10 000 rzutów), sim/ (headless), fixtures/, run.gd
tools/         harness/ (harness.py, gd_lint, palette check), art/ (grid_to_png, anim_v3.py – D176, ds_sync.py), archiwum/ (anim_pixel.py – stary pixel art), sim/ (runner, boty, raport – analityk), sync_palette.py
sim/           scenariusze/ (regresja/), profile_meta/, wyniki/, KATALOG.md, stan_silnika.json
docs/          STAN.md KOLEJKA.md DECYZJE.md SLOWNIK.md mechaniki/ perki/ grafika/ balans/ briefy/
```

### 3.2 Autoloady (kolejność w Project Settings)

| # | Nazwa | Plik | Odpowiada za |
| --- | --- | --- | --- |
| 1 | `Pal` | `scripts/autoload/pal.gd` | stałe kolorów z tokenów (`Pal.ALARM`, `Pal.FLESH`…), `Pal.FAMILY_FRAME[family]`, `Pal.RARITY_FRAME[1..7]`, `Pal.CRYSTAL[id]`. Generowany `tools/sync_palette.py`. Może być `class_name`, ale rejestrujemy też jako autoload dla wygody w edytorze. |
| 2 | `Rng` | `rng.gd` | master seed + **osobny strumień na system**: `Rng.stream("victims")`, `"trials"`, `"alembic"`, `"envelopes"`, `"marked"`, `"offers"`, `"shackles"`, `"upgrade"`. `roll(stream, p) -> bool`, `pick_weighted(stream, Array[[item, w]])`, `randi_range(stream, a, b)`. Seed w save i w logu zdarzeń. |
| 3 | `EventBus` | `event_bus.gd` | wszystkie globalne sygnały + `emit(name: StringName, payload: Dictionary)` który (a) emituje sygnał o tej nazwie, (b) dopisuje do dziennika `{t_tick, t_sand, life, name, payload}` jeśli dziennik włączony (`--log-events=path.jsonl` albo `EventBus.enable_log(path)`). |
| 4 | `DB` | `db.gd` | rejestr danych: ładuje `data/**/*.tres` przez `DirAccess`, `DB.machine("key_box")`, `DB.machines_by_family(family)`, `DB.balance` (instancja `Balance` z `balance.json` + nadpisania), `DB.stats`, `DB.effects`. Walidatory danych uruchamiane na starcie w trybie debug i w harnessie. |
| 5 | `Settings` | `settings.gd` | `user://settings.cfg`: `blood_mode` (`full`/`reduced`), `reduce_motion`, `screen_shake`, głośności, `locale`, rozdzielczość/okno. Sygnał `changed(key)`. |
| 6 | `Meta` | `meta.gd` | stan **trwały**: Blizny, `perks_owned`, `perks_paid`, odblokowane postacie, postęp celów postaci, `lives_played`, statystyki łączne, `tutorial_flags`, `circle_unlocked`, `machines_known` (sylwetki w drzewku). Da się załadować z pliku na starcie (`--meta=path.json`). |
| 7 | `Run` | `run.gd` | stan **bieżącego życia** (czysty słownik + typowane pola): piasek, Krew, Dusze, Złom, kryształy, Gniazda, Maszyny na posadzce, ofiary przy pierścieniach i w rynnie, pomocnicy, Chór, Alembik, Trofea, Haki, Ręka, efekty czasowe, Lata, Kajdany, profil runu, postać, czas życia w tickach. **Trzyma instancje systemów** i woła `tick()` na każdym w stałej kolejności. |
| 8 | `Hourglass` | `hourglass.gd` | upływ piasku w tickach, stos pauz, mnożniki tempa, limit +1 s/zabójstwo, alarm, `life_ended` przy 0. Zob. M1. |
| 9 | `Save` | `save.gd` | `user://save.json` (Meta + opcjonalnie Run w toku), wersja formatu + migracje, zapis przy `life_settled`, przy wyjściu i co 60 s gry. |
| 10 | `GameAPI` | `game_api.gd` | **jedyne wejście decyzji**: `decide(action: Dictionary) -> Dictionary` (`{ok, reason, result}`), `available_actions() -> Array[Dictionary]` (`{id, kind, params, cost, enabled, why_disabled}`), `snapshot() -> Dictionary` (stan do botów), `advance(ticks)` (tylko headless), `start_life(opts)`, `end_life()`. UI woła wyłącznie `GameAPI.decide(...)`. |

Zasada: **UI tylko czyta stan (`Run`, `Meta`, sygnały) i emituje intencje przez `GameAPI.decide()`.** Logika w systemach. Pomocnicy, boty i samouczek wołają te same funkcje.

### 3.3 Stały krok czasu

- `TICK = 0.05 s` (20 ticków/s) w `balance.json` → `time.tick_seconds`. Godot: `GameLoop` (węzeł w `main.tscn`) akumuluje `delta` i woła `Run.tick()` w pętli `while acc >= TICK`. Headless: `GameAPI.advance(n)` woła `Run.tick()` n razy bez czekania.
- Każdy system ma `tick(ticks: int = 1)` i nie zna `delta`, `Time` ani węzłów. Czas w systemach liczony w tickach (`int`), konwersje przez `Balance.s_to_ticks(s)`.
- Kolejność ticku w `Run.tick()`: `Hourglass → YearsSystem → ChuteSystem → MachineSystem → ResolveSystem (kolejka wyników) → SurvivorSystem → HelperSystem → BackroomSystem (produkcja) → CounterSystem (odnawianie ofert) → EnvelopeSystem (Drobny Druk) → SchematicSystem (oferta) → DemonSystem → TutorialSystem → LifeSystem`. Systemy nieistniejące w danym kamieniu są po prostu pominięte.

### 3.4 Klasy Resource (`scripts/resources/`, `class_name X extends Resource`)

| Klasa | Pola (minimum; pełne w kamieniu, który ją wprowadza) | Kamień |
| --- | --- | --- |
| `Balance` | wszystkie sekcje `balance.json` jako słownik + `get(path)`, `override(path, value)`, `s_to_ticks` | M0 |
| `SinDef` | `id` (greed, wrath, sloth, pride, envy, gluttony, lust), `name_key`, `icon` | M2 |
| `VictimDef` | `id` (weight class: contrite, light, medium, heavy, hardened, innocent, special_*), `weight_share`, `blood`, `souls`, `only_currency`, `is_rare`, `sprite`, `work_time_mult`, `trial_points_add`, `special_id` | M2 (rzadcy M7) |
| `MachineDef` | `id`, `name_key`, `family` (verdict/penance/trial), `tier`, `slot_size` (1/2/4), `cost` {sand, blood, souls, scrap, crystal_any}, `work_time_s`, `crystal_slots` (0/1), `tags` [series, sin], `series_size`, `sin`, `trial_base_survive`, `trophy_chance`, `survivor_chance`, `special_rule` (StringName), `sprite_frames` | M2 (12 w M5) |
| `PartDef` | `id` (scrap – jedyna część, D14), `name_key`, `rarity`, `icon` | M4 |
| `CrystalDef` | `id` (quartz, garnet, onyx, opal), `rarity`, `effect_by_family` {verdict:{…}, penance:{…}, trial:{…}} – efekty z katalogu | M4 |
| `RoomDef` | `id` (choir, alembic, hooks, furnace, scrapyard, workshop, chapel), `kind` (start/build/key), `build_cost`, `upgrades[]` (ceny miejsc/kotłów/Haków), `produce` {part, amount, every_s} (tylko Złomowisko), `on_open_effects[]` (Warsztat: `build_sand_mult 0.85` – D14b) | M4 |
| `HelperDef` | `id` (executioner, confessor), `families[]`, `weights[]`, `bonus` (efekty), `upkeep` {blood_per_30s / sand_per_30s}, `hire_cost`, `hire_growth`, `fetch_time_s` | M6 |
| `SchematicDef` | `id` = machine id, `machine`, `requires[]` (poprzednicy), `goal` {kind, count}, `cost` (jak MachineDef.cost ale za odblokowanie), `offerable` | M5 |
| `EnvelopeDef` | `id` (grey, red, ash, black, fine_print), `source`, `price` {blood, souls, sand}, `price_growth`, `price_round`, `card_count`, `pick`, `rarity_weights`, `bad_chance`, `max_bad`, `pool_tags[]` | M8 |
| `FateCardDef` | `id`, `name_en`, `kind`, `rarity`, `timing`, `effects[]`, `duration_s`, `charges`, `pool_tags[]`, `is_bad`, `art`, `clause_ok` | M8 |
| `PerkDef` | `id`, `branch`, `tier`, `base_cost`, `requires[]`, `requires_any`, `effects[]`, `price_effects[]` (Pakty), `icon`, `pos` {angle, radius, offset} | M3 |
| `MachineNodeDef` | `id`, `branch`, `lane`, `ring`, `kind` (normal/notable/keystone), `rank`, `cost_sand`, `stat`, `value`, `neighbors[]`, `pos` | M10 |
| `ShackleDef` | `id`, `tag`, `is_final`, `effects[]`, `name_key`, `icon` | M9 |
| `CharacterDef` | `id`, `start_machine`, `boon[]`, `bane[]`, `unlock` {mode, after_lives, goal}, `portrait`, `silhouette`, `background` | M11 |

Rejestr: `DB` ładuje wszystko na starcie; `DB.validate()` sprawdza (tier I bez slotu, suma udziałów Ciężarów = 100%, każdy efekt z katalogu ma status, każdy klucz tekstu istnieje w `strings.csv`).

### 3.5 Systemy (`scripts/systems/`, `class_name XSystem extends RefCounted`)

| System | Robi | Kamień |
| --- | --- | --- |
| `HourglassSystem` (autoload `Hourglass`) | piasek, pauzy, mnożniki, alarm, +1 s za zabójstwo z limitem | M1 |
| `FloorSystem` | 15 miejsc na posadzce (siatka 5×3 niewidoczna), Gniazda jako licznik, zajęcie/zwolnienie miejsc przez Maszyny 1/2/4 | M2 |
| `MachineSystem` | budowa (koszt, Gniazda, schemat), stany `idle → occupied → active → cooldown`, cykl w tickach, Seria, slot kryształu, rozbiórka, boosty na czas (Szał, Naoliwione Tryby) | M2, M4, M5 |
| `ChuteSystem` (Zsyp) | fale, rynna (bufor), pierścienie, Tłum/Sito, karty przyzwania, Shuffle | M2, M7 |
| `VictimSystem` | losowanie ofiary (Ciężar, grzech, rzadcy, Naznaczeni), wycena, mnożnik postępu ×1,25/5 min | M2, M7 |
| `ResolveSystem` | wynik Maszyny: Wyrok/Pokuta/Próba, dopasowanie grzechu, Passa, Trofeum, Ocalony, ofiary jednej waluty, Granat/Onyks/Opal | M2, M4, M6, M7 |
| `SurvivorSystem` | karta Ocalonego, timer 15/30 s, Chór (miejsca, dochód, Szczególni), Alembik (kotły, losowanie), Próg | M6 |
| `HelperSystem` | Kat/Spowiednik: rekrutacja, najem, przypisanie do Maszyny, algorytm brania, `WAITING`, utrzymanie, premie | M6 |
| `TrophySystem` | taca max 4, Haki, Piec, specjalne Trofea, Klepsydra Naznaczonego | M7 |
| `BackroomSystem` | mapa Zaplecza: pomieszczenia od startu / BUILD / za kluczem, Złomowisko, Warsztat (−15% piasku na budowę), Kaplica (Pokój Ofiary), klucze – `use_key(target)` z wyborem pomieszczenie / `slot` / `year` (D1) | M4, M8 |
| `CounterSystem` (Lada) | pozycje Lady: Upust, Okup, Danina, Szał, Łaska, kryształy (oferta 2 szt./5 min), najem, pozycje za Lata | M4, M6, M9 |
| `SchematicSystem` | drzewko schematów na życie, cele, zakup, oferta demona (5:00, co 10:00), sylwetki znane | M5 |
| `EnvelopeSystem` | zakup Kopert, losowanie kart wg wag, pule, Popielata 1 z 3, Czarna, Drobny Druk, reroll, klauzule | M8 |
| `HandSystem` | 2 sloty (max 3 – Deeper Pockets, D18), zagranie klik = od razu, pełna Ręka przy TAKE | M8 |
| `YearsSystem` | lata z czasu, Naznaczeni, wydatki, Niepokój (progi), Kajdany (wybór 1 z 3 wg profilu), Scena Demona, koniec gry, Kręgi, profil runu | M9 (profil runu od M2 jako liczniki) |
| `LifeSystem` | start życia (postać, perki, Maszyna startowa), koniec życia (0 piasku), rozliczenie Blizn, `life_settled`, kolejność ekranów po śmierci | M3 |
| `ScarTreeSystem` | zakup perka (cena bazowa + liczba wyrytych), reset darmowy, warunki (requires, requires_any), aktywny Pakt od Kręgu V | M3 |
| `UpgradeTreeSystem` | drzewko Maszyny na życie za piasek, sąsiedztwo, sumy premii, reset po śmierci | M10 |
| `CharacterSystem` | modyfikatory postaci, Maszyna startowa, postęp celów, odblokowania na `life_settled` | M11 |
| `TutorialSystem` | kolejka kwestii demona, flagi w `Meta.tutorial_flags`, „każda raz na grę”, pomiń | M1 (stub), M12 (pełny) |
| `DemonSystem` | dolny pasek: kolejka dialog/oferta (oferta ma pierwszeństwo), nastrój z profilu runu, komentarze | M8 (stub od M1 przez Tutorial) |
| `EffectSystem` (pomocniczy) | wykonuje efekty z `effects_catalog.json` na statach (`stats.json`): modyfikatory stałe (perki, postać, Kajdany, Łaski) i czasowe (EffectChip) – jedna warstwa modyfikatorów `StatLayer` | M3 (fundament), potem rośnie |

### 3.6 Przepływ scen

```
Boot → (ostrzeżenie o treściach, raz) → MainMenu
  → [od M11: CharacterSelect, jeśli odblokowana >1 postać] → Cellar (główna, czas płynie)
     nakładki z pauzą: Build, Schematics, EnvelopeOpen, DemonCounter, ShacklePick, DemonScene, Pause
     ekrany bez pauzy: Backroom (mapa) → Choir / Alembic / Hooks / Chapel; UpgradeTree (pauza)
  → życie kończy się → [CharacterUnlock ×n] → LifeSummary → (ScarTree) → BEGIN LIFE → Cellar
  → Próg drugi raz → GameEnd → MainMenu (nowy Krąg)
```

Wszystkie ekrany to dzieci `CanvasLayer` w `main.tscn`, sterowane przez `ScreenRouter` (`scripts/ui/screen_router.gd`), który na `show(screen)` woła `Hourglass.push_pause(screen_id)` dla ekranów z pauzą i `pop_pause` przy zamknięciu. Esc wraca o poziom.

---

## 4. Osiem wymagań „gotowości do symulacji” – twarde zasady kodu

Z `Analityk_plan.md` §6 i F12 w `DECYZJE.md`. Obowiązują **od M0**; recenzent sprawdza je w każdym kamieniu.

| # | Wymaganie | Jak w kodzie | Test |
| --- | --- | --- | --- |
| 1 | **Logika bez ekranu** | systemy to `RefCounted`, nie `Node`; nie importują niczego z `scenes/` ani `scripts/ui/`; żadnego `get_node`, `await`, `Timer`, `Tween` w `scripts/systems/` i autoloadach poza `Save/Settings` | `tests/sim/test_headless_life.gd`: całe życie bez instancjonowania żadnej sceny; harness `gd`: grep zakazanych wywołań |
| 2 | **Stały krok czasu** | `TICK` z danych, `Run.tick()`, systemy liczą w tickach, `GameAPI.advance(n)` | ten sam seed + ta sama lista decyzji = identyczny stan po N tickach, niezależnie od FPS (test porównuje hash snapshotu) |
| 3 | **Powtarzalność** | `Rng` z master seedem, strumień per system; zakaz `randi()`, `randf()`, `shuffle()` poza `rng.gd` | harness grep; test: dwa życia z seedem 42 → identyczny dziennik |
| 4 | **Interfejs decyzji** | każda decyzja gracza = `GameAPI.decide({id:"build_machine", machine:"sand_cage"})`; UI nie woła systemów bezpośrednio | harness grep w `scripts/ui/`: wolno tylko `GameAPI.`, `Run.` (odczyt), `Meta.` (odczyt), `Settings.`, `EventBus.connect` |
| 5 | **Lista dostępnych akcji** | `GameAPI.available_actions()` zwraca wszystkie legalne akcje z kosztem i `enabled`; `decide()` odrzuca akcję, której nie ma na liście (`reason: "not_available"`) | test: dla 1000 losowych stanów każda akcja z listy z `enabled=true` wykonuje się z `ok=true` |
| 6 | **Dziennik zdarzeń** | `EventBus.emit(name, payload)` → JSONL; każde zdarzenie ma `t_tick`, `life`, `seed`; lista zdarzeń w `docs/mechaniki/API.md` sekcja „Zdarzenia” | test: dziennik z życia parsuje się; każde zdarzenie z API.md pojawia się co najmniej raz w teście pokrycia |
| 7 | **Nadpisywanie wartości** | `DB.balance.override("hourglass.start_sand", 240)`; z linii poleceń `--override=path=value` (wielokrotnie) albo `--overrides=file.json`; nadpisać da się też pola `.tres` przez `DB.override_def("machines/sand_cage", "work_time_s", 4)` – tylko w pamięci | test: nadpisanie zmienia wynik, pliki nietknięte (hash) |
| 8 | **Stan meta z wejścia** | `--meta=sim/profile_meta/konto-srednie.json` → `Meta.load_from_dict()` przed `start_life`; `Meta.to_dict()` symetryczne | test: round-trip `to_dict → load_from_dict → to_dict` identyczny |

Tryb headless: `godot --headless --path . -s scripts/sim/headless_runner.gd -- --sim --seed=42 --lives=3 --bot=random --log-events=out.jsonl --override=hourglass.start_sand=200 --meta=profile.json --character=condemned --circle=1`. Runner nie ładuje `main.tscn`, tworzy autoloady (są i tak), woła `GameAPI.start_life()`, w pętli `advance(20)` + bot decyduje, do `life_settled`; kończy z kodem 0 i podsumowaniem JSON na stdout.

---

## 5. Konwencje

- GDScript Godot 4.x (standard), typowanie statyczne, `snake_case` pliki/funkcje, `PascalCase` klasy; nazwy wg `docs/SLOWNIK.md` (`machine`, `chute`, `ring`, `choir`, `alembic`, `trophy`, `hook`, `shackle`, `scar`, `years`, `marked`, `special`, `innocent`, `weight` = Ciężar, `sin`, `family`, `crystal`, `scrap`). Komentarze mogą być po polsku.
- Teksty gracza: `tr("KEY")`, `locale/strings.csv` (`key,en,pl`); makiety i teksty w grze po angielsku, PL tłumaczenie. Klucze: `UI_*`, `HUD_*`, `MACHINE_<id>_NAME/DESC`, `CARD_*`, `PERK_*`, `TUT_*`, `DEMON_*`.
- Dane: `.tres` dla definicji (edytowalne w inspektorze), `balance.json` dla parametrów, `stats.json` i `effects_catalog.json` dla kontraktów. Każda liczba w danych ma komentarz/pole `note` ze źródłem (np. `"Kolejka v3 §2"`) i `# ROBOCZE` gdy nieustalona.
- Sygnały zamiast odwołań w górę; `EventBus.emit()` zamiast własnych sygnałów globalnych.
- Efekty (perki, karty, kryształy, Kajdany, postacie, Pokój Ofiary) to **wpisy z `effects_catalog.json`** wykonywane przez `EffectSystem` na statach z `stats.json`. Nowy efekt = najpierw wpis `planned` (projektant perków może już go użyć), potem kod + test → `implemented`.
- Krew: każdy krwawy element ma wariant `_reduced`; `BloodStain` osobny węzeł; `Settings.blood_mode` sprawdzany przez komponent, nie przez system.
- UI: kolory tylko `Pal.*`; bez gradientów, zaokrągleń, antyaliasingu, przezroczystości (wyjątki: `bulb-glow`, przygaszone ikony perków); skale całkowite, Nearest. Ilustracje świata v3 (D175): wpis w `data/assets.json` z `filter: "linear"` + `display_scale`, przezroczystość i AA dozwolone; krew z `_reduced`.
- Przed większą zmianą plan plików i akceptacja; w kamieniu lista plików jest już w pliku kamienia, więc agent ją tylko potwierdza.

---

## 6. Lista kamieni, szacunki, zależności

Szacunki dla jednej sesji Claude Code z agentami (dni pracy; „po godzinach” ×3).

| Kamień | Nazwa | Dni | Zależy od | Nowa mechanika → Analityk |
| --- | --- | --- | --- | --- |
| M0 | Szkielet projektu | 1 | – | runner + pusta regresja |
| M1 | Klepsydra i HUD | 1 | M0 | tak |
| M2 | Posadzka, Maszyny, Zsyp | 3 | M1 | tak (**test z autorem #1**) |
| M3 | Śmierć, Blizny, Drzewo Blizn | 2 | M2 | tak → **pionowy wycinek** (**test #2**) |
| M4 | Kryształy, części, Lada, Zaplecze | 3 | M3 | tak |
| M5 | Schematy i 12 Maszyn | 3 | M4 | tak |
| M6 | Ocaleni, Chór, Alembik, pomocnicy | 3 | M5 | tak |
| M7 | Trofea, Haki, rzadcy, Tłum/Sito | 2 | M6 | tak |
| M8 | Koperty, karty, Ręka, demon | 3 | M7 | tak (~~test #3~~ – bez testu, D83/D111) |
| M9 | Lata, Kajdany, finał, Kręgi | 3 | M8 | tak |
| M10 | Drzewko Maszyny | 2 | M9 (może równolegle z M9 po M8) | tak |
| M11 | Postacie | 2 | M9 | tak |
| M12 | Samouczek, menu, szlif | 4 | M11 | tak (bot nowicjusz) |
| M13 | Balans i symulator | 5 (rozłożone) | M12 (silnik rośnie od M0) | właściciel |
| M14 | Steam | 3 + czas Valve | M13 | regresja na buildzie |

Razem ok. **40 dni pracy** (3–4 miesiące po godzinach do M12; Steam później).

```mermaid
flowchart LR
  M0[M0 Szkielet] --> M1[M1 Klepsydra+HUD] --> M2[M2 Posadzka/Maszyny/Zsyp] --> M3[M3 Śmierć/Blizny]
  M3 --> M4[M4 Kryształy/Lada/Zaplecze] --> M5[M5 Schematy/12 Maszyn] --> M6[M6 Ocaleni/Pomocnicy] --> M7[M7 Trofea/Rzadcy] --> M8[M8 Koperty/Ręka/Demon]
  M8 --> M9[M9 Lata/Kajdany/Finał]
  M8 --> M10[M10 Drzewko Maszyny]
  M9 --> M11[M11 Postacie]
  M9 --> M12[M12 Samouczek/Menu/Szlif]
  M10 --> M12
  M11 --> M12
  M12 --> M13[M13 Balans/Symulator]
  M13 --> M14[M14 Steam]
  M0 -. silnik Analityka rośnie z każdym kamieniem .-> M13
  M2 -. test z autorem #1 .-> M3
  M5 -. test #2 .-> M6
  M8 -. test #3 odłożony (D83) .-> M9
```

---

## 7. Globalne kryteria „gotowe, gdy…”

Każdy kamień jest zamknięty, gdy **wszystkie** poniższe są spełnione (plus kryteria własne kamienia):

1. F5 uruchamia grę 1920×1080 bez błędów i ostrzeżeń w konsoli Godota.
2. `godot --headless -s tests/run.gd` → wszystkie testy GUT zielone (jednostkowe, statystyczne 10 000 rzutów, headless).
3. `python tools/harness/harness.py all` → `WYNIK: OK` (dane, grafika/paleta, gd-lint z zakazanymi wywołaniami, testy).
4. Headless życie z seedem przechodzi: `godot --headless -s scripts/sim/headless_runner.gd -- --sim --seed=1 --lives=1 --bot=random` kończy się `life_settled` i poprawnym JSONL.
5. Każda nowa liczba jest w danych; każdy nowy efekt w `effects_catalog.json` ma status; każdy nowy sygnał/akcja w `docs/mechaniki/API.md`.
6. Każdy nowy element graficzny ma wpis w `data/assets.json` (status `ok` albo `placeholder`), a system designu został zsynchronizowany (`ds_sync.py status` czysty) albo w `KOLEJKA.md` jest prośba do grafika.
7. „Krew ograniczona” i „ogranicz ruch” działają dla każdego nowego elementu.
8. Recenzent: werdykt „zatwierdzone” lub „z uwagami” (nie „do poprawy”).
9. **Analityk**: regresja przechodzi, nowe kontrole wpisane do `sim/KATALOG.md`, punkt odniesienia w `sim/stan_silnika.json`, linia w `docs/balans/LOG.md`.
10. Kustosz: `STAN.md` zaktualizowany, prośby zamknięte, słownik uzupełniony, decyzje z testów z autorem zapisane.
11. Commit na gałęzi kamienia, merge do `main` po akceptacji autora.

---

## 8. Odsyłacze do specyfikacji mechanik

Kamienie odwołują się do plików `../mechaniki/*.md`. Folder **jest już wypełniony** (17 plików, nazwy numerowane) – w kamieniu mechanik **uzupełnia istniejący plik** o to, co wynika z implementacji (ROBOCZE, brzegi, API), nie zakłada nowego. Gdy kamień mówi „pisze mechanik `mechaniki/<nazwa>.md`” albo w zadaniach wymienia `docs/mechaniki/<nazwa>.md`, chodzi o plik z prawej kolumny:

| Nazwa w kamieniu (robocza) | Plik w paczce | Kamień |
| --- | --- | --- |
| `mechaniki/ARCHITEKTURA.md`, `mechaniki/API.md`, `mechaniki/symulacja.md` | **powstają w repo gry** (nie ma ich w paczce; architektura i tick: `../mechaniki/00_przeglad_petla_gry.md` §5) | M0 |
| `mechaniki/klepsydra.md` | `../mechaniki/01_klepsydra_i_czas.md` | M1 |
| `mechaniki/maszyny.md`, `mechaniki/zsyp_i_ofiary.md`, `mechaniki/krew_i_dusze.md` | `../mechaniki/03_maszyny.md`, `../mechaniki/05_ofiary_i_zsyp.md`, `../mechaniki/02_krew_i_dusze.md` | M2 |
| `mechaniki/zycie_i_blizny.md`, `mechaniki/drzewo_blizn.md` | `../mechaniki/00_przeglad_petla_gry.md` (koniec życia), `../perki/01_drzewo_blizn.md` (34 perki) | M3 |
| `mechaniki/czesci_i_krysztaly.md`, `mechaniki/lada_demona.md`, `mechaniki/zaplecze.md` | `../mechaniki/04_czesci_i_krysztaly.md`, `../mechaniki/08_trofea_haki_zaplecze_lada.md` | M4 |
| `mechaniki/schematy.md` | `../mechaniki/09_schematy.md` | M5 |
| `mechaniki/ocaleni_chor_alembik.md`, `mechaniki/pomocnicy.md` | `../mechaniki/06_ocaleni_chor_alembik.md`, `../mechaniki/07_pomocnicy.md` | M6 |
| `mechaniki/trofea_i_haki.md`, `mechaniki/rzadcy.md` | `../mechaniki/08_trofea_haki_zaplecze_lada.md`, `../mechaniki/05_ofiary_i_zsyp.md` (rzadcy, Tłum/Sito) | M7 |
| `mechaniki/koperty_i_karty.md`, `mechaniki/demon.md` | `../mechaniki/10_koperty_i_karty.md`, `../mechaniki/13_piwnica_hud_demon.md` | M8 |
| `mechaniki/lata_i_kajdany.md` | `../mechaniki/11_lata_kajdany_final.md` | M9 |
| `mechaniki/drzewko_maszyny.md` | `../perki/02_drzewko_maszyny.md` (brak osobnego pliku w `mechaniki/`) | M10 |
| `mechaniki/postacie.md` | `../mechaniki/12_postacie.md` | M11 |
| `mechaniki/wybor_paktu.md` (ekran `ScreenPactChoice`) | `../mechaniki/16_wybor_paktu.md` | M11 |
| `mechaniki/samouczki.md`, `mechaniki/ustawienia_i_zapis.md` | `../mechaniki/14_samouczki.md`; ustawienia i zapis – nowy plik w repo | M12 |
| hazard (bez osobnego kamienia) | `../mechaniki/15_hazard_i_ryzyko.md` | M5, M8 |

Pliki `docs/perki/<nazwa>.md` i `docs/grafika/ekrany/<nazwa>.md` z list zadań to notatki agentów w repo gry (uzupełniają `../perki/0x_*.md` i `../grafika/03_ekrany.md`); źródłem prawdy pozostaje ta paczka.

Źródła pierwotne (tylko do czytania, nie edytować) leżą w `../zrodla/`: `01_koncept_v2.md`, `02_maszyny_v3_pulapki.md`, `03_postacie.md`, `04_kolejka_ofiar_automatyzacja.md`, `Krew_i_Dusze.md`, `Koperty.md`, `Lata.md`, `Schematy.md`, `Perki_Drzewo_Blizn.md`, `Piwnica_v4.md`, `Drzewko_Maszyny_HD.md`, `Analityk_plan.md`, `Agenci.md`, `Start_i_plan_M.md`; system designu – kopia w `../grafika/`.

---

## 9. Nota o assetach i danych

Wszystko, co graficzne (sprite'y z systemu designu, makiety, ikony 24×24, animacje seria B) i wszystkie liczby (koszty, szanse, czasy, udziały, ceny) są **tymczasowe**. Grafik podmienia grafiki w tych samych rozmiarach bez zmian w kodzie; Analityk i playtesty zmieniają liczby wyłącznie w `data/`. Żaden kamień nie zakłada, że cokolwiek z tego jest ostateczne – dlatego każdy komponent bierze teksturę z `data/assets.json` po id, a każdy system bierze liczbę z `DB.balance`.
