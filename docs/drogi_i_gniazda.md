# Drogi i gniazda (stan po wdrożeniu, 27.12.2026)

Specyfikacja rundy 27.12 (5) uzupełniona o to, co wyszło inaczej. Zasady w skrócie i pytania: `docs/decyzje_gameplay.md`. Przy różnicy między tym plikiem a kodem i danymi obowiązuje kod i dane. Liczby i grafiki ROBOCZE.

## 0. Odstępstwa od specyfikacji

**Logika i dane**
- `range_px` podniesione o 80 px po pomiarze: `single`, `chain`, `hold`, `execute` 460, `splash` 420, `beam` 540 (przy 380 / 340 / 460 zegar bossa głównego kończył walkę przed czasem).
- Punkty wejść `n1`, `n2`, `w` w `data/rooms.json` przesunięte o 30–40 px, żeby ominąć elementy tła; `s1` w Otchłani to `breach`, nie `edge`.
- Przebieg ma 5–8 pięter; `by_floor_name` ma też piętra 6 (archiwum) i 7 (krypta).
- Boty wybierają gniazdo (`slot`), ale nie przenoszą Maszyn.

**Gniazda (U1)**
- Osobny węzeł w `FloorView` tuż pod `decal_layer()`. Obręcz ok. 132×48 px.
- Klik w prawy panel liczy się jako „obok”. Dochodzą strzałki i Enter. Sklep na przystanku otwiera się dopiero po wskazaniu.
- Przy `phase.paths.enabled` false pieczątka buduje od razu.

**Drogi (U2)**
- Pas drogi rysuje `shaders/road.gdshader`. Tabliczki górnych wejść wiszą na ścianie (do ok. y 180), dolnych do ok. y 950.
- Taśmy wyrw w skali 0,8 z filtrem liniowym.

**Stwory i bossowie (U3, A1)**
- Skala bossów to `ZOOM` 2,5 w `boss_figure.gd`. Boss wchodzi od razu, bez czekania na zapowiedź.
- Czytelność na posadzce: wspólny materiał stworów i bossów (`shaders/creature.gdshader`, `scripts/ui/creature_look.gd`) – jaśniejsze ciało, ciemny kontur z cienką jasną krawędzią (jeden dla stworów i bossów, wyłącznik i liczby: `ui.creature_outline`), miękki cień; liczby `ui.creature_look` w `data/balance.json`. Boss jest przejrzysty tylko tam, gdzie idzie za nim stwór. „Ogranicz ruch” nic tu nie zmienia.
- Tykacz: ciało demona z arkusza autora (`fiend_devil_2`) z zegarem wrośniętym w pierś; `art/v3/gen_creature_timebomb.py`, stany `art/anim_v3/src/creature_states.py`. `victim_timebomb_death` używa klatek `victim_timebomb_die`.
- Stwory rozsunięte na boki o ±14 / ±8 px. Fala soli rozchodzi się od Pompy kołem i kończy na brzegu jej zasięgu (`shaders/salt_wave.gdshader`); obrażenia i odrzut też tylko w zasięgu (`trap_abilities/salt_pump.gd`), a wyzwala ją dalej tłok na całej sali. Pozostałe umiejętności „na całą salę” zostają bez zasięgu.
- Skutek dojścia do Maszyny widać na sali: wyłączona gaśnie i stoi (znak zasilania, sekundy), spowolniona rusza się wolniej (szewrony, −%) – `machine_state_tag.gd`; płytki leżą na bryle, nad głowami stworów. Film kontrolny trzech pięter: `tests/scenes/roads_control_probe.gd`. Stwór robi gest swojego rodzaju (`Damned.gesture`): bije / przyciska / ciągnie w dół / szarpie do siebie. Zabrany czas leci jako „−N s” do licznika, który miga na czerwono (`time_loss_fx.gd`).
- Wskazywanie gniazda dla wspierającej: Maszyny, które obejmie, mają złoty obrys. Instrukcja leży u dołu pola, a karteczka z ceną omija tabliczki zapowiedzi. Sonda: `tests/scenes/reach_states_probe.gd`.
- Chód bossów ma 12 klatek; bossowie mają też `idle` i `attack`. Znak Piętna idzie za celem.

**Pasek bossa (U4)**
- Belka ok. 60 px (z medalionem ok. 80 px), medalion ok. 78×75 px, wypełnienie z malowanych tekstur.

**Poprawka 27.12 (12): odpowiedzi autora z rundy (9)**
- Działanie stworów przy Maszynach zależne od rodzaju (§2.5), wzmocnienia pułapek w zasięgu (§2.3), pula układów losowana na piętro (§2.2). Paragrafy 1–3 opisują już ten stan; 4–6 to plan pierwszej wersji, zostawiony jako historia.
- Samouczek: krok budowy prowadzi przez zakładkę, druk i gniazdo (`targets.part`); okno rozmowy omija gniazda i karty (`targets.nests_keep`).

