# M10 – Drzewko Maszyny (ulepszenia na to życie)

**Szacunek:** 2 dni · **Gałąź:** `m10-drzewko-maszyny` · **Zależy od:** M9 (może iść równolegle z M9 po M8 – nie dotyka Lat) · **Test z autorem:** nie

---

## 1. Cel

Osobny ekran `ScreenUpgradeTree` („Maszyna”): ulepszenia **na to życie** kupowane za **piasek**, reset po śmierci (U1). `UpgradeTreeSystem` + `MachineNodeDef` jako dane: makieta **v2 (70 zębatek, 4 gałęzie DRIVE/SPRING/HOOK/FLOOR, 3 tory po statystyce, NOTABLE i KEYSTONE, wartości rosnące z pierścieniem)** jest w systemie designu jako wzorzec wizualny; **treść węzłów zatwierdzona 29.10 (D3), liczby robocze** – wg `perki/02`: `QUEUE`/`QUEUE SPD` → **RINGS / WAVES** (`rings_add`, `wave_interval_mult`), `BLOOD CAP` → **CRYSTAL FIND**, `PICKUP`/`STAINS`/`TO SAND` → **TROPHY % / SURVIVOR % / ALEMBIC TIME**, `COOLDOWN` → **HELPER SPEED**, `STRUGGLE` → **TRIAL TIME**; premie rosną tylko z odległością od napędu; **ceny wykładnicze** `10 × 1,6^k` (10, 15, 25, 40, 65, 105, 170; NOTABLE 120, KEYSTONE 300 – ROBOCZE). W M10 projektant perków wpisuje dane `draft` z `perki/02`, Analityk kalibruje. Ekran HD: napęd-klepsydra w środku, rury z płynącym piaskiem (shader), zębatki-węzły (`installed/available/locked/selected/key`), rangi I–V kolorem płytki, przeciąganie mapy, zoom ×2/×3, CENTER, minimapa, panel boczny z `TOTAL · SPEED +4% → +7%` i sumą 13 premii.

## 2. Zakres

