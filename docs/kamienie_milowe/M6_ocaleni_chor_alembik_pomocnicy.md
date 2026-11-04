# M6 – Ocaleni, Chór, Alembik, pomocnicy

**Szacunek:** 3 dni · **Gałąź:** `m06-ocaleni` · **Zależy od:** M5 · **Test z autorem:** nie

---

## 1. Cel

Ocalony staje się obiektem, nie licznikiem. Po wygranej Próbie / Pokucie II–III / Opalu `SurvivorSystem` tworzy Ocalonego **przy Maszynie** z kartą trzech przycisków: **CHÓR** (+5 Dusz/20 s), **ALEMBIK** (kocioł, ~3:00, losowanie z tabeli; wynik Onyks/Opal → dodatkowo `+1` Blizna – D6, ROBOCZE, jedno z dwóch rzadkich źródeł Blizn w życiu), **REKRUTUJ** (0:15 piasku, od razu wybór Kat/Spowiednik). Bez decyzji po 15 s zwykły idzie do Chóru; rzadcy czekają 30 s i przechodzą na Próg (Zaplecze) – decyzja zawsze gracza (rzadcy jako obiekty pojawią się w M7; w M6 obsługa Progu działa dla Niewinnego z M2). **Chór** (ekran): miejsca 3 → 7 za Dusze, osobne miejsce Szczególnego (efekty Szczególnych – dane gotowe, obiekty M7), rekrutacja z Chóru. **Alembik** (ekran): 1 kocioł (+2 za 150/300 Dusz), tabela losowań per rodzaj Ocalonego, zbieranie kryształu. **HelperSystem**: Kat i Spowiednik – rekrutacja (z karty lub Chóru) i najem na Ladzie (100 ×1,5), miejsca `HELPERS 2/2` (+perk Third Hand, −Dłoń), przypisanie do Maszyny, algorytm brania pasujących ofiar (grzech → najwięcej → najstarsza), `WAITING`, utrzymanie (Kat 5 Krwi/30 s, Spowiednik piasek), premie (Kat +15% Krwi, +10 pkt Trofeum w Próbie), **±10 pkt przy Próbie naprawdę** (D16: baza 50/50, Spowiednik +10 pkt przeżycia, Kat +10 pkt śmierci; „+10 pkt Trofeum” Kata osobno). Zakładka HELPERS. Perki Pomocników (Quick Conversion, Steady Hand, One Stays, Third Hand, Mercy Ledger, Pact of the Flock) działają.

## 2. Zakres

