# Ekran: Piwnica – automatyzacja, NAPRAW, cel Konstruktora, zsyp, Warsztat (M6)
Źródło: KONCEPT §7, `docs/mechaniki/automation.md` („Potrzeby UI”), Q-041, D-050, D-052 · plansza 06 (układ bez zmian)
Pauza: nie

## Panel AUTOMATYZACJA (`Scene/Automation`, `AutomationPanel`) – x 324..476, y 12..90 (obok dymka)
```
AUTOMATYZACJA
[1][Kat][Spow][4][5][6][7]      etapy 20×20, krok 21
ETAP 7 · KOLEJKA                 najechany / najwyższy odblokowany
⚙ ZSYP 7:29        ⛓43 ≡43 ✕14   licznik + uczciwe szanse (ikona części + %)
[część] WARSZTAT 0:29            albo „WARSZTAT · ZAMKNIĘTY” (ASH-LIGHT)
ETAP 7: KOLEJKA                  ostatni komunikat (3 s)
```
| Element | Wygląd | Dane |
| --- | --- | --- |
| Etap odblokowany | VOID-2, ramka SAND, numer BONE / ikona pomocnika (etap 2–3) | `AutomationSystem.is_stage_unlocked(s)` |
| Etap zablokowany | VOID w ukośne kreskowanie VOID-2, ramka ASH, numer ASH-LIGHT / sylwetka ikony (stan nie tylko kolorem) | jw.; tooltip `STAGE_TIP` + `STAGE_LOCKED_HELPER`/`_PERK` |
| Zsyp | `board/cog`, `CHUTE_LINE`, szanse `chute_chance(id)` przy ikonach `PartDef.icon` | `time_to_chute()`, `chute_parts()`; tooltip `CHUTE_TIP` |
| Warsztat | ikona `workshop_target()` + `WORKSHOP_LINE` | `time_to_craft()` (-1 → zamknięty); tooltip `WORKSHOP_TIP` (koszt `craft_cost`) |
| Przełącznik Warsztatu (Q-043) | przycisk 30×11 przy wierszu Warsztatu: „WŁ.” (VOID-2, ramka SAND, BONE) / „WYŁ.” (VOID, ramka ASH, ASH-LIGHT); zawsze widoczny (stan w Meta); przy wył. wiersz „WARSZTAT · WYŁ.” (ASH-LIGHT) | `is_workshop_enabled()`, `workshop_toggled`; klik `set_workshop_enabled(not …)` |
| Komunikat | Silkscreen tight 8, BONE (naprawa BONE_SHADE), 3 s | `automation_unlocked` → `TOAST_STAGE`, `chute_dropped` → `TOAST_CHUTE`, `part_crafted` → `TOAST_CRAFT`, `trap_repaired` → `TOAST_REPAIRED` |

Ręczny wyrób (`craft_part`) – nie w M6 (opcjonalne w Q-041); automat Warsztatu działa sam.

## Gniazdo (NestView)
| Element | Wygląd | Dane | Akcja |
| --- | --- | --- | --- |
| Koszt naprawy | u góry okna: ikony części + liczba (ALARM, gdy brakuje), piasek (ALARM, gdy za mało) | `TrapSystem.repair_cost(nest)` | – |
| NAPRAW | przycisk kosztu (BLOOD) x 4..50, y 68, Silkscreen tight; szary przy `not can_repair` | `can_repair` | `TrapSystem.repair(nest)` (cellar.gd) |
| ROZBIERZ (zepsuta) | obok, x 52..96, ASH z ramką VOID | `can_dismantle` | `dismantle` jak dotąd |
| Cel Konstruktora | przycisk-tabliczka pod panelem gniazda (panel lokalnie 6,130, 100×11): „CEL: WAHADŁO I” (BONE_SHADE) / „CEL: BRAK” (FLESH-DARK); widoczny przy etapie 6 i odblokowanym gnieździe | `auto_build_target(nest)`, `auto_build_changed` | klik: BRAK → kolejne `available_schematics()` → BRAK (`set_auto_build`) |

## Ekran 09 – 8 gałęzi
Ósma kolumna AUTOMATY (`PerkDef.Branch.AUTOMATION`, ikona `board/cog`). 8 × 60 px się nie mieści (drzewko 444 px), więc kafelek `PerkCell` 54×56 (`set_cell_size`), krok 56 (odstęp 2 px), drzewko od x 10 do 456. Nazwy dłuższe niż 52 px w słowie są przycinane (patrz Q-042).

## Zrzuty
`tests/scenes/m6_cellar_shot.tscn` (etapy 5–7, 4 zablokowany, NAPRAW, cele), `m6_between_shot.tscn` (ekran 09, 8 kolumn); regresja `m5_years`, `m4_rare`, `m3_trial`, `m2_kill`.

## Brakujące grafiki
Ikony etapów 4–7 (`ui_stage_4..7`, 16×16) – dziś numer w kafelku; ikona zsypu (dziś `board/cog`).
