# API systemów gry (kontrakt dla UI)

Właściciel: Mechanik. Grafik bierze stąd nazwy sygnałów, właściwości i metod do UI. UI tylko czyta stan i woła metody-intencje (`TrapSystem.request_build(...)` itd.). Status: `planned` / `implemented`.

## Events (`scripts/autoload/events.gd`)
| Sygnał | Parametry | Opis | Status |
| --- | --- | --- | --- |
| sand_changed | sand: float | każda zmiana wartości piasku (upływ co klatkę) i start życia | implemented (M1) |
| pause_changed | paused: bool | pierwsza pauza na stosie / zdjęta ostatnia | implemented |
| time_mult_changed | mult: float | zmiana rejestru mnożników tempa: `add_time_mult`, `remove_time_mult` (istniejącego), wygaśnięcie, `start_life` z niepustym rejestrem; `mult` = `Hourglass.time_mult()` po zmianie. Odliczanie co klatkę czytaj z `longest_time_mult_remaining()` (np. przy `sand_changed`) | implemented (M4, Q-031) |
| alarm_started / alarm_ended | – | raz przy przejściu poniżej `Run.stat(&"alarm_threshold")` / raz przy powrocie ≥ progu | implemented (M1) |
| souls_changed | souls: int | każde przypisanie `Run.souls` (Q-003) | implemented (M2) |
| blood_changed | blood: int | każde przypisanie `Run.blood` (Q-003) | implemented (M2) |
| scars_changed | scars: int | każde przypisanie `Meta.scars` (Q-003) | implemented (M2) |
| parts_changed | – | zmiana `Run.parts` (budowa, rozbiórka, reset); stan czytaj z `Run.parts` / `Run.part_count()` | implemented (M2) |
| nest_changed | nest_id: int | zmiana stanu gniazda: budowa, ofiara weszła, dźwignia, koniec odnowienia, zepsucie, rozbiórka, reset życia | implemented (M2) |
| trap_built | nest_id: int, schematic_id: StringName | po udanej budowie | implemented (M2) |
| trap_broken | nest_id: int | trwałość doszła do 0 → pułapka zepsuta (`sprite_used`) | implemented (M2) |
| trap_dismantled | nest_id: int, refund: Dictionary | po rozbiórce; `refund` = {part_id: ilość} (bez zer) | implemented (M2) |
| build_opened | nest_id: int | otwarte okno Budowy (pauza `&"build"` już na stosie) | implemented (M2) |
| build_closed | – | zamknięte okno Budowy | implemented (M2) |
| queue_changed | – | ofiara przyszła / weszła do gniazda / reset; stan w `Run.queue` | implemented (M2) |
| victim_died | victim_id: StringName, nest_id: int | ofiara zginęła w gnieździe – Wyrok albo Próba (Dusze/Krew już dodane) | implemented (M2; M3 też Próba) |
| soul_sold | sand_gained: float | sprzedana Dusza (piasek już dodany) | implemented (M2) |
| victim_survived | victim_id: StringName, nest_id: int | Próba: ofiara przeżyła; Ocalały już w `Run.survivors` (`survivor_added` wcześniej) | implemented (M3) |
| trial_opened | nest_id: int | otwarte okno Próby (pauza `&"trial"` już na stosie) | implemented (M3) |
| trial_closed | nest_id: int | zamknięte okno Próby (pauza zdjęta); także przy `life_ended` i nowym życiu | implemented (M3) |
| trial_changed | nest_id: int | HELP/HINDER zmieniło szansę – odśwież `trial_chance` | implemented (M3) |
| trial_resolved | nest_id: int, victim_id: StringName, survived: bool, chance: float | wynik Próby (po `victim_died`/`victim_survived`, przed `trap_broken`); `chance` = szansa, z którą rzucono | implemented (M3) |
| survivor_added | survivor_id: StringName | nowy Ocalały w `Run.survivors` | implemented (M3) |
| conversion_progressed | survivor_id: StringName, progress: int, required: int | krok nawrócenia | implemented (M3) |
| helper_joined | survivor_id: StringName, helper_id: StringName | Ocalały przeszedł do `Run.helpers` jako Kat/Spowiednik | implemented (M3) |
| class_choice_opened | survivor_id: StringName | otwarte okno wyboru Kat/Spowiednik (`ConversionSystem.open_choice`; pauza `&"convert"` już na stosie) – Q-022 | implemented (M3) |
| class_choice_closed | – | zamknięte okno wyboru (pauza zdjęta): `close_choice`, `choose_class`, `life_ended`, nowe życie – Q-022 | implemented (M3) |
| demon_mood_changed | mood: float | nastrój −1 (HUNGRY) … +1 (INTRIGUED); też w `Run.reset_life()` (0) | implemented (M3) |
| demon_spoke | line_key: String | kwestia do dymka: UI pokazuje `tr(line_key)` (klucze `DEMON_<ZDARZENIE>_<n>`) | implemented (M3) |
| life_ended | – | piasek doszedł do 0 (także w pauzie przez wydatek/F2); raz na życie; zamyka otwartą Budowę (`build_closed`); LifeSystem rozlicza życie (`life_settled`) | implemented (M1; M5 rozliczenie) |
| life_started | – | po pełnej sekwencji nowego życia (`LifeSystem.start_new_life()`); także raz po starcie gry (odroczone) – Q-006 | implemented (M2) |
| envelope_opened | envelope_id: StringName, card_count: int | Koperta otwarta (pauza `&"envelope"` już na stosie); `card_count` kart zakrytych | implemented (M4) |
| envelope_closed | envelope_id: StringName | Koperta zamknięta (pauza zdjęta): `close()`, `life_ended`, nowe życie | implemented (M4) |
| card_drawn | card_id: StringName, index: int | karta odkryta (`index` w Kopercie), już w Kronice; efekt INSTANT/PERMANENT albo ręka – zaraz po sygnale | implemented (M4) |
| card_lost | card_id: StringName | karta HAND przy pełnej ręce – przepada (zostaje w Kronice) | implemented (M4) |
| card_used | card_id: StringName, slot: int | karta z ręki użyta (efekt zadziałał) | implemented (M4) |
| card_discarded | card_id: StringName, slot: int | karta z ręki odrzucona | implemented (M4) |
| hand_changed | – | zmiana `Run.hand` (dodanie, użycie, odrzucenie, `reset_life`) | implemented (M4) |
| chronicle_changed | card_id: StringName | nowa karta w Kronice (`Meta.chronicle`) | implemented (M4) |
| schematic_unlocked | schematic_id: StringName | schemat odblokowany na stałe (`Meta.schematics`) | implemented (M4) |
| key_unlocked | key_id: StringName | klucz zapisany (`Meta.keys`) | implemented (M4) |
| pact_changed | forced_trial_kills: int | Pakt: ile następnych Prób skończy się śmiercią (także 0 po zużyciu i w `reset_life`) | implemented (M4) |
| life_settled | summary: Dictionary | rozliczenie życia gotowe (zaraz po `life_ended`; naliczenie raz na życie – po ożywieniu F1 kolejna śmierć emituje ponownie to samo podsumowanie; Meta i plik zapisu już zaktualizowane). `summary` = `LifeSystem.last_settlement` – **sygnał do pokazania ekranu 09** | implemented (M5) |
| perk_bought | perk_id: StringName | kupiono perk (Blizny odjęte, `Meta.perks`, zapis); działa od następnego życia | implemented (M5) |
| years_changed | years: int | każde przypisanie `Meta.years` | implemented (M5) |
| meta_loaded | – | Meta wczytana z pliku albo wyzerowana (brak/uszkodzony plik, debug reset F10) – UI odświeża Blizny/Lata/drzewko | implemented (M5) |
| trap_hit | nest_id: int | moment uderzenia pułapki: śmierć ofiary (Wyrok albo Próba), **tuż przed** `victim_died` – punkt pod animację uderzenia / `executioner_execute` (Q-009, Q-017) | implemented (M6) |
| helper_acted | helper_id: StringName, action: StringName, nest_id: int | pomocnik (`Run.helpers[i].id`) wykonał akcję: `&"pull"` (dźwignia Wyroku), `&"admit"` (ofiara z kolejki do Próby), `&"lead"` (przejął Próbę z ofiarą), `&"convert"` (rozmowa z Ocalałym; `nest_id` = -1) | implemented (M6) |
| helper_state_changed | helper_id: StringName, state: StringName | `&"working"` / `&"idle"` (brak Krwi albo piasek w alarmie – D-053); stan dzieli cała klasa | implemented (M6) |
| upkeep_paid | kind: StringName, amount: float | zapłacone utrzymanie: `&"blood"` (Kat, 1 Krew) / `&"sand"` (Spowiednik, 1 s) | implemented (M6) |
| imbalance_changed | state: StringName | nierównowaga pomocników: `&""`, `&"bored"` (za dużo Katów: Dusze tańsze), `&"angry"` (za dużo Spowiedników: więcej Przekleństw) | implemented (M6) |
| automation_unlocked | stage: int | etap 4–7 dostępny od tego życia (przy starcie życia, tylko nowe względem poprzedniego; nie przy pierwszym starcie procesu) | implemented (M6) |
| workshop_toggled | enabled: bool | gracz włączył/wyłączył Warsztat (`AutomationSystem.set_workshop_enabled`), tylko przy faktycznej zmianie | implemented (M6) |
| trap_repaired | nest_id: int | naprawa (gracz albo etap 4) – pełna trwałość | implemented (M6) |
| part_crafted | part_id: StringName | Warsztat wyrobił 1 część (Krew już odjęta) | implemented (M6) |
| chute_dropped | part_id: StringName, count: int | zsyp demona zrzucił części (już w `Run.parts`) | implemented (M6) |
| auto_build_changed | nest_id: int, schematic_id: StringName | zmiana celu Konstruktora (`&""` = brak) | implemented (M6) |
| blood_spent | amount: int, reason: StringName | Krew wydana przez `Run.spend_blood` (Q-044): `&"hinder"`, `&"envelope"`, `&"upkeep"`, `&"craft"`; `blood_changed` leci osobno | implemented (M7) |
| gamble_opened | kind: StringName, context: Dictionary | okno hazardu otwarte (pauza `&"gamble"` już na stosie): `&"roulette"` (`{"nest_id"}`), `&"demon_game"`, `&"last_chance"` (`{}`) | implemented (M7) |
| gamble_closed | kind: StringName | okno zamknięte (piasek rozliczony, pauza zdjęta) | implemented (M7) |
| bet_placed | kind, stake: float, option: Variant, chance: float, mult: float | stawka przyjęta; `kind` jw. albo `&"trial_bet"`; `option` = naboje / punkt wypłaty (int), strona (`&"survives"`/`&"dies"`), nagroda (`&"scars"`/`&"sand"`); chance/mult = liczby pokazane w UI | implemented (M7) |
| bet_resolved | kind, won: bool, outcome: Dictionary | wynik **przed** rozliczeniem piasku. Ruletka: `nest_id, option, stake, mult, sand_delta, outcome (&"empty"/&"bullet"/&"cash_out"/&"poison"/id pola Koła), victim (&"died"/&"released"), victim_id, drunk`; Zakład: `nest_id, side, stake, mult, sand_delta, survived`; Gra z Demonem: `stake, mult, sand_delta, outcome, envelope_id, curse_card`; Ostatnia Szansa: `reward, scar_mult, scars_now, sand_delta` | implemented (M7) |
| backfire | amount: float | odbicie: przegrana zabrała tyle s (przy zamknięciu okna) – efekt na klepsydrze | implemented (M7) |
| victim_released | victim_id: StringName, nest_id: int | ofiara przeżyła Ruletkę i odeszła wolna (nie Ocalały) | implemented (M7) |
| vial_drunk | nest_id: int, step: int, alive: bool | Trzy Fiolki: wypita fiolka nr `step` | implemented (M7) |
| trial_bet_changed | nest_id: int | Zakład o Próbę postawiony / wycofany / zamknięty (HELP/HINDER zablokowane, gdy stoi) | implemented (M7) |
| demon_game_offered | expires_s: float | oferta Gry z Demonem (bez pauzy; licznik `GambleSystem.offer_left`) | implemented (M7) |
| demon_game_expired | – | oferta przepadła (czas albo `decline_demon_game`) | implemented (M7) |
| last_chance_available | available: bool | Ostatnia Szansa dostępna (alarm, nieużyta, brak okna) albo już nie – przycisk w HUD | implemented (M7) |
| last_chance_used | won: bool, reward: StringName | Ostatnia Szansa rozstrzygnięta (`Run.last_chance`) | implemented (M7) |
| envelope_card_pending | card_id: StringName, redraws_left: int | Koperta-hazard (Czarna): odkryta karta czeka na PRZYJMIJ / PRZELOSUJ | implemented (M7) |
| black_redraw_used | left: int | zużyto przelosowanie Czarnej Koperty | implemented (M7) |