**Wchodzi:**
- `SurvivorSystem` pełny: `SurvivorInst {id, victim, machine, kind: common/innocent/special, state: at_machine/threshold/choir/alembic/recruited/gone, decide_left_ticks}`; karta przy Maszynie; auto-Chór po 15 s (zwykły); rzadcy 30 s → Próg; Chór pełny → Alembik wolny → Próg; `choir: {seats, members[], special_seat, special_member}`, dochód co 20 s (+5 zwykły, +15 Niewinny (D10), Szczególni efekt własny – dane w M6, obiekty M7); `alembic: {cauldrons[], upgrades}`, sączenie 180 s, losowanie z tabeli per rodzaj (`Rng.stream(&"alembic")`), zbieranie (`collect`), kocioł gotowy czeka; Próg: lista czekających + licznik na przycisku ROOMS.
- `HelperDef` ×2, `HelperSystem`: `HelperInst {id, def_id, machine, state: idle/fetching/waiting/placing, fetch_left, origin: recruit/hire/perk}`; miejsca `stat("helper_slots")`; rekrutacja `recruit(survivor, class)` (koszt `0:15 × recruit_cost_mult`; Kapłan w Chórze → 0 – M7), najem `hire(class)` (Lada: 100 × 1,5^n per klasa? – **ROBOCZE: licznik najmu wspólny dla obu klas** – zgłosić), przypisanie `assign(helper, machine)` (gracz klika pomocnika, potem Maszynę; jeden pomocnik na Maszynę, Maszyna rodziny zgodnej z klasą: Kat Wyrok/Próba, Spowiednik Pokuta/Próba), `unassign`, `dismiss` (zwalnia miejsce, bez zwrotu); algorytm: gdy Maszyna pomocnika IDLE (lub Seria niepełna) i helper idle → szuka pasującej ofiary przy pierścieniach (Kat: heavy/medium/hardened? – **P6 mówi Ciężcy i Średni**; Zatwardziały jest „tylko Krew” – do Wyroku pasuje idealnie → **ROBOCZE: Kat bierze heavy, medium, hardened; Spowiednik light, medium, contrite**; rzadkich nigdy) – najpierw pasujący grzech (tag Maszyny), potem najwyższa wycena w walucie Maszyny, remis → najstarsza (`arrived_tick`); `fetching` 2 s × `1/helper_speed_mult` → `place_victim` przez **tę samą ścieżkę co gracz** (`MachineSystem.place_victim`, nie `GameAPI.decide` – ale zdarzenie `victim_placed {by: helper}`); gracz ma pierwszeństwo – jeśli ofiara zniknęła w trakcie `fetching` → szuka innej; brak pasującej → `waiting`; utrzymanie co 30 s: Kat `blood −= 5` (brak Krwi → **ROBOCZE: pomocnik `waiting` z plakietką `UNPAID`, nie pracuje**), Spowiednik `Hourglass.remove_sand(upkeep_sand_s)` (**ROBOCZE 3 s/30 s**); premie w `ResolveSystem`: `helper_pts(inst)` (±10, D16), `helper_mult` (Kat +15% Krwi), `helper_trophy_pts` (+10); Steady Hand (`helper_speed_mult` – fetch i **cykl Maszyny z pomocnikiem**? – **ROBOCZE: tylko fetch**); Third Hand `helper_slots +1`; Dłoń −1 (jeśli slots < helpers → najnowszy `waiting UNPAID`? – **ROBOCZE: blokuje tylko nową rekrutację**); start życia z Katem u Zegarmistrza (`CharacterDef.start_helper`, D22 – postać w M11, hook `HelperSystem.start_life(start_helper, start_machine)` gotowy w M6); One Stays: `Meta.carried_helper {class}` – na końcu życia gracz wybiera pomocnika (UI w podsumowaniu), start następnego życia z nim bez Maszyny; Pact of the Flock: start z pomocnikiem (wybór klasy przy starcie – **ROBOCZE: klasa wg Maszyny startowej: Próba → Spowiednik, Wyrok → Kat, Pokuta → Spowiednik**) + `survivor_chance_mult 1.5`; Mercy Ledger +10 pkt Ocalonego ✓ (M3 już); Quick Conversion ✓; Kat/Spowiednik na Ladzie (M4 pozycje `NOT YET` → aktywne).
- Ekrany: **Chór** (`ScreenChoir.html`: dwie ławy, członkowie, dochód, miejsce Szczególnego, Próg, `RECRUIT` → wybór klasy, zakup miejsc), **Alembik** (`ScreenAlembic.html`: kotły, kto w środku, czas, tabela szans, zebrane kryształy, Próg, zakup kotłów), **Próg** (pasek u góry mapy Zaplecza: czekający Ocaleni → przeciągnij/klik do Chóru/Alembiku/Rekrutuj).
- Karta Ocalonego przy Maszynie (`survivor_card.tscn`): 3 przyciski z liczbami (`CHOIR +5/20s`, `ALEMBIC 45% souls · 30% quartz …` tooltip tabeli, `RECRUIT 0:15`), pasek `TO THE CHOIR IN 0:12`; rzadcy: czerwony puls, `30 s`, bez auto; karta nie blokuje Maszyny.
- Pomocnik na posadzce: sprite HD 32×48 ×2 obok Maszyny, `WAITING` / `UNPAID` nad głową, animacja `idle`/`execute`/`spare` (Kat przy Wyroku animuje egzekucję na `hit_frame` Maszyny? – **ROBOCZE: pomocnik gra `execute`/`spare` równolegle z `work` Maszyny**), przyprowadzanie ofiary (idzie do pierścienia i z powrotem 2 s).
- Zakładka HELPERS: lista pomocników (klasa, Maszyna, stan, utrzymanie), `HELPERS 2/2`, `ASSIGN`, `DISMISS`, `HIRE ▸` (do Lady).
- Kafel Dusz w HUD: `CHOIR 4/3+1 · +20/20s`.
- Akcje: `survivor_choir`, `survivor_alembic`, `survivor_recruit {class}`, `threshold_*` (te same z Progu), `choir_recruit {member, class}`, `choir_buy_seat`, `alembic_buy_cauldron`, `alembic_collect {cauldron}`, `helper_assign {helper, machine}`, `helper_unassign`, `helper_dismiss`, `buy_counter hire_*` (M4 ✓), `open_room choir/alembic`.

**NIE wchodzi:** Szczególni jako ofiary/obiekty i ich efekty w Chórze w działaniu (M7 – dane i kod efektów są, brak źródła), Naznaczeni, Trofea (M7), Kapłan-darmowa rekrutacja (M7), Różaniec (M7), Dyby, limit czekania rzadkich (poza MVP), automatyzacja dalej niż pomocnik przy Maszynie (poza MVP), Zegarmistrz-postać (M11).

## 3. Zależności

M5 (12 Maszyn – Próby z 3 tierami dają Ocalonych 30/40/60%). Grafika: `Animations/executioner_hd`, `confessor_hd` (idle/execute/spare + `_reduced`), `Backroom/bay-*`, `alembic-*`, `bg-choir`, `bg-alembic`, `door`, makiety Chór/Alembik.

## 4. Mechaniki

