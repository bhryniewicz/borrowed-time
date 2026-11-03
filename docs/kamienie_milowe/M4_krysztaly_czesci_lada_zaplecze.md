# M4 – Kryształy, części, Lada Demona, Zaplecze

**Szacunek:** 3 dni · **Gałąź:** `m04-lada-zaplecze` · **Zależy od:** M3 · **Test z autorem:** nie

---

## 1. Cel

Ekonomia dostaje wydatki i drugi wymiar. Jedyna część (Złom – D14) jako `PartDef`, 4 kryształy jako `CrystalDef` z efektem per rodzina, slot kryształu w Maszynie (tier II+ – w M4 nie ma tier II, więc slot testujemy na fixture i przygotowujemy UI; **ROBOCZE: do M5 Kwarc da się włożyć do Maszyny tier I w trybie debug, żeby testować efekty**), rozbiórka niszcząca kryształ. **Lada Demona** (zakładka DEMON, czas stoi) ze wszystkimi pozycjami z kanonu Z6 (Upust, Danina, Szał, Kwarc, Kat; Okup, Łaska, Granat, Spowiednik; Pieczęć, Zerwanie Kajdan, Ostatnia Szansa) – pozycje wymagające systemów z późniejszych kamieni są na ladzie widoczne, ale `SOLD OUT`/`NOT YET`. **Zaplecze** jako mapa (zakładka ROOMS, czas płynie): Chór, Alembik, Hakownia, Piec (od startu – ekrany w M6/M7, w M4 sylwetki klikalne z `NOT YET`), Złomowisko (`BUILD` 60 Krwi + 15 Dusz, 5 Złomu/min), Warsztat i Kaplica za kluczem (klucz jako licznik `KEYS n` z debugowym źródłem; Karta Losu w M8), Kaplica działa w pełni (4 karty części ciała, plakietki kar w HUD), **Warsztat po otwarciu obniża koszt budowy Maszyn w piasku o 15% do końca życia** (D14b – nic nie produkuje). **Klucz** (D1): jeden przedmiot, przy użyciu okno wyboru `KeyChoicePopup` – otwórz Warsztat / Kaplicę **albo** `+1 SLOT` (Gniazdo do końca życia, ponad limit perków, nie ponad 15 miejsc); `+1 YEAR` jako trzecia, podrzędna opcja (lata w M9 – w M4 `NOT YET`). Po M4 Krew kupuje czas (Upust), Dusze spowalniają piasek (Okup) – życie może być dłuższe niż 3 min dzięki grze, nie tylko perkom.

## 2. Zakres

**Wchodzi:**
- `PartDef` ×1 (Złom – jedyna część, D14/D14c), `CrystalDef` ×4 (efekty per rodzina z Maszyny v3 §5), `RoomDef` ×7.
- `Run.crystals: Dictionary[StringName,int]` (zapas), `Run.keys`, `Run.sacrificed: Array[StringName]`, `Run.rooms_open`, `Run.rooms_built`.
- `MachineSystem`: `insert_crystal(inst, crystal)` (1 slot, tylko tier II+; debug: tier I), efekty kryształu w `ResolveSystem`/`MachineSystem` (Kwarc: Wyrok −40% cyklu, Pokuta +3 s piasku/ofiara, Próba +10 pkt; Granat: +50% Krwi / +50% Dusz / Próba druga waluta 25%; Onyks: Wyrok 15% ×3 i 5% odbicie −10 s, Pokuta 25% drugi cykl, Próba dwa rzuty lepszy; Opal: Wyrok +1 Dusza/zabójstwo, Pokuta 15% Ocalony, Próba szansa Ocalonego ×2), rozbiórka niszczy kryształ (ostrzeżenie w UI), panel Wnętrze (tier II+; w M4 pokazywany w debug).
- Złom w życiu 1 nie jest problemem (D14: tier I bez Złomu) – bez `start_scrap_life1` / `first_life_free_scrap`. Złomowisko dostępne od 60 Krwi + 15 Dusz (osiągalne ok. 2. minuty krwawego runu) zasila tier II+ (M5).
- `CounterSystem` (Lada): pozycje jako dane `data/counter_items.json` (id, dział, waluta, cena bazowa / formuła, wzrost, limit, efekt, wymagany system/kamień); formuły: Upust `max(25, 10% Krwi) +5 pp za użycie`; Okup `25/50/100 Dusz`, −5% tempa, max −15% (Cichy Piasek ma własny limit −4% – D8c); Danina `max(150, 20% Krwi) +10 pp`, +2 lata (lata M9 – w M4 pozycja `NOT YET`), max 5; Szał 40 Krwi → wybrana Maszyna +50% szybciej 0:30; Łaska 40 Dusz → Próby +20 pkt 0:30; Kwarc 75 Krwi, Granat 150 Dusz, oferta 2 szt. odnawia się co 5 min; Kat 100 Krwi / Spowiednik 100 Dusz ×1,5 (M6 – `NOT YET`); Pieczęć 5 lat (D24), Zerwanie 12, Ostatnia Szansa 12 (M9 – `NOT YET`). Double or Nothing i Ruletka o lata – poza MVP (D2, D9), bez pozycji na Ladzie.
- Boosty na czas → `EffectSystem` timed mods z `EffectChip` pod klepsydrą (`SZAŁ 0:30` na Maszynie, `GRACE 0:30`); ta sama karta odświeża, różne dodają się (E6 – mechanizm wspólny z M8).
- `BackroomSystem`: mapa, rodzaje pomieszczeń, `build_room(scrapyard)`, produkcja (Złomowisko 5 Złomu/60 s), **Warsztat: po otwarciu `EffectSystem.add_mod(build_sand_mult, mult, 0.85, source=&"room:workshop")` do końca życia (D14b)**, `use_key(target)` z `target ∈ {room_id, "slot", "year"}` (D1: `slot` → `slots_total += 1` ponad limit perków, blokada tylko przy 15 zajętych miejscach – `floor_full`; `year` → M9, w M4 `not_yet`), Kaplica `sacrifice(part)` (Palec +0:36 → `build_sand_mult ×1.25`; Ucho +0:45 → okno Passy ×0,75 (8 → 6 s, D74; `stat_mod streak_window_s mult 0.75`); Oko +1:03 → `souls_to_sand_mult ×0.5` – **ROBOCZE: „Dusze dają mniej piasku” = Okup daje −2,5% zamiast −5%**; Dłoń +1:30 → `helper_slots −1`), każda raz na życie, plakietka w HUD z tooltipem „przed → po”, ikony `_reduced` z opatrunkiem.
- Zakładki CRYSTALS (zapas kryształów + lista Maszyn ze slotem → `INSERT`), ROOMS (→ mapa Zaplecza), DEMON (→ `GO TO THE COUNTER`).
- Perki z M3 teraz działające: Quartz Seed (1 Kwarc na start, flaga `machines_only` – nie do schematów M5), Master's Workshop (Złomowisko od startu + budowle −30%), Chapel Key (Kaplica otwarta od startu). Loaded Help – poza MVP (D2); jego węzeł to Deeper Pockets (M8).
- Okno wyboru Klucza `KeyChoicePopup` (klik `KEYS n` w panelu albo kłódki na mapie): opcje `OPEN · WORKSHOP` / `OPEN · CHAPEL` (tylko zamknięte) / `+1 SLOT` / mniejszy `+1 YEAR`; `CANCEL`/Esc nie zużywa klucza; czas płynie (D1).
- Debug: F8 +1 klucz, F9 +1 każdego kryształu.