Wersja minimalna, działająca na wszystkich piętrach. Wszystkie liczby i grafiki ROBOCZE. Repo: `/home/user/borrowed-time`.

## 1. Zasady dla gracza

1. W sali jest **12 gniazd**. Pułapka stoi tylko w gnieździe, jedna na gniazdo. Układ gniazd i dróg losuje piętro z puli 6; dwa piętra z rzędu nie mają tego samego, a w obrębie piętra nic się nie zmienia. Pułapki przechodzą na następne piętro na gniazda o tych samych numerach.
2. **Zakup:** klik w druk Maszyny → pieczątka → wracamy do sali → klik w wolne gniazdo stawia pułapkę. Płaci się dopiero przy kliknięciu gniazda. Esc, prawy przycisk albo klik obok = rezygnacja bez kosztu.
3. Każda sala ma **3 wejścia**, inne na każdym piętrze. Od wejścia biegnie droga, która wpada w **obchód**: zamkniętą pętlę dookoła sali.
4. **Zapowiedź:** przed falą przy każdym czynnym wejściu widać, jakie stwory i ile ich przyjdzie. Liczby są dokładne. Mała fala używa 1–2 wejść, mini-boss 2, boss główny 3.
5. Jeden rodzaj stwora trzyma się zwykle jednego wejścia, więc da się przygotować „na tych z tej strony”.
6. Stwory **cały czas idą**: wejściem, potem obchodem w kółko, aż zginą. Nie uciekają.
7. **Koniec drogi = następne okrążenie.** Fala dalej kończy się pustą salą, a przegrana to dalej zegar albo wszystkie Maszyny zepsute. Bez żyć, rdzenia i kary za przejście (zgodne z zasadą autora „czyścimy salę, nie bronimy przejścia”).
8. Pułapki z celami biją tylko stwory w swoim **zasięgu** (koło widoczne przy stawianiu). Efekty na całą salę (Piec, Dzwon, Zegar Pokuty) i zaklęcia działają jak dotąd.
9. Stwór w marszu działa na najbliższą sprawną pułapkę, obok której przechodzi, zależnie od rodzaju: ciężkie i bossowie ją **niszczą**, lekkie **spowalniają**, Tykacz **kradnie czas**, reszta **wyłącza** na chwilę. Kompresor Mgły ściąga ciosy jak dotąd.
10. Gniazda w środku sięgają długiego odcinka obchodu, gniazda przy wejściach pierwsze trafiają stwory z danej strony. Pułapki wspierające działają na pułapki w swoim zasięgu.
11. **Boss też idzie**, wolniej, wejściem pokazanym w zapowiedzi, i bije pułapki po drodze.
12. W przygotowaniach i przerwie postawioną pułapkę można za darmo przenieść do innego wolnego gniazda.

## 2. Dane

### 2.1 Układ współrzędnych
Px **świata** Piwnicy (te same co dzisiejsze `floor.cells`). Ekran = świat × 0,9937 + (6, −56). Punkt gniazda = środek podstawy Maszyny. Punkt drogi = stopy stwora.

### 2.2 `data/rooms.json` (nowy; `DB.rooms`)
Osobny plik, bo fixture `phase_flow.gd` podmienia całe `DB.floors`. Kolejność gniazd = kolejność domyślnego stawiania (0 = środek; tam staje pułapka startowa).

```
{
  "layouts": [{"id": "ring", "nests": [{"id": "n0", "x": 698, "y": 716}, … 12],
               "loop": [[246, 539], …], "entries": {"nw": {"join": 0, "points": [[147, 313], …]}, … 10}}, …],
  "rooms": {"cellar": {"paths": {"nw": "door", "n": "door", "e": "edge"}}, …},
  "by_floor_name": {"UI_FLOOR_NAME_1": "cellar", …}
}
```
- Pula ma 6 układów: `ring` (dawny), `eight` (ósemka), `horseshoe` (podkowa), `core` (mały obchód), `diamond` (romb), `stairs` (schodki). Długość obchodu 1622–2905 px.
- Układ zmienia gniazda, obchód i dojścia. **Początki wejść są w każdym układzie te same**, bo drzwi są namalowane w tle; które wejścia ma sala, dalej mówi `rooms`.
- Każdy układ ma 12 gniazd i wszystkie 10 wejść, więc pasuje do każdej sali, a pułapki przechodzą na gniazda o tych samych numerach.
- Obchód idzie w kolejności listy (zgodnie z zegarem) i zamyka się do punktu 0. Długość ok. 2293 px, wejścia 136–262 px. `path_id` = klucz z `entries`.
- Wygląd wejścia: `door` = namalowane w tle, bez nakładki; `breach` = nakładka `fx_wave_entry_*`; `edge` = stwór wychodzi zza brzegu obrazu.
- Sprawdzone rachunkiem: żadna droga nie przechodzi przez bryłę Maszyny (110 × 138 px nad podstawą), każde gniazdo sięga obchodu. **Niesprawdzone na zrzucie** – U2 ogląda 6 sal i w razie kolizji z tłem przesuwa punkty (max ok. 40 px).
- `by_floor_name` powtarza `ROOMS` z `scripts/ui/transitions/_hub.gd`; hub zostaje bez zmian, zgodności pilnuje test (L3).