## Hourglass (`scripts/autoload/hourglass.gd`)
Specyfikacja: `hourglass.md`. **`Hourglass.sand` to jedyne źródło prawdy o piasku** (`Run` nie ma kopii).

| Metoda / właściwość | Parametry / typ | Opis | Status |
| --- | --- | --- | --- |
| sand | float | piasek w sekundach, ≥ 0; tylko do odczytu – zmiana przez metody | implemented |
| last_change_reason | StringName | powód ostatniej zmiany (`&"drain"`, `&"start_life"`, `&"debug"`…) | implemented |
| start_life() | – | sand = `Run.stat(&"start_sand")`, czyści mnożniki czasowe i flagę końca, emituje `sand_changed` | implemented |
| is_life_over() -> bool | – | czy życie nie trwa: padł `life_ended`, porzucone (`stop_life`) albo jeszcze się nie zaczęło (M9: start gry = bez życia, menu) | implemented (M9: stan startowy) |
| stop_life() | – | M9: koniec życia bez `life_ended` (wyjście do menu); gasi alarm (`alarm_ended`) i mnożniki czasowe; pauzy zostają (zdejmą je `reset()` systemów) | implemented (M9) |
| life_time | float | s przeżyte w tym życiu – rośnie tylko, gdy piasek płynie (bez pauz); zeruje `start_life()`; podstawa Blizn i Lat | implemented (M5) |
| add_sand(amount, reason) | amount: float, reason: StringName | dodaje (ujemne zabiera, clamp do 0); ignorowane po końcu życia | implemented |
| spend_sand(amount, reason) -> bool | amount: float, reason: StringName | false gdy amount < 0, amount > sand lub koniec życia; wydanie całości kończy życie | implemented |
| can_afford(amount) -> bool | amount: float | czy `spend_sand` się uda (do wyszarzania cen) | implemented |
| is_alarm() -> bool | – | czy trwa alarm (stan początkowy dla HUD) | implemented |
| push_pause(reason) | reason: StringName | dokłada powód pauzy | implemented |
| pop_pause(reason) | reason: StringName | zdejmuje jeden wpis tego powodu; ostrzeżenie, gdy brak | implemented |
| is_paused() -> bool | – | czy stos pauz niepusty | implemented |
| has_pause(reason) -> bool | reason: StringName | czy na stosie jest dany powód | implemented |
| add_time_mult(source, mult, duration := 0.0) | StringName, float, float | mnożnik tempa od źródła (nadpisuje); duration > 0 wygasa po tylu s czasu gry bez pauz | implemented |
| remove_time_mult(source) | StringName | usuwa mnożnik źródła | implemented |
| has_time_mult(source) -> bool | StringName | | implemented |
| time_mult_remaining(source) -> float | StringName | pozostałe s mnożnika (czas gry bez pauz); 0 = brak źródła albo bez limitu (rozróżnij `has_time_mult`) | implemented (M4, Q-031) |
| time_mult_sources() -> Array[StringName] | – | aktywne źródła (kolejność dodania) | implemented (M4, Q-031) |
| active_time_mults() -> Array[Dictionary] | – | kopia rejestru: `{"source": StringName, "mult": float, "remaining": float}` (`remaining` 0 = bez limitu) | implemented (M4, Q-031) |
| longest_time_mult_remaining() -> float | – | najdłuższy pozostały czas wśród mnożników z limitem (do „×2 · 0:14”); 0 = brak takich | implemented (M4, Q-031) |
| has_unlimited_time_mult() -> bool | – | czy jest mnożnik bez limitu (wtedy bez odliczania) | implemented (M4, Q-031) |
| time_mult() -> float | – | iloczyn mnożników, clamp `[time_mult_min, time_mult_max]` | implemented |
| effective_rate() -> float | – | `sand_rate × time_mult()`, 0 w pauzie/po końcu (do „N S/S”) | implemented |
| debug_add(amount), debug_toggle_pause() | float / – | F1/F2/F3, tylko build debug; F1 wskrzesza po końcu życia | implemented (debug) |

Debug (tylko `OS.is_debug_build()`, `Hourglass._unhandled_input`): **F1** +`debug_sand_step`, **F2** −`debug_sand_step`, **F3** pauza `&"debug"`.

## Run (`scripts/autoload/run.gd`) – staty i modyfikatory
| Metoda / właściwość | Parametry / typ | Opis | Status |
| --- | --- | --- | --- |
| balance | Balance | `res://data/balance.tres` (tylko odczyt, nie zapisywać) | implemented |
| stat(stat_name) -> float | StringName | `clamp((baza + Σadd) × Πmult, min, max)`; nieznany → `push_error` + 0 | implemented |
| has_stat(stat_name) -> bool | StringName | | implemented |
| add_modifier(source, stat_name, add := 0.0, mult := 1.0, duration := 0.0) | StringName, StringName, float, float, float | modyfikator od źródła; duration > 0 wygasa (czas gry bez pauz) | implemented (minimalnie, M5 rozbuduje) |
| remove_source(source) | StringName | usuwa wszystkie modyfikatory źródła | implemented |
| clear_modifiers(), tick_modifiers(delta) | – / float | czyści wszystko (także perki) / tick woła Hourglass | implemented |
| remove_sources_with_prefix(prefix) | String | usuwa źródła zaczynające się od prefiksu (LifeSystem: `"perk:"`) | implemented (M5) |
| modifier_sources() -> Array[StringName] | – | aktywne źródła (diagnostyka, testy) | implemented (M5) |
| PERK_SOURCE_PREFIX | `"perk:"` | źródła perków: `&"perk:<PerkDef.id>"`, przeżywają `reset_life()` | implemented (M5) |
| current_life() -> int | – | `Meta.lives + 1` | implemented |
| reset_life() | – | czyści stan życia i modyfikatory **poza `perk:*`** (bez piasku); części = `Balance.start_parts`, gniazda = `nest_slots` (`start_nests` odblokowane), pusta kolejka | implemented (M2) |
| souls, blood | int | setter emituje `souls_changed`/`blood_changed`; wartość ≥ 0 | implemented (M2) |
| parts | Dictionary {StringName: int} | części gracza; zmieniaj metodami niżej | implemented (M2) |
| part_count(part_id) -> int | StringName | | implemented (M2) |
| add_parts(part_id, count) | StringName, int | dodaje/zabiera (do 0), `parts_changed` | implemented (M2) |
| missing_parts(required) -> int | Dictionary | suma niedoborów | implemented (M2) |
| take_parts(required) -> bool | Dictionary | zabiera wszystko albo nic | implemented (M2) |
| nests | Array[NestState] | gniazda (id = indeks) | implemented (M2) |
| nest(nest_id) -> NestState | int | null poza zakresem | implemented (M2) |
| queue | Array[Dictionary] | ofiary przy drzwiach `{"id": StringName, "look": int, "def": StringName, "sin": StringName}`; look 0 twarz (`victim`), 1 maska (`victimMask`), 2 worek (`victimBag`); `def` = `VictimDef.id` (face/mask/bag), `sin` = `SinDef.id` (tabliczka: `tr(VictimSystem.sin_def(v).name_key)`) | implemented (M2; M3 `def`, `sin`) |
| victim_counter | int | numer ostatniej ofiary w życiu | implemented (M2) |
| survivors | Array[Dictionary] | Ocaleni: słownik ofiary + `"progress": int`; zmienia ConversionSystem | implemented (M3) |
| add_survivor(victim) -> StringName | Dictionary | dodaje Ocalałego (`progress` 0), `survivor_added`; woła ResolveSystem | implemented (M3) |
| survivor_index(survivor_id) -> int | StringName | -1 brak | implemented (M3) |
| helpers | Array[Dictionary] | `{"id", "helper": StringName (HelperDef.id), "sin", "look"}`; licznik HELPERS `helpers.size()` / `ConversionSystem.helper_capacity()` | implemented (M3, bez działania – M6) |
| demon_mood | float | −1…+1; zmienia `DemonShop.shift_mood` | implemented (M3) |
| hand | Array[StringName] | ręka: id kart (`FateCardDef.id`), max `Run.stat(&"hand_size")`; zmienia EnvelopeSystem; `reset_life` czyści (`hand_changed`) | implemented (M4) |
| forced_trial_kills | int | Pakt `NextTrialForceKill`: ile następnych Prób kończy się śmiercią; `reset_life` = 0 (`pact_changed`) | implemented (M4) |
| spend_blood(n, reason) -> bool | int, StringName | **jedyny** punkt wydawania Krwi (Q-044): false (bez zmian) gdy n < 0 albo za mało; `blood_changed` + `blood_spent` | implemented (M7) |
| last_chance | Dictionary | Ostatnia Szansa w tym życiu: `{}` nieużyta albo `{"used", "won", "reward", "scar_mult"}`; `reset_life` czyści | implemented (M7) |
| black_redraws_used | int | zużyte przelosowania Czarnej w tym życiu; `reset_life` = 0 | implemented (M7) |