**NIE wchodzi:** Chór/Alembik/Hakownia/Piec ekrany i logika (M6/M7 – sylwetki na mapie), najem pomocników (M6), Karta Losu KEY (M8), pozycje za Lata (M9), Legendarne, Kuźnia, Kostnica, wymiana walut (poza MVP), tier II Maszyny (M5 – slot kryształu bez prawdziwego użycia poza debug).

## 3. Zależności

M3. Makiety: `ScreenDemonCounter.html` (HD v3), `ScreenBackroom.html` (mapa), `ScreenChapel.html`; assety `Backroom/map-*.png` 48×48 (×3), `bg-counter.png`, `bg-chapel.png` 472×320 (×3), `Counter/*`, `Characters/demon-counter-*` 74×80, `Rooms/sacrifice-*.svg` (+ `-reduced`).

## 4. Mechaniki

- `../DECYZJE.md`: M5–M8, C6, K5 (nie), Z3–Z6, S6, S7, D1 (Klucz: pomieszczenie / +1 Gniazdo / +1 rok), D14, D14b (Warsztat −15% piasku), D14c (tylko Złom), D24, D8c.
- `../mechaniki/04_czesci_i_krysztaly.md`, `../mechaniki/08_trofea_haki_zaplecze_lada.md` (Lada, Zaplecze, Kaplica) – istnieją, mechanik uzupełnia (z Maszyny v3 §4–5, Krew i Dusze 4.2–4.3, Kolejka v3 §8–9).

## 5. Pliki do utworzenia / zmiany