### 2.3 `data/balance.json`
```json
"phase": {
  "paths": {
    "_note": "Drogi i zasięg · ROBOCZE. enabled false = dawna siatka 5×3 i pierścienie bez pozycji",
    "enabled": true,
    "speed_px_s": 70,
    "speed_mult": {"light": 1.25, "contrite": 1.0, "medium": 1.0, "timebomb": 0.9, "hardened": 0.8, "heavy": 0.75},
    "boss_speed_px_s": {"mini": 45, "main": 35},
    "gap_px": 90,
    "near_px": 200,
    "splash_px": 120,
    "chain_px": 260,
    "range_px": {"single": 460, "chain": 460, "splash": 420, "hold": 460, "execute": 460, "beam": 540,
      "buff_neighbors": 320, "shield_neighbors": 320, "taunt": 320, "repair_neighbors": 320, "immune_neighbors": 320, "share_damage": 320},
    "reach_add_px": 160,
    "layout": "",
    "active": {"wave": {"1": 0.5, "2": 0.5}, "mini": {"2": 1}, "main": {"3": 1}},
    "first_wave_paths": 1,
    "home_share": 0.75
  },
  "boss": { "bar_ticks_hp": {"mini": [50, 250], "main": [250, 1000]} }
}
```
- Zasięg według `MachineDef.effect`; brak klucza = cała sala (`range_px` 0 w JSON). Wspierające (`*_neighbors`, `taunt`, `share_damage`) działają na Maszyny do tylu px od swojego gniazda; punkt zasięgu z kryształu dokłada `reach_add_px`. `MachineDef.reach` działa już tylko na dawnej siatce.
- `layout`: pusty = losowanie, id = zawsze ten układ (testy, podgląd).
- `near_px` = kiedy stwór jest „przy Maszynie”: bicie, `creatures_near`, strefy.
- `phase.creature.walk_s` (1,5 s) zostaje: tyle po wejściu stwór jeszcze nie bije. `chute.rings` = 4 i Tłum też zostają: limit stworów naraz na sali; reszta czeka za wejściem.
- Skąd zasięgi: szybki model papierowy (nie silnik gry). Czas czyszczenia fali rośnie wobec dziś o ok. 5–40%, boss główny przy 8 pułapkach z ok. 88 s do 101–118 s (limit 120–150 s). Przy zasięgach 340/300/420 było 109–135 s, czyli na styk.

### 2.4 Walidacja (`room_layout_rules.gd` → `DB.validate()`)
Dla każdego układu z puli (co najmniej 5): tyle samo gniazd, te same początki wejść, żadna droga nie przecina bryły Maszyny, bryły się nie nakładają. Poza tym: unikalne `id` gniazd; `join` w zakresie i ostatni punkt wejścia = `loop[join]`; każda sala ma ≥ 3 wejścia; każda nazwa piętra ma salę; każde gniazdo ≤ `near_px` od obchodu; prędkości > 0; klucze `active` = wave/mini/main, wartości 1–3.

### 2.5 Co stwór robi Maszynie (`phase.reach`, `scripts/systems/reach_effects.gd`)
Rodzaj → działanie: pole `reach_effect` w `data/victims/*.tres`, bossowie `phase.reach.boss_effect`.

| Działanie | Kto (roboczo) | Liczby (ROBOCZE) |
| --- | --- | --- |
| `break` | Ciężki, Zatwardziały, bossowie | `attack` z planu fali na sekundę, aż się zepsuje |
| `disable` | Średni, Skruszony | co 6 s wyłącza na 3 s |
| `slow` | Lekki | co 4 s spowalnia o 40% na 4 s (aura słabnie o tyle samo) |
| `steal_time` | Tykacz | co 4 s zabiera 2 s z zegara piętra |

- Pierwszy cios zaraz po dojściu. Skutki się nie sumują: liczy się najdłuższy. Koniec fali i awaria je czyszczą.
- Niewrażliwość kasuje cios, bariera, osłona, pancerz i kryształy wytrzymałości go skracają. Trzymany stwór nie bije.
- W falach bez ataku (początek 1. piętra) działa tylko `calm: true`, czyli kradzież czasu.
- Tykacz sam już nie odchodzi i nie da się go przepuścić. Jego śmierć nic nie zabiera (`kill_time_s` = 0 w `timebomb.tres`; liczba > 0 przywraca dawną karę).
- `phase.reach.enabled` false = wszystkie stwory niszczą, jak przedtem.