- `../DECYZJE.md`: P1–P8, M8 (Alembik źródłem kryształów), D6 (Blizna z Alembiku), D10, D16, D22, sekcja 3 „Nawrócenie” i „Pomocnik przy Maszynie”.
- `../mechaniki/06_ocaleni_chor_alembik.md`, `../mechaniki/07_pomocnicy.md` – istnieją, mechanik uzupełnia (z Kolejki v3 §5–6, Maszyny v3 §5 Alembik, Krew i Dusze 2.4–2.7 z poprawkami kanonu).

## 5. Pliki do utworzenia / zmiany

| Ścieżka | Zawartość |
| --- | --- |
| `scripts/resources/helper_def.gd` | `class_name HelperDef`: `id` (executioner/confessor), `name_key`, `families: Array[StringName]`, `weights: Array[StringName]`, `trial_points: int` (−10 / +10, D16/D91), `loot_mult_blood: float` (1.15 / 1.0), `trophy_pts: int` (10 / 0), `upkeep_blood: int` (5 / 0), `upkeep_sand_s: float` (0 / 3), `upkeep_every_s: float` (30), `hire_cost: int` (100), `hire_currency`, `hire_growth: float` (1.5), `fetch_time_s: float` (2), `sprite_frames`, `icon` |
| `data/helpers/executioner.tres`, `confessor.tres` | §6 |
| `data/alembic_table.json` | `{"common": {"souls_x3": 45, "quartz": 30, "garnet": 17, "onyx": 7, "opal": 1}, "special": {"garnet": 60, "onyx": 30, "opal": 10}, "innocent": {"onyx": 70, "opal": 30}}` |
| `data/choir_specials.json` | efekty Szczególnych w Chórze (M7 źródło): `clockmaker: add_sand 5 every 60`, `smith: add_scrap 5 every 120`, `usurer: souls_interest 0.05 every 60 cap 25`, `gambler: trial_points_add 5`, `priest: recruit_free` |
| `scripts/systems/survivor_system.gd` (przepisanie stubu) | jak §2; `on_survivor_appeared(payload)` → tworzy `SurvivorInst` (kind z `victim.is_rare/special`), `decide_left = 15 s / 30 s`; `tick()`: odlicza; zwykły 0 → `_default_route()` (Chór → Alembik wolny → Próg); rzadki 0 → Próg; `to_choir(s)`, `to_alembic(s)`, `recruit(s, class)` → `HelperSystem.recruit`; Chór: `seats = base 3 + bought + Ciepła Cela (M8)`, `tick` co 20 s → `earn_souls(5 × zwykli + 15 × Niewinni)`; Szczególny w `special_seat` → efekt z `choir_specials.json` (M7); `buy_seat()` (50/100/150/200, max 7); `recruit_from_choir(member, class)`; Alembik: `cauldrons: Array[{survivor, left_ticks, result}]`, `buy_cauldron()` (150/300), `put(s)` → `left = 180 s × alembic_time_mult`, `tick` → 0 → `result = Rng.pick_weighted(&"alembic", table[kind])`, `ready`; `collect(i)` → `souls ×3 wyceny` albo `crystals[c] += 1`; Próg: `threshold: Array[SurvivorInst]`; zdarzenia: `survivor_decided {id, choice}`, `survivor_auto_routed`, `survivor_to_threshold`, `choir_income {souls}`, `choir_seat_bought`, `alembic_started`, `alembic_ready {cauldron, result}`, `alembic_collected`, `cauldron_bought` |
| `scripts/systems/helper_system.gd` | `class_name HelperSystem`; jak §2; `slots()`, `can_recruit(class)`, `recruit(survivor, class)`, `can_hire(class)`, `hire(class)` (z `CounterSystem`), `assign/unassign/dismiss`; `tick()`: per helper: `UNPAID` check (Kat bez Krwi), stan maszyny, `_pick_victim(helper)` (algorytm), `fetching` odliczanie → `MachineSystem.place_victim(machine, victim, by=helper)` (jeśli ofiara nadal przy pierścieniu; inaczej `idle`), utrzymanie co 30 s; `helper_for_machine(inst_id)`; zdarzenia: `helper_recruited {class, source}`, `helper_hired`, `helper_assigned`, `helper_waiting {reason: no_match/unpaid}`, `helper_fetching {victim}`, `helper_upkeep {class, blood/sand}`, `helper_dismissed` |
| `scripts/systems/resolve_system.gd` (zmiana) | `helper_pts(inst)` → `HelperDef.trial_points` jeśli pomocnik przy Maszynie; `helper_mult` (Kat +15% Krwi w Wyroku **i Próbie-śmierć**? – ROBOCZE: tylko w swojej Maszynie, obie rodziny); `helper_trophy_pts`; `profile.add(&"automation")` gdy ofiarę położył pomocnik |
| `scripts/systems/counter_system.gd` (zmiana) | `hire_executioner/confessor` → `HelperSystem.hire`; cena `100 × 1.5^hires_total` |
| `scripts/systems/effect_system.gd` (zmiana) | ✓: `carry_helper_next_life`, `start_with_helper`, `stat helper_slots`, `helper_speed_mult`, `recruit_cost_mult`, `alembic_time_mult` (perk? brak w drzewie – stat na przyszłość), `choir_slots_add` (Ciepła Cela M8) |
| `scripts/systems/life_system.gd` (zmiana) | One Stays: `settle` → jeśli perk i są pomocnicy → `summary.carry_choice_needed = true`; UI podsumowania pokazuje wybór; `Meta.carried_helper`; `start_life` → `HelperSystem.spawn_carried()` |
| `scripts/autoload/run.gd`, `game_api.gd` (zmiana) | pola `survivors`, `choir`, `alembic`, `threshold`, `helpers`, `hires_total`; akcje §2; `available_actions`: `survivor_*` per Ocalony przy Maszynie/Progu (enabled: Chór ma miejsce / kocioł wolny / miejsce pomocnika i 0:15 piasku), `choir_recruit`, `choir_buy_seat`, `alembic_*`, `helper_assign` per (helper × Maszyna zgodnej rodziny bez pomocnika), `helper_unassign/dismiss`, `carry_helper {helper}` (between_lives, jeśli One Stays) |
| `scenes/ui/components/survivor_card.tscn` + `.gd` | przy Maszynie (nad płytą, przesunięta w prawo): sprite Ocalonego (ofiara z opaską `grace`), 3 przyciski z liczbami, pasek `TO THE CHOIR IN 0:12` (`grace`), rzadki: ramka `alarm` puls 2 kl., `DECIDE · 0:27`; `RECRUIT` → mini-wybór `EXECUTIONER` / `CONFESSOR` (ikony) → `decide({id:"survivor_recruit", survivor, class})`; Chór pełny → przycisk `CHOIR FULL` disabled |
| `scenes/ui/components/helper_view.tscn` + `.gd` | 32×48 ×2 obok Maszyny (lewa strona płyty), `AnimatedSprite2D` (`idle`, `execute`/`spare`, `_reduced`, `walk`), plakietka `WAITING`/`UNPAID`, światło `grace` tylko Spowiednik; klik → popup (`ASSIGN`, `UNASSIGN`, `DISMISS`, utrzymanie, premie) |
| `scenes/screens/choir/choir_screen.tscn` + `.gd` | wg `ScreenChoir.html`: tło `bg-choir` ×3, dwie ławy (`bay-open-back/front` ×3 per miejsce; `bay-locked` dla niekupionych z ceną `SEAT 50 SOULS`; `bay-special` osobno), członkowie (sprite ofiary), `INCOME +20 / 20s`, Próg po prawej (czekający), klik członka → `RECRUIT · 0:15` + klasa; klik Progu → cel (ława); czas płynie; `BACK` |
| `scenes/screens/alembic/alembic_screen.tscn` + `.gd` | wg `ScreenAlembic.html`: tło, kotły ×5 (`alembic-idle`/`work-0..5`/`locked` 48×48 ×5), nad kotłem kto i `2:14`, tabela szans per rodzaj (kolumny), gotowy: kryształ unosi się + `COLLECT`, zebrane kryształy (kafle), `CAULDRON 150 SOULS` zakup, Próg; `BACK` |
| `scenes/screens/backroom/backroom_map.tscn` (zmiana) | `door` Próg z licznikiem `3 WAITING` → okno Progu (lista Ocalonych z 3 przyciskami); Chór/Alembik → prawdziwe ekrany (stub zostaje dla Hakowni/Pieca do M7) |
| `scenes/ui/hud/tabs/helpers_tab.tscn` | lista `helper_row` (ikona klasy, Maszyna, stan, `−5 BLOOD/30s`), `HELPERS 2/2`, `HIRE AT THE COUNTER ▸` |
| `scenes/ui/hud/right_panel.gd` (zmiana) | kafel Dusz `CHOIR 4/3+1 · +20/20s`; przycisk ROOMS z licznikiem Progu `!3` |
| `scenes/screens/life_summary/life_summary.gd` (zmiana) | One Stays: wybór pomocnika do zabrania (rząd ikon) |
| `scripts/sim/bots/*.gd` (analityk) | strategia Ocalonych i pomocników per profil |
| `assets/anim/helpers/executioner.tres`, `confessor.tres` (z systemu: idle 6 kl. 6 fps, execute/spare 12 fps hit 4, `_reduced`, + `walk` 2 kl. – animator dorabia), `assets/anim/backroom/alembic.tres` (work 6 kl.), `choir_sing.tres` (2 kl. członków) | animator |
| `assets/sprites/survivors/survivor_band.png` (opaska `grace` nakładana na ofiarę), `helpers/*` import, `ui/icon_executioner_32.png`, `icon_confessor_32.png` (z `Characters/*-icon.svg` → PNG), `ui/badge_waiting.png`, `badge_unpaid.png`, choir/alembic UI | grafik |
| `data/balance.json` (zmiana) | `survivors: {decide_s: 15, decide_rare_s: 30, choir_income: 5, choir_income_innocent: 15, choir_every_s: 20, choir_slots_start: 3, choir_seat_costs: [50,100,150,200], choir_special_seats: 1, alembic_time_s: 180, alembic_cauldrons_start: 1, alembic_cauldron_costs: [150, 300]}`; `helpers: {slots_start: 2, recruit_cost_s: 15, hire_cost: 100, hire_growth: 1.5, hire_counter_shared: true, fetch_s: 2, upkeep_every_s: 30, executioner_upkeep_blood: 5, confessor_upkeep_sand_s: 3, trial_points: 10, executioner_blood_mult: 1.15, executioner_trophy_pts: 10, unpaid_blocks_work: true}` |
| `data/stats.json` (zmiana) | `helper_slots` (2), `helper_speed_mult`, `recruit_cost_mult`, `alembic_time_mult`, `choir_slots_add`, `survivor_chance_mult` |
| `data/tutorial.json` (zmiana) | `FIRST_SURVIVOR` („He lived. Choir, cauldron, or put him to work. Fifteen seconds.”), `FIRST_CHOIR`, `FIRST_ALEMBIC`, `FIRST_RECRUIT` („Yours now. He'll only touch what suits him.”), `FIRST_HELPER_WAITING`, `FIRST_UNPAID`, `FIRST_ALEMBIC_READY`, `FIRST_THRESHOLD` („The rare ones wait for you. I won't choose for you.”), `FIRST_HIRE` |
| `locale/strings.csv` (zmiana) | `HELPER_*`, `UI_CHOIR`, `UI_ALEMBIC`, `UI_RECRUIT_FMT,RECRUIT · {t}`, `UI_TO_CHOIR_IN,TO THE CHOIR IN {t}`, `UI_DECIDE_IN`, `UI_WAITING`, `UI_UNPAID`, `UI_ASSIGN`, `UI_DISMISS`, `UI_SEAT_FMT,SEAT {n} SOULS`, `UI_CAULDRON_FMT`, `UI_COLLECT`, `UI_INCOME_FMT`, `ALEMBIC_RESULT_*`, `TUT_*` |
| `tests/unit/test_survivor_system.gd`, `test_choir.gd`, `test_alembic.gd`, `test_helper_system.gd`, `test_helper_pick.gd`; `tests/stats/test_alembic_table.gd`, `test_helper_trial_points.gd` | §12 |
| `docs/mechaniki/06_ocaleni_chor_alembik.md`, `pomocnicy.md`, `API.md` | spec |

