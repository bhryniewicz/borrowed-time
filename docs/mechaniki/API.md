# API systemów gry (kontrakt dla UI)

Właściciel: Mechanik. Grafik bierze stąd nazwy sygnałów, właściwości i metod do UI. UI tylko czyta stan i woła metody-intencje (`Run.request_build(...)` itd.). Status: `planned` / `implemented`.

## Events (`scripts/autoload/events.gd`)
| Sygnał | Parametry | Opis | Status |
| --- | --- | --- | --- |
| sand_changed | sand: float | zmiana piasku | planned (zadeklarowany, M1 emituje) |
| pause_changed | paused: bool | pierwsza pauza na stosie / zdjęta ostatnia | implemented |
| alarm_started / alarm_ended | – | przejście przez `alarm_threshold` | planned (M1) |
| victim_died | victim_id: StringName | | planned (M2) |
| victim_survived | victim_id: StringName | | planned (M3) |
| life_ended | – | piasek = 0 | planned (M1 log, M5 scena) |
| card_drawn | card_id: StringName | | planned (M4) |

## Hourglass (`scripts/autoload/hourglass.gd`)
| Metoda / właściwość | Parametry / typ | Opis | Status |
| --- | --- | --- | --- |
| sand | float | piasek w sekundach (zmiana tylko przez metody od M1) | implemented (pole) |
| push_pause(reason) | reason: StringName | dokłada powód pauzy | implemented |
| pop_pause(reason) | reason: StringName | zdejmuje jeden wpis tego powodu; ostrzeżenie, gdy brak | implemented |
| is_paused() -> bool | – | czy stos pauz niepusty | implemented |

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

## Meta, Run, Save
Same pola (szkielet M0) – patrz pliki. API powstaje w M1–M5.