## 3. Kontrakt logika ↔ UI

### 3.1 Moduły logiki (sygnatury, żeby L1 i L2 szły równolegle)
`scripts/systems/room_layout.gd` (`extends RefCounted`, bez `class_name`, same funkcje statyczne, pamięć podręczna łamanych):
```gdscript
static func on() -> bool                                  # phase.paths.enabled i niepuste DB.rooms
static func room_id(depth: int) -> String
static func layouts() -> Array; static func layout() -> Dictionary   # pula; układ tego piętra
static func draw(before: String) -> String                # losuje inny niż before (strumień `layout`)
static func nests() -> Array                              # [{id, x, y}]
static func path_ids(depth: int) -> Array
static func entry_len(path_id: StringName) -> float
static func loop_len() -> float
static func point_at(path_id: StringName, dist: float) -> Vector2   # dist < 0 = punkt wejścia; dalej obchód w kółko
static func pos(v: VictimSystem.VictimInst) -> Vector2    # point_at(v.path_id, v.dist)
static func nest_pos(cell: int) -> Vector2
static func to_json(depth: int) -> Dictionary
```
`scripts/systems/wave_paths.gd` (`extends RefCounted`, bez `class_name`): `ensure(entry, kind, first)` losuje skład i wejścia fali; `incoming_json()` daje zapowiedź.

`VictimInst` – nowe pola: `path_id: StringName`, `dist: float`, `speed: float` (px/s).

### 3.2 Akcje `GameAPI`
| Akcja | `params` | Zasady |
| --- | --- | --- |
| `build_machine` | `{machine: String, slot?: int}` | Na liście dalej **jeden wpis na Maszynę, bez `slot`**. `slot` = indeks w `floor.cells`. Brak `slot` = pierwsze wolne gniazdo (boty, testy, start). Zły albo zajęty = `not_available`, `why_disabled` `no_nest` / `nest_taken`, **przed** pobraniem kosztu. Wynik `{machine, slot}` (−1, gdy nie stanęła) |
| `move_machine` (nowa) | `{machine: int, slot?: int}` | Jeden wpis na Maszynę, bez kosztu, fazy jak `phase.repair.phases`; inaczej `wrong_phase`; brak wolnego gniazda `no_place`. Bez `slot` = pierwsze wolne. Wynik `{machine, slot, from}` |

`preview` w `build_machine` dostaje `range_px`. Tryb wskazywania gniazda to stan UI, logika go nie zna.

### 3.3 `snapshot()`
```
run.floor.cells[i]   {index, x, y, machine}  – x, y dalej lewy górny róg (= podstawa − (102, 180))
                     + nest: "n0", base_x, base_y      machine −1 = wolne
run.room             {id: "cellar", layout: "ring", loop: [[x,y]…], paths: [{path_id, look: door|breach|edge,
                      points: [[x,y]…] (wejście aż do obchodu), entry_len, loop_len, join}]}
run.phase.incoming   {} albo {wave, kind: wave|mini|main, state: next|now, count,
                      boss: {} | {kind, path_id},
                      paths: [{path_id, count, kinds: [{weight: "light", count: 4}…]}]}   – tylko czynne wejścia
run.chute.rings[k]   + path_id, dist, progress (0…1), lap (int), x, y, speed, state, reach_effect;
                     bomb: {steal_s, every_s, kill_time_s} (tylko Tykacz)
run.machines[i]      + range_px (0 = cała sala), disabled_s, slowed_s (ile jeszcze; 0 = nie), slow_pct (0–1)
run.phase.attackers  + effect (break|disable|slow|steal_time)
run.phase.boss       + bar_ticks_hp: [drobna, gruba], path_id
```
- `state` stwora: `enter` (jeszcze za wejściem, `dist` < 0) / `walk` / `attack` (idzie i bije) / `held` (trzymany albo zatrzymany). **`hit` i `die` nie są stanami** – UI bierze je ze zdarzeń `trap_hit` i `enemy_killed` / `boss_killed`.
- `progress` = część całej łamanej (wejście + jedno okrążenie). Na kolejnym okrążeniu wraca do `entry_len / (entry_len + loop_len)`, a `lap` rośnie.
- `incoming`: fazy `prep_start`, `break`, `horde_ready`, `shop` → `next` (cała fala); `wave`, `horde` → `now` (ci, którzy jeszcze nie weszli); inne → `{}`.
- Przy `phase.paths.enabled` false: `run.room` i `incoming` puste, bez nowych pól stwora.