| Ścieżka | Zawartość |
| --- | --- |
| `scripts/resources/part_def.gd` | `id` (scrap), `name_key`, `rarity` (1), `icon` |
| `scripts/resources/crystal_def.gd` | `id`, `name_key`, `rarity` (2/3/4/5), `icon`, `effects: Dictionary[StringName, Array]` (`verdict: [{effect:"cycle_mult", value:0.6}]`, `penance: [{effect:"sand_per_victim", value:3}]`, `trial: [{effect:"trial_points", value:10}]` itd.), `desc_key_by_family` |
| `scripts/resources/room_def.gd` | `id`, `name_key`, `kind` (start/build/key), `build_cost {blood, souls}`, `produce {part, amount, every_s}` (tylko Złomowisko), `on_open_effects: Array[Dictionary]` (Warsztat: `[{stat: build_sand_mult, kind: mult, value: 0.85}]` – D14b), `upgrades: Array[{id, cost_currency, costs[]}]` (Chór miejsca 50/100/150/200, Alembik kotły 150/300, Haki 50/100/150), `map_pos: Vector2`, `sprite_idle/locked/work`, `screen_id` |
| `data/parts/scrap.tres`; `data/crystals/quartz.tres`, `garnet.tres`, `onyx.tres`, `opal.tres`; `data/rooms/choir.tres`, `alembic.tres`, `hooks.tres`, `furnace.tres`, `scrapyard.tres`, `workshop.tres`, `chapel.tres` | §6 |
| `data/counter_items.json` | lista pozycji Lady (§6) |
| `data/sacrifices.json` | 4 części ciała (§6) |
| `scripts/systems/machine_system.gd` (zmiana) | `insert_crystal(inst_id, crystal) -> {ok, why}` (`no_slot`, `occupied`, `no_crystal`, tier I tylko `OS.is_debug_build() and balance.debug_crystal_tier1`); `inst.crystal`; `dismantle` → `if inst.crystal: emit crystal_destroyed`; `effective_work_ticks(inst, victim)` uwzględnia Kwarc (Wyrok ×0,6), Szał (`boosts.frenzy_until`), Naoliwione Tryby (M8 – stat `machine_speed_mult`), Kajdany (M9); Onyks Pokuta: 25% → `inst.victims` zostaje na drugi cykl (`repeat_cycle`) |
| `scripts/systems/resolve_system.gd` (zmiana) | `crystal_pts(inst)` (Kwarc Próba +10), `crystal_mult(inst, currency)` (Granat +50%), Granat w Próbie: śmierć daje też `souls × 0.25`, przeżycie `blood × 0.25` (**ROBOCZE 25% – Krew i Dusze 2.2**); Onyks Wyrok: `roll(&"loot", 0.15)` → ×3, `roll(0.05)` → odbicie `Hourglass.remove_sand(10 s, &"onyx_backfire")`; Onyks Próba: dwa rzuty, lepszy dla gracza = przeżycie jeśli którykolwiek (**ROBOCZE: „lepszy dla ciebie” = przeżycie**; zgłosić – alternatywa: gracz woli Krew w krwawym runie); Opal Wyrok: `earn_souls(1)`; Opal Pokuta: `survivor_chance += 15`; Opal Próba: `survivor_chance × 2`; Kwarc Pokuta: `Hourglass.add_sand(3 s, &"quartz")` per ofiara; Łaska (boost): `blessing_pts()` czyta timed mod `trial_points_add` |
| `scripts/systems/counter_system.gd` | `class_name CounterSystem`; `items()` z JSON; `price(item) -> Dictionary` (formuły: `percent_of_blood {pct, min, step_pp}`, `fixed_list [25,50,100]`, `fixed`, `growth_mult 1.5`); `uses: Dictionary` (per życie); `can_buy(item) -> {ok, why}` (`no_currency`, `limit`, `not_yet`, `sold_out`, `no_target`); `buy(item, params)` → efekt: `add_sand 15`, `rate_mult_perm -0.05 (cap 0.15 łącznie ze stat quiet_sand)`, `years +2` (M9), `boost_machine frenzy 30s` (wymaga `params.machine`), `boost_trials grace 30s`, `give_crystal`, `hire_helper` (M6), `years_item` (M9); oferta kryształów `offer: {quartz: 2, garnet: 2}`, `restock_left_ticks` 5 min; emit `counter_bought {item, price, params}`, `counter_restocked` |
| `scripts/systems/backroom_system.gd` | `class_name BackroomSystem`; `rooms_state: Dictionary` (locked/closed/built/open); `start_life()`: start-rooms `open`; `build` z perku Master's Workshop; Chapel Key → `chapel open`; `can_build(room)`, `build(room)` (koszt × `room_build_cost_mult`), `use_key(target) -> {ok, why}` (`target`: `workshop`/`chapel`/`&"slot"`/`&"year"`; odmowy `no_key`, `not_locked`, `floor_full`, `not_yet` (year przed M9)) – D1; otwarcie pomieszczenia nakłada jego `on_open_effects` (Warsztat → `build_sand_mult 0.85` do końca życia – D14b); `tick()`: produkcja (tylko Złomowisko co 60 s +5 Złomu); `sacrifice(part) -> {ok, why}` (`already`, `chapel_closed`) → `Hourglass.add_sand`, `EffectSystem.add_mod(source=&"sacrifice:"+part)`; `all_open() -> bool` (UI: ukrywa opcje `OPEN · …` w oknie Klucza); emit `room_built`, `room_opened`, `key_used {target}`, `room_produced {room, part, amount}`, `body_part_sacrificed {part, sand, penalty}` |
| `scripts/systems/effect_system.gd` (zmiana) | timed mods z `until_tick` i `chip` meta (`{id, label_key, icon, kind: good/bad, until_tick | charges}`); `active_chips() -> Array`; ta sama `id` → odświeża `until_tick` (nie sumuje); różne id tego samego statu → `add` (nie mult) – zgodnie z E6; licznik stoi w pauzie (ticki nie płyną); nowe typy ✓: `add_crystal_start {crystal, machines_only}`, `room_prebuilt`, `room_open_start`, `stat_mod timed` |
| `scripts/autoload/run.gd` (zmiana) | `crystals`, `crystals_machines_only` (Quartz Seed), `keys`, `sacrificed`, `rooms`, `counter_uses`; `systems += [backroom, counter]` |
| `scripts/autoload/game_api.gd` (zmiana) | akcje: `insert_crystal {machine, crystal}`, `buy_counter {item, machine?}`, `build_room {room}`, `use_key {target}` (`target` ∈ {`workshop`, `chapel`, `"slot"`, `"year"`} – D1), `sacrifice {part}`, `open_counter`, `open_backroom`, `open_room {room}`, `close_screen`; `available_actions` dodaje je z `enabled/why`; `debug_add_key`, `debug_add_crystals` |
| `scenes/screens/counter/counter_screen.tscn` + `.gd` | wg `ScreenDemonCounter.html`: pauza (`&"counter"`), tło `bg-counter` ×3, demon za ladą (`demon-counter-centre/left/right/pleased` – patrzy w stronę klikniętego przedmiotu), towary ×5 na półkach: lewa Krew (Upust, Danina, Szał, Kwarc, Kat), prawa Dusze (Okup, Łaska, Granat, Spowiednik), lada Lata (Pieczęć, Zerwanie, Ostatnia Szansa); klik → karta na dole: nazwa, opis, cena liczbą (`alarm` gdy brak), `uses 2/5`, `BUY`; `NOT YET` / `SOLD OUT` / `MAX` plakietki; Szał → po `BUY` wybór Maszyny (lista) – **albo** `BUY` zamyka Ladę i prosi o klik Maszyny (ROBOCZE: lista w oknie); demon komentuje (`COUNTER_SAY_<item>`); prawy panel zostaje |
| `scenes/screens/backroom/backroom_map.tscn` + `.gd` | zakładka ROOMS → pole gry zamienia się w mapę (`map-floor.png` 1416×960 → ×? – plik jest już 1416×960 = pole gry ×3 z 472×320), prawy panel zostaje, czas płynie; obiekty `map-choir-0..5`, `map-alembic-0..5`, `map-hooks-0..2`, `map-furnace-0..3`, `map-tray`, `map-scrapyard` (lub `BUILD` plakietka z ceną), `map-workshop` (kłódka; po otwarciu plakietka `BUILD −15% SAND`), `map-chapel` / `map-chapel-open-0..1`, `door` (Próg – M6), `KEYS n` licznik (klikalny); klik: otwarty → `open_room` (Warsztat: tylko tooltip, bez ekranu); zamknięty albo `KEYS n` → `KeyChoicePopup` (`USE A KEY · KEYS n`: `OPEN · WORKSHOP` / `OPEN · CHAPEL` / `+1 SLOT` / mniejszy `+1 YEAR`; przy 0 kluczy `NO KEY`) – D1; Złomowisko → `BUILD · 60 BLOOD + 15 SOULS`; tooltipy z produkcją; Esc → Piwnica |
| `scenes/screens/backroom/room_stub.tscn` | ekran-zaślepka dla Chóru/Alembiku/Hakowni/Pieca: tło pomieszczenia, napis `NOT YET · M6/M7`, `BACK` (grafik podmieni w M6/M7) |
| `scenes/screens/chapel/chapel_screen.tscn` + `.gd` | wg `ScreenChapel.html`: tło `bg-chapel` ×3, ołtarz, 4 karty części ciała (ikona `sacrifice-finger/ear/eye/hand` + `-reduced` przy krwi ograniczonej), każda: `+0:36`, kara słownie i liczbami `BUILD COST ×1.00 → ×1.25`, `GIVE` (primary, `alarm`?) – **nie**: przycisk `blood`, bo nie zagrożenie; po oddaniu karta `GIVEN` szara; czas płynie (Zaplecze) |
| `scenes/ui/components/key_choice_popup.tscn` + `.gd` | okno wyboru Klucza (D1): `Panel` 720×360 na środku pola, tytuł, 2–3 przyciski opcji + `+1 YEAR` (`ButtonSecondary`) + `CANCEL`; `floor_full` wyszarza `+1 SLOT`; `not_yet` wyszarza `+1 YEAR` do M9; emituje `decide(use_key {target})` |
| `scenes/screens/scrapyard/scrapyard_screen.tscn` | `SCRAP +5 IN 0:42`; `BACK` |
| `scenes/ui/hud/tabs/crystals_tab.tscn` | zapas: 4 kafle `crystal_tile.tscn` (ikona, liczba, ramka `Pal.CRYSTAL`), lista Maszyn ze slotem: `INSERT ▸` → wybór kryształu → `decide(insert_crystal)`; opis efektu per rodzina docelowej Maszyny (tooltip) |
| `scenes/ui/hud/tabs/rooms_tab.tscn`, `demon_tab.tscn` | ROOMS: przycisk `OPEN THE BACKROOM` + skrót stanu (`SCRAPYARD +5/min`, `WORKSHOP −15% SAND` po otwarciu, `KEYS 1` klikalny → `KeyChoicePopup`); DEMON: `GO TO THE COUNTER` + 3 skróty cen (Upust, Okup, oferta kryształów z czasem odnowienia) |
| `scenes/ui/components/machine_interior.tscn` | panel Wnętrze (tier II+; debug tier I): sprite ×4, slot kryształu (pusty: ramka przerywana; pełny: ikona), `INSERT`, ostrzeżenie `DISMANTLING DESTROYS THE CRYSTAL`, `DISMANTLE` |
| `scenes/ui/components/effect_chip.tscn` | ikona 32 + licznik `0:30` / `5×`; ramka `bone` (dobry) / `alarm` (zły); kontener `EffectChips` w prawym panelu; stały chip `−15% SAND` po otwarciu Warsztatu (D14b) |
| `scenes/ui/components/penalty_badge.tscn` | plakietka kary w HUD (ikona części ciała, tooltip „przed → po”) |
| `scripts/ui/machine_view.gd` (zmiana) | kryształ widoczny na bryle (mała ikona w rogu płyty), boost Szał – iskry / szybsza animacja (fps ×1,5) |
| `assets/sprites/backroom/*` (z systemu), `assets/sprites/counter/*` (towary ×5: 12 ikon 16×16 → grafik), `assets/sprites/ui/crystal_*_32.png` (4), `part_scrap_32.png`, `key_32.png`, `key_opt_room_32.png`, `key_opt_slot_32.png`, `key_opt_year_32.png` (okno Klucza – D1), `chip_frenzy.png`, `chip_grace.png`, `chip_workshop.png` (D14b), `sacrifice_*_32.png` + `_reduced` | grafik |
| `assets/anim/backroom/map_rooms.tres` (choir 6 kl., alembic 6 kl., furnace 4 kl., hooks 3 kl., chapel open 2 kl.), `assets/anim/counter/demon_counter.tres` (idle, look_left, look_right, pleased), `assets/anim/machines/crystal_glint.tres` (2 kl.) | animator |
| `data/balance.json` (zmiana) | `floor.debug_crystal_tier1: true`; `counter: {restock_s: 300, offer_quartz: 2, offer_garnet: 2, ransom_cap: 0.15, ransom_step: 0.05, discount_pct: 0.10, discount_min: 25, discount_step_pp: 0.05, discount_sand_s: 15, tribute_pct: 0.20, tribute_min: 150, tribute_step_pp: 0.10, tribute_max: 5, frenzy_cost: 40, frenzy_mult: 1.5, frenzy_s: 30, grace_cost: 40, grace_pts: 20, grace_s: 30, quartz_cost: 75, garnet_cost: 150}`; `backroom: {scrapyard_cost: {blood: 60, souls: 15}, scrapyard_amount: 5, scrapyard_every_s: 60, workshop_build_sand_mult: 0.85, key_slot_max_spots: 15}` (D14b, D1); `crystals: {quartz_verdict_cycle: 0.6, quartz_penance_sand_s: 3, quartz_trial_pts: 10, garnet_mult: 1.5, garnet_trial_other: 0.25, onyx_verdict_x3: 0.15, onyx_verdict_backfire: 0.05, onyx_backfire_s: 10, onyx_penance_repeat: 0.25, opal_penance_survivor: 15, opal_trial_survivor_mult: 2}` |
| `data/stats.json` (zmiana) | `souls_to_sand_mult` (1.0), `build_sand_mult` (1.0; Warsztat 0.85, Palec 1.25), `slots_total` (+1 za Klucz `slot`), `room_build_cost_mult`, `counter_grace_cost_mult`, `quiet_sand_pct` (0), `ransom_cap` (0.15), `helper_slots` (2), `trial_points_add` timed |
| `data/effects_catalog.json` (zmiana) | ✓: `add_crystal_start`, `room_prebuilt`, `room_open_start`, `timed_stat_mod`, `machine_boost_timed`, `counter_item_unlock` |
| `data/tutorial.json` (zmiana) | `FIRST_COUNTER`, `FIRST_BACKROOM`, `FIRST_CRYSTAL` (pierwszy w zapasie), `FIRST_KEY`, `FIRST_CHAPEL`, `FIRST_SACRIFICE`, `FIRST_RESTOCK` |
| `locale/strings.csv` (zmiana) | `CRYSTAL_*_NAME`, `CRYSTAL_<id>_<family>_DESC` ×12, `PART_*`, `ROOM_*_NAME/DESC` ×7, `COUNTER_<item>_NAME/DESC/SAY` ×12, `SACRIFICE_<part>_NAME/PENALTY`, `UI_USE_A_KEY`, `UI_NO_KEY`, `UI_KEY_OPEN_FMT,OPEN · {room}`, `UI_KEY_SLOT,+1 SLOT`, `UI_KEY_YEAR,+1 YEAR`, `UI_FLOOR_FULL`, `UI_WORKSHOP_DISCOUNT,BUILD −15% SAND`, `UI_GO_TO_COUNTER`, `UI_OPEN_BACKROOM`, `UI_SOLD_OUT`, `UI_RESTOCK_FMT,RESTOCK {t}`, `UI_DESTROYS_CRYSTAL`, `TUT_*` |
| `tests/unit/test_crystals.gd`, `test_counter_system.gd`, `test_backroom_system.gd`, `test_effect_chips.gd`; `tests/stats/test_onyx_rolls.gd` | §12 |
| `docs/mechaniki/04_czesci_i_krysztaly.md`, `lada_demona.md`, `zaplecze.md`, `API.md` | spec |