## 6. Dane

**Pomocnicy** (`data/helpers/`): executioner – families [verdict, trial], weights [heavy, medium, hardened], trial_points −10 (D16), loot_mult_blood 1.15, trophy_pts 10, upkeep_blood 5/30 s, hire 100 Krwi ×1.5, fetch 2 s; confessor – families [penance, trial], weights [light, medium, contrite], trial_points +10 (D16), upkeep_sand 3 s/30 s (ROBOCZE), hire 100 Dusz ×1.5.

**Alembik** – tabela P3. **Chór** – P2. **Szczególni w Chórze** – `choir_specials.json` (działa od M7).

## 7. Logika krok po kroku

1. **Pojawienie się Ocalonego:** `ResolveSystem` emituje `survivor_appeared {machine, victim}` → `SurvivorSystem` tworzy `SurvivorInst` przy Maszynie (`decide_left` 15/30 s), emit `survivor_card_shown`. Maszyna wraca do IDLE normalnie (karta nie blokuje).
2. **Decyzja gracza:** `survivor_choir` → `to_choir` (jeśli `members.size() < seats`; Niewinny – zwykłe miejsce; Szczególny – `special_seat`); `survivor_alembic` → `put` do wolnego kotła; `survivor_recruit {class}` → `HelperSystem.recruit` (koszt 0:15 × mult; miejsce) → pomocnik `idle` bez Maszyny (UI prosi o przypisanie – `helper_assign`; **ROBOCZE: jeśli jest dokładnie jedna pasująca Maszyna bez pomocnika → auto-assign**).
3. **Brak decyzji:** zwykły → `_default_route`: Chór → Alembik (wolny kocioł) → Próg; emit `survivor_auto_routed {to}`. Rzadki → Próg po 30 s (puls `alarm`). Na Progu Ocaleni czekają bez limitu (poza MVP: limit).
4. **Chór tick:** co 20 s: `income = Σ (5 | 15)`; `earn_souls(income, &"choir")`; Szczególny w special_seat → efekt (M7). `profile.add(&"spare")`? – nie; profil liczy decyzje przy Maszynach.
5. **Alembik tick:** per kocioł `left -= 1`; 0 → `result = pick_weighted(&"alembic", table[kind])`; `ready`; `collect` → nagroda; kocioł wolny. `souls_x3` = `victim.souls × 3` (wycena w chwili wejścia).
6. **Pomocnik tick:** `if helper.machine == null: idle; continue`; `inst = MachineSystem.get(machine)`; jeśli Kat i `blood < 0`? – utrzymanie: co 30 s `blood -= 5` → jeśli `blood < 5` przed pobraniem → `unpaid = true` (nie pobiera), inaczej pobiera; `unpaid` → `waiting(unpaid)`; `unpaid` zdejmowany gdy `blood ≥ 5` przy następnym cyklu utrzymania; Spowiednik: `Hourglass.remove_sand(3 s, &"upkeep")`; jeśli `inst.state in [IDLE, OCCUPIED(seria niepełna)]` i `helper.state == idle`: `v = _pick_victim(helper, inst)`: kandydaci = ofiary przy pierścieniach, `not is_rare`, `weight in def.weights`, a dla Maszyny z `only`-ofiarami: unikać złej waluty (Kat nie położy Skruszonego – i tak nie w weights); sort: (sin match desc, wycena w walucie Maszyny desc, arrived_tick asc); brak → `waiting(no_match)`; jest → `fetching(v, 2 s / speed)`, emit `helper_fetching`, **ofiara zostaje przy pierścieniu** (gracz może ją zabrać – pierwszeństwo); po czasie: jeśli `ChuteSystem.has(v)` → `place_victim(machine, v, by=helper)` (ten sam kod co gracz; `profile.add(&"automation")`), inaczej `idle` i szuka ponownie.
7. **Rozstrzyganie z pomocnikiem:** `helper_pts` ±10 (D16); Kat `loot ×1.15` w swojej Maszynie; `trophy_pts +10` w Próbie. **Kat nie decyduje o Ocalonym** (P7) – auto-route jak zwykle.
8. **Najem:** `buy_counter hire_executioner` → `HelperSystem.hire(class)` → `hires_total += 1`, cena ×1,5; wymaga wolnego miejsca.
9. **One Stays / Pact of the Flock / Third Hand / Dłoń** – jak w §2.
10. **available_actions:** jak w tabeli plików. Bot: `duszny` – Ocalony → Chór do pełna, potem Alembik; rekrutuje Spowiednika, gdy ma ≥ 2 Próby/Pokuty; `krwawy` – wynajmuje Kata gdy `blood ≥ 2× cena` i ma ≥ 2 Wyroki; nowy bot `automation` (rekrutuje/najmuje do limitu, każdą Maszynę obsadza).