### 3.4 Zdarzenia `EventBus`
| Zdarzenie | Zmiana |
| --- | --- |
| `wave_planned` (nowe) | `{depth, wave, kind, count, boss, paths}` – kształt jak `incoming`, po wylosowaniu |
| `machine_moved` (nowe) | `{machine, def, from, to}` |
| `machine_built` | `cells` bez zmian (`cells[0]` = gniazdo) |
| `victim_arrived` | + `path_id, dist, progress, x, y, state` (z `to_json`) |
| `machine_disrupted` (nowe) | `{machine, def, effect: disable\|slow, duration_s, pct, victim, weight, path_id, x, y}` |
| `time_stolen` (nowe) | `{victim, weight, machine, lost_s, sand_s, depth, path_id, x, y}` |
| `floor_entered` | + `layout` |
| `enemy_killed`, `time_bomb_exploded`, `trap_hit`, `boss_hit`, `boss_killed` | + `path_id, x, y` (figura po śmierci zostaje w tym miejscu) |
| `boss_spawned` | + `path_id` |
| `creature_pushed` | bez zmian pól (`walk_s`); stwór dodatkowo cofa się na drodze |

Pole `ring` zostaje wszędzie (numer miejsca na liście, już nie pozycja).

### 3.5 Zgodność wstecz
`phase.paths.enabled` false daje dawne zachowanie: siatka 5×3 z `floor.*`, `assignments()` = `k % n`, cele z całej sali. Fixture `tests/fixtures/phase_flow.gd` (a przez nią `ability_flow.gd`) ustawia `"phase.paths.enabled": false`, więc stare testy walki zostają. Nowe testy włączają jawnie.

## 4. Podział pracy (wykonany, historia)

Kolejność: **L1 i L2 równolegle; A1, U4, U1, U2, U3 mogą ruszyć od razu według §3** (z zapasem, gdy pola jeszcze nie ma); **L3 na końcu**.

### L1 – drogi, skład fali, marsz stworów i bossa (Mechanik)
**Pliki:** nowe `data/rooms.json`, `scripts/systems/room_layout.gd`, `scripts/systems/wave_paths.gd`; `scripts/systems/{phase_system,chute_system,victim_system,time_bomb}.gd`, `trap_abilities/field.gd`; punktowo `trap_system.gd` (`tick`, `arm`, `_after_hit`, `_die`), `db.gd`, `rng.gd`, `event_bus.gd`, `run.gd` (`room`), `save.gd`, `balance.json`, `tests/fixtures/phase_flow.gd`.
1. Najpierw dane, `RoomLayout`, `DB.rooms` i klucze `phase.paths` (także te dla L2) – pozostali na to czekają.
2. Nowy strumień `paths` w `Rng.STREAM_NAMES`. Nie używać `route`.
3. `WavePaths.ensure(...)` wołane w `_set_phase` dla `prep_start`, `break`, `horde_ready`, `shop`. Losuje tylko, gdy wpis planu nie ma `spawns` albo ich liczba ≠ `count`. Dopisuje `spawns: [{weight, path_id}]` i `boss_path`.
   - Kolejność składu: `wave_lead()`, potem `elite` × `elite_weight`, reszta z `share_table()` (strumień `victims`).
   - Wejścia: liczba czynnych z `active` (pierwsza fala piętra 1 = `first_wave_paths`); każdy rodzaj losuje wejście domowe; stwór idzie domowym z szansą `home_share`, inaczej losowym z czynnych. Boss: losowe z czynnych.
4. `_start_entry` kopiuje `spawns` do `Run.chute.spawns` i zeruje `elite_left`; `_roll_next` zdejmuje z listy przez `roll_victim_as(weight)`. Przyzwanie z karty podmienia rodzaj, wejście zostaje. `shuffle_rings` losuje rodzaj po staremu, wejście z czynnych, i nie rusza listy.
5. `_land`: gdy `path_id` jest puste, ustawia wejście, `speed`, `dist` = 0 albo `najmniejszy dist na tym wejściu − gap_px`, jeśli ktoś stoi bliżej niż `gap_px`. Stwór z aresztu wraca ze swoim `path_id` i `dist`.
6. `TrapSystem.tick`: obok `walk_left` (bez zmian) `dist += speed × TICK × field.walk_pace(...)`, gdy nietrzymany. `push`: dodatkowo `dist = max(0, dist − speed × s)`.
7. Wersję zapisu życia (`RUN_FORMAT_VERSION`) podnieść o 1 względem stanu w chwili pracy.