**Wchodzi:**
- `MachineNodeDef` (§5) i `data/upgrade_nodes/*.tres` (70) generowane skryptem `tools/data/gen_upgrade_nodes.py` (narzędzie tworzy Reżyser, Projektant je uruchamia – D39) z tabeli `docs/perki/02_drzewko_maszyny.md` (żeby zmiana tabeli = regeneracja danych; `.tres` są w repo).
- `UpgradeTreeSystem`: `installed: Array[StringName]`, `can_buy(id)` (piasek ≥ koszt; **którykolwiek sąsiad** zainstalowany – v2 §3; hub = zainstalowany; keystone łączy się z 3 torami), `buy(id)` → `Hourglass.remove_sand(cost, &"upgrade")`, `EffectSystem.add_mod(stat, kind, value, source=&"upgrade:"+id)`; `totals() -> Dictionary[stat,float]`; reset na `start_life` (U1); ceny wykładnicze: `round5(10 × 1,6^k)` → 10, 15, 25, 40, 65, 105, 170 s; NOTABLE 120, KEYSTONE 300 (D3, liczby ROBOCZE; `balance.upgrade_tree.cost_base 10`, `cost_growth 1.6`, `cost_round 5`, `notable_cost 120`, `keystone_cost 300`); **nie** drożeją z każdym zakupem; premie rosną **tylko z pierścieniem**, nie z czasem życia (D3).
- Statystyki (13 po zamianie – D3, wartości ROBOCZE; pełna tabela `perki/02` §2.2): `sp SPEED` → `machine_cycle_mult`; `hs HELPER SPEED` (zamiast COOLDOWN) → `helper_speed_mult`; `dc DOUBLE` → `double_cycle_chance_pct` (łup ×2 z szansą, jedna ofiara); `bl BLOOD` → `blood_mult`; `bc BUILD` → `build_cost_sand_add_s` (−s); `tt TRIAL TIME` (zamiast STRUGGLE) → `machine_cycle_mult_trial`; `rg RINGS` (zamiast QUEUE) → `rings_add`; `wv WAVES` (zamiast QUEUE SPD) → `wave_interval_mult`; `so SOULS` → `souls_mult`; FLOOR: `tr TROPHY %` → `trophy_chance_add`, `sv SURVIVOR %` → `survivor_chance_add`, `at ALEMBIC TIME` → `alembic_time_mult`; KEYSTONE FLOOR `CRUCIBLE` → `crystal_find_mult` (zamiast CISTERN / BLOOD CAP); KEYSTONE HOOK `DRAGNET` → `wave_size_every_nth` 5. Usunięte: `pk`, `sl`, `bs`, `cap`, `cd`, `st`, `qz`, `qv`.
- Ekran wg `machine-hd-screen.png` / `machine-hd-tree.png` (2040×1480 ×? – świat 960×700 ×3 = 2880×2100; przeciąganie), rury z piaskiem (`sand_flow.gdshader` – przesuwający się wzór pikseli, kwantyzowany; kierunek od huba BFS), zębatki z `Animations/machine/gear_*` (kręcą się tylko zainstalowane; kierunek naprzemienny), płytki z ikonami 16×16 (z `machine-hd-icons.png`), rangi kolorem (`ash-light/flesh-dark/flesh/blood/alarm`), NOTABLE większy, KEYSTONE podwójna ramka; panel boczny: wybrany węzeł (powiększenie, efekt, `TOTAL · SPEED +4% → +7%`, cena `SAND · PAID AT ONCE`, `INSTALL`), lista sum 11 premii; sterowanie: klik, ← → ↑ ↓ między sąsiadami, Enter instaluje, Esc wraca, `BACK TO THE CELLAR`, przeciąganie, zoom, `C`, minimapa; pauza (`&"upgrade_tree"`).
- Wejście: przycisk w prawym panelu (`THE MACHINE` pod klepsydrą – **ROBOCZE miejsce**; Piwnica v4 nie przewiduje – grafik proponuje) + klawisz `M`.
- Akcje: `open_upgrade_tree`, `buy_upgrade {node}`, `close_screen`; snapshot `upgrades.installed`, `totals`.
- Nowe staty: `double_cycle_chance_pct`, `build_cost_sand_add_s`, `machine_cycle_mult_trial`, `alembic_time_mult`, `crystal_find_mult`, `wave_size_every_nth`; istniejące: `helper_speed_mult` (M6), `rings_add`, `wave_interval_mult`, `trophy_chance_add`, `survivor_chance_add`, `blood_mult`, `souls_mult`, `machine_cycle_mult`.
- Reset po śmierci (test).

**NIE wchodzi:** kalibracja liczb (Analityk po M10/M13 – D3 zatwierdza strukturę, liczby robocze), premie rosnące z czasem (D3: nie), drożenie z każdym zakupem (D3: nie), zapis drzewka między życiami (nie – U1), docelowe ikony (są z makiety), interakcja z Drzewem Blizn (nie ma).

## 3. Zależności

M8 minimum (staty istnieją); M6 dla `helper_speed_mult` i Alembiku. Grafika: `Machine/machine-hd-icons.png` (1600×1320), `machine-hd-screen.png`, `machine-hd-tree.png`, `Animations/machine/*` (zębatki 16/24/32/48, `node_owned/next`, `hub`), `ScreenUpgradeTree.html` (stub) – źródła `machine2.src.html` w `Drzewko_Maszyny_HD.md` §3.

## 4. Mechaniki

- `../DECYZJE.md`: U1, U2, D3 (29.10), K6 (brak klikania Krwi), O2 (Zsyp zamiast kolejki).
- `../perki/02_drzewko_maszyny.md` (brak osobnego pliku w `mechaniki/`) – mechanik (z `Drzewko_Maszyny_HD.md` §3 z przemapowaniem D3; status „zatwierdzone, liczby robocze”).

## 5. Pliki do utworzenia / zmiany