## 8. UI / ekrany

- Makiety: `ScreenChoir.html`, `ScreenAlembic.html`, Piwnica v3/v4 (karta Ocalonego przy Maszynie, pomocnik obok Maszyny), `ScreenBackroom.html` (Próg = drzwi), Lada (najem aktywny).
- Komponenty: `SurvivorCard`, `HelperView`, `CharacterCard` (Chór), bay/cauldron widoki, `helper_row`.
- Pokazać: karta z 3 przyciskami i paskiem, auto-Chór, rzadki czeka i idzie na Próg, Chór z ławami i dochodem, Alembik z kotłem i tabelą, zebranie kryształu, rekrutacja z karty i z Chóru, najem na Ladzie, pomocnik idzie po ofiarę, `WAITING`, `UNPAID`, premie w popupie Próby (`50% +10 CONFESSOR`), HELPERS tab.
- Zaślepki: miejsce Szczególnego w Chórze puste (`SPECIAL SEAT · EMPTY`), efekty Szczególnych nieaktywne, Hakownia/Piec stub (M7).

## 9. Grafika i animacje

- **W systemie designu:** Kat i Spowiednik HD z animacjami (`executioner_hd`, `confessor_hd` – idle, execute(+reduced), spare), `Backroom/bay-*`, `alembic-*`, `bg-choir`, `bg-alembic`, `door`, ikony klas, makiety.
- **Grafik dorabia:** opaska Ocalonego (`grace`) nakładana na sprite ofiary, karta Ocalonego (ramki, przyciski 3), plakietki `WAITING`/`UNPAID`, popup pomocnika, ekran Progu (okno nad mapą), zakup miejsc/kotłów (pigułki cen), kryształ unoszący się nad kotłem, HELPERS tab. System designu: Postacie (Ocalony, pomocnicy w grze), Ekrany: Chór/Alembik „w grze M6”.
- **Animator:** `walk` 2 kl. dla Kata/Spowiednika (brak w systemie), synchronizacja `execute`/`spare` z `hit_frame` Maszyny (tabela czasów), `alembic work` 6 kl. 4 fps + `ready` 2 kl., `choir_sing` 2 kl. 2 fps (członkowie na ławie), `survivor_pulse` 2 kl. (rzadki); `_reduced`: `execute_reduced` z systemu; `reduce_motion`: statyczne.