### L2 – gniazda, budowa, przenoszenie, zasięg (Mechanik)
**Pliki:** `scripts/systems/{floor_system,machine_system,machine_health}.gd`; punktowo `trap_system.gd` (tylko wybór celów i JSON), `game_api.gd`, `event_bus.gd` (`machine_moved`).
1. `FloorSystem`: przy `RoomLayout.on()` liczba miejsc = liczba gniazd; `find_place` = pierwsze wolne wg kolejności; `cell_to_px` = podstawa − (102, 180); `distance(a, b)` = `ceil(px / floor.neighbor_px)`, 0 dla tego samego. Sprawdzić, czy `FloorSystem.new()` powstaje po nadpisaniach z `start_life`. Siatka zostaje dla `enabled` false.
2. `MachineSystem.build(def_id, free_build = false, slot = -1)`, `slot_error(slot) -> StringName`, `move(inst_id, slot = -1)`. Ładowanie i życie pułapki przy przenoszeniu bez zmian.
3. `GameAPI`: w `decide`, po znalezieniu akcji, a przed `match`, sprawdzić `params.slot` (`slot_error`). Nie dokładać osobnych akcji na gniazdo – zmieniłoby to `BotRandom`.
4. `TrapSystem.range_of(m)`, `in_range(m, v)`. `_targetable()` pomija `dist < 0`. Cele z zasięgu, najdłuższa przebyta droga pierwsza (`dist`, remis = `id`); `beam` dalej najwięcej życia, `hold` dalej najwyższy atak. `splash` = pierwszy w zasięgu + wszyscy do `splash_px` od niego. `chain` = pierwszy w zasięgu, potem najbliższy nietrafiony do `chain_px`. `execute` filtruje zasięgiem.
5. `MachineHealth.assignments()`: najbliższa sprawna Maszyna do `near_px` (remis = niższe `id`), potem dotychczasowa pętla `taunt`. Stwór daleko od wszystkich nie ma wpisu.
6. Umiejętności „na całą salę” i „najsilniejszy na sali” zostają globalne. Opal bez zmian (+1 cel / sąsiedztwo).

### L3 – boty, headless, testy (po L1 i L2)
**Pliki:** `scripts/sim/bots/bot_floor.gd`, `tests/unit/`, `tests/sim/`, `tests/stats/`, `tests/fixtures/ability_flow.gd`.
1. `bot_floor.gd`: wybór `slot` = wolne gniazdo z największą liczbą stworów z `incoming` przechodzących w `near_px` od gniazda na odcinku wejściowym; remis = niższy indeks. `BotRandom` bez zmian.
2. Nowe testy: `test_room_layout.gd` (walidacja, `point_at`, zgodność `by_floor_name` z `ROOMS` huba), `test_wave_paths.gd` (suma zapowiedzi = to, co weszło, rodzaj i wejście; determinizm; zapis w środku fali), `test_paths_walk.gd` (marsz, spowolnienie, trzymanie, odepchnięcie, areszt, boss okrąża salę), `test_nests.gd` (budowa na `slot`, zajęte bez kosztu, bez `slot`, przeniesienie), `test_trap_range.gd` (zasięg, splash, chain, bicie najbliższej). `tests/stats/`: `home_share` i `active`.
3. Poprawić testy, które nie idą przez fixture (m.in. `test_floor_system`, `test_machine_system`, `test_feedback_14_11`).
4. Pomiar: to samo życie z `phase.paths.enabled` false i true: czas fali, odsetek zabitych bossów, uszkodzenia Maszyn. Gdy boss główny pada wyraźnie rzadziej: najpierw propozycja większych `range_px`, dopiero potem `phase.boss.main_hp`. Nie stroić bez raportu.

### U1 – widok gniazd i wskazywanie (Grafik)
**Pliki:** nowe `scripts/ui/nests/_hub.gd`, `nest_view.gd`, `place_mode.gd`; `scripts/ui/machines_screen.gd`, `schem_bits.gd`, `j4/panel_tabs.gd`, `machine_sheet.gd`, `tutorial/targets.gd`; punktowo `cellar.gd`, `data/tutorial/steps.json`, `assets.json`, `strings.csv` (`UI_NEST_*`, `ACTION_MOVE_MACHINE`).
1. `nest_view`: cokół ok. 120×40 (elipsa w perspektywie) w `base_x/base_y`, w warstwie pod Maszynami (`FloorView.decal_layer()`). Wolne = dyskretny ślad na posadzce, zajęte = zasłonięte, wskazywane = wyraźna obwódka. Malowane, filtr linear.
2. `finish_stamp()` nie buduje: sygnał `place_requested(machine_id)` + `close()`. **Usunąć budowę z `_exit_tree()`**, inaczej pułapka stanie bez wskazania.
3. `place_mode`: duch Maszyny przyciągany do gniazda pod kursorem, wolne gniazda świecą, koło zasięgu z `range_px`, koszt liczbą, krótka instrukcja. Klik = `decide({id: "build_machine", params: {machine, slot}})`; odmowa = powód z `why_disabled`.
4. Anulowanie: Esc, prawy przycisk, klik obok, początek hordy, `life_ended`, `run_loaded`. W trybie Enter i PLAY nie puszczają fali. Zegar się nie zatrzymuje dodatkowo.
5. Przenoszenie: przycisk w `machine_sheet.gd` obok rozbiórki, ten sam tryb z `move_machine`. Na końcu; można odciąć.
6. Samouczek, krok `build`: nowy cel „gniazda” po wyborze druku; krok dalej kończy się na `machine_built`.