## Meta (`scripts/autoload/meta.gd`)
| Metoda / właściwość | Opis | Status |
| --- | --- | --- |
| lives: int | liczba **zakończonych** żyć | pole |
| current_life() -> int | `lives + 1` | implemented |
| scars: int | setter emituje `scars_changed` | implemented (M2 sygnał) |
| schematics: Array[StringName] | odkryte schematy (oprócz `starter`) – czyta `TrapSystem.available_schematics()`; przeżywa `start_new_life` (M4: w pamięci procesu, plik w M5) | implemented (M4) |
| keys: Array[StringName], chronicle: Array[StringName] | klucze (M8 działanie) / Kronika: każda wylosowana karta, bez powtórzeń, w kolejności odkrycia | implemented (M4) |
| unlock_schematic(id) -> bool, has_schematic(id) | false gdy już był; `schematic_unlocked` | implemented (M4) |
| add_key(id) -> bool, has_key(id) | false gdy już był; `key_unlocked` | implemented (M4) |
| record_card(id) -> bool, in_chronicle(id) | wpis do Kroniki (false gdy już jest); `chronicle_changed` tylko dla nowej | implemented (M4) |
| to_dict() -> Dictionary, from_dict(d), reset() | serializacja pod `Save` (JSON-owalne: tablice stringów; liczby w `stats` po odczycie są float) / czysty stan | implemented (M4; M5 `kept_helpers`) |
| years: int | setter emituje `years_changed`; może przekroczyć cel (ROBOCZE) | implemented (M5) |
| perks: Array[StringName], owns_perk(id), add_perk(id) -> bool | kupione perki (kolejność zakupu); `add_perk` bez kosztu – kupno tylko `LifeSystem.buy_perk` | implemented (M5) |
| kept_helpers: Array[Dictionary] | pomocnicy do następnego życia `{"helper", "sin", "look"}` (stat `helpers_kept`) | implemented (M5) |
| auto_build: Dictionary[int, StringName] | cele Konstruktora: nest_id → SchematicDef.id; zapisywane (`to_dict` → `"auto_build": {"0": "pendulum_1"}`), przeżywają śmierć; zmienia tylko `AutomationSystem.set_auto_build` | implemented (M6) |
| workshop_enabled: bool | przełącznik Warsztatu (domyślnie `true`); zapisywany (`"workshop_enabled"`, brak klucza w starym zapisie = `true`), przeżywa śmierć; zmienia tylko `AutomationSystem.set_workshop_enabled` | implemented (M6) |
| is_mission_complete() -> bool | `years >= Run.stat(&"years_goal")` (finał – M10) | implemented (M5) |
| stats: Dictionary | `best_life_s` (float), `total_scars` (int/float) – rośnie w `settle_life` | implemented (M5) |

## Rng (`scripts/autoload/rng.gd`)
| Metoda | Opis | Status |
| --- | --- | --- |
| set_seed(value: int), seed_value | seed zapisywany w save | implemented |
| get_state() -> int, set_state(value) | stan generatora (Save trzyma go jako tekst) | implemented (M5) |
| roll(p: float) -> bool | true z prawdopodobieństwem p | implemented |
| randf(), randi_range(a, b) | | implemented |
| pick_weighted(weights: Array) -> int | indeks wg wag, -1 gdy suma ≤ 0 | implemented |
| fx_randf() -> float, fx_randi_range(a, b) -> int, fx_roll(p) -> bool | **strumień kosmetyczny** (P-044): tylko UI/efekty (plamy krwi, rozrzut). Seed pochodny od `seed_value` (ustawiany w `set_seed`), stan nie trafia do `Save`, nie zmienia `get_state()`. Logika gry nigdy z niego nie losuje | implemented (P-044) |

## Settings (`scripts/autoload/settings.gd`)
| Właściwość / metoda / sygnał | Opis | Status |
| --- | --- | --- |
| blood_full: bool | false = krew ograniczona (bez plam, śmierć → wyciemnienie) | implemented |
| reduce_motion: bool, fullscreen: bool, locale: String | ogranicz ruch; pełny ekran (M9); język | implemented (M9: fullscreen) |
| master_volume, music_volume, sfx_volume: float (0..1) | głośności szyn Master / Music / SFX (M9; stary klucz `volume` → `master_volume`) | implemented (M9) |
| set_value(key: StringName, value) | **intencja UI** (M9): zmienia jedno pole z `KEYS`, `apply()`, zapis, `changed`; nieznany klucz = `push_error` | implemented (M9) |
| apply() | głośności na szyny (`AudioBuses`), tryb okna (headless pomija) | implemented (M9) |
| load_settings(), save_settings(), changed, path | `user://settings.cfg` (w testach `user://test_settings.cfg`); NOWA GRA ich nie kasuje | implemented |

## NestState (`scripts/systems/nest_state.gd`, `class_name NestState`) – stan gniazda
Tylko do odczytu dla UI; zmieniają go systemy.

| Pole / metoda | Typ | Opis |
| --- | --- | --- |
| id | int | indeks w `Run.nests` |
| unlocked | bool | false = „LOCKED / +1 NEST” |
| schematic | SchematicDef | null = puste |
| trap() -> TrapDef | | `schematic.trap` albo null (nazwa `name_key`, `sprite_idle`, `sprite_used`, `kind`) |
| durability, max_durability | int | pasek „x/5” |
| broken | bool | zepsuta: rysuj `trap().sprite_used`, czeka na rozbiórkę |
| cooldown | float | s do gotowości dźwigni (odnowienie `operate_time`) |
| victim | Dictionary | {} albo `{"id", "look", "def", "sin"}` |
| trial_help, trial_hinder | int | Próba: liczba HELP/HINDER dla obecnej ofiary (zerowane po rzucie); szansę czytaj tylko z `ResolveSystem.trial_chance` |
| led_by | StringName | M6: id Spowiednika prowadzącego Próbę z obecną ofiarą (`&""` = gracz); zerowane po rozstrzygnięciu i rozbiórce. Czytaj przez `ResolveSystem.is_trial_led` |
| has_trap(), has_victim(), victim_id() | | |
| can_admit() -> bool | | sprawna pułapka bez ofiary |
| is_ready() -> bool | | dźwignia aktywna |

## DB (`scripts/systems/db.gd`, autoload `DB`)
| Metoda | Opis | Status |
| --- | --- | --- |
| trap(id) -> TrapDef, part(id) -> PartDef, schematic(id) -> SchematicDef | null gdy brak | implemented (M2) |
| trap(id), part(id), schematic(id) wyżej; sins/victims/helpers przez get_def(kind, id) -> Resource, has_def(kind, id) | kind = folder w `data/` (`&"traps"`, `&"parts"`, `&"schematics"`, `&"sins"`, `&"victims"`, `&"helpers"`, M4: `&"cards"`, `&"envelopes"`) | implemented (M2) |
| card(id) -> FateCardDef, envelope(id) -> EnvelopeDef | null gdy brak | implemented (M4) |
| perk(id) -> PerkDef, perks_in_branch(branch: int) -> Array[PerkDef] | rodzaj `&"perks"` (`data/perks/`); gałąź = `PerkDef.Branch`, posortowane po tier, potem id | implemented (M5) |
| all(kind) -> Array | wszystkie, posortowane po id | implemented (M2) |
| register(kind, res), reload() | testy: fixtures / powrót do `data/` | implemented (M2) |

## TrapSystem (`scripts/systems/trap_system.gd`, autoload `TrapSystem`)
| Metoda / właściwość | Parametry | Opis | Status |
| --- | --- | --- | --- |
| available_schematics() -> Array[SchematicDef] | – | lista Budowy: `starter` albo w `Meta.schematics`, po id | implemented (M2) |
| is_schematic_available(schematic_id) -> bool | StringName | | implemented (M2) |
| missing_parts(schematic_id) -> int | StringName | n do „MISSING n PART” (0 = ok, -1 = nieznany) | implemented (M2) |
| build_cost(schematic_id) -> float | StringName | koszt w s piasku `sand_cost × Run.stat(&"build_cost_mult")` (-1 nieznany) – **UI ma pokazywać tę wartość, nie `SchematicDef.sand_cost`** | implemented (M2; M5 mnożnik) |
| max_durability_for(schematic_id) -> int | StringName | trwałość po budowie (z perkami) | implemented (M2) |
| build_block_reason(nest_id, schematic_id) -> StringName | int, StringName | `&""` = OK; `locked`, `occupied`, `unknown_schematic`, `missing_parts`, `no_sand` (stałe `BUILD_OK`, `BLOCK_*`); tekst: `tr("BUILD_BLOCK_" + reason.to_upper())` | implemented (M2) |
| can_build(nest_id, schematic_id) -> bool | | = powód `&""` (wyszarzanie BUILD) | implemented (M2) |
| request_build(nest_id, schematic_id) -> bool | int, StringName | intencja BUILD: części + piasek; nie zamyka okna | implemented (M2) |
| can_dismantle(nest_id) -> bool, dismantle_refund(nest_id) -> Dictionary | int | podgląd zwrotu: `ceili(ilość × refund_ratio)` na część, bez zer (P-020) | implemented (M2) |
| dismantle(nest_id) -> bool | int | intencja rozbiórki (sprawna/zepsuta, bez ofiary) | implemented (M2) |
| open_build(nest_id) -> bool | int | pauza `&"build"` + `build_opened`; tylko odblokowane puste, jedno okno | implemented (M2) |
| close_build(), is_build_open(), build_nest | – | `pop_pause` + `build_closed`; `build_nest` = -1 gdy zamknięte | implemented (M2) |
| first_empty_nest() -> int | – | dla zakładki TRAPS (Q13); -1 brak | implemented (M2) |
| wear(nest_id), tick(delta) | | wewnętrzne / ResolveSystem | implemented (M2) |
| repair_cost(nest_id) -> Dictionary | int | `{"parts": {part_id: floori(ilość × repair_parts_ratio)} (bez zer), "sand": build_cost × repair_sand_ratio}`; `{}` bez pułapki – cena przycisku REPAIR | implemented (M6) |
| can_repair(nest_id) -> bool | int | zepsuta, części są, `sand > koszt` (naprawa nie kończy życia) | implemented (M6) |
| repair(nest_id) -> bool | int | **intencja REPAIR** (gracz i etap 4): części + `spend_sand(&"repair")`, pełna trwałość, bez pauzy, `trap_repaired` + `nest_changed` | implemented (M6) |
| reset() | – | nowe życie (woła LifeSystem): `close_build()` (`build_closed`, jeśli otwarta) + zdjęcie wszystkich pauz `&"build"` | implemented (M2) |