## 10. Samouczek

`FIRST_SURVIVOR`, `FIRST_CHOIR`, `FIRST_ALEMBIC` („Three minutes in the cauldron. What comes out depends on who went in.”), `FIRST_RECRUIT`, `FIRST_HELPER_WAITING` („He's picky. Give him something that suits him.”), `FIRST_UNPAID` („No blood, no work. He's not doing it for love.”), `FIRST_ALEMBIC_READY`, `FIRST_THRESHOLD`, `FIRST_HIRE`.

## 11. Zadania per agent

1. **Mechanik:** `HelperDef`, dane, `SurvivorSystem`, `HelperSystem`, zmiany w `ResolveSystem`/`CounterSystem`/`EffectSystem`/`LifeSystem`, akcje/zdarzenia, balans, staty, perki ✓, testy (w tym 10 000 Alembiku i ±10), 2 pliki `mechaniki/`, `API.md`. Kolejka ROBOCZE: Kat weights z hardened, licznik najmu wspólny, UNPAID, Spowiednik 3 s/30 s, Steady Hand tylko fetch, auto-assign, Dłoń.
2. **Projektant perków:** `data/alembic_table.json`, `data/choir_specials.json` (teksty efektów EN/PL na M7), teksty pomocników i kwestii, `docs/perki/pomocnicy.md` (przegląd gałęzi Pomocnicy: czy One Stays 38 Blizn jest wart; propozycja do Propozycji), tooltip tabeli Alembiku (format).
3. **Grafik:** karta Ocalonego, `HelperView`, ekrany Chór/Alembik/Próg, HELPERS tab, popup, ikony, `docs/grafika/ekrany/choir.md`, `alembic.md`, `assets.json`, system designu.
4. **Animator:** `walk`, synchronizacja z Maszyną, Alembik, Chór, puls; Animacje w systemie.
5. **Recenzent:** pomocnik używa **tej samej** funkcji `MachineSystem.place_victim` co gracz (nie kopii); `HelperSystem` bez UI; `Rng.stream(&"alembic")`; zdarzenia `by: helper`; `blood_mode` (`execute_reduced`); gracz ma pierwszeństwo (test); `docs/recenzje/M6.md`.
6. **Kustosz:** `STAN.md`, słownik (survivor states, threshold, bay, cauldron, unpaid, fetch), `KOLEJKA.md` (ROBOCZE do autora), brief M7.
7. **Analityk:** bot `automation` (nowy profil z `Analityk_plan` – „pomocnicy i Maszyny”), parametry botów: `recruit_when`, `hire_when`, `survivor_policy` (choir/alembic/recruit ratio), `assign_policy`; metryki: `survivors_total`, `survivor_choice_share` (choir/alembic/recruit/auto/threshold), `choir_income_total`, `choir_fill_s`, `alembic_results_dist`, `alembic_idle_s`, `helpers_count_avg`, `helper_waiting_share` (czas `waiting` / czas istnienia), `helper_placed_victims`, `automation_share` (ofiary położone przez pomocników / wszystkie), `upkeep_paid_blood`, `unpaid_s`, `trial_points_helper_avg`; scenariusze: A/B `helpers.trial_points 10 vs 15`, sweep `survivors.decide_s ∈ {10,15,20}`, A/B `hire_cost 100 vs 150`, macierz 4 boty × 2 konta; regresja `m6_ocaleni.yaml`. Katalog: „Szczególni Potępieni, pomocnicy” → „Ocaleni: Chór vs Alembik vs Rekrutacja” (alarm: jedna opcja > 80% u każdego bota), „Pomocnicy” (alarm: `helper_waiting_share > 50%` – pomocnik bezużyteczny; `automation_share > 90%` u bota nie-automation – gra sama się gra przedwcześnie), „Alembik” (rozkład wyników vs tabela > 1 pp = alarm), „Krew/Dusze”: run duszny wygrywa (żyje dłużej) bez ocaleń = alarm. **Progi:** bot `duszny` nie rekrutuje nikogo przez 10 min; Spowiednik przy Próbie nie zmienia `trial_survive_rate` o ~15 pp.

