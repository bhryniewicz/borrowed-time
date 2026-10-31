# Ekran: Intro (`intro`)
Źródło: brief M9 (decyzja autora: ostrzeżenie + 3–4 plansze w głosie demona, pomijalne), D-004. Scena `scenes/menu/intro.tscn`, skrypt `scripts/ui/intro.gd`. Wejście: `flow_state_changed(&"intro")` po `GameFlow.new_game()`.

## 1. Ostrzeżenie o treściach
Panel 400×236: znak „18” (ramka ALARM 2 px), `INTRO_WARNING_TITLE` (`Heading`), „PEGI 18” (Caption ALARM), `INTRO_WARNING_BODY`, pytanie `INTRO_BLOOD_ASK`, dwie karty wyboru 184×64 (`INTRO_BLOOD_FULL` / `INTRO_BLOOD_REDUCED` + opis `*_DESC`; wybrana: ramka BONE 2 px + znacznik 6×6), `INTRO_BLOOD_HINT`, DALEJ (primary). **Wybór wymagany** – DALEJ wyłączone do wyboru. Bez grafiki krwi na tym ekranie.
DALEJ → `GameFlow.choose_blood(full)` (od razu, plansze go respektują) → plansza 1.

## 2. Plansze 1–4 (`INTRO_SLIDE_1..4`)
Ramka ilustracji 560×200 (VOID-2, ramka ASH 2 px, podłoga VOID), licznik „n / 4”, portret demona ×2 + `DemonBubble` (DEMON + tekst literka po literce 40 zn./s; `reduce_motion` = od razu), POMIŃ (drugorzędny, Esc) i DALEJ / ZACZNIJ (primary, Enter), podpowiedź `INTRO_KEYS`.
| Plansza | Ilustracja (sprite'y planszy) |
| --- | --- |
| 1 pakt | demon ×6, ofiara w worku ×4, dusza ×5, łańcuchy |
| 2 klepsydra | `hourglass` ×7 na łańcuchach |
| 3 piwnica | 2× wahadło ×5 + ofiara w masce ×4; **krew pełna**: `pendulumUsed` + plamy `stain1–3`; **ograniczona**: czyste `pendulum`, bez plam |
| 4 dług | `hourglassAlarm` ×6 + Lata ×8 |

DALEJ w trakcie pisania dokańcza tekst. Ostatnia plansza → `GameFlow.finish_intro(blood_full)`; POMIŃ/Esc → `GameFlow.skip_intro()`.

## Zrzuty
`tests/scenes/m9_intro_warning_shot.tscn`, `m9_intro_slide_shot.tscn` (plansza 3, krew pełna), `m9_intro_slide_limited_shot.tscn`.

## Brakujące
Ilustracje 4 plansz 560×200 (placeholdery ze sprite'ów).