## VictimSystem (`scripts/systems/victim_system.gd`, autoload `VictimSystem`)
| Metoda / właściwość | Parametry | Opis | Status |
| --- | --- | --- | --- |
| queue_capacity() -> int, is_queue_full() -> bool | – | „DOOR QUEUE n / cap” | implemented (M2) |
| time_to_next() -> float | – | s do następnej ofiary (0 przy pełnej kolejce) | implemented (M2) |
| can_admit(nest_id, queue_index := 0) -> bool | int, int | | implemented (M2) |
| admit(nest_id, queue_index := 0) -> bool | int, int | intencja: ofiara z kolejki do gniazda | implemented (M2) |
| admittable_nests() -> Array[int] | – | gniazda przyjmujące ofiarę (podświetlenie) | implemented (M2) |
| admit_auto(queue_index := 0) -> int | int | klik w ofiarę: jedyne wolne gniazdo → nest_id; -1 = brak lub wybór | implemented (M2) |
| victim_def(victim) -> VictimDef | Dictionary | typ ofiary (null bez danych) | implemented (M3) |
| sin_def(victim) -> SinDef | Dictionary | grzech ofiary – tabliczka `tr(sin_def(v).name_key)` (zawsze widoczna, D-016) | implemented (M3) |
| make_victim(victim_id) -> Dictionary | StringName | nowa ofiara: `VictimDef` i `SinDef` losowane `Rng` wg `spawn_weight` | implemented (M3) |
| spawn_victim() -> bool, start_life(), tick(delta), spawn_timer, LOOKS | | wewnętrzne / LifeSystem / testy | implemented (M2) |
| upcoming_sins() -> Array[StringName] | – | grzechy następnych ofiar (jeszcze przed drzwiami), w kolejności przyjścia; długość `Run.stat(&"sin_preview_count")` (0 bez perka → pusta). Odśwież przy `queue_changed` / `life_started` | implemented (M5) |

## ResolveSystem (`scripts/systems/resolve_system.gd`, autoload `ResolveSystem`)
| Metoda | Parametry | Opis | Status |
| --- | --- | --- | --- |
| can_pull(nest_id) -> bool | int | dźwignia **Wyroku** aktywna (bez zmian z M2 – dla Próby `can_pull_trial`) | implemented (M2) |
| verdict_yield(nest_id) -> Dictionary | int | `{"souls": int, "blood": int, "sand": float}` za śmierć w gnieździe; z ofiarą w środku uwzględnia `VictimDef.*_mult` i SIN MATCH Krwi; bez ofiary = `schematic_yield` | implemented (M2; M3 ofiara/SIN MATCH) |
| schematic_yield(schematic_id) -> Dictionary | StringName | podgląd przed budową, ta sama reguła co `verdict_yield` (`round(TrapDef.*_yield × yield_mult)`); nieznany = zera – Q-005 | implemented (M2) |
| pull_lever(nest_id) -> bool | int | intencja dźwigni. Wyrok (`can_pull`): śmierć, nagrody, `victim_died`, zużycie. Próba (`can_pull_trial`): rzut `Rng.roll(trial_chance)` → śmierć (`victim_died`) albo Ocalały (`survivor_added`, `victim_survived`), potem `trial_resolved`, zużycie 1 trwałości (każdy PULL), zerowanie HELP/HINDER. Okno Próby zostaje otwarte z wynikiem | implemented (M2; M3 Próba) |
| sin_of(nest_id) -> StringName | int | grzech ofiary w gnieździe (`&""` brak) | implemented (M3) |
| is_sin_match(nest_id) -> bool | int | SIN MATCH: grzech ofiary = `TrapDef.sin_bonus` (obrys ALARM) | implemented (M3) |
| would_sin_match(nest_id, victim) -> bool | int, Dictionary | podgląd SIN MATCH dla ofiary z kolejki (podświetlenie gniazd) | implemented (M3) |
| is_trial_nest(nest_id) -> bool | int | gniazdo z Próbą (ramka SAND) | implemented (M3) |
| can_pull_trial(nest_id) -> bool | int | dźwignia Próby gotowa (ofiara, sprawna, po odnowieniu) – w Piwnicy klik = `open_trial` | implemented (M3) |
| trial_chance(nest_id) -> float | int | **jedyna** szansa przeżycia 0..1 (UI i rzut): `clamp(base_survival + SIN MATCH(SURVIVAL)·sin_match_survival + help·trial_help_bonus − hinder·trial_hinder_bonus [+ confessor_survival_bonus, gdy prowadzi Spowiednik – M6], trial_chance_min, trial_chance_max)`; 0 poza Próbą; **M4: 0 przy aktywnym Pakcie** (`Run.forced_trial_kills > 0`, bez dolnej granicy) | implemented (M3; M4 Pakt) |
| trial_chance_percent(nest_id) -> int | int | `roundi(trial_chance × 100)` – do napisu „40%” | implemented (M3) |
| trial_help_cost() -> float, trial_hinder_cost() -> int | – | ceny przycisków HELP (s piasku) / HINDER (Krew) | implemented (M3) |
| can_trial_help(nest_id), trial_help(nest_id) -> bool | int | HELP: `spend_sand(cost, &"trial_help")`, +bonus; blokada na max, bez ofiary, gdy `sand <= cost` (pomoc nie kończy życia); M4: blokada przy Pakcie | implemented (M3) |
| can_trial_hinder(nest_id), trial_hinder(nest_id) -> bool | int | HINDER: `Run.spend_blood(cost, &"hinder")`, −bonus; blokada na min, gdy Krwi < cost; M7: HELP i HINDER zablokowane, gdy stoi Zakład o Próbę | implemented (M3; M7) |
| trial_outcomes(nest_id) -> Dictionary | int | panel OUTCOMES: `{"dies": verdict_yield, "survives": &"survivor", "chance": float}` | implemented (M3) |
| can_open_trial(nest_id), open_trial(nest_id) -> bool | int | okno Próby: `push_pause(&"trial")` + `trial_opened`; tylko Próba z ofiarą, jedno okno. **M6 (D-051): Próba prowadzona przez Spowiednika (`is_trial_led`) – bez pauzy, piasek leci** | implemented (M3; M6 D-051) |
| close_trial(), is_trial_open(), trial_nest | – | `pop_pause` (tylko gdy okno pauzowało) + `trial_closed`; `trial_nest` = -1 gdy zamknięte | implemented (M3) |
| is_trial_led(nest_id) -> bool | int | M6: Próbę z ofiarą prowadzi Spowiednik (`NestState.led_by`) – UI: „piasek leci”, szansa ma `+confessor_survival_bonus` (już w `trial_chance`); rozstrzyga zawsze gracz | implemented (M6) |
| reset() | – | nowe życie (LifeSystem): zamyka okna Próby i Ruletki **bez rozliczenia**, zdejmuje pauzy `&"trial"` | implemented (M3; M7) |

**M7 – Zakład o Próbę** (spec `gamble.md`; w oknie Próby, panel PLACE A BET). Strony: `BET_SURVIVES` = `&"survives"`, `BET_DIES` = `&"dies"`. Blokady: `BLOCK_CLOSED`, `BLOCK_BET_PLACED`, `BLOCK_PACT`, `BLOCK_OPTION`, `BLOCK_NO_ODDS` + `GambleMath.BLOCK_*`; tekst `tr("GAMBLE_BLOCK_" + reason.to_upper())`.

| Metoda / właściwość | Parametry | Opis | Status |
| --- | --- | --- | --- |
| trial_bet_odds(nest_id, side) -> Dictionary | int, StringName | `{"chance", "mult", "ev"}`: chance = `trial_chance` / `1 − trial_chance`, mult = `floor2((1 − trial_bet_edge) / chance)` – **liczby do UI i rozliczenia**; `{}` zła strona | implemented (M7) |
| trial_bet_block_reason(nest_id, side, stake) -> StringName, can_place_trial_bet(…) -> bool | int, StringName, float | `&""` = można postawić | implemented (M7) |
| place_trial_bet(nest_id, side, stake) -> bool | int, StringName, float | intencja: stawka zarezerwowana; HELP/HINDER/Pakt zablokowane; Próba Spowiednika → pauza `&"gamble"` | implemented (M7) |
| cancel_trial_bet() -> bool, has_trial_bet() -> bool | – | wycofanie przed rzutem (bez kosztu) / czy zakład stoi przed rzutem | implemented (M7) |
| trial_bet: Dictionary | – | `{}` albo `{nest_id, side, stake, chance, mult, paused, resolved, won}` | implemented (M7) |
| close_trial() | – | M7: rozlicza zakład po rzucie (piasek `stake × mult − stake`, przegrana → `backfire`, może zabić), bez rzutu – wycofuje | implemented (M7) |

**M7 – Ruletka** (`TrapDef.Kind.ROULETTE`; Bęben/Fiolki/Koło). `pull_lever` zwraca false – w Piwnicy klik w gotową Ruletkę = `open_roulette`. Wyniki `OUT_EMPTY`, `OUT_BULLET`, `OUT_CASH_OUT`, `OUT_POISON` (Koło: id pola). Blokady `BLOCK_CLOSED`, `BLOCK_SPUN`, `BLOCK_OPTION` + `GambleMath.BLOCK_*`.