## 12. Testy

- `test_survivor_system.gd`: `test_card_15s_then_choir`, `test_rare_30s_then_threshold`, `test_choir_full_goes_alembic`, `test_both_full_goes_threshold`, `test_card_does_not_block_machine`, `test_decide_choir_alembic_recruit`, `test_threshold_decisions`.
- `test_choir.gd`: `test_income_5_per_20s`, `test_innocent_15`, `test_seats_start_3_buy_to_7`, `test_seat_costs`, `test_recruit_from_choir_costs_sand_and_slot`, `test_special_seat_separate`.
- `test_alembic.gd`: `test_cauldron_180s`, `test_result_from_table_kind`, `test_collect_souls_x3_valuation`, `test_collect_crystal`, `test_buy_cauldron_150_300`, `test_ready_waits_for_collect`.
- `test_helper_system.gd`: `test_slots_2_plus_third_hand_minus_hand`, `test_recruit_cost_15s_times_mult`, `test_hire_growth_1_5_shared`, `test_assign_only_matching_family`, `test_one_helper_per_machine`, `test_upkeep_blood_5_per_30s`, `test_unpaid_blocks`, `test_confessor_upkeep_sand`, `test_dismiss_frees_slot`, `test_one_stays_carries`, `test_flock_starts_with_helper`.
- `test_helper_pick.gd`: `test_picks_matching_weight_only`, `test_never_rare`, `test_prefers_sin_match`, `test_then_highest_valuation`, `test_then_oldest`, `test_waits_when_none`, `test_player_priority_victim_taken_mid_fetch`, `test_places_via_same_path_event_by_helper`.
- **Statystyczne:** `test_alembic_table.gd` (10 000 × 3 rodzaje → ±1 pp), `test_helper_trial_points.gd` (10 000 Prób p=50 ze Spowiednikiem → 65 ± 1; z Katem → 35 ± 1).
- `tests/sim/`: `test_automation_bot_runs_hands_free` (po rekrutacji 2 pomocników `automation_share > 50%`), `test_determinism_m6`.