| Ścieżka | Zawartość |
| --- | --- |
| `scripts/resources/machine_node_def.gd` | `class_name MachineNodeDef`: `id` (`r1_0`… wg v2: `<branch><lane>_<k>`, keystone `<branch>_key`), `branch` (drive/spring/hook/floor), `lane` (0–2), `ring` (k), `kind` (normal/notable/keystone/hub), `rank` (1–5), `cost_sand_s: int`, `stat: StringName`, `kind_mod` (mult/add), `value: float`, `neighbors: Array[StringName]` (sąsiedztwo wzdłuż toru + poprzeczne rury co drugi pierścień k=0,2,4,6; keystone ↔ 3 końce torów), `name_key`, `icon: StringName` (klatka atlasu), `pos: Vector2` (px rysunku 960×700; wzór §3.5 Drzewka), `gear_size` (16/24/32/48), `note` |
| `data/upgrade_nodes/*.tres` (70 + `hub`) | generowane; §6 |
| `tools/data/gen_upgrade_nodes.py` (Reżyser tworzy, Projektant uruchamia – D39) | tabela w `docs/perki/02_drzewko_maszyny.md` (markdown) → `.tres`; geometria z §3.5 Drzewka: hub (480,350); poziome `x = hub ± (110 + 48k)`, `y = hub + (lane−1)·56`; pionowe `y = hub ± (90 + 56k)`, `x = hub + (lane−1)·64`; keystone k = len na torze środkowym |
| `scripts/systems/upgrade_tree_system.gd` | `class_name UpgradeTreeSystem`; jak §2; `state(id)` (installed/available/poor/locked); `path_from_hub(id)` (BFS, dla kierunku piasku w rurach – UI); emit `upgrade_installed {id, cost, stat, value, total}`, `upgrade_tree_reset` |
| `scripts/systems/effect_system.gd` (zmiana) | ✓ staty: `double_cycle_chance_pct` (ResolveSystem: `roll(&"loot", pct)` → łup ×2, emit `cycle_doubled`), `build_cost_sand_add_s` (MachineSystem.can_build/build: `max(0, cost − add)`), `machine_cycle_mult_trial` (MachineSystem `effective_work_ticks` tylko `family == trial`), `alembic_time_mult` (BackroomSystem/Alembik), `crystal_find_mult` (tabela Alembiku: 10 pkt z Dusze×3 na Kwarc/Granat – ROBOCZE), `wave_size_every_nth` (ChuteSystem: co n-ta fala ×2), `helper_speed_mult` ✓ (M6) |
| `scripts/autoload/run.gd`, `game_api.gd` (zmiana) | `upgrades`; akcje; `available_actions`: `buy_upgrade` per węzeł `available/poor` (enabled/why `no_sand`/`locked`), `open_upgrade_tree`; **uwaga:** zakup za piasek jest pauzowany (ekran), ale bot kupuje bez ekranu |
| `scenes/screens/upgrade_tree/upgrade_tree.tscn` + `.gd` | pauza; `World` (Control 2880×2100 przesuwany), tło siatki rysunku technicznego (`wall-seam` linie co 16 px ×3), `Pipes` (`_draw` segmenty 12 px z kołnierzami; zainstalowane: shader `sand_flow` w kierunku BFS; dostępne: `ash-light`; zablokowane: `panel` kreskowane), `Nodes` (`gear_node.tscn` ×71), `Hub` (klepsydra + `hub` anim 4 fps), panel boczny 520 px (`NodeCard`: zębatka ×2 powiększenie, nazwa, efekt, `TOTAL · SPEED +4% → +7%`, wymagania (sąsiedzi) z odhaczeniem, `SAND · PAID AT ONCE 25`, `INSTALL`), lista `TOTALS` 11 premii, górny pasek `THE MACHINE · TIME PAUSED · SAND 4:12`, `BACK TO THE CELLAR`, dół: podpowiedzi + minimapa + zoom `×2 / ×3` + `CENTER`; sterowanie klawiaturą (wybór po sąsiadach); instalacja: zębatka zaczyna się kręcić (podmiana na `gear_*` animowany), rura wypełnia się piaskiem od huba (shader `progress` skokowo 5 kroków), błysk płytki 3 kl.; `reduce_motion`: zębatki stoją na 1. klatce, rura od razu pełna |
| `scenes/ui/components/gear_node.tscn` + `.gd` | zębatka (`AnimatedSprite2D` z `assets/anim/machine/machine.tres`: `gear_16_flesh/ash`, `gear_24_ash`, `gear_32_panel`, `gear_48_panel`; kierunek naprzemienny przez `flip_h`? – nie: zębatki kręcą się podmianą klatek; wstecz = odwrotna kolejność klatek – animator dostarcza `_rev`), płytka nitowana z okienkiem ikony 16×16 ×3, ramka rangi, stany (installed: pełny kolor + obrót; available: obrys `bone` + cena pod spodem; poor: cena `alarm`; locked: `panel`, ikona 28%? – **nie: bez przezroczystości poza Drzewem Blizn → zablokowane ikony rysowane w `ash-light` monochrom** – grafik), NOTABLE większa płytka, KEYSTONE podwójna ramka + wymaga 3 torów (**v2: „łączy się ze wszystkimi trzema torami” = dostępny, gdy którykolwiek z 3 końców zainstalowany** – ROBOCZE) |
| `scenes/ui/hud/right_panel.tscn` (zmiana) | przycisk `THE MACHINE` (ikona zębatki) pod klepsydrą obok tempa – albo w tablicy? grafik decyduje; `M` skrót |
| `shaders/sand_flow.gdshader` | przesuwający się wzór ziaren `flesh` na tle `void-2` wewnątrz rury, `uniform float progress` (0–1, kwantyzowana do 5 kroków), `uniform vec2 dir`, krok co 1/8 s, bez interpolacji |
| `assets/sprites/upgrade_tree/plate_*.png` (płytki × rangi × stany), `icons_16.png` (atlas 24 ikon z `machine-hd-icons.png` – przemapowane: oilcan, bellows, crank, keenedge, lever, weight, meathook→`ring`, chain→`wave`, lurelamp→souls, + 3 nowe FLOOR: `survivor` (opaska), `trophy` (ząb), `choir` (ława) – grafik), `pipe_*.png` (segment, kołnierz, nit, zagięcie), `hub_hourglass_48.png`, `grid_tile.png`, `minimap_frame.png` | grafik |
| `assets/anim/machine/machine.tres` (M0 – uzupełnić `_rev` warianty, `hub`), `assets/anim/upgrade_tree/install_flash.tres` (3 kl.) | animator |
| `data/balance.json` (zmiana) | `upgrade_tree: {cost_base: 10, cost_growth: 1.6, cost_round: 5, cost_7: [10,15,25,40,65,105,170], cost_4: [10,15,25,40], notable_cost: 120, keystone_cost: 300, prices_grow: false, grow_with_time: false, keystone_requires: "any_lane_end"}` (D3, liczby ROBOCZE) |
| `data/stats.json` (zmiana) | `double_cycle_chance_pct` (0), `build_cost_sand_add_s` (0), `machine_cycle_mult_trial` (1.0), `alembic_time_mult` (1.0), `crystal_find_mult` (1.0), `wave_size_every_nth` (0) |
| `data/effects_catalog.json` (zmiana) | ✓ `upgrade_stat_mod` (alias stat_mod ze źródłem upgrade), `cycle_double` |
| `data/tutorial.json` (zmiana) | `FIRST_UPGRADE_TREE` („The Machine. Sand in, gears out. It all stops when you do.”), `FIRST_UPGRADE_INSTALLED`, `FIRST_KEYSTONE` |
| `locale/strings.csv` (zmiana) | `NODE_<id>_NAME` ×71 (projektant; EN z v2: OIL CAN, CRANK, FLYWHEEL…), `STAT_<code>_NAME/DESC` ×11, `UI_THE_MACHINE`, `UI_INSTALL`, `UI_PAID_AT_ONCE`, `UI_TOTAL_FMT,TOTAL · {stat} {from} → {to}`, `UI_BACK_TO_CELLAR`, `UI_CENTER`, `TUT_*` |
| `tests/unit/test_upgrade_tree_system.gd`, `test_upgrade_stats.gd`; `tests/stats/test_cycle_double.gd` | §12 |
| `docs/perki/02_drzewko_maszyny.md`, `API.md` (projektant: tabela 70 węzłów – źródło generatora) | spec |