### U2 – drogi i zapowiedź fali (Grafik)
**Pliki:** nowe `scripts/ui/roads/_hub.gd`, `road_view.gd`, `entry_view.gd`, `wave_sign.gd`; punktowo `cellar.gd`, `assets.json`, `strings.csv` (`UI_ROAD_*`), w razie kolizji z tłem `data/rooms.json` (uzgodnić z L1).
1. `road_view`: wydeptany pas ok. 70 px wzdłuż wejść i obchodu na posadzce, pod gniazdami. Przed falą i w trybie wskazywania czynne wejścia wyraźne ze strzałkami kierunku, nieczynne ledwo widoczne; w walce wszystko przygasa. Stron nie rozróżniać samym kolorem.
2. `entry_view`: dla `breach` taśmy `fx_wave_entry_{warn,open,loop,close}` (6/8/6/6 klatek po 200 px, potwierdzić z opisem w `art/`), dla bossa `fx_wave_entry_boss*`; dodać do manifestu.
3. `wave_sign` przy każdym czynnym wejściu: ikona rodzaju × liczba z `incoming.paths[].kinds`, boss = jego ikona. Ikony `icons_waves_<rodzaj>_next/now`; brakuje `timebomb` – kadr z `victim_timebomb`. Dymek: nazwa rodzaju i liczba. W walce zostaje mała liczba czekających. Tabliczka cała w polu gry (x 20…1385, y 190…930 ekranu).
4. Zrzuty 6 sal z drogami i gniazdami (sonda `room_boards_probe`).

### U3 – stwory i boss na drodze (Grafik)
**Pliki:** `scripts/ui/{wall_view,damned,floor_view,boss_figure}.gd`, `trap_abilities/_hub.gd`, `trap_abilities/{salt_pump,cleansing_furnace,mist_compressor}.gd`, `j4/spell_fx/_hub.gd`, `time_bomb_tag.gd`.
1. `WallView.sync()`: pozycja z `x, y`, wygładzanie między krokami logiki, przesunięcie boczne ±14 px wg `id`. `RING_X` zostaje tylko jako zapas bez `path_id`. `enter` = niewidoczny, potem krótkie pojawienie.
2. `flip_h` z kierunku ruchu poziomego; na odcinkach pionowych zostaje ostatni.
3. **Sortowanie po y stóp** Maszyn, stworów i bossa: jedna warstwa `Machines` w `FloorView`, kolejność dzieci zmieniana tylko, gdy się zmienia. Nie `z_index` (wyszedłby nad efekty i HUD). Uważać na `_reset()`, które czyści warstwę.
4. Taśmy wg `state` i zdarzeń: `walk`, `attack`, `hit`, `die`; brak taśmy = `idle`. Po `enemy_killed` figura zostaje na czas `die` w `x, y` ze zdarzenia. Zachować `keep` (zaklęcia) i `victim_box(id)` jako kotwicę efektów. „Ogranicz ruch”: przesuwa się bez klatek.
5. Cienki pasek życia nad stworem, widoczny dopiero po pierwszym trafieniu.
6. `BossFigure`: pozycja z `x, y` zamiast `FEET`; `boss_main` ze skali ×4 na ok. ×2,5, `boss_mini` ok. ×2,5.
7. `_hub.gd` umiejętności: `ring_feet`, `ground_rect`, `cell_rect` z pozycji stwora i gniazda zamiast z rzędu pierścieni.

### A1 – animacje (Animator)
**Pliki:** `art/anim_v3/`, `assets/anim/`, wpisy animacji w `assets.json`.
- **Zostają obecne postacie autora.** Taśmy z gięcia istniejących obrazów, malowany styl, bez kreskówki i bez pikselowych `mob_*`.
- Rodzaje `light, medium, heavy, contrite, hardened, timebomb`: `victim_<rodzaj>_walk` 8 kl., `_attack` 6, `_hit` 3, `_die` 8. `victim_timebomb_death` istnieje – użyć jako `_die`.
- Bossowie: `boss_mini_walk`, `boss_main_walk` 8 kl. (ciężki krok, bujanie, u głównego lekki ruch skrzydeł), `_hit` 3, `_die` 8.
- Kotwica środek dołu, stopy na stałej linii, postać zwrócona tak samo jak w `idle`. Tempo chodu dla 70 px/s (stwór), 45 i 35 px/s (bossowie).
- Pierwszeństwo: chód wszystkich → śmierć → cios → trafienie. Pokazać arkusz i film w sali.

