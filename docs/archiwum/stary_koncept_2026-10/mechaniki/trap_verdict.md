# Gniazda, budowa i Wyrok (`trap_verdict`)
Status: zaimplementowana (M2 – logika; UI po stronie Grafika)
Zakłada: P-001 (klepsydra-hybryda) · brief M2 Q1–Q13 wg rekomendacji (zatwierdzone 2026-10-21), Q6 `start_nests` = 2 (ROBOCZE, test autora #1), Q10 systemy jako autoloady · P-020 (zwrot części w górę) · plan Mechanika etap 1 (zwrot `ceili`, `sand_yield` = 0, Wyrok od razu + odnowienie, pierwsza ofiara na starcie, `victim_died(victim_id, nest_id)`)
Źródło: KONCEPT §5 (Wyrok), §6 (zasoby), §7 (części, cykl pułapki) · PLAN §1, §2 M2 (AC: > 3:00 sprzedając Dusze; zużycie po N użyciach; krew ograniczona wyłącza plamy)

## Decyzja gracza
Gracz wybiera, **który schemat zbudować w wolnym Gnieździe i kiedy rozebrać pułapkę**, bo części są rzadkie (w M2 tylko startowe + zwrot z rozbiórki), a budowa kosztuje piasek. Samo pociągnięcie dźwigni Wyroku to rutyna (do automatyzacji przez Kata w M6). Sprzedaż Duszy: kiedy zamienić Duszę na piasek (w M2 jedyne użycie Dusz).

## Jak działa (dla gracza)
Piwnica ma 4 Gniazda, na starcie odblokowane 1. Klikasz puste Gniazdo – otwiera się Budowa i czas staje. Wybierasz schemat (Wahadło I, Zapadnia I), płacisz częściami i piaskiem. Przy drzwiach co ~20 s staje potępiony; klikasz go, a wchodzi do wolnej pułapki. Ciągniesz dźwignię: ofiara ginie, dostajesz Duszę i trochę Krwi, na podłodze zostaje plama. Po kilku użyciach pułapka się psuje – rozbierasz ją i odzyskujesz połowę części. Duszę sprzedajesz demonowi za +40 s.

## Reguły (dla kodu)
1. **Gniazda.** `Run.reset_life()` tworzy `nest_slots` (4) obiektów `NestState` (id 0..3); pierwsze `start_nests` są `unlocked`. Odblokowywanie w trakcie życia – poza M2.
2. **Części.** `Run.parts: {part_id: int}`, start = `Balance.start_parts` (4 Łańcuchy + 1 Sprężyna). Zmiany tylko `Run.add_parts/take_parts` → `parts_changed`.
3. **Schematy dostępne:** `SchematicDef.starter == true` albo id w `Meta.schematics`. Ładowane przez `DB` z `data/schematics/`.
4. **Budowa** (`TrapSystem.request_build(nest, schematic)`) przechodzi, gdy `build_block_reason == ""`; kolejność sprawdzeń: `locked` (brak/zablokowane gniazdo) → `occupied` (stoi pułapka, też zepsuta) → `unknown_schematic` → `missing_parts` → `no_sand` (wymaga `sand > sand_cost`, Q11: budowa nie może zakończyć życia). Sukces: `spend_sand(sand_cost, &"build")`, zabiera części, `durability = max_durability`, zapamiętuje `spent_parts`; `trap_built` + `nest_changed`.
5. **Okno Budowy:** `open_build(nest)` = `Hourglass.push_pause(&"build")` + `build_opened`; tylko dla odblokowanego pustego gniazda, jedno naraz. `close_build()` = `pop_pause` + `build_closed`. Budowa nie zamyka okna sama.
6. **Ofiary.** `VictimSystem.start_life()` od razu daje pierwszą ofiarę. Licznik `spawn_timer` rośnie o `delta` tylko, gdy piasek płynie (bez pauzy, życie trwa) i kolejka ma miejsce (`queue_size`); przy pełnej kolejce stoi na 0. Po `victim_interval_s` – nowa ofiara `{id: &"victim_<n>", look: Rng 0..2}` (twarz/maska/worek).
7. **Wprowadzenie** (`admit(nest, queue_index = 0)`): gniazdo odblokowane, sprawna pułapka, bez ofiary. Dozwolone w trakcie odnowienia. `admit_auto()` – gdy dokładnie jedno gniazdo przyjmuje (Q1 B), inaczej -1 i UI prosi o wskazanie.
8. **Wyrok** (`ResolveSystem.pull_lever(nest)`): gdy `is_ready()` (ofiara, sprawna, `cooldown <= 0`) i `kind == VERDICT`. Rozliczenie od razu: `Run.souls += round(soul_yield × yield_mult)`, `Run.blood += round(blood_yield × yield_mult)`, piasek `+sand_yield × yield_mult` (M2: 0), `victim_died(victim_id, nest_id)`, potem `TrapSystem.wear`.
9. **Zużycie** (`wear`): `durability −1`, `cooldown = operate_time` (odlicza `TrapSystem` w czasie gry bez pauz). Przy 0: `broken = true`, `cooldown = 0`, `trap_broken`. Zepsuta stoi ze sprite'em `sprite_used`, blokuje gniazdo (nie przyjmuje ofiar, nie da się na niej budować).
10. **Rozbiórka** (`dismantle`): sprawna lub zepsuta, bez ofiary w środku. Zwrot `ceili(ilość × refund_ratio)` (w górę, P-020) każdej części z `spent_parts`; gniazdo puste; `trap_dismantled(nest, refund)`.
11. **Sprzedaż Duszy** (`DemonShop.sell_soul()`): `souls > 0` i życie trwa → `souls −1`, `Hourglass.add_sand(soul_sand_value, &"sell_soul")`, `soul_sold(gain)`.
12. Nowe życie (`LifeSystem.start_new_life()`): `Run.reset_life()` → `Hourglass.start_life()` → `TrapSystem.reset()` (zamyka Budowę, zdejmuje pauzy `&"build"`) → `VictimSystem.start_life()` → `Events.life_started`. `life_ended` w trakcie otwartej Budowy zamyka okno (`build_closed`, pauza zdjęta).

## Stany gniazda
| Stan | Warunek (`NestState`) | Przejścia |
| --- | --- | --- |
| ZABLOKOWANE | `not unlocked` | (odblokowanie – poza M2) |
| PUSTE | `unlocked`, `schematic == null` | `request_build` → GOTOWE |
| GOTOWE | pułapka, bez ofiary, `not broken` | `admit` → Z OFIARĄ; `dismantle` → PUSTE |
| Z OFIARĄ | `has_victim()`; dźwignia aktywna, gdy `cooldown <= 0` | `pull_lever` → GOTOWE (odnowienie) albo ZEPSUTE |
| ZEPSUTE | `broken` | `dismantle` → PUSTE |

## Wzory
- trwałość = `TrapDef.base_durability + SchematicDef.durability_bonus + Run.stat(&"trap_durability_bonus")`, min 1
- zwrot = `ceili(spent × Run.stat(&"refund_ratio"))` na każdą część (P-020; przy 0,5: Łańcuch 3 → 2, Sprężyna 1 → 1)
- „MISSING n PART”: `n = Σ max(potrzeba − posiadane, 0)`
- bilans orientacyjny (Wahadło I): 1 Dusza = +40 s co ≥ 20 s (ofiary) przy odpływie 20 s → ok. +20 s netto na ofiarę; części starczą na Wahadło (5) + Zapadnię (4), test daje ≈ 505 s życia.

## Parametry
| Parametr | Wartość | Gdzie | Modyfikowany przez perki? |
| --- | --- | --- | --- |
| nest_slots | 4 | Balance | tak (technicznie; zwykle nie) |
| start_nests | 2 (ROBOCZE, test #1) | Balance | tak |
| queue_size | 1 | Balance | tak |
| victim_interval_s | 20 s | Balance | tak |
| soul_sand_value | 40 s | Balance | tak |
| refund_ratio | 0.5 | Balance | tak |
| trap_durability_bonus | 0 | Balance | tak |
| start_parts | chain 4, rusty_spring 1 | Balance (pole nie-stat) | nie |
| base_durability | Wahadło 5, Zapadnia 4 | TrapDef (`data/traps/`) | przez `trap_durability_bonus` |
| operate_time | Wahadło 2.0 s, Zapadnia 1.5 s | TrapDef | nie |
| soul_yield / blood_yield | 1/4, 1/3 | TrapDef | przez `yield_mult` schematu |
| sand_yield | 0 | TrapDef | nie |
| parts, sand_cost, durability_bonus, yield_mult | np. Wahadło I: 2 chain + 1 spring, 20 s | SchematicDef (`data/schematics/`, Projektant) | nie |

Wszystkie ROBOCZE.

## Zdarzenia i sygnały
| Nazwa | Ładunek | Kiedy | Kto słucha |
| --- | --- | --- | --- |
| souls_changed / blood_changed | int | każde przypisanie `Run.souls/blood` | HUD |
| scars_changed | int | każde przypisanie `Meta.scars` | HUD |
| parts_changed | – | zmiana `Run.parts` | Budowa |
| nest_changed | nest_id: int | budowa, ofiara wchodzi, dźwignia, koniec odnowienia, zepsucie, rozbiórka, reset | Gniazda |
| trap_built | nest_id, schematic_id | po budowie | UI, (M6 Konstruktor) |
| trap_broken | nest_id | trwałość → 0 | UI (`*Used`) |
| trap_dismantled | nest_id, refund: Dictionary | po rozbiórce | UI |
| build_opened / build_closed | nest_id / – | okno Budowy | ekran 07 |
| queue_changed | – | ofiara przyszła / weszła / reset | kolejka drzwi |
| victim_died | victim_id, nest_id | Wyrok | plamy krwi, (M3 nastrój demona) |
| soul_sold | sand_gained: float | sprzedaż Duszy | UI |

## Interakcje
- Klepsydra: `push_pause(&"build")`, `spend_sand(…, &"build")`, `add_sand(…, &"sell_soul")`; systemy nie tykają w pauzie ani po `life_ended`.
- Perki (M5): `start_nests`, `queue_size`, `victim_interval_s`, `soul_sand_value`, `refund_ratio`, `trap_durability_bonus`.
- Automatyzacja (M6): Kat = `admit` + `pull_lever`; Konstruktor = `request_build`; Kolejka = `admit_auto`/`admit`.
- `Settings.blood_full`: logika nie zależy od niego; plamy, rozbryzg i `*Used` w wersji ograniczonej – Grafik.

## Przypadki brzegowe
- Piasek = koszt budowy → odmowa `no_sand` (nie samobójstwo). Piasek dochodzi do 0 w pauzie Budowy (np. F2) → `life_ended` od razu; budowa/sprzedaż/dźwignia odmawiają.
- Okno Budowy otwarte, a życie się kończy → okno zostaje do `close_build()`/`TrapSystem.reset()` (M5).
- Zepsuta pułapka z ofiarą – niemożliwe (ofiara ginie przed zużyciem).
- Rozbiórka z ofiarą w środku → odmowa.
- Pełna kolejka → licznik stoi; po zwolnieniu miejsca następna ofiara po pełnym `victim_interval_s`.
- Brak schematów w `data/schematics/` → lista Budowy pusta (gra działa).

## Potrzeby UI (dla Grafika)
- Budowa (07): `TrapSystem.available_schematics()`, `missing_parts(id)` (n do „MISSING n PART”), `build_cost(id)`, `max_durability_for(id)`, `ResolveSystem`/`TrapDef` wydajność, `build_block_reason(nest, id)` → `tr("BUILD_BLOCK_" + reason.to_upper())`.
- Gniazdo: `NestState` (`unlocked`, `trap()`, `durability/max_durability`, `broken` → `sprite_used`, `has_victim()`, `cooldown`), `ResolveSystem.can_pull`, `TrapSystem.can_dismantle`.
- Kolejka: `Run.queue[i].look` (0 twarz, 1 maska, 2 worek), `VictimSystem.queue_capacity()`, `time_to_next()`.
- DEMON: `DemonShop.can_sell_soul()`, `soul_price()`, `sell_soul()`.

## Testy
- [x] dane: Wahadło/Zapadnia/części się wczytują, `_validate` puste (`test_data_defs`)
- [x] DB: ładowanie, sortowanie, `register/reload` (`test_db`)
- [x] budowa: części + piasek, „MISSING 1 PART” po Wahadle dla Zapadni, powody blokady, `sand == koszt` odmowa, pauza okna (`test_trap_build`)
- [x] zużycie: N użyć → `broken`, `trap_broken` raz, `sprite_used`; odnowienie blokuje dźwignię (`test_trap_wear`)
- [x] rozbiórka: `ceili` (P-020), zepsuta/sprawna, nie z ofiarą, pętla traci części (`test_trap_dismantle`)
- [x] ofiary: pierwsza od razu, tempo, pauza, pełna kolejka, `admit`, determinizm wyglądu (`test_victims`)
- [x] Wyrok + sklep: Dusze/Krew, `victim_died(id, nest)`, `sand_yield × yield_mult`, +40 s, modyfikator (`test_verdict_and_shop`)
- [x] AC: symulacja z tikiem 0,25 s > 180 s bez `life_ended` (≈ 505 s) (`test_survive_3min`)
- [ ] krew ograniczona: 0 węzłów w `Decals` – test sceny Grafika

## Otwarte pytania
- Naprawa pułapki częściami (KONCEPT §7 krok 5) – zrobiona w M6: `TrapSystem.repair` (intencja gracza i etap 4), spec `automation.md`.
- Zsyp części demona – M4/M6 (Q5).