## 6. Dane

Z `Drzewko_Maszyny_HD.md` §3.2 po zamianie statystyk (D3; wartości ROBOCZE – źródło prawdy: `perki/02` §2.2–§2.3):

| Gałąź | Oś | Dł. | Tor 0 | Tor 1 (środkowy, NOTABLE k=3 w 7-węzłowych) | Tor 2 | KEYSTONE |
| --- | --- | --- | --- | --- | --- | --- |
| DRIVE (TEMPO) | → | 7 | `hs` HELPER SPEED +3,+3,+4,+4,+5,+5,+6 % | `sp` SPEED −2,−2,−3,−3,−4,−4,−5 % czasu (FLYWHEEL −8% k=3) | `dc` DOUBLE +1,+1,+1,+2,+2,+2,+3 pkt | IRON HEART SPEED −15% |
| SPRING (FORCE) | ← | 7 | `bc` BUILD −2,−2,−3,−3,−4,−4,−5 s | `bl` BLOOD +2,+3,+3,+4,+4,+5,+6 % (COIL +10% k=3) | `tt` TRIAL TIME −2,−2,−3,−3,−4,−4,−5 % | IRON JAWS BLOOD +20% |
| HOOK (VICTIMS) | ↑ | 4 | `rg` RINGS +1,0,+1,0 (węzły „0” = HELPER SPEED +3,+4 – ROBOCZE) | `wv` WAVES −3,−4,−5,−6 % interwału | `so` SOULS +2,+3,+4,+5 % | DRAGNET: co 5. fala podwójna |
| FLOOR (SPILLS → „zbiory”) | ↓ | 4 | `tr` TROPHY % +2,+2,+3,+3 pkt | `sv` SURVIVOR % +2,+2,+3,+3 pkt | `at` ALEMBIC TIME −5,−5,−10,−10 % | CRUCIBLE: CRYSTAL FIND +1 stopień |