| Metoda / właściwość | Parametry | Opis | Status |
| --- | --- | --- | --- |
| is_roulette_nest(nest_id) -> bool | int | gniazdo z Ruletką (ramka BLOOD) | implemented (M7) |
| roulette_options(nest_id) -> Array[int] | int | Bęben: liczby naboi `[1, 3, 5]`; Fiolki: punkty wypłaty `[1, 2]`; Koło: `[0]` | implemented (M7) |
| roulette_odds(nest_id, option) -> Dictionary | int, int | **jedyne źródło dla UI i rzutu**: `{"chance" (wygrana), "mult" (wygranej; Koło: najwyższy), "ev", "outcomes": [{id, kind (GambleOutcome.Kind), label_key, chance, mult}]}`; `{}` zła opcja | implemented (M7) |
| vials_survive_chance(t, drinks) -> float (static), vials_mult(drinks) -> float | TrapDef, int / int | Fiolki: szansa przeżycia `drinks` fiolek / mnożnik wypłaty po nich | implemented (M7) |
| vials_next_chance(nest_id) -> float | int | Q-053 Fiolki: szansa, że ofiara przeżyje PIJ DALEJ (`roulette_drink`: fiolki do następnego punktu wypłaty) w trwającej serii; ta sama liczba, z którą rzuca system; 0 = brak serii w tym gnieździe / nie można pić | implemented (M7) |
| vials_next_mult(nest_id) -> float | int | Q-053 Fiolki: mnożnik wypłaty w punkcie po PIJ DALEJ (`vials_mult(vials_next_round(...))`); 0 = brak serii | implemented (M7) |
| vial_chance(t, drunk), vials_chance_between(t, from, to) -> float; vials_next_round(t, drunk) -> int (static) | TrapDef, int | szansa jednej fiolki po `drunk` wypitych / iloczyn od `from` do `to` / następny punkt wypłaty (brak → najwyższy) | implemented (M7) |
| can_open_roulette(nest_id), open_roulette(nest_id) -> bool | int | okno: pauza `&"gamble"`, `gamble_opened(&"roulette", {"nest_id"})`; Ruletka gotowa z ofiarą, brak okna Próby/Ruletki | implemented (M7) |
| roulette_block_reason(option, stake) -> StringName, can_roulette_spin(…) -> bool | int, float | `&""` = można | implemented (M7) |
| roulette_spin(option, stake) -> bool | int, float | intencja: `bet_placed`, rzut (Bęben/Koło – od razu `bet_resolved`; Fiolki – pierwsza fiolka), skutki dla ofiary, zużycie | implemented (M7) |
| can_roulette_drink(), roulette_drink() -> bool | – | Fiolki: następna fiolka (`vial_drunk`) | implemented (M7) |
| can_roulette_cash_out(), roulette_cash_out() -> bool | – | Fiolki: wypłata po wypitych (punkt z `roulette_rounds`) | implemented (M7) |
| close_roulette() | – | rozlicza piasek, `pop_pause`, `gamble_closed`; Fiolki w trakcie = wypłata | implemented (M7) |
| is_roulette_open(), roulette_nest: int, roulette: Dictionary | – | stan okna; `roulette` = `{}` przed rzutem albo `{option, stake, chance, mult, drunk, done, won, paid_mult, outcome, victim}` | implemented (M7) |

## LifeSystem (`scripts/systems/life_system.gd`, autoload `LifeSystem`)
| Metoda | Opis | Status |
| --- | --- | --- |
| start_new_life() | jedyna sekwencja nowego życia (start gry: z `GameFlow` – dopiero z menu; bez `GameFlow` i w testach – odroczone przy starcie): `apply_perks()` → `Run.reset_life()` → `Hourglass.start_life()` → `TrapSystem.reset()` → `ResolveSystem.reset()` → `ConversionSystem.reset()` → `EnvelopeSystem.reset()` (M4; szukany jako `/root/EnvelopeSystem`) → pomocnicy z `Meta.kept_helpers` (id `kept_<n>`) → `HelperSystem.reset()` → `AutomationSystem.reset()` (M6; szukane jako `/root/...`) → `GambleSystem.reset()` (M7, `/root/GambleSystem`) → `VictimSystem.start_life()` → `Events.life_started`. **Przycisk BEGIN LIFE N** (N = `Meta.current_life()`) | implemented (M2; M5 perki) |
| settle_life() -> Dictionary | rozliczenie raz na życie (woła `life_ended`; kolejne wywołania zwracają to samo, po ożywieniu F1 ponowna emisja `life_settled` bez naliczenia); `life_settled` + `Save.save_game()` | implemented (M5) |
| is_settled() -> bool | między życiami (rozliczone, `Hourglass.is_life_over()`, nowe jeszcze nie zaczęte; false po ożywieniu F1) – wtedy wolno kupować perki | implemented (M5) |
| last_settlement: Dictionary | `life`, `seconds`, `minutes`, `scars_from_time`, `scar_mult`, `bonuses: Array[{id, key, scars}]` (key → `tr()`), `min_applied`, `scars_gained`, `scars_before`, `scars_after`, `years_gained`, `years_before`, `years_after`, `years_goal`, `kills`, `saved`, `converted`, `helpers_kept`, `last_chance_used`; M7: `last_chance` (`{}` albo `{used, won, reward, scar_mult}`), `scars_before_last_chance` (Blizny przed mnożnikiem Ostatniej Szansy; `scars_gained` już po) | implemented (M5; M7) |
| life_counts: Dictionary | liczniki bieżącego życia `kills`, `saved`, `converted`, `broken` | implemented (M5) |
| perk_state(perk_id) -> PerkState | `OWNED` (BLOOD/ALARM, „OWNED”), `AVAILABLE` (następny, stać), `TOO_EXPENSIVE` (następny, za mało Blizn), `LOCKED` (brak poprzedniego tieru / nieznany), `COMING_SOON` (KEYS, GAMBLE III) | implemented (M5) |
| can_buy_perk(perk_id) -> bool, buy_perk(perk_id) -> bool | intencja kupna: **gdy nie trwa życie** (`not is_life_active()`: między życiami albo w menu, M9) i `AVAILABLE`; Blizny −, `Meta.add_perk`, `grants_schematics`, `perk_bought`, zapis | implemented (M5; M9 menu) |
| is_life_active() -> bool | M9: życie trwa (`not Hourglass.is_life_over()`) | implemented (M9) |
| abandon_life() -> bool | M9 (P-057): wyjście do menu w trakcie życia – `Hourglass.stop_life()`, bez `life_ended`, bez Blizn/Lat/`Meta.lives`; `Events.life_abandoned`. false, gdy życie już się skończyło | implemented (M9) |
| perk_def(id) -> PerkDef, perks_in_branch(branch) -> Array[PerkDef] | skróty do DB (drzewko: 7 kolumn `PerkDef.Branch`, 3 wiersze tier) | implemented (M5) |
| apply_perks() | nakłada modyfikatory kupionych perków (źródła `perk:<id>`, bez wygasania) | implemented (M5, wewnętrzne) |
| BONUS_FIRST_CONVERT, BONUS_FLAWLESS | id premii w `bonuses` | implemented (M5) |
| scar_breakdown() -> Dictionary | rozbicie Blizn, gdyby życie skończyło się teraz: `seconds, minutes, scar_mult, scars_from_time, bonuses, min_applied, total` (ta sama reguła co `settle_life`) | implemented (M7) |
| preview_scars() -> int | M7: Blizny tego życia teraz (stawka Ostatniej Szansy, bez jej mnożnika) | implemented (M7) |

## DemonShop (`scripts/systems/demon_shop.gd`, autoload `DemonShop`)
| Metoda | Opis | Status |
| --- | --- | --- |
| soul_price() -> float | s piasku za Duszę (`Run.stat(&"soul_sand_value")`) | implemented (M2) |
| can_sell_soul() -> bool | Dusze > 0 i życie trwa | implemented (M2) |
| sell_soul() -> bool | intencja SELL A SOUL | implemented (M2) |
| mood() -> float | `Run.demon_mood` (−1 HUNGRY … +1 INTRIGUED) – pasek nastroju | implemented (M3) |
| mood_key() -> String | `MOOD_HUNGRY` (< 0), `MOOD_INTRIGUED` (> 0), `""` (0) | implemented (M3) |
| shift_mood(delta) | clamp −1…1, `demon_mood_changed` | implemented (M3, wewnętrzne) |
| react_kill(sin_match, trial := false), react_spare() | zabicie: −`mood_step` + dymek SIN_MATCH (dopasowanie) albo KILL (Próba); ocalenie: +`mood_step` + SPARE. Woła ResolveSystem | implemented (M3, wewnętrzne) |
| say(event) -> bool, line_count(event) -> int | `demon_spoke` z losową (`Rng`) kwestią `DEMON_<EVENT>_<n>`; zdarzenia `SAY_KILL`, `SAY_SPARE`, `SAY_SIN_MATCH`, `SAY_CONVERT` (to ostatnie po `helper_joined`); M6: `SAY_BORED`, `SAY_ANGRY` (zmiana nierównowagi, HelperSystem) | implemented (M3; M6) |

## ConversionSystem (`scripts/systems/conversion_system.gd`, autoload `ConversionSystem`, D-017)
Ocalałych dodaje ResolveSystem (`Run.add_survivor`). M3: bez ucieczki/sabotażu i działania pomocników (M6).

| Metoda | Parametry | Opis | Status |
| --- | --- | --- | --- |
| required_steps_for(victim) -> int | Dictionary | ta sama reguła dla dowolnej ofiary (słownik z `Run.queue`/gniazda): `max(conversion_steps + VictimDef.convert_extra_steps, 1)`; podgląd „nawrócenie 0 / n” w OUTCOMES przed rzutem – Q-022 | implemented (M3) |
| required_steps(survivor_id) -> int | StringName | `required_steps_for(Ocalały)` (0 = nieznany) | implemented (M3) |
| progress(survivor_id) -> int | StringName | pasek „conversion n / required” | implemented (M3) |
| step_cost() -> float | – | s piasku za rozmowę | implemented (M3) |
| can_convert_step(survivor_id), convert_step(survivor_id) -> bool | StringName | intencja rozmowy: `spend_sand(step_cost, &"conversion")`, +1, `conversion_progressed`; blokada przy pełnym pasku i `sand <= cost` | implemented (M3) |
| is_ready(survivor_id) -> bool | StringName | pełny pasek → okno wyboru klasy | implemented (M3) |
| suggested_class(survivor_id) -> StringName | StringName | podpowiedź z `SinDef.helper_class` (`&"executioner"`/`&"confessor"`) | implemented (M3) |
| helper_capacity() -> int, has_free_helper_slot() -> bool | – | „HELPERS x / n” (`helper_slots`) | implemented (M3) |
| can_choose_class(survivor_id, helper_id), choose_class(survivor_id, helper_id) -> bool | StringName, StringName | Ocalały → `Run.helpers`, `helper_joined`; pełny pasek, klasa z `data/helpers/`, wolne miejsce; zamyka okno wyboru (`close_choice`) | implemented (M3) |
| open_choice(survivor_id) -> bool | StringName | otwiera okno wyboru klasy: `push_pause(&"convert")` + `class_choice_opened`; tylko gdy `is_ready`, życie trwa i żadne okno wyboru nie jest otwarte – Q-022 | implemented (M3) |
| close_choice(), is_choice_open() -> bool, choice_survivor | – | `pop_pause(&"convert")` + `class_choice_closed` (bez okna nic nie robi); `choice_survivor` = `&""` gdy zamknięte. Zamyka też `life_ended` | implemented (M3) |
| reset() | – | nowe życie (`LifeSystem.start_new_life`): zamyka okno, zdejmuje wszystkie pauzy `&"convert"` | implemented (M3) |

## EnvelopeSystem (`scripts/systems/envelope_system.gd`, autoload `EnvelopeSystem`, Q5 M4)
Specyfikacja: `envelopes.md`. Dane: `EnvelopeDef` (`data/envelopes/`), `FateCardDef` (`data/cards/`). Wpis autoloadu w `project.godot` dodaje Reżyser (po `ConversionSystem`).