### U4 – pasek bossa (Grafik)
**Pliki:** `scripts/ui/phase_boss_bar.gd`, `phase_hud.gd`; punktowo `scripts/ui/route/route_bar.gd` (tylko widoczność), `assets.json`.
1. Gdy `phase.boss.hp_max` > 0: pasek trasy znika, w jego miejscu pasek bossa (y ok. 10, ok. 760 × 56 px, środek x 700). Po walce trasa wraca. Zaklęcia pod spodem liczą odstęp od nowej wysokości.
2. Po lewej medalion ok. 72 × 72 z **ikoną** bossa, osobną dla mini i głównego (`route_mini_boss_current` / `route_boss_current`, lepiej kadr figury). **Bez nazwy i bez rodzaju.**
3. Życie: ciągłe wypełnienie w krokach 1 px; podziałka co `bar_ticks_hp[0]`, grubsza co `bar_ticks_hp[1]`; liczba „4871 / 5500” na pasku.
4. Pod spodem cienka belka bieżącego grubego odcinka (wartość modulo `bar_ticks_hp[1]`): na niej widać każdy cios.
5. Zachować jasną smugę po ciosie i czekanie na bębny (`PhaseSpellHold`, `_debt`).
6. Progów i faz bossa w logice nie ma – nie rysować. Kolory tylko `Pal.*`, bez gradientów. Klimat: żelazo, nity, rura z krwią.

### Pliki wspólne
| Plik | Kto dotyka | Zasada |
| --- | --- | --- |
| `trap_system.gd` | L1 (ruch, zdarzenia), L2 (cele, JSON) | rozdzielne funkcje |
| `event_bus.gd` | L1, L2 | dopisać sygnał |
| `balance.json` | L1 (cały blok §2.3) | L2 i U4 tylko czytają |
| `cellar.gd` | U1, U2 | po jednym `preload` i jednym `setup()` |
| `assets.json`, `strings.csv` | U1, U2, U4, A1 | dopisywać wpisy, nie przestawiać pliku |

Dla wszystkich: systemy `RefCounted` w stałym ticku; losowanie tylko przez `Rng`; liczby w danych; UI czyta stan i woła `GameAPI.decide`; teksty `tr()` + `strings.csv`; ceny i szanse liczbami; nowe `.gd` bez `class_name`; linia ≤ 120. W trakcie tylko własne testy, pełny harness raz na końcu.

## 5. Ryzyka

1. **Balans słabnie.** Ograniczony zasięg wydłuża fale, a boss główny zbliża się do limitu czasu. Liczby z §2.3 są z modelu papierowego; rozstrzyga pomiar L3.
2. **Umiejętności „przy Maszynie”** (Piec, Generator Pieczęci, Kompresor, Światło, Rozdzielacz) zadziałają rzadziej, bo stwór tylko przechodzi obok. Sprawdzić w pomiarze.
3. **Mniej miejsc:** 12 zamiast 15. Skrajne gniazda 7 i 8 nie mają sąsiadów, więc pułapki wspierające tam nie działają – pokazać to przy stawianiu.
4. **Czytelność:** 12 gniazd, drogi, tabliczki i ciemne stwory na jednej planszy. Dlatego drogi gasną w walce.
5. **Stare zapisy życia** odpadają po zmianie wersji.
6. **Równoległa runda** w tych samych plikach (patrz początek).
7. **Zmiana wcześniejszych ustaleń autora:** „gniazda nie są narysowane” i „kupowanie zostaje jak jest” (`docs/decyzje_gameplay.md`) – nowsza prośba je zastępuje; dopisać tam po akceptacji.

## 6. Czego NIE robić w tej rundzie

- Życia, rdzenia, ucieczki stworów ani kary za okrążenie.
- Budowania i przestawiania dróg przez gracza, różnych gniazd na piętrach, pieczęci zamykających wejścia.
- Włączania limitu `slots_block` ani zmian w „+1 SLOT”, Tłumie i liczbie stworów naraz.
- Nowych stworów, bossów, faz bossa, znacznika tempa na pasku, rodzajów obrażeń.
- Podmiany postaci na `mob_*`, przemalowywania teł, zmian planszy przed bossem i sztandaru bossa.
- Zmian w automacie bojowym, PLAY i obcych korporacjach (robi je inna runda).
- Strojenia liczb na oko.

## 7. Do decyzji autora (nie blokuje; przyjęte rozwiązanie w nawiasie)

1. Co na końcu drogi? (stwory krążą po sali, aż zginą)
2. Czy pułapki mają mieć zasięg? (tak; bez niego wybór gniazda nic nie znaczy)
3. Czy przenoszenie pułapek między falami ma być darmowe? (tak)
4. Czy gniazda mają być widoczne stale? (tak, dyskretnie; mocno tylko przy stawianiu)
