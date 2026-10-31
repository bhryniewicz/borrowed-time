# Ekran: Piwnica – gniazda, kolejka, plamy, zakładki (`cellar`, M2)
Źródło: KONCEPT §5 (Wyrok), §7, STYL §3.6–3.7, §7 „Pułapki”, §8 „06”, §9, plansza 06, docs/mechaniki/trap_verdict.md, API.md
Pauza: nie (Budowa – nakładka `build_screen.md`)
Skrypty: `scripts/ui/cellar.gd`, `scripts/ui/nest_view.gd`, `scripts/ui/pattern_rect.gd`, `scripts/ui/ui_util.gd`. Układ `cellar.tscn` bez zmian – wszystkie nowe węzły dokładane w kodzie jako dzieci istniejących.

## Gniazdo (`Scene/Nests/NestN` + dziecko `NestView`)
| Stan | Type | Durability | Okno 100×86 | TrapName / pasek | Ramka 2 px |
| --- | --- | --- | --- | --- | --- |
| zablokowane | `NEST_LOCKED` | – | kreskowanie ASH na VOID-2 + `NEST_UNLOCK` | – | VOID-2 |
| puste | `NEST_EMPTY` | – | `NEST_BUILD_HINT`; klik → `TrapSystem.open_build` | – | brak |
| pułapka | `KIND_VERDICT` | `x / N` | sprite ×3 (idle; po 1. użyciu lub zepsuta `sprite_used` – **tylko krew pełna**), ofiara ×2 | `name_key`, pasek x/N | wg typu: Wyrok ASH-LIGHT, Próba SAND, Ruletka BLOOD |
| z ofiarą, gotowa | – | – | przycisk `NEST_PULL` (DangerButton); klik w okno też ciągnie | – | – |
| odnowienie | – | – | `NEST_COOLDOWN` | – | – |
| bez ofiary | – | – | `NEST_ADMIT_HINT` (kolejka niepusta, klik → `admit`) / przycisk `NEST_DISMANTLE` (2 kliknięcia: `NEST_DISMANTLE_CONFIRM`) | – | – |
| zepsuta | – | `0 / N` | `NEST_BROKEN` + `NEST_DISMANTLE` (od razu) | – | – |
| wybór gniazda | – | – | – | – | BONE (kilka wolnych gniazd po kliknięciu ofiary) |
| Próba z ofiarą, gotowa (M3) | `KIND_TRIAL` | – | przycisk `NEST_TRIAL_OPEN` („OSĄDŹ”, domyślny BLOOD); klik w okno/przycisk → `ResolveSystem.open_trial` (gdy `can_pull_trial` i `can_open_trial`) – ekran `trial_screen.md` | – | SAND |

**Tabliczka grzechu w gnieździe (M3, D-016):** nad ofiarą (y 12 okna, wyśrodkowana na ofierze) `UiUtil.sin_plate(tr(sin_def(v).name_key), is_sin_match)` – zwykła VOID-2 + ramka ASH-LIGHT, SIN MATCH BLOOD + obrys ALARM. Puste gniazdo, które może przyjąć ofiarę: podgląd `NEST_SIN_MATCH` (obrys i tekst ALARM) u góry okna, gdy `ResolveSystem.would_sin_match(id, ofiara)` – ofiara = wybierana w trybie wyboru albo pierwsza w kolejce. Przy śmierci tabliczka znika razem z ofiarą.

## Kolejka przy drzwiach (`Scene/DoorQueue`)
Tytuł `DOOR_QUEUE` % [`Run.queue.size()`, `VictimSystem.queue_capacity()`]; ofiary `TextureButton` ×2 (`victim` / `victimMask` / `victimBag` wg `look` z `Run.queue`); `QUEUE_NEXT` z `VictimSystem.time_to_next()`. Klik → `admit_auto(i)`; -1 i kilka gniazd → tryb wyboru.
**M3:** pod każdą ofiarą tabliczka grzechu (nachodzi na nogi, y 42–53 panelu); obrys ALARM, gdy ofiara pasuje grzechem do gniazda, które może ją przyjąć (`would_sin_match` dla `admittable_nests()`). Gdy pełne nazwy się nie mieszczą (140 px) – 3 litery + tooltip z pełną nazwą.

## Śmierć (Wyrok) i plamy
- `Events.victim_died(victim_id, nest_id)` → `NestView.play_death()`: krew pełna – rozbryzg `CPUParticles2D` (kwadraty 2 px BLOOD) + wstrząs okna 1 px (bez przy `reduce_motion`); ograniczona – ofiara znika w wyciemnieniu VOID. Potem odświeżenie (`*Used` tylko przy krwi pełnej).
- Plama: losowanie przez `Rng` (stain1–3, obrót 0/90/180/270, odbicie, miejsce w pasie podłogi pod gniazdem), Sprite2D ×3 w `Scene/Decals`. Zapis plam w `_stains`; węzły powstają tylko przy `Settings.blood_full`; `Settings.changed` przebudowuje `Decals` (ograniczona → 0 węzłów). Nowe życie (`last_change_reason == &"start_life"`) czyści plamy.
- F4 (debug): przełącza `Settings.blood_full` + `save_settings()`; napis `DEBUG_BLOOD_FULL/LIMITED` w prawym górnym rogu sceny.

## Prawy panel
- Liczniki na `Events.souls_changed` / `blood_changed` / `scars_changed` (Q-003 zamknięte).
- PUŁAPKI: lista `available_schematics()` (ikona, nazwa, ikony części z liczbą – brak = ALARM, koszt `0:20`), przycisk → `open_build(first_empty_nest())`, wyłączony bez wolnego gniazda.
- DEMON: `SELL_SOUL`, `SELL_SOUL_PRICE`, przycisk `+0:40` → `DemonShop.sell_soul()` (wyłączony przy `!can_sell_soul()`).
- KOPERTY: wyszarzone (VOID, tekst ASH-LIGHT) do M4. POMOCNICY (od M3): Ocaleni i pomocnicy – `survivors.md`.
- Dymek demona i nastrój (M3): `cellar_demon.md`. HELPERS x / n: `survivors.md`.
- Wyskakujące `+40 S` (BONE, sprzedaż) i `-20 S` (ALARM, budowa) obok czasu, 1 px w górę co 0,05 s.

## Zrzuty / testy
`tests/scenes/m2_kill_shot.tscn`, `m2_limited_shot.tscn`, `m2_demon_shot.tscn`; GUT `tests/unit/test_cellar_blood.gd` (AC krwi).

## Brakujące API
- Q-006: sygnał początku życia (`Events.life_started`) – czyszczenie plam opiera się dziś na `Hourglass.last_change_reason`.