## 13. Kryteria akceptacji

- [ ] Wygrana Próba (30%) → karta przy Maszynie z 3 przyciskami i liczbami; brak decyzji 15 s → Chór (`CHOIR 1/3 · +5/20s` w HUD, Dusze rosną co 20 s).
- [ ] `ALEMBIC` → ekran pokazuje kocioł, czas, tabelę; po 3:00 wynik, `COLLECT` daje kryształ albo Dusze ×3.
- [ ] `RECRUIT` → wybór klasy, −0:15, pomocnik obok Maszyny (auto-assign gdy jedna pasuje); `HELPERS 1/2`.
- [ ] Kat przy Wyroku sam bierze Ciężkich/Średnich/Zatwardziałych (najpierw pasujący grzech), idzie 2 s, kładzie; Lekkich nie rusza → `WAITING`; Krew −5/30 s; przy 0 Krwi `UNPAID` i stoi.
- [ ] Spowiednik przy Próbie: popup `50% +10` i wynik 10 000 ≈ 60% (D91); Kat −10.
- [ ] Najem na Ladzie: 100 → 150 → 225; wymaga miejsca.
- [ ] Niewinny ocalony: karta 30 s z pulsem, potem Próg (`!1` na ROOMS), decyzja z Progu działa; Niewinny w Chórze +15 / 20 s i nic więcej (D10).
- [ ] Chór: zakup miejsc 50/100/150/200 do 7; rekrutacja z ławy. Alembik: 2. kocioł 150, 3. 300.
- [ ] Perki: Quick Recruit (0:12), Steady Hand (fetch 1,8 s), Third Hand (3/3), One Stays (wybór w podsumowaniu, start z pomocnikiem), Pact of the Flock (start z pomocnikiem, Ocalony ×1,5), Dłoń −1.
- [ ] `execute_reduced` przy krwi ograniczonej; gracz ma pierwszeństwo nad pomocnikiem.
- [ ] Testy, 10 000 Alembiku i ±10, harness, regresja `m6_ocaleni` zielone; `STAN.md`, słownik, ROBOCZE w kolejce.

## 14. Ryzyka i pułapki

- **Pomocnik a Seria:** Kat przy Kadzi (2 ofiary) – bierze po jednej aż do kompletu; `series_wait` może ruszyć z 1 – OK.
- **`available_actions` a karty Ocalonych:** do 15 kart naraz × 3 akcje – OK.
- **UNPAID vs utrzymanie z góry/z dołu** – pobieramy z dołu co 30 s; bot krwawy z Katem przy 0 Krwi traci pracownika – zamierzone napięcie.
- **Dochód Chóru w pauzie** – ticki stoją, więc nie rośnie (zgodnie z C1).
- **Kat +15% Krwi „w swojej Maszynie”** – dotyczy ofiar, które położył **i** tych, które położył gracz w tej Maszynie (pomocnik „stoi przy Maszynie”) – ROBOCZE tak.
- **Ekran Chóru/Alembiku bez pauzy** – Zaplecze, czas płynie; gracz może przegapić fale – zamierzone.

## 15. Co zostawiamy na później

Szczególni (obiekty, efekty w Chórze, Różaniec, Kapłan darmowa rekrutacja) i Trofea z Prób Kata (M7), Ciepła Cela/Szczerość/Odkupienie karty (M8), Kajdany na pomocników (Głuchy Kat – M9), Zegarmistrz-postać ze startowym Katem (M11, D22), Dyby, limit czekania, dalsza automatyzacja, Serce Demona (poza MVP).