## 6. Dane

**Kryształy** (`data/crystals/`): jak w tabeli Maszyny v3 §5; rzadkości 2/3/4/5; ikony.

**Pomieszczenia** (`data/rooms/`):

| id | kind | build_cost | produce | upgrades |
| --- | --- | --- | --- | --- |
| choir | start | – | – | seats: souls [50,100,150,200] (M6) |
| alembic | start | – | – | cauldrons: souls [150,300] (M6) |
| hooks | start | – | – | hooks: blood [50,100,150] (M7) |
| furnace | start | – | – | – |
| scrapyard | build | blood 60, souls 15 | scrap 5 / 60 s | – |
| workshop | key | – | – (on_open: `build_sand_mult ×0.85` do końca życia – D14b) | – |
| chapel | key | – | – | – |

**Lada** (`data/counter_items.json`), ROBOCZE wg Krew i Dusze 4.2:

| id | dział | waluta | cena | limit | efekt | od |
| --- | --- | --- | --- | --- | --- | --- |
| discount (Upust) | time | blood | `percent_of_blood 10% min 25, +5 pp/użycie` | – | +0:15 | M4 |
| ransom (Okup) | time | souls | `[25, 50, 100]` | 3 (cap −15%) | tempo −5% | M4 |
| tribute (Danina) | years | blood | `percent 20% min 150, +10 pp` | 5 | +2 lata | M9 |
| frenzy (Szał) | boost | blood | 40 | – | Maszyna +50% 0:30 | M4 |
| grace (Łaska) | boost | souls | 40 × `counter_grace_cost_mult` | – | Próby +20 pkt 0:30 | M4 |
| quartz | crystal | blood | 75 | oferta 2 / 5 min | +1 Kwarc | M4 |
| garnet | crystal | souls | 150 | oferta 2 / 5 min | +1 Granat | M4 |
| hire_executioner | helper | blood | 100 × 1.5^n | miejsca | Kat | M6 |
| hire_confessor | helper | souls | 100 × 1.5^n | miejsca | Spowiednik | M6 |
| seal (Pieczęć) | years | years | 5 (D24) | – | blokuje najbliższe Kajdany (przy 2 – jedne z dwóch) | M9 |
| break_shackle | years | years | 12 | – | zdejmuje Kajdany | M9 |
| last_chance | years | years | 12 | 1 (+perk) | przy 0:00 wracasz z 1:00 | M9 |