| Metoda / właściwość | Parametry | Opis | Status |
| --- | --- | --- | --- |
| available_envelopes() -> Array[EnvelopeDef] | – | oferta (bez EVENT): najpierw za Krew, potem za piasek, rosnąco po cenie, potem id | implemented (M4) |
| envelope_def(id) -> EnvelopeDef, card_def(id) -> FateCardDef | StringName | dane do UI (`name_key`, `desc_key`, `sprite`, `price_type`, `card_count` / `type`, `rarity`, `timing`, `icon`) | implemented (M4) |
| price(envelope_id) -> float | StringName | `price × envelope_cost_mult`, Krew zaokrąglona w górę; EVENT 0; -1 nieznana | implemented (M4) |
| rarity_chances(envelope_id) -> Array[float] | StringName | **szanse rzadkości 1..7 do UI** (7 wartości, suma 1; zera = pusta pula); te same, z których losujemy | implemented (M4) |
| card_pool(envelope_id) -> Array[FateCardDef] | StringName | karty możliwe w Kopercie (dozwolone, bez redundantnych) – np. podgląd zawartości | implemented (M4) |
| FateCardDef.envelopes: Array[StringName], FateCardDef.fits_envelope(envelope_id) -> bool | StringName | Q-051: wyłączność karty – puste = każda Koperta wg `allowed_types`; niepuste = tylko wymienione Koperty. Uwzględnione w `EnvelopeDef.allows`, więc w `card_pool`, `rarity_chances`, `guaranteed_chances`, `card_chances`, `outcome_chances`, `expected_sand` i losowaniu | implemented (M7) |
| buy_block_reason(envelope_id) -> StringName | StringName | `&""` OK; `unknown`, `life_over`, `open`, `empty`, `event_only`, `no_blood`, `no_sand` (stałe `BLOCK_*`); tekst `tr("ENVELOPE_BLOCK_" + reason.to_upper())` | implemented (M4) |
| can_buy(envelope_id) -> bool, buy(envelope_id) -> bool | StringName | intencja kupna: płaci i otwiera (`envelope_opened`); piasek wymaga `sand > cena` | implemented (M4) |
| open(envelope_id) -> bool | StringName | darmowe otwarcie (zdarzenia, Lakowa `wax`) – te same blokady bez ceny | implemented (M4) |
| is_open() -> bool, current_envelope: StringName, pending_count() -> int, revealed: Array[StringName] | – | stan nakładki: id otwartej (`&""` brak), ile zakrytych, odkryte po kolei | implemented (M4) |
| next_rarity() -> int, is_next_rare() -> bool | – | zapowiedź: rzadkość następnej zakrytej (0 brak) / czy `>= card_rare_threshold` | implemented (M4) |
| reveal_next() -> StringName | – | intencja odkrycia: Kronika → `card_drawn` → efekt / ręka (`hand_changed`) / `card_lost`; `&""` gdy nic | implemented (M4) |
| close() | – | intencja zamknięcia: odkrywa resztę, `pop_pause`, `envelope_closed` | implemented (M4) |
| hand_capacity() -> int, hand_card(slot) -> FateCardDef | – / int | sloty ręki (`hand_size`) / karta w slocie (null pusty) | implemented (M4) |
| use_block_reason(slot) -> StringName, can_use_card(slot) -> bool | int | `&""` OK; `empty_slot`, `life_over`, `queue_full`, `cannot_apply`; tekst `tr("CARD_BLOCK_" + reason.to_upper())` | implemented (M4) |
| use_card(slot) -> bool | int | intencja użycia (`card_used`, `hand_changed`); nieudana zostaje na ręce | implemented (M4) |
| discard_card(slot) -> bool | int | intencja odrzucenia (`card_discarded`, `hand_changed`) | implemented (M4) |
| draw_card(envelope_id) -> StringName | StringName | jedno losowanie bez skutków (testy, automatyzacja) | implemented (M4) |
| card_weights(bucket: Array[FateCardDef]) -> Array[float] | Array | wagi kart w obrębie jednej rzadkości: Przekleństwa × `Run.stat(&"curse_weight_mult")`, reszta 1 (szansa karty w rzadkości = waga / suma); `rarity_chances` bez zmian | implemented (M5) |
| reset() | – | nowe życie (LifeSystem): zamyka bez odkrywania, zdejmuje pauzy `&"envelope"` | implemented (M4) |
| price(envelope_id) (M7) | StringName | SAND z `EnvelopeDef.price_ratio > 0`: `price_ratio × start_sand × envelope_cost_mult` (Czarna, D-068) | implemented (M7) |
| awaiting_card: StringName | – | Koperta-hazard (`EnvelopeDef.gamble`, Czarna): odkryta karta czeka na decyzję (`&""` brak); `reveal_next` czeka, pauza `&"gamble"` zamiast `&"envelope"` | implemented (M7) |
| accept_card() -> bool | – | PRZYJMIJ: karta działa (efekt / ręka) | implemented (M7) |
| can_redraw(), redraw_card() -> bool, redraws_left() -> int | – | PRZELOSUJ: karta przepada bez efektu (zostaje w Kronice), nowa z tej samej puli i szans; limit `black_redraws` na życie (`black_redraw_used`). **Płatne** (decyzja autora 2026-10-27): `Hourglass.spend_sand(redraw_cost(), &"black_redraw")` | implemented (M7) |
| redraw_block_reason() -> StringName | – | `&""` = można; kolejność `no_card`, `life_over`, `no_redraw`, `empty`, `no_sand` (piasek ≤ koszt). Tekst `tr("ENVELOPE_BLOCK_" + reason.to_upper())`. Stałe `BLOCK_NO_CARD`, `BLOCK_NO_REDRAW`, `REDRAW_SAND_REASON` | implemented (M7) |
| redraw_cost() -> float, redraw_cost_for(envelope_id) -> float | – / StringName | koszt jednego przelosowania (pełne s) w otwartej Kopercie (0 = brak) / w danej: max(`black_redraw_cost_ratio` × cena, podłoga uczciwości) – pokazać na przycisku PRZELOSUJ | implemented (M7) |
| expected_sand_with_redraw(envelope_id) -> float | StringName | EV piasku przy optymalnej strategii z pozostałymi `redraws_left()` (koszty wliczone); bez przelosowań = `expected_sand`. Zawsze ≤ max((1 − `black_redraw_edge`) × cena, `expected_sand`) | implemented (M7) |
| redraw_threshold(envelope_id, k) -> float, redraw_value(values, cost, k) (static) | StringName, int | strategia optymalna: przelosuj kartę o `sand_value()` < progu (k pozostałych) / DP V_k = E[max(v, V_(k−1) − koszt)] | implemented (M7) |
| outcome_chances(envelope_id) -> Dictionary | StringName | `{"good", "bad"}` – szansa karty Przekleństwa (Czarna: „DOBRA / ZŁA”) | implemented (M7) |
| expected_sand(envelope_id) -> float | StringName | wartość oczekiwana piasku z jednego losowania (Σ p × `CardEffect.sand_value()`) | implemented (M7) |
| card_chances(envelope_id) -> Dictionary | StringName | `{card_id: p}` jednego losowania (suma 1) | implemented (M7) |
| guaranteed_chances(envelope_id) -> Array[float] | StringName | szanse rzadkości karty gwarantowanej (ostatniej) przy `EnvelopeDef.guaranteed_rarity` (Lakowa: 7 → Legendarna); zera = brak gwarancji | implemented (M7) |

`life_ended` zamyka otwartą Kopertę (zakryte karty przepadają).

## Save (`scripts/autoload/save.gd`, autoload `Save`)
Specyfikacja: `between_lives.md`. Plik `user://save.json` (`TEST_PATH` = `user://test_save.json` pod GUT): `{"version": 1, "meta": Meta.to_dict(), "rng_seed": int, "rng_state": "<int>"}`.

| Metoda / właściwość | Opis | Status |
| --- | --- | --- |
| save_game() -> bool | zapis atomowy (`.tmp` → podmiana); woła go LifeSystem po rozliczeniu i zakupie perka, Save przy `NOTIFICATION_WM_CLOSE_REQUEST` | implemented (M5) |
| load_game() -> bool | przy starcie gry; brak/uszkodzony plik → czysta Meta (uszkodzony → `<path>.bad`); wersja nowsza → false, `read_only` | implemented (M5) |
| migrate(d) -> Dictionary (static) | wersja 0 (sama Meta bez `version`) → 1 | implemented (M5) |
| path, FORMAT_VERSION, PATH, TEST_PATH, last_error, read_only | | implemented (M5) |
| delete_save() | usuwa plik | implemented (M5) |
| debug_reset() | **F10 w buildzie debug**: Meta.reset → zapis → `meta_loaded` → `LifeSystem.start_new_life()` | implemented (M5) |
| is_running_tests() -> bool (static) | czy proces to GUT | implemented (M5) |

## HelperSystem (`scripts/systems/helper_system.gd`, autoload `HelperSystem`, M6 – spec `helpers.md`)
Pomocnicy działają sami (tick, gdy piasek płynie) i wołają te same intencje co gracz. UI tylko czyta.
| Metoda / stała | Parametry | Opis | Status |
| --- | --- | --- | --- |
| EXECUTIONER, CONFESSOR | StringName | `&"executioner"`, `&"confessor"` (HelperDef.id) | implemented (M6) |
| STATE_WORKING, STATE_IDLE | StringName | stany pomocnika | implemented (M6) |
| ACT_PULL, ACT_ADMIT, ACT_LEAD, ACT_CONVERT | StringName | akcje w `helper_acted` | implemented (M6) |
| IMBALANCE_NONE, IMBALANCE_BORED, IMBALANCE_ANGRY | StringName | `&""`, `&"bored"`, `&"angry"` | implemented (M6) |
| count(helper_class) -> int | StringName | pomocnicy klasy w `Run.helpers` | implemented (M6) |
| helper_state(helper_id) -> StringName, class_state(helper_class) -> StringName | StringName | `working` / `idle` (szary pomocnik, ikonka braku Krwi/piasku); `&""` = nie ma takiego | implemented (M6) |
| action_interval(helper_class) -> float | StringName | s między akcjami (`executioner_action_s` / `confessor_action_s`) | implemented (M6) |
| upkeep_per_min(helper_class) -> float | StringName | utrzymanie 1 pomocnika: `HelperDef.upkeep_per_min × helper_upkeep_mult` (Krew albo s piasku wg `HelperDef.upkeep_type`) | implemented (M6) |
| total_upkeep() -> Dictionary | – | `{"blood": float, "sand": float}` na minutę – napis w HUD („−4 KREW/MIN”, „−6 S/MIN”) | implemented (M6) |
| imbalance() -> StringName, imbalance_for(executioners, confessors) -> StringName | –, int, int | obecna nierównowaga / reguła (podgląd w oknie wyboru klasy) | implemented (M6) |
| tick(delta), reset() | float / – | wewnętrzne (`_process`) / nowe życie (LifeSystem) | implemented (M6) |

