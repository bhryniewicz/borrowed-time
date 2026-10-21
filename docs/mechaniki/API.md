# API systemów gry (kontrakt dla UI)

Właściciel: Mechanik. Grafik bierze stąd nazwy sygnałów, właściwości i metod do UI. UI tylko czyta stan i woła metody-intencje (`Run.request_build(...)` itd.). Status: `planned` / `implemented`.

## Events (`scripts/autoload/events.gd`)
| Sygnał | Parametry | Opis | Status |
| --- | --- | --- | --- |
| sand_changed | sand: float | każda zmiana wartości piasku (upływ co klatkę) i start życia | implemented (M1) |
| pause_changed | paused: bool | pierwsza pauza na stosie / zdjęta ostatnia | implemented |
| alarm_started / alarm_ended | – | raz przy przejściu poniżej `Run.stat(&"alarm_threshold")` / raz przy powrocie ≥ progu | implemented (M1) |
| victim_died | victim_id: StringName | | planned (M2) |
| victim_survived | victim_id: StringName | | planned (M3) |
| life_ended | – | piasek doszedł do 0 (także w pauzie przez wydatek/F2); raz na życie | implemented (M1 log; M5 scena) |
| card_drawn | card_id: StringName | | planned (M4) |

## Hourglass (`scripts/autoload/hourglass.gd`)
Specyfikacja: `hourglass.md`. **`Hourglass.sand` to jedyne źródło prawdy o piasku** (`Run` nie ma kopii).

| Metoda / właściwość | Parametry / typ | Opis | Status |
| --- | --- | --- | --- |
| sand | float | piasek w sekundach, ≥ 0; tylko do odczytu – zmiana przez metody | implemented |
| last_change_reason | StringName | powód ostatniej zmiany (`&"drain"`, `&"start_life"`, `&"debug"`…) | implemented |
| start_life() | – | sand = `Run.stat(&"start_sand")`, czyści mnożniki czasowe i flagę końca, emituje `sand_changed` | implemented |
| is_life_over() -> bool | – | czy w tym życiu padł `life_ended` | implemented |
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
| clear_modifiers(), tick_modifiers(delta) | – / float | tick woła Hourglass | implemented |
| current_life() -> int | – | `Meta.lives + 1` | implemented |
| reset_life() | – | czyści stan życia i modyfikatory (bez piasku) | implemented |
| souls, blood, parts, nests, queue, helpers, hand, demon_mood | | pola życia (logika M2+) | pole |

## Meta (`scripts/autoload/meta.gd`)
| Metoda / właściwość | Opis | Status |
| --- | --- | --- |
| lives: int | liczba **zakończonych** żyć | pole |
| current_life() -> int | `lives + 1` | implemented |
| scars, years, perks, schematics, keys, chronicle, stats | pola (logika M5) | pole |

## Rng (`scripts/autoload/rng.gd`)
| Metoda | Opis | Status |
| --- | --- | --- |
| set_seed(value: int), seed_value | seed zapisywany w save | implemented |
| roll(p: float) -> bool | true z prawdopodobieństwem p | implemented |
| randf(), randi_range(a, b) | | implemented |
| pick_weighted(weights: Array) -> int | indeks wg wag, -1 gdy suma ≤ 0 | implemented |

## Settings (`scripts/autoload/settings.gd`)
| Właściwość / metoda / sygnał | Opis | Status |
| --- | --- | --- |
| blood_full: bool | false = krew ograniczona (bez plam, śmierć → wyciemnienie) | implemented |
| reduce_motion, volume, locale | | implemented |
| load_settings(), save_settings(), changed | `user://settings.cfg` | implemented |

## Save
Szkielet M0 – API w M5.