Rangi: 7-węzłowe `[I,I,II,II,III,III,IV]`, 4-węzłowe `[I,II,III,IV]`; NOTABLE IV; KEYSTONE V. Ceny wykładnicze §2 (10…170; 120; 300). Sąsiedztwo: wzdłuż toru k↔k+1; poprzecznie lane↔lane±1 przy k ∈ {0,2,4,6}; keystone ↔ końce 3 torów; hub ↔ k=0 wszystkich torów. Razem 70 + hub.

**Korekta po D145/D150/D151 (08.11.2026):** węzły dźwigni limitów: `hook_rc_3` (HOOK tor 0 RINGS, k = 3, ranga IV) = RANSOM CHAIN / ŁAŃCUCH OKUPU – `ransom_cap` +0,25 (maks. 0,40) **i** `extra` `kill_bonus_cap_s_per_min` +15 (15 → 30 s/min); w tabeli powyżej k = 3 toru RINGS (wiersz „0”) to nie HELPER SPEED, tylko ten węzeł. BUILD k = 6 (`spring_bc_6`, DŹWIGNIA VII) jest zwykłym węzłem BUILD −5 s (RACHUNEK RZEŹNIKA `spring_kc_6` wypadł). Źródło prawdy: `perki/02` §2.5/§4.3.

## 7. Logika krok po kroku