## AutomationSystem (`scripts/systems/automation_system.gd`, autoload `AutomationSystem`, M6 – spec `automation.md`)
| Metoda / stała | Parametry | Opis | Status |
| --- | --- | --- | --- |
| STAGE_MANUAL … STAGE_QUEUE, STAGE_COUNT | int | 1 Ręcznie, 2 Kat, 3 Spowiednik, 4 Mechanik, 5 Warsztat, 6 Konstruktor, 7 Kolejka; `STAGE_COUNT` = 7 | implemented (M6) |
| STAGE_STATS | Dictionary | etap 4, 6, 7 → stat Balance (`automation_repair`, `automation_build`, `automation_queue`); M8: etap 5 = `WORKSHOP_KEY` (`Meta.has_key(&"workshop")`) | implemented (M6, zmiana M8) |
| is_stage_unlocked(stage) -> bool | int | **jedyne** źródło odblokowania (panel etapów, systemy); M8: etap 5 tylko Kluczem do Warsztatu | implemented (M6) |
| unlocked_stages() -> Array[int] | – | odblokowane etapy rosnąco | implemented (M6) |
| set_auto_build(nest_id, schematic_id) -> bool | int, StringName | **intencja** wyboru celu Konstruktora (`&""` czyści); false: złe gniazdo / schemat niedostępny; zapis w `Meta.auto_build`. Pierwsza ręczna budowa w gnieździe bez celu (gdy etap 6 odblokowany) ustawia cel sama | implemented (M6) |
| auto_build_target(nest_id) -> StringName | int | cel gniazda (`&""` = brak) | implemented (M6) |
| craft_cost(part_id) -> int, can_craft(part_id) -> bool | StringName | Krew za 1 sztukę (`PartDef.craft_blood`, -1 = nie do wyrobienia); można: etap 5, Krew ≥ koszt | implemented (M6) |
| craft_part(part_id) -> bool | StringName | **intencja** wyrobu (gracz w Warsztacie i automat): Krew −= koszt, +1 część, `part_crafted` | implemented (M6) |
| workshop_target() -> StringName, time_to_craft() -> float | – | co Warsztat wyrobi teraz (`&""` = nic; bez celu Konstruktora/napraw tylko części znanych schematów – decyzja 2026-10-27) / s do wyrobu (-1 = etap zablokowany) | implemented (M6, zmiana M7) |
| known_schematic_parts() -> Dictionary | – | {part_id: true} – części używane przez `TrapSystem.available_schematics()` (startowe + `Meta.schematics`) | implemented (M7) |
| set_workshop_enabled(enabled) | bool | **intencja** przełącznika Warsztatu (panel AUTOMATYZACJA): wyłączony automat nie wyrabia, licznik stoi (`time_to_craft` zamrożony); ręczny `craft_part` działa dalej; zapis w `Meta.workshop_enabled`; `workshop_toggled` przy zmianie. Działa też przy zablokowanym etapie 5 | implemented (M6) |
| is_workshop_enabled() -> bool | – | stan przełącznika (odblokowanie etapu osobno: `is_stage_unlocked(STAGE_WORKSHOP)`) | implemented (M6) |
| time_to_chute() -> float | – | s do zrzutu zsypu (licznik w HUD) | implemented (M6) |
| chute_parts() -> Array[PartDef], chute_chance(part_id) -> float | –, StringName | części w zsypie i szansa 0..1 na zrzut (uczciwe szanse w UI – ta sama waga co losowanie) | implemented (M6) |
| drop_chute() -> StringName | – | zrzut teraz (woła tick co `chute_interval_s`) | implemented (M6, wewnętrzne/testy) |
| tick(delta), reset() | float / – | wewnętrzne (`_process`; kolejność: zsyp → Warsztat → naprawa → Konstruktor → Kolejka) / nowe życie (LifeSystem) | implemented (M6) |

## GambleMath (`scripts/systems/gamble_math.gd`, `class_name GambleMath`, statyczne, M7 – spec `gamble.md`)
| Metoda / stała | Opis | Status |
| --- | --- | --- |
| PAUSE | `&"gamble"` – jeden powód pauzy hazardu (D-066) | implemented (M7) |
| stake_min() / stake_max() / stake_step() -> float | `min(gamble_stake_min, floor(piasek))` / `floor(piasek × gamble_stake_max_ratio)` / `gamble_stake_step` – suwak stawki | implemented (M7) |
| clamp_stake(stake) -> float, stake_block_reason(stake) -> StringName | `BLOCK_OK` `&""`, `BLOCK_LIFE_OVER`, `BLOCK_STAKE_LOW`, `BLOCK_STAKE_HIGH`, `BLOCK_NO_SAND`; tekst `tr("GAMBLE_BLOCK_" + reason.to_upper())` | implemented (M7) |
| floor2(x), payout_mult(chance, edge), table_mult(fair, edge) -> float | mnożniki (w dół do 0,01) | implemented (M7) |
| sand_delta(stake, mult) -> float | `stake × mult − stake` (kwota do napisu „+57 s” / „−20 s”) | implemented (M7) |
| settle(stake, mult, reason) -> float | rozliczenie piasku (wewnętrzne; `backfire` przy przegranej; po końcu życia nic) | implemented (M7) |

## GambleSystem (`scripts/systems/gamble_system.gd`, autoload `GambleSystem`, M7 – spec `gamble.md`)
Wpis autoloadu w `project.godot` dodaje Reżyser (po `AutomationSystem`). Inne systemy nie odwołują się do niego po nazwie. Kinds: `KIND_DEMON_GAME` = `&"demon_game"`, `KIND_LAST_CHANCE` = `&"last_chance"`; nagrody `REWARD_SCARS` = `&"scars"`, `REWARD_SAND` = `&"sand"`. Blokady: `BLOCK_CLOSED`, `BLOCK_NO_OFFER`, `BLOCK_OPEN`, `BLOCK_PLAYED`, `BLOCK_USED`, `BLOCK_NO_ALARM`, `BLOCK_OPTION`, `BLOCK_NO_TABLE`, `BLOCK_WINDOW_OPEN` = `&"window_open"` (klucz `GAMBLE_BLOCK_WINDOW_OPEN`) + `GambleMath.BLOCK_*`.

| Metoda / właściwość | Parametry | Opis | Status |
| --- | --- | --- | --- |
| has_offer() -> bool, offer_left: float, offers_this_life: int | – | oferta Gry z Demonem czeka (s czasu gry do wygaśnięcia) | implemented (M7) |
| demon_game_odds() -> Dictionary | – | `{"chance", "mult" (najwyższy), "ev", "outcomes": [{id, kind, label_key, chance, mult}]}` – tabela Kości Demona z marżą | implemented (M7) |
| any_decision_window_open() -> bool | – | **wspólna bramka hazardu**: otwarta Budowa, Próba, Ruletka, Koperta, wybór klasy albo okno GambleSystem | implemented (M7) |
| other_window_open() -> bool | – | jak wyżej, bez okna GambleSystem (źródło powodu `window_open`) | implemented (M7) |
| demon_offer_block_reason() -> StringName, can_open_demon_game() -> bool | – | czy da się przyjąć ofertę: `life_over`, `no_offer`, `open` (okno GambleSystem), `window_open` (inne okno), `no_table`; `&""` = OK. Oferta wisi dalej mimo blokady | implemented (M7) |
| open_demon_game() -> bool, decline_demon_game() -> bool | – | przyjęcie oferty (false przy blokadzie `demon_offer_block_reason`) (pauza `&"gamble"`) / odrzucenie (`demon_game_expired`) | implemented (M7) |
| demon_game_block_reason(stake) -> StringName, play_demon_game(stake) -> bool | float | rzut Kością (`bet_resolved`); piasek, Przekleństwo i Lakowa przy `close()` | implemented (M7) |
| last_chance_block_reason() -> StringName, can_last_chance() -> bool | – | kolejność: `life_over`, `used`, `open` (okno GambleSystem), `window_open` (inne okno decyzji), `no_alarm`; `last_chance_available` odświeżane też przy otwarciu/zamknięciu każdego okna | implemented (M7) |
| last_chance_odds() -> Dictionary | – | `{"chance", "scars_now", "scars_win", "scars_lose", "sand_win", "win_scar_mult", "loss_scar_mult", "ev"}` | implemented (M7) |
| open_last_chance() -> bool, play_last_chance(reward) -> bool | – / StringName | okno (pauza) / rzut; wynik w `Run.last_chance` (mnożnik Blizn przy `settle_life`), `last_chance_used` | implemented (M7) |
| close(), is_open() -> bool, open_kind: StringName, result: Dictionary | – | zamknięcie z rozliczeniem; `result` = `{}` przed rzutem | implemented (M7) |
| tick(delta), reset() | float / – | czas gry (oferty; `_process` poza pauzą) / nowe życie (bez rozliczenia) | implemented (M7) |

## Rooms (`scripts/systems/rooms.gd`, `class_name Rooms`, statyczne, M8 – spec `rooms.md`)
| Metoda / stała | Parametry | Opis | Status |
| --- | --- | --- | --- |
| WORKSHOP, CHAPEL, TRIAL_ROOM, ARCHIVE; ROOMS | StringName; Array | id pomieszczenia = id klucza; kolejność zakładki POMIESZCZENIA | implemented (M8) |
| is_room(id), is_unlocked(id) -> bool | StringName | otwarte ⇔ `Meta.has_key(id)` | implemented (M8) |
| name_key(id), desc_key(id) -> String | StringName | `ROOM_<ID>`, `ROOM_<ID>_DESC` | implemented (M8) |
| key_sources(id) -> Array[Dictionary] | StringName | `{kind: &"perk"/&"card", id, name_key}` – napis „SKĄD KLUCZ” | implemented (M8) |
| trial_room_rows() -> Array[Dictionary] | – | Sala Prób: `{trap_id, sin_id, chance, sin_match}` dla każdej Próby × grzech; bez klucza `[]` | implemented (M8) |
| queue_trial_preview() -> Array[Dictionary] | – | `{victim_id, sin_id, nest_id, trap_id, chance, sin_match}` ofiary z kolejki × zbudowane Próby; bez klucza `[]` | implemented (M8) |

