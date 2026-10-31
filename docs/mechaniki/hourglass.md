# Klepsydra (`hourglass`)
Status: zaimplementowana (M1 – logika; HUD po stronie Grafika)
Zakłada: P-001 (klepsydra-hybryda, rekomendacja) · rozstrzygnięcia Reżysera do briefu M1 (Q1–Q7)
Źródło: KONCEPT §2, §4 · PLAN §1 (Hourglass, Balance), §2 M1 (AC: płynny upływ, pauza, alarm < 30 s, `life_ended` przy 0)

## Decyzja gracza
Mechanika tła – brak własnej decyzji. Klepsydra jest miarą wszystkich decyzji: każda kosztuje piasek albo zmienia jego tempo, a decyzje ważne zatrzymują upływ (pauza).

## Jak działa (dla gracza)
Na starcie życia masz 3 minuty piasku. Piasek spada sekunda po sekundzie i jest jednocześnie Twoim życiem i walutą. Gdy otwierasz okno ważnej decyzji (budowa, Próba, Koperta), czas staje. Poniżej 30 sekund klepsydra zapala alarm. Gdy piasek się skończy – życie się kończy.

## Reguły (dla kodu)
1. Źródłem prawdy jest `Hourglass.sand: float` (sekundy). `Run` nie trzyma kopii (Q3). UI czyta `sand`, zmienia go tylko przez metody.
2. `start_life()` ustawia `sand = Run.stat(&"start_sand")`, czyści mnożniki czasowe, flagę końca i (przez przeliczenie) alarm; emituje `sand_changed`. Wołane w `Hourglass._ready()` (Balance ładuje `Run`, wcześniejszy autoload).
3. Co klatkę, gdy stos pauz pusty i życie trwa: `sand −= delta × Run.stat(&"sand_rate") × time_mult()`; potem odliczane są czasy mnożników czasowych i modyfikatorów `Run` (czas gry bez pauz).
4. Pauza wyłącznie przez stos powodów `push_pause(reason)` / `pop_pause(reason)`. `pause_changed(true)` przy pierwszym wpisie, `pause_changed(false)` po zdjęciu ostatniego. Pauza zatrzymuje upływ i odliczanie mnożników.
5. Piasek jest przycinany do 0 (Q1, brak długu). `spend_sand(amount, reason) -> bool` odmawia (false, bez zmian) przy `amount < 0`, `amount > sand` albo po końcu życia. `add_sand(amount, reason)` przyjmuje też ujemne kwoty (przycięcie do 0); po końcu życia jest ignorowane.
6. Każda zmiana wartości piasku emituje `Events.sand_changed(sand)` (upływ: co klatkę – wystarcza dla HUD).
7. Alarm: przejście `sand < Run.stat(&"alarm_threshold")` → `alarm_started` raz; powrót `sand ≥ próg` → `alarm_ended` raz. Dokładnie na progu = brak alarmu.
8. Koniec życia: gdy `sand` dojdzie do 0 – od razu, także w pauzie (Q2: przez wydatek/F2) – `life_ended` leci raz na życie, plus log `print`. Potem piasek stoi na 0, `_process` nic nie robi, aż do `start_life()` (M5) albo debugowego F1 (Q5).
9. Mnożniki czasowe: rejestr źródło → `{mult, remaining}`; to samo źródło nadpisuje wpis. `time_mult()` = iloczyn, przycięty do `[time_mult_min, time_mult_max]` (Q7, 0–3). Mnożnik 0 nie jest pauzą (nie emituje `pause_changed`). Każda zmiana rejestru (dodanie, usunięcie istniejącego, wygaśnięcie, wyczyszczenie w `start_life`) emituje `Events.time_mult_changed(time_mult())`. Odczyt dla UI: `time_mult_remaining(source)`, `active_time_mults()`, `longest_time_mult_remaining()`, `has_unlimited_time_mult()` (Q-031).
10. Debug (Q4), tylko `OS.is_debug_build()`, w `Hourglass._unhandled_input`: F1 = `+debug_sand_step` (wskrzesza po końcu życia), F2 = `−debug_sand_step` (może zakończyć życie), F3 = przełącza pauzę `&"debug"`.

## Stany
| Stan | Warunek | Przejścia |
| --- | --- | --- |
| PŁYNIE | życie trwa, stos pauz pusty | push_pause → PAUZA; sand → 0 → KONIEC |
| PAUZA | stos pauz niepusty | stos pusty → PŁYNIE; spend/F2 do 0 → KONIEC |
| KONIEC | `is_life_over()` | `start_life()` lub F1 → PŁYNIE/PAUZA |

Alarm jest flagą równoległą (`is_alarm()`), niezależną od stanu.

## Wzory
- upływ na klatkę = `delta × stat(sand_rate) × clamp(Π mult_i, time_mult_min, time_mult_max)`
- stat = `clamp((baza + Σ add) × Π mult, min, max)` (min/max z `@export_range` pola `Balance`)
- numer życia = `Meta.lives + 1` (`Meta.lives` = życia zakończone)