1. **Start życia:** `UpgradeTreeSystem.reset()` → `installed = [&"hub"]`; `EffectSystem.remove_all(&"upgrade:")` (reset sam przez `EffectSystem.reset()` na start).
2. **Stan węzła:** `installed` ∋ id → installed; którykolwiek `neighbors` installed → available (piasek ≥ cost) / poor; inaczej locked.
3. **Zakup:** `buy_upgrade {node}` → `can_buy` → `remove_sand(cost_s, &"upgrade")` → `installed.append` → `add_mod(stat, mult/add, value, source)` → `totals` przelicz → emit. `TOTAL` w UI = `EffectSystem.stat_total_from_source_prefix(&"upgrade:", stat)`.
4. **Efekty w grze:** `machine_cycle_mult` ✓ (M8 Naoliwione Tryby używa), `helper_speed_mult` ✓ (M6), `double_cycle_chance_pct` → `ResolveSystem` po łupie: `roll(&"loot")` → łup ×2 (emit `cycle_doubled`; UI `×2!`), `blood_mult`/`souls_mult` ✓, `build_cost_sand_add_s` → `can_build`, `machine_cycle_mult_trial` → `effective_work_ticks` tylko dla Prób, `rings_add` ✓ (nowy pierścień pojawia się w ścianie), `wave_interval_mult` ✓, `wave_size_every_nth` → `ChuteSystem.spawn_wave`, `survivor_chance_add`/`trophy_chance_add` ✓, `alembic_time_mult` → czas kotła, `crystal_find_mult` → tabela Alembiku.
5. **Ekran:** `open_upgrade_tree` → pauza; UI czyta `state()` dla każdego węzła, `path_from_hub` dla kierunku rur; wybór/klawiatura to UI; `INSTALL` → `decide(buy_upgrade)`; po sukcesie animacja; `BACK`/Esc → `close_screen`.
6. **available_actions:** `buy_upgrade` per węzeł `available` (enabled) i `poor` (disabled `no_sand`); `open_upgrade_tree`. Boty: parametr `upgrade_policy` (ile % piasku powyżej `reserve_s` wydaje na drzewko; które gałęzie – krwawy SPRING/DRIVE, duszny HOOK/FLOOR, automation DRIVE); kupuje najtańszy dostępny z preferowanej gałęzi.

## 8. UI / ekrany

- Makiety: `machine-hd-screen.png` (1920×1080), `machine-hd-tree.png` (całe drzewko ×2), `machine-hd-icons.png` (arkusz premii), opis v1/v2 w `Drzewko_Maszyny_HD.md` §2–3.
- Komponenty: `GearSpin`, `SchemNode`→`GearNode`, `SchematicTree`→`UpgradeTree`, `NodeCard`, `Minimap` (z M3), `Meter`.
- Pokazać: ekran z napędem, 4 gałęzie, rury z piaskiem, zębatki kręcące się po instalacji, panel z `TOTAL`, lista sum, przeciąganie/zoom/minimapa/klawiatura, `THE MACHINE` w HUD, reset po śmierci.
- Robocze: wartości liczbowe (D3 – kalibracja Analityka), FLOOR/HOOK nowe tory z ikonami tymczasowymi do czasu grafika.

## 9. Grafika i animacje

- **W systemie designu:** 3 rendery HD drzewka v2, arkusz ikon 24 (v1/v2), zębatki animowane (`gear_16/24/32/48`, `node_owned/next`, `hub`), stub `ScreenUpgradeTree.html`.
- **Grafik dorabia:** płytki × rangi × stany, nowe ikony statów (aureola SURVIVOR %, kocioł ALEMBIC TIME, tygiel CRYSTAL FIND, aureola-moneta SOULS, kaptur HELPER SPEED) + przemapowane HOOK (ring/wave), segmenty rur, hub HD, siatka, minimapa, `NodeCard`, przycisk `THE MACHINE` w HUD (propozycja miejsca → kustosz → autor), zablokowane ikony monochrom `ash-light`. System designu: Ekrany „Perki w grze (Maszyna) – w grze M10 (D3, liczby robocze)”, Interfejs `GearNode`.
- **Animator:** `_rev` dla zębatek (wstecz), `install_flash` 3 kl., hub 4 fps (jest), rura „wypełnia się” – shader `progress` 5 kroków (animator podaje czasy), `reduce_motion`: zębatki statyczne.

