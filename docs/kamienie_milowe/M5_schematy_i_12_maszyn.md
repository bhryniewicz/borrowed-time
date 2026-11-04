# M5 – Schematy i 12 Maszyn

**Szacunek:** 3 dni · **Gałąź:** `m05-schematy` · **Zależy od:** M4 · **Test z autorem:** nie (test #2 był po M3; kustosz zbiera uwagi autora z krótkiej sesji 15 min po M5 jako „mini-test”, bez formalnej pętli)

---

## 1. Cel

Pełny katalog MVP: **12 Maszyn seria B** (4 na rodzinę: tier I, 2× tier II, tier III) z animacjami, tagami **Seria** (2–3 ofiary naraz) i **Grzech** (+50% łupu / +20 pkt), kosztami tier II/III w walucie rodziny + 20% drugiej + Złom (jedyna część – D14; + kryształ przy schemacie), slot kryształu naprawdę (tier II+), regułami specjalnymi (Słój Krwi – odbicie −15 s; Cewka Losu – jedna ginie, jedna przeżywa, trzecia losowo; Wielki Kołowrót – passa serii +20%; Klatka Wstydu – Klepsydra 20% wolniej 10 s; Komora Oddechu – każdy ocalony 10% Ocalony). **SchematicSystem** – drzewko schematów na Stole kreślarskim (pauza): reset co życie, tier I od razu do kupienia, tier II+ zakryte z celem (cel → zakup; tier II = **30** ofiar w rodzinie, tier III = **60** + 1 Trofeum/Ocalony – D5b; weryfikacja w balansie M13), **schemat tylko odblokowuje – każda sztuka Maszyny płatna** kosztem budowy (D15), sylwetki Maszyn znanych z poprzednich żyć, **oferta demona** (5:00, potem co 10:00; 3 schematy z różnych rodzin, tylko kupowalne; wybrany pomija cel; **tier II z oferty darmowy, tier III płatny** – D4; dolny pasek jak Drobny Druk). Perki Kreślarza (Torn Corner, Remembered Drawing, Cheaper Ink) działają; węzeł I Kreślarza (d. Kept Sketch) wolny – D17. Legendarne poza MVP – w drzewku jako zamknięte węzły „???” na szczycie każdej gałęzi (**ROBOCZE**: widoczne, nieaktywne; grafik może je pominąć do decyzji).

## 2. Zakres

**Wchodzi:**
- 9 nowych `MachineDef` (`data/machines/`): iron_maiden, acid_vat, great_wheel (Wyrok); needle_chair, cage_of_shame, breath_chamber (Pokuta); clock_collar, blood_jar, coil_of_fate (Próba) – id wg `SLOWNIK` §2.1 (D90); `art_id` taśm: `machine_rack` (great_wheel), `machine_gibbet` (cage_of_shame), `machine_tesla_coil` (coil_of_fate). Nazwy taśm z systemu designu (`Animations/machines_hd_b/`).
- `MachineSystem`: Seria – Maszyna przyjmuje do `series_size` ofiar, startuje cykl gdy komplet **albo** po `series_wait_s` (ROBOCZE 8 s) od pierwszej ofiary z niepełną grupą (żeby nie blokować); czas pracy dla całej grupy = `work_time × max(mult ofiar)`; Gniazda 2/4 → `FloorSystem.find_place`; slot kryształu tier II+ (wyłączenie `debug_crystal_tier1`); `special_rule` dispatch w `ResolveSystem`.
- Tag Grzech: `def.sin` + `tags.has(&"sin")` → `SIN MATCH` w UI i rozstrzyganiu (kod z M2 zaczyna działać).
- Koszty budowy tier II/III z `MachineDef.cost` (waluta rodziny, druga 20%, Złom 3/6/10 – jedyna część D14/D14c, liczby ROBOCZE) – `can_build` sprawdza wszystko; Próba po połowie. Tier I: tylko piasek (D14). Każda sztuka, także pierwsza po zakupie schematu, płatna (D15).
- `SchematicDef` ×12 (+3 legendarne zaślepki) i `SchematicSystem`: stan węzła (`locked_goal`, `goal_met`, `bought`, `known_silhouette`), cele tier II: `30 ofiar w rodzinie`, tier III: `60 ofiar w rodzinie + 1 Trofeum/Ocalony z tej rodziny` (D5b – Analityk weryfikuje w balansie), liczniki celów w życiu, koszt odblokowania (Schematy §4: tier I 15 waluty + 0:30 (bez Złomu – D14, D14c); tier II 50–60 + 20% + 1:00–1:30 + 3 Złom + kryształ tylko z Serią; tier III 150 + 20% + 3:00 + 4 Złom + 2 kryształy – **uwaga sprzeczność z M13 kanonu: kanon S4 mówi „tier II z Serią i tier III także kryształ” – przyjmujemy 1 kryształ tier II Seria, 2 kryształy tier III**), `Cheaper Ink` −15% waluty, oferta demona.
- **Maszyna startowa jest kupiona w drzewku od startu** (Skrzynia Kluczy); zbudowanie drugiej Skrzyni nie wymaga nic poza kosztem Maszyny.
- Ekran **Stół kreślarski** (`ScreenSchematics.html`) HD: pergamin z 3 gałęziami + sylwetki, tooltipy, `BUY`, cele z postępem, pauza.
- Ekran **oferty demona** (1 z 3 kart schematów) + przycisk na dolnym pasku (`DemonSystem.offer`), czas oferty 0:20 (**ROBOCZE** – jak Drobny Druk; po jej minięciu przepada do następnej); `reroll` za 3 lata (M9 – disabled).
- Ekran Budowy: lista tylko kupionych schematów (`BUILT n`); podgląd Gniazd (`2 SLOTS`), koszt pełny (piasek, waluty, Złom), `MISSING 3 SCRAP`.
- 12 Maszyn na posadzce z animacjami `work` (seria B taśmy), 3 rozmiary bryły (1 Gniazdo 96×96; 2 Gniazda – dwie płyty obok, sprite 96×96 wyśrodkowany na 2 komórkach **ROBOCZE** (grafik może dorobić szersze bryły później); 4 Gniazda – 2×2).
- `Meta.machines_known` → sylwetki; `Meta.totals.by_family`.
- Perki Kreślarza ✓ (3 – węzeł I wolny po D17; zamiennik wpisuje do danych projektant perków w M3 – D17b; jeśli już jest, działa tu). Demon's Wager – poza MVP (D2), nic do zawężania.
- Akcje: `buy_schematic`, `open_drafting`, `pick_offer {schematic}`, `decline_offer`, `reroll_offer` (M9).

**NIE wchodzi:** Legendarne (zaślepki węzłów), Kuźnia/Kostnica, trzy kroki (odkrycie), strzępy, „czas leci przy Stole” (Krąg III – M9 flaga), reroll za lata (M9), Trofea/Ocaleni jako obiekty (M6/M7 – cel tier III liczy zdarzenia `trophy_dropped`/`survivor_appeared`, które już są), pomocnicy (±10 pkt dalej 0 – D16).

## 3. Zależności

M4 (kryształy, Złom, Warsztat). Grafika: 12 taśm seria B z systemu designu, makieta `ScreenSchematics.html` (koncept, ikony 20×20 szkice).

## 4. Mechaniki

- `../DECYZJE.md`: M2, M4, M9–M14, S1–S7, D4 (oferta: tier II darmowy, tier III płatny), D5/D5b (cele 30/60), D14, D14c, D15, D17, D17b, C2.
- `../mechaniki/09_schematy.md` – istnieje, mechanik uzupełnia (ze `Schematy.md` §2–6, §8, §11 + kanon S6/S7 zamiast gałęzi Warsztatu); `../mechaniki/03_maszyny.md` rozszerzony o katalog 12 i reguły specjalne.

## 5. Pliki do utworzenia / zmiany

| Ścieżka | Zawartość |
| --- | --- |
| `data/machines/iron_maiden.tres` … (9) | §6 |
| `scripts/resources/schematic_def.gd` | `class_name SchematicDef`: `id` (= machine id), `machine: MachineDef`, `requires: Array[StringName]` (poprzednik: tier II ← tier I rodziny; tier III ← dowolny tier II rodziny → `requires_any: 1`), `goal: Dictionary` (`{kind: "family_victims", family, count: 6}` / `{kind: "family_victims_plus_loot", count: 15, loot: 1}`), `unlock_cost: Dictionary {blood, souls, sand_s, scrap, crystal_any}`, `offerable: bool`, `legendary: bool`, `pos: Vector2` (pergamin), `silhouette: Texture2D` |
| `data/schematics/*.tres` (12 + 3 legendarne `legendary_verdict/penance/trial` z `legendary: true`, `offerable: false`, `goal: {kind:"not_in_mvp"}`) | §6 |
| `scripts/systems/schematic_system.gd` | `class_name SchematicSystem`; `bought: Array[StringName]`, `goal_progress: Dictionary[StringName,int]` (per rodzina: `victims`, `loot`), `offer: {schematics: [], until_tick, index}`, `offer_count`, `next_offer_tick`; `start_life()`: `bought = [character.start_machine]` + Remembered Drawing (cel tier II wybranej rodziny = met) + Torn Corner (+10 do celu rodziny z `Meta.last_life_top_family` – cel 30, D5b; ROBOCZE); `state(id) -> StringName` (`bought` / `available` (tier I albo cel spełniony i poprzednik kupiony) / `goal` (poprzednik kupiony, cel niespełniony) / `locked` (brak poprzednika) / `legendary_locked`); `known(id)` = `Meta.machines_known.has(id)`; `goal_met(id)`; `price(id)` (× `schematic_cost_mult` na waluty); `can_buy(id) -> {ok, why}` (`locked`, `goal`, `no_blood/souls/sand/scrap/crystal`); `buy(id, crystal_choice?)` → pobiera (kryształ: gracz wybiera który – `params.crystals: Array[StringName]`; `machines_only` kryształy niedozwolone), `bought.append`, emit `schematic_bought`; liczniki: na `victim_died/spared` → `goal_progress[family].victims += 1`; na `trophy_dropped/survivor_appeared` z Maszyny rodziny → `.loot += 1`; `tick()`: `next_offer_tick` (5:00, potem +10:00, liczone od startu życia jak Drobny Druk – D8g) → `make_offer()`: kandydaci = schematy w stanie `goal` lub `available` (poprzednik kupiony), `not bought`, `offerable`, max tier III; wybór 3 z różnych rodzin (`Rng.stream(&"offers")`), jeśli mniej – tyle, ile jest; `DemonSystem.offer(&"schematic", until 20 s)`; `pick_offer(id)` → `goal_met_override[id] = true` (pomija cel; tier II darmowy, tier III płatny – D4), zamyka ofertę; `decline_offer()`; po ttl – przepada; emit `schematic_offer_shown {ids}`, `schematic_offer_picked {id}`, `schematic_offer_expired` |
| `scripts/systems/machine_system.gd` (zmiana) | Seria: `place_victim` → `OCCUPIED` gdy `victims.size() < series_size`; `series_wait_left` od pierwszej; start cyklu gdy pełna albo wait=0; `work_ticks = work_time × max(v.work_time_mult) × crystal × boosts × stat(machine_speed_mult) × family_speed_mult`; `can_build`: schemat `SchematicSystem.bought.has(def_id)`, koszty walutowe (`blood ≥ cost_blood × cost_mult_family`, `souls`…), `scrap ≥ cost_scrap`; `slot_size` 2/4 → `find_place`; wyłączyć `debug_crystal_tier1` w release (ustawienie zostaje w debug); `special_rule` hooki: `blood_jar` (odbicie), `rack_streak`, `gibbet_slow`, `breath_survivor`, `tesla_fixed` |
| `scripts/systems/resolve_system.gd` (zmiana) | Seria: `resolve(inst)` iteruje ofiary; Cewka Losu: `tesla_fixed` → ofiara[0] ginie, [1] przeżywa, [2] losowo (gdy 2 ofiary: pierwsza ginie, druga losowo – ROBOCZE); Słój Krwi: 3 wyniki: przeżycie `p`, śmierć `q`, odbicie `r = 15%` (ROBOCZE; `balance.resolve.blood_jar_backfire_pct`) → `Hourglass.remove_sand(15 s, &"backfire")`, ofiara **przeżywa bez łupu**?? **ROBOCZE: odbicie = ofiara ginie, Krew normalna, gracz traci 15 s** – zgłosić; Wielki Kołowrót: w Serii każde kolejne zabójstwo w tej samej grupie +20% Krwi (`rack_streak`); Klatka Wstydu: po cyklu `Hourglass.push_rate_mult(&"gibbet", 0.8)` na 10 s (timed, odświeża); Komora Oddechu: `survivor_chance = 10` per ocalony (zamiast def 10% dla tier III Pokuty – tu równe); Żelazna Panna `loot_mult 1.6`, Kwasowa Kadź `loot_mult 2.0` (Krew ×2), Krzesło Igieł `loot_mult 1.6`; `sin_match` działa (M2 kod) |
| `scripts/autoload/game_api.gd` (zmiana) | akcje `buy_schematic {schematic, crystals?}`, `open_drafting`, `pick_offer {schematic}`, `decline_offer`, `reroll_offer` (disabled do M9); `available_actions` dodaje `buy_schematic` per węzeł ze stanem, `pick_offer` per karta gdy oferta aktywna |
| `scripts/autoload/meta.gd` (zmiana) | `machines_known` (już), `last_life_top_family: StringName` (dla Torn Corner), `totals.by_family` |
| `scripts/systems/life_system.gd` (zmiana) | `settle`: `Meta.last_life_top_family = argmax(goal_progress.victims)`, `machines_known ∪ bought` |
| `scenes/screens/schematics/schematics_screen.tscn` + `.gd` | pauza `&"drafting"` (Krąg III: nie – flaga `DB.balance.circles[circle].drafting_no_pause` M9); pergamin ×3 (tło `bone-shade`/`bone`, tusz `void`), 3 kolumny gałęzi (Wyrok `blood`, Próba `flesh`, Pokuta `bone-shade`), węzły `schematic_node.tscn`: tier I u dołu, 2× tier II, tier III, legendarny `???` na szczycie; stany: `bought` (rysunek pełny + pieczęć), `available` (rysunek + `BUY · 50 BLOOD · 1:00 · 3 SCRAP`), `goal` (zakryty: `???` albo sylwetka jeśli `known`, pod spodem cel `VERDICT VICTIMS 4/6` z paskiem), `locked` (kreskowany, bez ceny), `legendary_locked` (zamek + `NOT IN THIS LIFE` – ROBOCZE tekst); bez legendy (dec. 17), tooltip: nazwa, rodzina/tier/Gniazda, opis (sylwetka: opis widoczny), cykl, specjalna zasada, cel, koszt z rozbiciem (kryształ: wybór z zapasu w oknie), `BUY`; górny pasek: `DRAFTING TABLE · TIME PAUSED`, waluty skrót; `BACK`; zakup: rozlewający się tusz 6 kl., pieczęć |
| `scenes/ui/components/schematic_node.tscn` | węzeł pergaminu 200×240: ramka rodziny, ilustracja Maszyny (idle 48×48 ×3) / sylwetka / `???`, nazwa, plakietka tier/Gniazda, pasek celu, pigułka ceny |
| `scenes/screens/offer/schematic_offer_screen.tscn` + `.gd` | pauza `&"offer"`; 3 karty schematów (jak karty Losu 240×344 z rysunkiem i ceną), `PICK` pod każdą, `REFUSE`, `REROLL · 3 YEARS` (disabled), demon z kwestią `OFFER_SAY_n`; po `PICK` → tier II: węzeł od razu `bought` (darmowy – D4); tier III: węzeł `available` (cel pominięty, płatny) |
| `scenes/ui/hud/demon_speech.tscn` (zmiana) | przycisk oferty `SCHEMATIC OFFER` z paskiem 0:20 (ten sam komponent co Drobny Druk M8) |
| `scenes/screens/build/build_screen.tscn` (zmiana) | lista = `SchematicSystem.bought`; koszt pełny; `2 SLOTS`/`4 SLOTS`; podgląd zajęcia siatki; `MISSING 3 SCRAP`; przycisk `DRAFTING TABLE ▸` otwiera Stół |
| `scenes/ui/hud/tabs/machines_tab.tscn` (zmiana) | sekcje: `OWNED SCHEMATICS` (BUILD) i `DRAFTING TABLE ▸` z liczbą dostępnych (`2 READY · 1 GOAL MET!`) |
| `scripts/ui/machine_view.gd` (zmiana) | bryły 2/4 Gniazda: pozycja = środek zajętych komórek; Seria: liczba ofiar w środku (`2/3`) i pasek `WAITING 0:05`; sin tag ikona na płycie; reguły specjalne – efekty wizualne (Słój Krwi odbicie: błysk `alarm` + `−0:15` nad Maszyną; Klatka Wstydu: chip `SLOW SAND 0:10`) |
| `assets/anim/machines/*.tres` (9 nowych: taśmy seria B z systemu, `work` fps wg długości cyklu – animacja ma trwać ≈ cykl: 7–13 klatek przy 1–2 fps? **Nie** – pętla `work` 8 fps zapętlona przez cały cykl, `hit_frame` na pętli ostatniej – animator ustala; `work_reduced` dla Żelaznej Panny, Kwasowej Kadzi, Kołowrotu, Słoja Krwi) | animator |
| `assets/sprites/schematics/parchment_tile.png`, `ink_blot_6.png`, `seal.png`, `silhouette_<id>.png` ×12 (czarne sylwetki 48×48), `node_frames.png`, ikony Maszyn 20×20 ×12 (z makiety → poprawić) | grafik |
| `data/balance.json` (zmiana) | `machines.series_wait_s: 8`, `floor.debug_crystal_tier1: false`; `resolve: {blood_jar_backfire_pct: 15, blood_jar_backfire_s: 15, rack_series_step: 0.2, gibbet_slow_mult: 0.8, gibbet_slow_s: 10, breath_survivor_pts: 10, tesla_rule: "first_dies_second_lives_third_rolls"}`; `schematics: {offer_first_s: 300, offer_every_s: 600, offer_count: 3, offer_ttl_s: 20, offer_from_life_start: true, goal_tier2_victims: 15, goal_tier3_victims: 30, goal_tier3_loot: 1, offer_tier2_free: true, reroll_years: 3, reroll_growth: 1, cost: {tier1: {currency: 15, sand_s: 30, scrap: 0}, tier2: {currency: 55, other_pct: 0.2, sand_s: 75, scrap: 3, crystal_series: 1}, tier3: {currency: 150, other_pct: 0.2, sand_s: 180, scrap: 4, crystal: 2}}}` |
| `data/stats.json` (zmiana) | `schematic_cost_mult` (1.0), `trial_extra_loot_pts`, `build_cost_mult_verdict/penance/trial` (postacie M11), `verdict_speed_mult`, `penance_speed_mult`, `trial_speed_mult` |
| `data/effects_catalog.json` (zmiana) | ✓: `schematic_tier1_prebought`, `schematic_goal_progress`, `schematic_goal_met`, `special_rule:*` (5) |
| `data/tutorial.json` (zmiana) | `FIRST_DRAFTING`, `FIRST_GOAL_MET`, `FIRST_SCHEMATIC_BOUGHT`, `FIRST_OFFER`, `FIRST_SERIES` (pierwsza Maszyna z Serią zbudowana: „Three at once. Don't keep them waiting too long.”), `FIRST_SIN_MATCH`, `FIRST_TIER3`, `FIRST_BACKFIRE` |
| `locale/strings.csv` (zmiana) | `MACHINE_<id>_NAME/DESC/RULE` ×12 (projektant), `SCHEM_GOAL_FAMILY_FMT,{family} VICTIMS {n}/{max}`, `SCHEM_GOAL_LOOT_FMT`, `UI_DRAFTING_TABLE`, `UI_PICK`, `UI_REFUSE`, `UI_REROLL_FMT`, `UI_NOT_IN_THIS_LIFE`, `UI_GOAL_MET`, `OFFER_SAY_1..3`, `TUT_*` |
| `tests/unit/test_schematic_system.gd`, `test_series.gd`, `test_special_rules.gd`, `test_build_costs_tier2.gd`; `tests/stats/test_blood_jar.gd`, `test_tesla_coil.gd` | §12 |
| `docs/mechaniki/09_schematy.md`, `maszyny.md` (zmiana), `API.md` | spec |

## 6. Dane

**12 Maszyn** (ROBOCZE; Maszyny v3 §7, Krew i Dusze 4.1; koszt budowy ≠ koszt schematu):

| id | rodzina | tier | Gn. | cykl s | koszt budowy (piasek / waluta rodz. / druga / Złom – liczby Złomu ROBOCZE) | slot | tagi | reguła |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| sand_cage | verdict | I | 1 | 6 | 15 / – / – / 0 | 0 | – | – |
| iron_maiden | verdict | II | 1 | 10 | 30 / 75 Krwi / 15 Dusz / 3 | 1 | sin: pride | loot ×1.6 |
| acid_vat | verdict | II | 2 | 12 | 40 / 125 / 25 / 6 | 1 | series 2 | loot ×2 |
| great_wheel (art `rack`) | verdict | III | 4 | 15 | 60 / 250 / 50 / 10 | 1 | series 3 | passa serii +20% |
| glass_path | penance | I | 1 | 7 | 20 / – / – / 0 | 0 | – | – |
| needle_chair | penance | II | 1 | 9 | 30 / 75 Dusz / 15 Krwi / 3 | 1 | sin: lust | loot ×1.6 |
| cage_of_shame (art `gibbet`) | penance | II | 2 | 12 | 40 / 125 / 25 / 6 | 1 | series 2 | piasek −20% 10 s |
| breath_chamber | penance | III | 4 | 16 | 60 / 250 / 50 / 10 | 1 | series 3 | ocalony 10% Ocalony |
| key_box | trial | I | 1 | 5 | 20 / – / – / 0 | 0 | – | 50% |
| clock_collar | trial | II | 1 | 8 | 30 / 60 Krwi + 60 Dusz / 3 | 1 | sin: sloth | 40% |
| blood_jar | trial | II | 2 | 11 | 40 / 90 + 90 / 6 | 1 | series 2 | 3 wyniki, odbicie −15 s |
| coil_of_fate (art `tesla_coil`) | trial | III | 4 | 14 | 60 / 175 + 175 / 10 | 1 | series 3 | 1 ginie, 1 żyje, 1 los |

Trofeum/Ocalony: Wyrok II 5%, III 10%; Pokuta II 5%, III 10%; Próba I/II/III 30/40/60%. `trial_base_survive`: key_box 50, clock_collar 40, blood_jar 40 (+15 odbicie z puli śmierci? – ROBOCZE: p_survive 40, backfire 15, death 45), tesla_coil – reguła.

**Schematy** (`data/schematics/`): koszt odblokowania wg `balance.schematics.cost` (tier I: 15 waluty rodziny + 0:30, bez Złomu – D14, D14c; tier II: 55 + 11 drugiej + 1:15 + 3 Złom (+1 kryształ gdy Seria); tier III: 150 + 30 + 3:00 + 4 Złom + 2 kryształy; Próba po połowie; liczby Złomu ROBOCZE), cele: tier II `family_victims 30`, tier III `family_victims 60 + loot 1` (D5b). `requires`: tier II ← tier I; tier III ← `requires_any` z dwóch tier II.

## 7. Logika krok po kroku

1. **Start życia:** `SchematicSystem.start_life()` – `bought = [start_machine]`; Remembered Drawing → `goal_met_override[tier2 wybranej rodziny (pierwszy)] = true` (wybór rodziny: `Meta.perk_choices.remembered_drawing` – UI wyboru w tooltipie perka M3 → **dopisać w M5 do ScarTree tooltipa mały wybór rodziny**; ROBOCZE domyślnie rodzina Maszyny startowej); Torn Corner → `goal_progress[last_top].victims += 10` (D5b, ROBOCZE); `next_offer_tick = 5:00`. Kept Sketch – usunięty (D17).
2. **Liczniki celów:** hooki `victim_died/spared {machine}` → rodzina Maszyny → `victims += 1` (Seria: każda ofiara osobno); `trophy_dropped/survivor_appeared` → `loot += 1`. Gdy cel spełniony po raz pierwszy → emit `schematic_goal_met {id}` → dymek samouczka + plakietka w zakładce.
3. **Stan węzła:** `legendary` → `legendary_locked`; `bought`; brak poprzednika → `locked`; poprzednik jest, tier I → `available`; cel spełniony lub override → `available`; inaczej `goal`.
4. **Zakup:** `buy(id, crystals)` → `price` (× Cheaper Ink na walutach), pobiera piasek (`remove_sand(&"schematic")`), waluty, Złom, kryształy z zapasu (nie `machines_only`); `bought.append` – **Maszyna nie pojawia się na posadzce**, tylko w zakładce `MACHINES` jako `BUILT 0` (D15: każda sztuka płatna kosztem budowy); `Meta.machines_known` dopiero przy `settle` (albo od razu – ROBOCZE od razu, żeby sylwetka była po śmierci nawet w tym samym życiu bez znaczenia).
5. **Oferta:** `tick` → gdy `tick == next_offer_tick` i brak aktywnej oferty (oferta ma pierwszeństwo nad dialogiem; Drobny Druk M8 – jeśli dwie oferty przypadną na tę samą sekundę, schemat czeka do zamknięcia Drobnego Druku – kolejka w `DemonSystem`): `make_offer()`; `next_offer_tick += 10:00`. `pick_offer(id)` → tier II: `bought.append(id)` za darmo (D4, `offer_tier2_free`); tier III: `goal_met_override[id] = true` (płatny ze Stołu); `offer = null`, otwiera Stół na tym węźle (UI). `decline`/ttl → `offer = null`.
6. **Seria:** `place_victim` do Maszyny `OCCUPIED` z `victims.size() < series_size` jest legalne (w `available_actions`); pierwsza ofiara startuje `series_wait`; komplet lub koniec oczekiwania → `ACTIVE`. Rozstrzyganie per ofiara w kolejności wejścia; Passa `on_kill` per zabójstwo (3 naraz → +3 stopnie; ROBOCZE z M2); Kołowrót: 2. zabójstwo w grupie ×1.2, 3. ×1.4.
7. **Słój Krwi:** `r = Rng.randf(&"trials")`; `< p_survive/100` → przeżycie; `< (p_survive + backfire)/100` → odbicie (śmierć + `−15 s`, emit `backfire`); inaczej śmierć. `trial_resolved` payload ma `outcome: survive/die/backfire` i p każdego – UI popup pokazuje `40 / 45 / 15`.
8. **Cewka Losu:** przy 3 ofiarach: [0] die, [1] survive, [2] `roll(p=50 + mods)`; przy 2: [0] die, [1] roll; przy 1: roll. Kolejność wejścia = kolejność ról (**gracz może to wykorzystać** – to zamierzone: „jedna zawsze ginie” – Zatwardziałego pierwszego).
9. **Klatka Wstydu:** po cyklu `Hourglass.push_rate_mult(&"gibbet", 0.8)` + timed chip 10 s (odświeżany). **Komora Oddechu:** `survivor_chance` per ocalony 10 (tier III Pokuty i tak 10% – reguła jest opisowa; ROBOCZE: dodatkowo gaz = wszystkie 3 przeżywają zawsze).
10. **Koszty w `can_build`:** tier I tylko `sand`; tier II/III `blood ≥ cost_blood × stat(build_cost_mult_<family>)`, `souls`, `scrap` (3/6/10 – liczby ROBOCZE; jedyna część D14c); Próba `cost_blood = cost_souls`.
11. **available_actions:** `buy_schematic` per węzeł (`enabled`, `why`: `locked/goal/no_*/legendary`), `pick_offer` ×3 gdy oferta, `decline_offer`, `open_drafting`. Bot: `krwawy` kupuje schematy Wyroku w kolejności tier (gdy cel spełniony i stać), bierze z oferty Wyrok > Próba > Pokuta; `duszny` odwrotnie; kryształy: bot ma parametr `crystal_to_schematic_pref` (0–1) – **to jest wybór mierzony przez Analityka** (M7 kanon: „kryształ na schemat albo do Maszyny”).

## 8. UI / ekrany

- Makiety: `ScreenSchematics.html` (HD koncept – ikony szkice; bez legendy dec. 17), Piwnica v4 (oferta na dolnym pasku §5), `ScreenBuildTrap.html`.
- Komponenty: `SchematicNode` (nowy), `SchematicRow` (lista w Budowie), karty oferty (wariant `FateCard` z rysunkiem Maszyny – ten sam kształt 240×344).
- Pokazać: pergamin z 3 gałęziami, stany węzłów, cele z postępem, sylwetki znanych, zakup z tuszem i pieczęcią, oferta na dolnym pasku z paskiem czasu → ekran 1 z 3, Budowa z kosztami tier II/III, Maszyny 2/4 Gniazda na posadzce, Seria `2/3 · WAITING 0:05`, Słój Krwi 3 wyniki w popupie, odbicie `−0:15`.
- Zaślepki: legendarne węzły `???` z zamkiem, `REROLL · 3 YEARS` disabled, panel Wnętrze działa naprawdę (tier II+).

## 9. Grafika i animacje

- **W systemie designu:** 12 Maszyn seria B (`machines_hd_b/*_idle.png`, `*_strip.png`, GIF), makieta Stołu, karty HD.
- **Grafik dorabia:** pergamin HD (kafel + brzegi), ramki węzłów × stany, 12 sylwetek, 12 ikon 20×20 porządnych (zamiast szkiców), pieczęć, kleks tuszu, karty oferty (ramka `flesh`, rysunek Maszyny ×3), plakietki Serii/Grzechu na płycie (ikona grzechu 16 px już jest), bryła 2 i 4 Gniazda (opcjonalnie: podest pod Maszyną w rozmiarze 2/4 komórek – `plinth_2.png`, `plinth_4.png`, żeby zajęte miejsce było czytelne), ekran oferty. System designu: Pułapki → „Maszyny: 12 w grze”, Ekrany: Schematy „w grze M5”, nowy ekran „Oferta schematu”.
- **Animator:** 9 `SpriteFrames` (`idle`, `work` pętla 8 fps, `work_reduced` ×4 krwawych, `hit`), `ink_blot` 6 kl. 12 fps, `seal_stamp` 3 kl., `parchment_burn` 8 kl. (koniec życia – ROBOCZE: pokazywany 1 s na ekranie podsumowania? – później), odbicie Słoja `flash` 3 kl.; `reduce_motion`: statyczne.

## 10. Samouczek

`FIRST_DRAFTING` („Plans. You'll draw what you've earned the right to draw.”), `FIRST_GOAL_MET` („Enough practice. Go and buy it.”), `FIRST_SCHEMATIC_BOUGHT`, `FIRST_OFFER` („I'll save you the trouble. One of three. Twenty seconds.”), `FIRST_SERIES`, `FIRST_SIN_MATCH` („That one fits. See the red? That's extra.”), `FIRST_TIER3`, `FIRST_BACKFIRE` („The jar bites back sometimes. I did say.”).

## 11. Zadania per agent

1. **Mechanik:** 9 `MachineDef`, `SchematicDef` ×15, `SchematicSystem`, Seria i reguły specjalne w `MachineSystem`/`ResolveSystem`, koszty tier II/III, perki Kreślarza ✓, akcje/zdarzenia, dane balansu, testy (w tym statystyczne Słoja i Cewki), `schematy.md`, `maszyny.md` katalog, `API.md`. Kolejka: ROBOCZE (odbicie = śmierć + −15 s?, Cewka przy 2 ofiarach, series_wait 8 s, oferta od startu życia, Komora gaz, ttl 20 s, kryształy 1/2 na schemat).
2. **Projektant perków:** **treść 12 schematów** – teksty `MACHINE_*_NAME/DESC/RULE` EN/PL, treść celów (D5b: tier II 30 ofiar, tier III 60 + 1 Trofeum/Ocalony; propozycja: cele tier III tematyczne per rodzina, np. Wyrok „60 zabójstw + 1 Trofeum”, Pokuta „60 ocalonych + 1 Ocalony”, Próba „60 Prób + 1 Trofeum lub Ocalony”) → `DECYZJE.md` Propozycje; zamiennik za Kept Sketch – już w danych z M3 (D17b), tu tylko sprawdzenie, że działa ze Stołem; ceny schematów w `data/schematics/*.tres` (wg `balance.schematics.cost`, ale projektant może różnicować per Maszyna); kwestie oferty `OFFER_SAY_*`; `docs/perki/schematy.md`; przegląd: czy każdy tier II jest atrakcyjny (różnica między Żelazną Panną a Kwasową Kadzią to nie tylko liczby – Seria wymaga więcej Złomu i 2 Gniazd).
3. **Grafik:** Stół kreślarski HD, `SchematicNode`, ekran oferty, przycisk oferty na pasku, Budowa z kosztami, sylwetki, ikony, podesty, 12 Maszyn na posadzce (import taśm), `docs/grafika/ekrany/schematics.md`, `offer.md`, `assets.json`, system designu.
4. **Animator:** 9 `.tres` + warianty `_reduced`, tusz, pieczęć, błysk odbicia, pergamin płonie; Animacje w systemie.
5. **Recenzent:** reguły specjalne tylko przez `Rng.stream(&"trials")`; `SchematicSystem` bez UI; stan węzła wyliczany w systemie, nie w UI; tier I bez slotu w release (test); `why_disabled` i oferta deterministyczna; `docs/recenzje/M5.md`.
6. **Kustosz:** `STAN.md`, słownik (12 ids EN/PL, schematic states, offer, series, backfire), `KOLEJKA.md`, `DECYZJE.md` Propozycje (cele tier III, odbicie), **mini-test z autorem** (15 min: czy drzewko jest czytelne bez legendy, czy oferta kusi, czy tier II jest osiągalny w życiu ~6 min) – notatka.
7. **Analityk:** metryki `machine_share_by_id` (udział w zbudowanych), `machine_income_per_slot_min`, `payback_s` (koszt / dochód na min), `schematics_bought_per_life`, `tier2_first_at_s`, `tier3_first_at_s`, `offer_pick_rate`, `offer_family_bias`, `crystal_to_schematic_ratio`, `series_fill_rate` (ile Serii ruszyło pełnych), `series_wait_avg_s`, `backfire_rate`, `sin_match_rate`; boty: dodać parametry `family_pref`, `crystal_to_schematic_pref`, `take_offer_if`; scenariusze: macierz 3 boty × 3 seedy × konto nowe/średnie, sweep `schematics.goal_tier2_victims ∈ {20,30,40}` i `goal_tier3_victims ∈ {45,60,75}` (D5b – weryfikacja celów; alarm: tier II po 12:00 albo w < 30% żyć bez oferty), sweep `machines.series_wait_s ∈ {5,8,12}`, A/B `iron_maiden vs acid_vat` (który tier II Wyroku wybiera bot), A/B `blood_jar_backfire_pct 10 vs 15 vs 20`; regresja `m5_schematy.yaml`. Katalog: „Każda Maszyna” aktywny dla 12 (alarm: udział < 5% u każdego bota albo zawsze pierwszy zakup), „Rodziny” (> 60% łupu u bota `pół na pół` – dodać bota `pol_na_pol` w M5), „Drzewo Schematów” (tier II nieosiągalny w 80% żyć na koncie średnim = alarm; zawsze ta sama gałąź z oferty = alarm), „Kryształy” (`crystal_to_schematic_ratio` > 0.8 lub < 0.2 u zestrojonego – strojenie M13; teraz log), „Próba” (Słój: suma p = 100; szanse UI vs kod 10 000). **Progi:** `series_fill_rate < 50%` (Seria za wolna), `tier3_first_at_s` nigdy na koncie średnim, `backfire_rate` − 15% > 1 pp.

## 12. Testy

- `test_schematic_system.gd`: `test_start_life_only_start_machine`, `test_tier1_available_immediately`, `test_tier2_goal_counts_family_victims`, `test_tier3_requires_any_tier2_and_loot`, `test_buy_costs_all_resources`, `test_buy_consumes_chosen_crystals_not_machines_only`, `test_cheaper_ink`, `test_kept_sketch`, `test_remembered_drawing`, `test_torn_corner_progress`, `test_offer_at_5min_then_every_10`, `test_offer_three_different_families_only_buyable`, `test_pick_tier2_free_tier3_pays` (D4), `test_offer_expires`, `test_known_silhouette_persists_meta`, `test_legendary_locked`.
- `test_series.gd`: `test_series_waits_for_full_group`, `test_series_starts_after_wait`, `test_series_work_time_max_mult`, `test_series_slots_2_adjacent`, `test_series_4_square`, `test_series_resolve_each_victim`, `test_rack_series_step`.
- `test_special_rules.gd`: `test_blood_jar_three_outcomes_sum_100`, `test_blood_jar_backfire_removes_15s`, `test_tesla_first_dies_second_lives`, `test_tesla_two_victims`, `test_gibbet_slow_10s_refresh`, `test_breath_chamber_survivor_pts`, `test_sin_match_iron_maiden_pride`.
- `test_build_costs_tier2.gd`: `test_tier2_needs_family_currency_and_20pct`, `test_trial_half_half`, `test_series_needs_more_scrap`, `test_tier1_costs_only_sand`, `test_schematic_unlocks_only_no_free_unit`, `test_offer_tier2_free_tier3_paid`, `test_tier1_no_crystal_slot_release`.
- **Statystyczne:** `test_blood_jar.gd` (10 000: 40/45/15 ± 1 pp), `test_tesla_coil.gd` (10 000 grup po 3: ofiara 1 ginie 100%, 2 przeżywa 100%, 3 ≈ 50 ± 1).
- `tests/sim/`: `test_bloody_bot_reaches_tier2` (konto średnie, seed 5, w ≤ 10 min), `test_offer_deterministic`.

## 13. Kryteria akceptacji

- [ ] Stół: 3 gałęzie, tier I do kupienia, tier II z celem `VERDICT VICTIMS 0/30`, po 30 ofiarach węzeł się odsłania i `BUY` działa (pobiera walutę, piasek, Złom; Seria – kryształ do wyboru) – Maszyna trafia do `MACHINES` jako `BUILT 0`, nie na posadzkę (D15); tier III po tier II i 60 ofiar + 1 łup (D5b); legendarne `???` zamknięte.
- [ ] Po śmierci drzewko puste poza startową; znane Maszyny jako sylwetki z opisem.
- [ ] 5:00 → demon na dolnym pasku z `SCHEMATIC OFFER 0:20`; klik → 3 karty z różnych rodzin; `PICK` → tier II od razu kupiony (darmowy), tier III do kupienia bez celu (płatny) – D4; `REFUSE`/czas → znika; 15:00 następna.
- [ ] Budowa: 12 Maszyn (gdy kupione), koszty pełne (tier I tylko piasek), `MISSING 3 SCRAP`, Gniazda 2/4 zajmują siatkę; na posadzce bryły poprawnie rozstawione (15 miejsc max).
- [ ] Seria: Kwasowa Kadź przyjmuje 2 ofiary, czeka max 8 s, zabija obie, Krew ×2 każda; Kołowrót 3 → +20%/+40%; Cewka: 1 ginie, 1 żyje, 1 los; Słój: popup `40 / 45 / 15`, odbicie −0:15 z błyskiem; Klatka Wstydu – chip `SLOW SAND 0:10`.
- [ ] `SIN MATCH` pokazuje się przy Żelaznej Pannie dla Pychy, +50% w łupie; Obroża/Lenistwo +20 pkt w popupie.
- [ ] Slot kryształu tylko tier II+; Kwarc w Żelaznej Pannie: cykl 6 s.
- [ ] Perki Kreślarza działają (Remembered Drawing, Torn Corner, Cheaper Ink); węzeł I Kreślarza = zamiennik z danych projektanta perków (D17, D17b) albo `placeholder`, jeśli jeszcze nie wpisany.
- [ ] 10 000 rzutów Słoja i Cewki w normie; testy, harness, regresja `m5_schematy` zielone; macierz i sweepy zapisane; `STAN.md`, słownik, Propozycje (cele tier III).

## 14. Ryzyka i pułapki

- **Rozmiar `available_actions`** przy 15 Maszynach × 8 ofiar + 15 schematów – nadal OK; nie generować `place_victim` dla ACTIVE/COOLDOWN.
- **Seria blokuje posadzkę** – jedna ofiara w Kadzi czeka 8 s; bot może nie dokładać; metryka `series_fill_rate`.
- **Kryształ na schemat** usuwa go bezpowrotnie – UI musi mieć wyraźne potwierdzenie (okno wyboru kryształu z ostrzeżeniem).
- **Oferta a Drobny Druk (M8)** – kolejka ofert w `DemonSystem` już w M5 obsługuje „jedna naraz”; w M8 dopisać priorytet (ROBOCZE: kto pierwszy).
- **Sylwetki od razu vs po śmierci** – `machines_known` dopisywane przy zakupie; nie ma to skutków w bieżącym życiu.
- **Wybór rodziny dla Remembered Drawing** – wymaga małego UI w tooltipie perka (M3 ekran) – zmiana w `scar_tree` należy do grafika w M5.

## 15. Co zostawiamy na później

Legendarne (poza MVP), trzy kroki, strzępy, Kuźnia/Kostnica, reroll za lata (M9), „czas leci przy Stole” (Krąg III – M9), pomocnicy ±10 pkt (M6), bryły 2/4 Gniazda docelowe (grafik po MVP), płonący pergamin na ekranie śmierci (szlif).