## SacrificeSystem (`scripts/systems/sacrifice_system.gd`, `class_name SacrificeSystem`, statyczne, M8 – spec `rooms.md`)
| Metoda / stała | Parametry | Opis | Status |
| --- | --- | --- | --- |
| PAUSE | `&"sacrifice"` | powód pauzy okna Pokoju | implemented (M8) |
| BLOCK_OK, BLOCK_UNKNOWN, BLOCK_LOCKED, BLOCK_TAKEN, BLOCK_LIFE_OVER, BLOCK_BUSY | StringName | `&""`, `unknown`, `locked`, `taken`, `life_over`, `busy`; tekst `SACRIFICE_BLOCK_<WIELKIE>` | implemented (M8) |
| parts() -> Array[SacrificeDef], part(id) | –, StringName | części po `order` | implemented (M8) |
| is_unlocked() -> bool | – | Klucz do Kaplicy | implemented (M8) |
| taken() -> Array[StringName], is_taken(id) | –, StringName | oddane w tym życiu (`Run.sacrificed`) | implemented (M8) |
| sand_for(id) -> float | StringName | s piasku z oddania teraz – ta sama liczba trafia do klepsydry | implemented (M8) |
| penalty_of(id) -> Dictionary | StringName | `{stat, add, mult, before, after}` – `after` = `Run.stat` po karze (do przycisku przed decyzją) | implemented (M8) |
| block_reason(id) -> StringName, can_sacrifice(id) -> bool | StringName | jw. | implemented (M8) |
| sacrifice(id) -> bool | StringName | **intencja**: piasek + kara do końca życia, `part_sacrificed`, `sacrifice_changed` | implemented (M8) |
| open_room() -> bool, close_room(), is_room_open() -> bool | – | okno Pokoju z pauzą `&"sacrifice"`, `sacrifice_room_toggled` | implemented (M8) |

`SacrificeDef` (`data/sacrifice/`): `id`, `name_key`, `desc_key`, `penalty_key`, `order`, `sand_ratio`, `penalty_stat`, `penalty_add`, `penalty_mult`, `icon` (krew pełna), `icon_reduced` (opatrunek), `icon_for(blood_full) -> Texture2D`, `source()`.

## M8: dopiski do istniejących systemów
| Element | Opis | Status |
| --- | --- | --- |
| Events.part_sacrificed(part_id: StringName, sand: float) | oddano część (piasek i kara już działają) | implemented (M8) |
| Events.sacrifice_changed | lista oddanych części zmieniona (oddanie / nowe życie) | implemented (M8) |
| Events.sacrifice_room_toggled(open: bool) | okno Pokoju otwarte / zamknięte | implemented (M8) |
| Run.sacrificed: Array[StringName] | części oddane w tym życiu; kary: źródła `sacrifice:<id>` | implemented (M8) |
| ResolveSystem.base_trial_chance(trap_id, sin_id, led_by_confessor := false) -> float, base_trial_chance_for(trap: TrapDef, …) | szansa Próby przed HELP/HINDER (te same składniki co `trial_chance`; Pakt = 0) | implemented (M8) |
| ResolveSystem.is_survival_match(trap_id, sin_id), is_survival_match_for(trap, sin_id) -> bool | SIN MATCH przeżycia | implemented (M8) |
| LifeSystem.PerkState.KEY_OWNED | perk z samymi kluczami, które gracz już ma (np. z karty): niekupowalny, liczy się jak posiadany dla tieru | implemented (M8) |
| LifeSystem.perk_extras(parent_id) -> Array[PerkDef], DB.perk_extras(parent_id) | odnogi spoza siatki (`PerkDef.requires_perk`); `perks_in_branch` ich nie zwraca | implemented (M8) |
| PerkDef.grants_keys: Array[StringName], PerkDef.requires_perk: StringName, is_extra() | klucze nadawane przy zakupie; odnoga drzewka | implemented (M8) |
| DB.sacrifice(id) -> SacrificeDef; DB.KINDS + `&"sacrifice"` | rejestr części ciała | implemented (M8) |

## M9: Szlif – przepływ gry, ustawienia, dźwięk, samouczki (spec `game_flow.md`, `audio.md`, `tutorial.md`)
Autoloady `Audio`, `GameFlow` (po `Settings`) i `TutorialSystem` (po `GambleSystem`) – wpis w `project.godot` robi Reżyser. Skrypty działają też bez wpisu (testy tworzą instancje).

### Events (M9)
| Sygnał | Ładunek | Kiedy | Status |
| --- | --- | --- | --- |
| flow_state_changed | state: StringName | `GameFlow`: `&"menu"`, `&"intro"`, `&"life"`, `&"between_lives"` – UI zmienia scenę | implemented (M9) |
| life_abandoned | – | `LifeSystem.abandon_life()` (wyjście do menu w trakcie życia) | implemented (M9) |
| pause_menu_toggled | open: bool | `GameFlow.open_pause_menu()` (true) / `close_pause_menu()` (false) – także samo przy `quit_to_menu`, `new_game`, `quit_game`, `life_started`, `life_ended`, `life_abandoned`; UI chowa menu pauzy na false | implemented (M9, Q-065) |
| tutorial_shown | tutorial_id: StringName, text_key: String | dymek do pokazania (`tr(text_key)`); pauza `&"tutorial"`, gdy trwa życie | implemented (M9) |
| tutorial_closed | tutorial_id: StringName | dymek zamknięty (dismiss / skip_all / porzucenie) | implemented (M9) |

### GameFlow (`scripts/autoload/game_flow.gd`, autoload `GameFlow`)
| Metoda / stała | Opis | Status |
| --- | --- | --- |
| state() -> StringName; STATE_MENU / STATE_INTRO / STATE_LIFE / STATE_BETWEEN | bieżący stan przepływu | implemented (M9) |
| is_in_life() -> bool | stan life i piasek płynie | implemented (M9) |
| has_save() -> bool | jest plik zapisu → KONTYNUUJ aktywne | implemented (M9) |
| new_game_needs_confirm() -> bool | zapis istnieje → okno `MENU_CONFIRM_NEW_*` | implemented (M9) |
| new_game() | po potwierdzeniu: kasuje zapis i Meta (z samouczkami), ustawienia zostają → `intro` | implemented (M9) |
| choose_blood(full: bool) | wybór krwi na ekranie ostrzeżenia (→ `Settings`) | implemented (M9) |
| finish_intro(blood_full: bool) | koniec intro: wybór krwi + start życia | implemented (M9) |
| skip_intro() | POMIŃ: start życia, wybór krwi bez zmian | implemented (M9) |
| continue_game() -> bool | KONTYNUUJ: wczytuje zapis, nowe życie (od `start_sand`); false w trakcie życia | implemented (M9) |
| open_pause_menu() -> bool | **intencja UI** (Esc / przycisk w Piwnicy): pauza `&"menu"` (`PAUSE_MENU_REASON`) + `pause_menu_toggled(true)`; false, gdy życie nie trwa (`not is_in_life()`); już otwarte → true bez drugiej pauzy | implemented (M9, Q-065) |
| close_pause_menu() | **intencja UI** (WRÓĆ / Esc): zdejmuje `&"menu"` + `pause_menu_toggled(false)`; zamknięte → nic. Wołane też samo (patrz `pause_menu_toggled`) | implemented (M9, Q-065) |
| is_pause_menu_open() -> bool | menu pauzy otwarte (pauza `&"menu"` na stosie) | implemented (M9, Q-065) |
| quit_to_menu() | do menu: życie przepada bez Blizn (P-057), zapis Meta → `menu` (też z ekranu 09) | implemented (M9) |
| quit_game() | WYJŚCIE: zapis + `get_tree().quit()` | implemented (M9) |
| MENU_SCENE | `res://scenes/menu/main_menu.tscn` – uruchomienie innej sceny (edytor) = od razu KONTYNUUJ | implemented (M9) |

### TutorialSystem (`scripts/systems/tutorial_system.gd`, autoload `TutorialSystem`)
| Metoda / pole | Opis | Status |
| --- | --- | --- |
| dismiss() | **intencja UI** (przycisk w dymku): oznacza obejrzany, zapis, zdejmuje pauzę, `tutorial_closed`, następny z kolejki | implemented (M9) |
| skip_all(), set_skipped(skipped: bool) | „pomiń samouczki” (`Meta.tutorials_skipped`) – przełącznik w ustawieniach | implemented (M9) |
| reset_seen() | obejrzane od nowa | implemented (M9) |
| current: StringName, is_showing() -> bool | bieżący dymek | implemented (M9) |
| trigger(tutorial_id) -> bool | wyzwolenie ręczne (sygnały robią to same) | implemented (M9) |
| clear() | zamyka bez oznaczania (porzucenie życia, wczytanie Meta) | implemented (M9) |
| enabled: bool | false w testach GUT (dymki nie pauzują innych testów) | implemented (M9) |
| defs() -> Array[TutorialDef] | kroki z `data/tutorials/` (`DB.all(&"tutorials")`) | implemented (M9) |

`TutorialDef` (`data/tutorials/`): `id`, `trigger` (sygnał `Events`), `condition` (`NONE`, `QUEUE_NOT_EMPTY`, `SOULS_POSITIVE`), `text_key` (`TUT_<ID>`), `pauses_sand`, `priority`.
Meta (M9): `tutorials_seen: Array[StringName]`, `tutorials_skipped: bool`, `has_seen_tutorial(id)`, `mark_tutorial_seen(id)` (w zapisie).

### Audio (`scripts/autoload/audio.gd`, autoload `Audio`)
| Metoda / sygnał | Opis | Status |
| --- | --- | --- |
| play_sfx(sfx_id: StringName) -> StringName | gra `assets/sfx/<id>.wav`; UI woła `&"ui_click"`, `&"ui_hover"`, `&"ui_back"` (i `&"wheel_tick"` przy każdym ticku animacji koła). Krew ograniczona: `kill`/`sacrifice` → `*_reduced`. Ten sam id nie częściej niż `sfx_min_interval`. Zwraca wybrany id (`&""` = zdławiony) | implemented (M9) |
| play_music(music_id, fade := -1.0), stop_music(fade) | utwór z crossfade (`&""` = cisza); zwykle sterowane stanem gry samo | implemented (M9) |
| refresh_music(), desired_music() -> StringName | muzyka wg stanu: intro / menu / between_lives; w życiu gamble > tension > cellar | implemented (M9) |
| stop_loop(), looping_sfx() -> StringName | SFX w pętli (alarm do `alarm_ended`) | implemented (M9) |
| sfx_played(sfx_id, has_stream), music_changed(music_id) | sygnały diagnostyczne / atrapa testów (emitowane też bez pliku) | implemented (M9) |
| current_music: StringName, map: AudioMap, silent: bool | bieżący utwór; mapa z `data/audio/audio_map.tres`; headless = bez odtwarzania | implemented (M9) |

`AudioBuses` (`scripts/systems/audio_buses.gd`, statyczne): `MASTER`, `MUSIC`, `SFX`, `ensure()`, `set_linear(bus, v)`, `get_linear(bus)` – szyny budowane w kodzie.