## 10. Samouczek

`FIRST_UPGRADE_TREE`, `FIRST_UPGRADE_INSTALLED` („Hear it turn? That's your sand working for once.”), `FIRST_KEYSTONE`. Pierwszy raz przycisk `THE MACHINE` pulsuje do otwarcia (UI, flaga).

## 11. Zadania per agent

1. **Mechanik:** `MachineNodeDef`, `UpgradeTreeSystem`, 5 nowych statów i ich użycie w Machine/Resolve/Survivor, akcje, reset, testy, `drzewko_maszyny.md`, `API.md`. Kolejka ROBOCZE: keystone „any lane end”, węzły „0” RINGS jako HELPER SPEED, DOUBLE jako łup ×2, `wave_size_every_nth`, `crystal_find_mult`, mnożnik cen 1,6, miejsce przycisku.
2. **Projektant perków:** **wpisanie treści wg D3** – `docs/perki/02_drzewko_maszyny.md` (tabela 70 węzłów: id, gałąź, tor, k, nazwa EN/PL, stat, wartość, ranga, cena wykładnicza, ikona; sekcja „Co zmieniono względem v2 i dlaczego” – wg `perki/02` §5), `tools/data/gen_upgrade_nodes.py` (prosty parser markdown → `.tres`; właściciel: projektant z pomocą mechanika), 71 `.tres` ze `status: draft`, teksty `NODE_*`, `STAT_*`; liczby do kalibracji przekazuje Analitykowi; **tabela do wglądu autora** (>5 perków – ale struktura już zatwierdzona).
3. **Grafik:** ekran HD, `GearNode`, `NodeCard`, rury + shader, płytki, ikony, przycisk HUD, `docs/grafika/ekrany/upgrade_tree.md` (geometria 960×700 ×3), `assets.json`, system designu.
4. **Animator:** `_rev`, flash, czasy rur; Animacje w systemie.
5. **Recenzent:** reset po śmierci (test); UI nie liczy `TOTAL` samo (bierze z systemu); zakupy przez `decide`; brak przezroczystości; dane generowane = w repo i spójne z tabelą (harness: regeneracja bez diffu); `docs/recenzje/M10.md`.
6. **Kustosz:** `STAN.md`, słownik (upgrade node, branch/lane/ring, notable, keystone, hub, install), `KOLEJKA.md` (liczby robocze D3 z wynikami Analityka), brief M11.
7. **Analityk:** metryki `upgrades_bought_per_life`, `sand_spent_on_upgrades_s`, `upgrade_share_by_node` (martwe < 2%), `upgrade_share_by_branch`, `first_upgrade_at_s`, `keystones_reached`, `totals_at_death` (13 statów), `life_length_with_vs_without` (A/B: `upgrade_policy` 0 vs domyślna – czy drzewko wydłuża życie; alarm: skraca albo > 1,8×); scenariusze: sweep `cost_growth ∈ {1.4, 1.6, 1.8}` (D3 – krzywa cen), A/B `keystone_requires any vs all`, A/B DOUBLE 1–3% vs 2–6%, macierz gałęzi × bot; regresja `m10_drzewko.yaml`. Katalog: „Drzewko Maszyny” (alarm: węzeł martwy, węzeł obowiązkowy > 90% pierwszy zakup, gałąź martwa, drzewko ujemne EV – piasek wydany > piasek odzyskany), „Części/piasek jako waluta” (`sand_spent_on_upgrades_s` > 50% piasku życia = drzewko zjada życie). Raport kalibracji D3 w `docs/balans/LOG.md` + krótkie podsumowanie dla autora (kustosz).

## 12. Testy

- `test_upgrade_tree_system.gd`: `test_hub_installed_at_start`, `test_any_neighbor_unlocks`, `test_cross_pipes_only_even_rings`, `test_keystone_requires_lane_end`, `test_buy_costs_sand_and_applies_stat`, `test_totals_sum`, `test_reset_on_new_life`, `test_cannot_buy_twice`, `test_poor_state`, `test_70_nodes_plus_hub`, `test_generated_data_matches_table` (regeneruje do tmp i porównuje).
- `test_upgrade_stats.gd`: `test_helper_speed_mult`, `test_cycle_double_x2`, `test_build_cost_sand_add_floor_0`, `test_trial_time_only_trials`, `test_alembic_time_mult`, `test_crystal_find_shifts_table`, `test_dragnet_every_5th_wave`, `test_rings_add_adds_ring_live`, `test_costs_exponential_rounded_5`.
- **Statystyczne:** `test_cycle_double.gd` (10 000 cykli przy 10% → 10 ± 0,6).
- `tests/sim/`: `test_bot_buys_upgrades_and_resets` (2 życia: `installed.size()` > 1 w życiu 1, = 1 na starcie życia 2), `test_determinism_m10`.

## 13. Kryteria akceptacji

- [ ] `THE MACHINE` (przycisk/`M`) → ekran z pauzą; napęd w środku, 4 gałęzie, 70 zębatek, rury; przeciąganie, zoom ×2/×3, `C`, minimapa, strzałki+Enter.
- [ ] Klik węzła → panel: efekt, `TOTAL · SPEED +0% → +2%`, cena; `INSTALL` odejmuje piasek, zębatka się kręci, rura wypełnia się piaskiem od napędu, sąsiedzi stają się dostępni (także poprzecznie co 2 pierścienie); keystone po dojściu końcem toru.
- [ ] Premie działają: SPEED skraca cykle, BUILD obniża koszt piasku budowy, RINGS dodaje pierścień od razu, WAVES skraca interwał, SOULS/BLOOD mnożą łup, DOUBLE czasem `×2!`, SURVIVOR %/TROPHY % podnoszą szanse w popupie, ALEMBIC TIME skraca kocioł, HELPER SPEED przyspiesza pomocników, CRUCIBLE przesuwa tabelę Alembiku, DRAGNET co 5. falę podwaja.
- [ ] Po śmierci drzewko puste (tylko napęd); perki Drzewa Blizn nie wpływają na nie.
- [ ] Brak przezroczystości (zablokowane monochrom); `reduce_motion` statyczne.
- [ ] `gen_upgrade_nodes.py` regeneruje `.tres` bez diffu; ceny wykładnicze 10/15/25/40/65/105/170, NOTABLE 120, KEYSTONE 300 w danych; tabela D3 z liczbami dla autora; testy, 10 000 DOUBLE, harness, regresja `m10_drzewko`; `STAN.md`, słownik.

## 14. Ryzyka i pułapki

- **Liczby D3 robocze** – kod nie może zależeć od treści (statystyki jako `StringName` z `stats.json`, nie enum), żeby kalibracja była tylko zmianą danych.
- **Piasek jako waluta drzewka** vs Upust (M4) – gracz wydaje życie na premie; Analityk sprawdza EV.
- **Zębatki wstecz** – podmiana klatek w odwrotnej kolejności, nie `rotation`.
- **71 `AnimatedSprite2D`** w jednej scenie – OK; ale rysowanie rur `_draw` co klatkę przy shaderze – rury jako `TextureRect` z shaderem per segment (max ~150) – akceptowalne; alternatywnie jeden `SubViewport`.
- **`rings_bonus` na żywo** – `ChuteSystem.rings_count` musi reagować na zmianę statu w trakcie życia (hook `stat_changed`), nie tylko na starcie.

## 15. Co zostawiamy na później

Kalibracja liczb po danych Analityka (D3 zatwierdza strukturę), premie rosnące z czasem / drożenie z każdym zakupem (D3: nie), docelowe ikony i płytki (grafik po MVP), pełnoekranowe efekty instalacji (szlif), zapisywanie „ulubionej ścieżki” między życiami (pomysł – Propozycja).