**Pokój Ofiary** (`data/sacrifices.json`): finger +36 s → `build_sand_mult ×1.25` (składa się mnożąco z Warsztatem 0.85); ear +45 s → okno Passy ×0,75 (8 → 6 s, D74); eye +63 s → `souls_to_sand_mult ×0.5` (ROBOCZE); hand +90 s → `helper_slots −1`.

## 7. Logika krok po kroku

1. **Start życia:** `Run.scrap = stat("scrap_start")`; Quartz Seed → `crystals_machines_only.quartz += 1`; `BackroomSystem.start_life()` (start rooms open; Master's Workshop → scrapyard built; Chapel Key → chapel open); `CounterSystem.start_life()` (uses = 0, offer pełna, restock 5 min).
2. **Tick:** Backroom (produkcja), Counter (restock), EffectSystem (wygaszanie timed mods – poza pauzą).
3. **Upust:** `price = max(25, floor(blood × (0.10 + 0.05 × uses)))` zaokrąglone do 5; `buy` → `blood −= price; Hourglass.add_sand(15 s, &"discount"); uses += 1`.
4. **Okup:** `n = uses`; cena `[25,50,100][n]`; łączny `ransom_total = 0.05 × (n+1)` ≤ cap 0.15 (gdy pełny → `why: limit`); Cichy Piasek osobno, cap 0.04 (D8c); `Hourglass.push_rate_mult(&"ransom", 1 − 0.05×(n+1))` (podmiana); Oko: `×souls_to_sand_mult` → −2,5%.
5. **Szał:** `buy {machine}` → `inst.boosts[&"frenzy"] = tick + 30 s`; `effective_work_ticks` ×(1/1.5); chip na Maszynie (nie pod klepsydrą – to boost Maszyny; **ROBOCZE: chip pod klepsydrą z nazwą Maszyny**). Łaska: `EffectSystem.add_timed(&"grace", stat trial_points_add +20, 30 s, chip)`.
6. **Kryształy z Lady:** `offer[crystal] −= 1`, `crystals[crystal] += 1`; `restock` co 5 min przywraca 2/2.
7. **Insert:** `insert_crystal` → sprawdza slot, zapas (zwykły albo `machines_only`), zdejmuje z zapasu, `inst.crystal = id`, emit `crystal_inserted`. Efekty czytane przy rozstrzyganiu/cyklu (nie kopiowane – kryształ to referencja do def).
8. **Rozbiórka:** `dismantle` → `crystal_destroyed` (UI ostrzegało).
9. **Złomowisko:** `build_room(scrapyard)` → koszt × mult; `tick` co 60 s → `scrap += 5`, `room_produced`. **Warsztat** (po kluczu): bez ticku; `room_opened(workshop)` → `add_mod(build_sand_mult, mult, 0.85)` do końca życia; `BuildSystem` liczy `sand_cost × build_sand_mult` zaokrąglone do pełnej sekundy w dół (D14b).
10. **Klucz (D1):** `Run.keys` (źródła: debug F8, M8 karta); UI: klik `KEYS n`/kłódki → `KeyChoicePopup` → `use_key(target)`: `room_id` → `rooms[room] = open`, `on_open_effects`, `room_opened`; `"slot"` → `slots_total += 1` (źródło `key`; dozwolone ponad limit perków; odmowa `floor_full` gdy 15 miejsc zajętych); `"year"` → `years += 1` (M9; w M4 `not_yet`); zawsze `keys −= 1`, `key_used {target}`. Gdy `all_open()` – w oknie zostają `+1 SLOT` i `+1 YEAR`. Reset Gniazd z Klucza przy `start_life()`.
11. **Kaplica:** `sacrifice(part)` → `Hourglass.add_sand(s, &"sacrifice")`; `EffectSystem.add_mod(stat, kind, value, source=&"sacrifice:finger")` (do końca życia); `sacrificed.append`; `body_part_sacrificed`; UI: plakietka w HUD (`PenaltyBadge`).
12. **available_actions:** `buy_counter` per pozycja (enabled/why: `no_currency`, `limit`, `not_yet`, `sold_out`); `insert_crystal` per (Maszyna ze slotem wolnym × kryształ w zapasie); `build_room scrapyard`; `use_key` per cel (`workshop`/`chapel` gdy zamknięte, `slot` zawsze gdy < 15 miejsc, `year` od M9) gdy `keys > 0`; `sacrifice` per nieoddana część gdy Kaplica otwarta; `open_*`. Boty: `krwawy` kupuje Upust gdy `sand < 60 s` i `blood ≥ price × 2`; `duszny` Okup jak najwcześniej; obaj Złomowisko gdy stać; kryształy – Kwarc do Wyroku (po M5).

## 8. UI / ekrany

- Makiety: Lada (`ScreenDemonCounter.html`), Zaplecze (`ScreenBackroom.html`), Kaplica (`ScreenChapel.html`), Piwnica – prawy panel zakładki CRYSTALS/ROOMS/DEMON, panel Wnętrze (Maszyny v3 §2).
- Komponenty: `ShopItem` (towary Lady), `PartTile`→`crystal_tile`, `EffectChip` (nowy), `PenaltyBadge` (nowy), `MachineInterior`.
- Pokazać: Lada z demonem patrzącym na przedmiot, ceny liczbowo, `NOT YET` dla M6/M9 pozycji; mapa Zaplecza z animowanymi sylwetkami, `BUILD` Złomowiska, kłódki, okno wyboru Klucza (`OPEN · …` / `+1 SLOT` / `+1 YEAR`), Warsztat otwarty z plakietką `BUILD −15% SAND` (bez ekranu wnętrza); Kaplica; CRYSTALS z `INSERT`; chipy pod klepsydrą (w tym stały `−15% SAND`); plakietki kar.
- Zaślepki: Chór/Alembik/Hakownia/Piec → `room_stub`; Próg (drzwi) bez funkcji; pozycje Lady M6/M9 `NOT YET`; Danina `NOT YET`; Szał na Maszynie tier I działa.

## 9. Grafika i animacje

- **W systemie designu:** cała grupa `Backroom/` (mapa, pomieszczenia, kotły, piec, haki, taca, drzwi, tła 472×320), `Counter/` (lada, strzałka, dłonie…), `Characters/demon-counter-*`, `Rooms/sacrifice-*` (+reduced), makiety 3 ekranów.
- **Grafik dorabia:** ikony 4 kryształów 32 px (+ 16 px na bryłę Maszyny), części 32 px, klucz, 12 towarów Lady 16×16 (×5 na półkach), chipy Szał/Łaska, plakietki kar 32 px (z systemu `Rooms/sacrifice-*` – przeskalować), ekran Złomowiska (proste tło z `bg-*` wzorca), stan otwartego Warsztatu na mapie + chip `−15% SAND` (bez ekranu wnętrza – D14b), okno `KeyChoicePopup` z 3 ikonami opcji (D1), zakładki. Synchronizuje system designu (Ekrany: Lada/Zaplecze/Kaplica „w grze M4”; Przedmioty: kryształy HD, części).
- **Animator:** `map_rooms.tres` z klatek systemu, `demon_counter.tres` (4 stany + mrugnięcie), `crystal_glint` 2 kl. 2 fps, `scrapyard_work` 2 kl., chapel `candle` 2 kl., drzwi Warsztatu/Kaplicy otwierane kluczem 3 kl.; `reduce_motion`: pierwsza klatka.

## 10. Samouczek

`FIRST_COUNTER` („Everything has a price. Mine are honest.”), `FIRST_BACKROOM`, `FIRST_CRYSTAL` („Put it in a machine. It'll know what to do.”), `FIRST_KEY` („A key. It opens a door back there – or makes room for one more machine. Your choice.” – D1), `FIRST_WORKSHOP` („The workshop. Every machine you build from now on costs less sand.” – D14b), `FIRST_CHAPEL`, `FIRST_SACRIFICE` („That won't grow back.”), `FIRST_RESTOCK`. Flagi w `tutorial.json`.

## 11. Zadania per agent

1. **Mechanik:** `PartDef`, `CrystalDef`, `RoomDef`, dane rooms/crystals/parts, `CounterSystem`, `BackroomSystem`, kryształy w `MachineSystem`/`ResolveSystem`, timed mods + chipy w `EffectSystem`, akcje, zdarzenia, `balance.json`, `stats.json`, `effects_catalog.json` ✓, perki M3 waiting → implemented (Quartz Seed, Master's Workshop, Chapel Key), testy, 3 pliki `mechaniki/`, `API.md`. Kolejka: ROBOCZE (Onyks Próba „lepszy”, Oko = Okup połowa).
2. **Projektant perków:** `data/counter_items.json` (teksty, ceny z kanonu, kwestie demona `COUNTER_SAY_*` EN/PL), `data/sacrifices.json` (teksty kar „przed → po”), opisy kryształów per rodzina (12 tekstów), `docs/perki/lada_i_krysztaly.md`.
3. **Grafik:** ekrany Lada/Zaplecze/Kaplica/Złomowisko/stub, stan otwartego Warsztatu (D14b), `KeyChoicePopup` (D1), zakładki, `MachineInterior`, `EffectChip`, `PenaltyBadge`, ikony, `docs/grafika/ekrany/counter.md`, `backroom.md`, `chapel.md`, `assets.json`, system designu.
4. **Animator:** mapa, demon za ladą, kryształ, Złomowisko, świece Kaplicy; Animacje w systemie.
5. **Recenzent:** formuły cen w danych (nie w kodzie); `CounterSystem` nie zna UI; chipy w pauzie stoją; `blood_mode` w Kaplicy; `why_disabled` kompletne; `docs/recenzje/M4.md`.
6. **Kustosz:** `STAN.md`, słownik (counter items EN ids: discount/ransom/tribute/frenzy/grace; rooms; sacrifice parts; chip; `use_key(target)`), `KOLEJKA.md`, brief M5.
7. **Analityk:** metryki `counter_spend_by_item`, `sand_bought_s` (Upust), `ransom_level_at_death`, `scrapyard_built_at_s`, `crystals_inserted_by_kind`, `sacrifices_used`, `life_length_s` (teraz powinna rosnąć z grą); boty: `krwawy` – Upust/Złomowisko/Szał; `duszny` – Okup/Łaska/Granat; `ostrożny` (nowy: tylko Okup i Upust, bez kryształów); scenariusze: sweep `counter.discount_pct ∈ {0.05,0.10,0.15}`, sweep `backroom.scrapyard_cost.blood ∈ {40,60,90}`, A/B `backroom.workshop_build_sand_mult 0.85 vs 0.75` (czy Warsztat wart klucza wobec `+1 SLOT` – D14b), metryka `key_target_share` (workshop / chapel / slot / year; alarm: jedno > 80% albo `year` > 10%), `workshop_sand_saved_s`; regresja `m4_lada.yaml`. Katalog: „Części” (bot czeka na Złom > 25% życia = alarm), „Kryształy” (M5: wybór schemat vs Maszyna – na razie: `crystals_unused_at_death > 50%` = alarm martwe kryształy), „Lada” (Upust: udział Krwi wydanej na czas > 80% = Krew kupuje tylko czas → alarm), „Klepsydra”: dochód piasku ≥ odpływ przez > 60 s (teraz możliwe z Upustem) = alarm nieskończone życie. **Progi:** życie bota krwawego po M4 poza 3–15 min na świeżym koncie (D81: dolny próg 4 min uchylony – obowiązuje D7, życie 1 ≈ 3–4 min; regresja sprawdza 180–900 s); `ransom_level_at_death == 0` u dusznego.

## 12. Testy

- `test_crystals.gd`: `test_quartz_verdict_cycle_60pct`, `test_quartz_penance_sand_3s`, `test_quartz_trial_plus10`, `test_garnet_mults`, `test_garnet_trial_other_currency_25`, `test_onyx_penance_repeat_cycle`, `test_opal_verdict_soul`, `test_opal_trial_survivor_x2`, `test_insert_requires_slot`, `test_insert_debug_tier1_flag`, `test_dismantle_destroys_crystal`, `test_machines_only_crystal_not_in_general_stock`.
- `test_counter_system.gd`: `test_discount_price_formula_and_step`, `test_discount_min_25`, `test_ransom_cap_15_with_quiet_sand`, `test_frenzy_requires_machine`, `test_grace_timed_chip`, `test_offer_and_restock_5min`, `test_not_yet_items_disabled`, `test_uses_reset_per_life`, `test_loaded_help_perk_grace_cost`.
- `test_backroom_system.gd`: `test_scrapyard_build_cost_and_production`, `test_masters_workshop_prebuilt_and_discount`, `test_use_key_opens_until_life_end`, `test_use_key_slot_adds_slot_beyond_perk_cap`, `test_use_key_slot_refused_when_floor_full`, `test_use_key_year_not_yet_before_m9`, `test_key_cancel_keeps_key`, `test_workshop_build_sand_discount_15pct`, `test_workshop_stacks_with_finger`, `test_chapel_key_perk`, `test_sacrifice_once_per_life`, `test_sacrifice_effects` (4), `test_all_open_hides_room_options`.
- `test_effect_chips.gd`: `test_same_id_refreshes_not_stacks`, `test_different_ids_add_not_multiply`, `test_timer_frozen_in_pause`, `test_expires_emits`.
- **Statystyczne:** `test_onyx_rolls.gd` (10 000 Wyroków z Onyksem: ×3 w 15% ± 1, odbicie 5% ± 0,5; 10 000 Prób z Onyksem p=40 → przeżycie ≈ 64% ± 1).
- `tests/sim/`: `test_bloody_bot_buys_discount` (życie > 180 s + kill bonus), `test_determinism_m4`.

## 13. Kryteria akceptacji

- [ ] Zakładka DEMON → Lada z pauzą; każda pozycja ma cenę liczbą; Upust dodaje 0:15 i drożeje; Okup spowalnia do max −15%; Szał przyspiesza wybraną Maszynę 30 s (chip); Łaska +20 pkt w popupie Próby przez 30 s; Kwarc/Granat kupione trafiają do CRYSTALS; oferta `2/2 · RESTOCK 4:59`.
- [ ] ROOMS → mapa; Złomowisko `BUILD` za 60/15 → +5 Złomu/min; kłódki Warsztat/Kaplica; F8 klucz → klik `KEYS 1` albo kłódki otwiera okno wyboru z `OPEN · WORKSHOP` / `OPEN · CHAPEL` / `+1 SLOT` / `+1 YEAR` (D1); `OPEN` otwiera do końca życia; `+1 SLOT` podnosi `SLOTS x/y` o 1 także ponad limit perków, a przy 15 zajętych miejscach jest wyszarzony; `CANCEL` nie zużywa klucza; po otwarciu Warsztatu koszt piasku każdej budowy ×0,85 (np. 0:20 → 0:17) widoczny w `ScreenBuildMachine` i chip `−15% SAND` (D14b); Kaplica: 4 karty, `GIVE` daje piasek i plakietkę w HUD z tooltipem; każda raz; `reduced` → ikony z opatrunkiem.
- [ ] CRYSTALS → `INSERT` do Maszyny (debug tier I); kryształ widoczny na bryle; Kwarc w Klatce z Piaskiem skraca cykl do 3,6 s; Granat +50%; rozbiórka ostrzega i niszczy.
- [ ] Quartz Seed daje Kwarc tylko do Maszyn; Master's Workshop – Złomowisko od startu; Chapel Key – Kaplica otwarta.
- [ ] Życie 1 świeżego konta: 0 Złomu na start, 2 budowy tier I możliwe za sam piasek (D14); życie 2+: Złom ze Złomowiska/perków/kart; jedyna część to Złom (D14c).
- [ ] Wszystkie pozycje M6/M9 widoczne z `NOT YET`, nie da się kupić.
- [ ] Testy, 10 000 rzutów Onyksu, harness, regresja `m4_lada` zielone; sweep zapisany; `STAN.md`, słownik, Propozycje.

## 14. Ryzyka i pułapki

- **Upust jako % Krwi** – bot krwawy może kupować czas w nieskończoność przy dużej Krwi; Analityk sprawdza „nieskończone życie”; kanon C6 zakłada, że drożeje wystarczająco – jeśli nie, zgłosić.
- **Chip Szału** – efekt na Maszynie, nie globalny; `EffectChip` musi umieć pokazać cel (`SAND CAGE`).
- **Kryształ tier I w debug** – pamiętać, by wyłączyć `debug_crystal_tier1` w M5 (test pilnuje: w release tier I bez slotu).
- **Pauza na Ladzie a restock** – restock liczy ticki, więc w pauzie stoi (zgodnie z C1).
- **Oko (Dusze dają mniej piasku)** – interpretacja ROBOCZE; w M6 Ocaleni/Chór nie dają piasku, więc jedyne „Dusze → piasek” to Okup i Odkupienie (karta M8).
- **Mapa Zaplecza 1416×960** – to już pole gry ×3; nie skalować ponownie.

## 15. Co zostawiamy na później

Najem pomocników (M6), ekrany Chór/Alembik/Hakownia/Piec (M6/M7), Karta KEY (M8), pozycje za Lata i Danina (M9), Double or Nothing i Ruletka o lata (poza MVP – D2, D9), Kuźnia/Kostnica/wymiana walut (poza MVP), slot kryształu naprawdę (tier II – M5), Legendarne.