## Parametry
| Parametr | Wartość | Gdzie | Modyfikowany przez perki? |
| --- | --- | --- | --- |
| start_sand | 180 s | Balance | tak |
| sand_rate | 1.0 s/s | Balance | tak |
| alarm_threshold | 30 s | Balance | tak |
| time_mult_min / time_mult_max | 0.0 / 3.0 | Balance | nie (granice uczciwości) |
| debug_sand_step | 60 s | Balance | nie (debug) |

## Zdarzenia i sygnały
| Nazwa | Ładunek | Kiedy | Kto słucha |
| --- | --- | --- | --- |
| Events.sand_changed | sand: float | każda zmiana wartości piasku, start życia | HUD |
| Events.pause_changed | paused: bool | pierwszy wpis / zdjęcie ostatniego | HUD, (M9) dźwięk |
| Events.alarm_started / alarm_ended | – | przejście przez próg | HUD (ALARM, sprite), (M9) tykanie |
| Events.life_ended | – | piasek = 0, raz na życie | (M5) LifeSystem → Między życiami |
| Events.time_mult_changed | mult: float | zmiana rejestru mnożników tempa | HUD (znacznik „×2 · 0:14”) |

## Interakcje
- Okna Build/Trial/Envelope (M2–M4): `push_pause(&"build")` itd., zdejmowane przy zamknięciu.
- Koszty (budowa, naprawa, Koperty): `spend_sand`, cena w UI przez `can_afford`.
- Karty/klątwy (M4): `SandSpeedMult` → `add_time_mult(source, mult, duration)`; `AddSand` → `add_sand`.
- Perki (M5): `Run.add_modifier(perk_id, &"start_sand"/"sand_rate"/"alarm_threshold", add, mult)` przed `start_life()`.
- `Settings.blood_full` – nie dotyczy.

## Przypadki brzegowe
- Piasek = 0 w pauzie (wydatek) → `life_ended` od razu; stos pauz zostaje (zdejmie go okno/M5).
- `pop_pause` nieistniejącego powodu → `push_warning`, bez zmiany stanu.
- Kilka mnożników naraz → iloczyn, przycięty; wygasanie tylko w czasie gry bez pauzy.
- `spend_sand` całego piasku → sukces i koniec życia.
- F1 po końcu życia → życie wraca (tylko debug), `alarm_ended` jeśli piasek ≥ próg.
- Wyjście z gry w pauzie – M5 (Save; wczytanie nie daje darmowego piasku).

## Potrzeby UI (dla Grafika)
- `SandTime` mm:ss z `Hourglass.sand` (ceil) na `sand_changed`.
- Alarm: `alarm_started` → `hourglassAlarm`, `HudFrame.visible`, kolor `Pal.ALARM`; `alarm_ended` → powrót. Stan początkowy z `Hourglass.is_alarm()`.
- `RateLife`: tempo `Hourglass.effective_rate()` (albo `Run.stat(&"sand_rate")`), życie `Run.current_life()`.
- Pauza: `pause_changed(paused)` / `Hourglass.is_paused()`.

## Testy
`tests/unit/test_hourglass.gd`, `tests/unit/test_balance_stats.gd`:
- [x] start życia = start_sand, bez alarmu
- [x] 120 × 1/60 s → sand = start − 2 s × sand_rate, 120 × `sand_changed`
- [x] modyfikator sand_rate ×2 → upływ ×2
- [x] pauza zatrzymuje upływ; stos wymaga zdjęcia wszystkich powodów; `pause_changed` true/false raz
- [x] F3 (debug_toggle_pause) przełącza `&"debug"`
- [x] mnożnik czasowy ×2 skaluje upływ, wygasa po duration, nie wygasa w pauzie, iloczyn przycięty do zakresu
- [x] alarm raz przy przejściu, ended przy powrocie (także przez F1)
- [x] `life_ended` raz przy 0; add_sand po końcu ignorowane; wydatek w pauzie kończy od razu; F1 wskrzesza
- [x] `spend_sand` odmawia przy braku piasku i ujemnej kwocie; add_sand ujemne przycina do 0
- [x] stat: baza, (baza + Σadd) × Πmult, clamp do @export_range, remove_source, modyfikator czasowy, nieznany stat → push_error + 0

## Otwarte pytania
- Q6 (wygląd pauzy w HUD) – decyzja autora, po stronie Grafika.
- Czy mnożniki czasowe mają odliczać czas gry (obecnie) czy piasku (przy mult ≠ 1 różnica)? Zakładam czas gry.

## M9: start bez życia i porzucenie
- Start gry: `Hourglass` bez życia (`is_life_over() == true`, piasek 0, nic nie płynie) – życie zaczyna `LifeSystem.start_new_life()` z menu (`GameFlow`).
- `stop_life()`: koniec życia bez `life_ended` (wyjście do menu, P-057) – gasi alarm i mnożniki czasowe. Spec: `game_flow.md`.
