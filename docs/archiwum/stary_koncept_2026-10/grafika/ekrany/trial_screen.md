# Ekran: Zabić czy ocalić – Próba (`trial_screen`, M3)
Źródło: KONCEPT §5 (Próba), §9 (szanse jawne) · STYL §8 „08”, §3.7, §9 · plansza `08_screen_kill_or_spare.png` · `docs/mechaniki/trap_trial.md` („Potrzeby UI”), `API.md`
Scena: `scenes/trial/trial_screen.tscn` (CanvasLayer `layer = 10`, jak Budowa), skrypt `scripts/ui/trial_screen.gd`, kółko `scripts/ui/pixel_disc.gd`, tabliczki `UiUtil.sin_plate`.
Pauza: tak – robi system: `ResolveSystem.open_trial(nest)` = `push_pause(&"trial")` + `trial_opened`; `close_trial()` = `pop_pause` + `trial_closed`. Ekran tylko reaguje na sygnały.
Wejście: Piwnica – klik w okno gniazda Próby albo przycisk `NEST_TRIAL_OPEN` („OSĄDŹ”), gdy `can_pull_trial(id) and can_open_trial(id)`. Wyrok zostaje „klik = ciągnięcie” (`can_pull`).

## Układ (640×360, plansza /2; „PLACE A BET” pominięte – hazard M7)
```
+-------------------- Stage 462×360 (VOID-2, ramka VOID 2) -----------------+-- Side 178 (VOID) ----+
| [⧗ CZAS STOI · 02:39]                                               X    | WYNIKI (158×70)       |
|                  ( kółko ASH r=90, środek 230,109 )                      |  ☠🩸 Ginie: 1 D + 27 K |
|                   PRÓBA · WAGA   / wynik: PRZEŻYŁ | ZGINĄŁ (Heading)      |  ⛪ Przeżyje: Ocalały… |
|               ofiara ×4 (64×72)   Waga ×5 (85×55)                        | [demon] cytat (BONE)  |
|            [OBŻARSTWO] [DOPASOWANIE +50% KRWI]                           |                       |
|        opis zadania tr(TrapDef.task_key), Pixelify 11 BONE               |                       |
|   GINIE 60% (ALARM)                              PRZEŻYJE 40% (BONE-SH)  | SZANSE ZAWSZE JAWNE   |
|   [██████████ALARM████████░░░░SAND░░░░] DeathBar 259×13                  | [POCIĄGNIJ DŹWIGNIĘ]  |
|        [POMÓŻ +15% · 0:20]  [POGRĄŻ -15% · 5 🩸]                         |  (po wyniku: ZAMKNIJ) |
+--------------------------------------------------------------------------+-----------------------+
```

## Elementy
| Element | Węzeł | Wariant / kolory | Dane (skąd) | Akcja |
| --- | --- | --- | --- | --- |
| Pigułka czasu | `Stage/Pill` | `DemonBubble`, Caption VOID | `BUILD_TIME_PAUSED` % `Hourglass.sand` | – |
| Zamknij | `%Close` (X, ALARM) / Esc | – | – | `ResolveSystem.close_trial()` (ofiara zostaje w gnieździe) |
| Kółko „TRIAL” | `%Disc` (`PixelDisc`) | ASH, schodkowa krawędź, bez AA | – | – |
| Tytuł | `%Title` | Caption SAND | `TRIAL_TITLE` % `tr(TrapDef.name_key)` | – |
| Ofiara | `%Victim` ×4 | `board/victim*` wg `look` | kopia `Run.nest(id).victim` z chwili otwarcia | – |
| Waga | `%Trap` ×5 | `sprite_idle`; po śmierci `sprite_used` **tylko krew pełna** (D-018) | `TrapDef` | – |
| Tabliczka grzechu | `%Tags` | VOID-2 + ramka ASH-LIGHT; SIN MATCH: BLOOD + obrys ALARM | `tr(VictimSystem.sin_def(v).name_key)`, `ResolveSystem.is_sin_match` | – |
| Tag SIN MATCH | `%Tags` | VOID-2 + obrys ALARM, tekst ALARM | `TRIAL_SIN_MATCH_BLOOD/SURVIVAL` % `Run.stat(sin_match_*)`×100 wg `TrapDef.sin_match_kind` | – |
| Opis zadania | `%Task` | Pixelify 11 BONE | `tr(TrapDef.task_key)` | – |
| Szansa | `%DiesLabel`, `%SurvivesLabel`, `%ChanceBar` | `DeathBar` (fill ALARM = śmierć, tło SAND = przeżycie) | **tylko** `trial_chance` / `trial_chance_percent`; DIES = 100 − procent | – |
| HELP | `%Help` | ASH + ramka VOID 2; wyłączony VOID-2/FLESH-DARK | `TRIAL_HELP` % [bonus×100, `format_time(trial_help_cost())`], `can_trial_help` | `trial_help(nest)` |
| HINDER | `%Hinder` | domyślny (BLOOD) + ikona `board/blood` | `TRIAL_HINDER` % [bonus×100, `trial_hinder_cost()`], `can_trial_hinder` | `trial_hinder(nest)` |
| WYNIKI | `%Outcomes` | VOID-2 + ramka ASH | `trial_outcomes(nest).dies` (Dusze, Krew), kroki nawrócenia `required_steps_for(victim)`; wiersz „Ginie”: ikona Kata `helpers/helper_executioner_icon.png` 16×16 (x6) + Dusza + Krew, tekst od x45; „Przeżyje”: ikona Spowiednika 16×16 (para, 2026-10-24) | – |
| Cytat demona | `Side/Quote` | `DemonBubble`, `DemonText` | `TRIAL_DEMON_QUOTE`; po rzucie `tr(line_key)` z `Events.demon_spoke` (literka po literce) | – |
| PULL THE LEVER | `%Pull` | `DangerButton` | `can_pull_trial` | `pull_lever(nest)` |
| ZAMKNIJ | `%Done` | domyślny | po wyniku | `close_trial()` |

## Stany
- **przed rzutem**: HELP/HINDER klikalne wielokrotnie, odświeżanie na `trial_changed`, `sand_changed`, `blood_changed`.
- **brak piasku / Krwi / granica 5–95%**: przycisk wyszarzony (`can_trial_*`).
- **rzut** (`trial_resolved(nest, victim, survived, chance)`): pasek zostaje na `chance` z sygnału; 0,5 s napięcia (`TRIAL_ROLLING`), przyciski wyłączone, potem wynik.
- **wynik – przeżył**: `TRIAL_RESULT_SURVIVED` (BONE), rozbłysk BONE na postaci (2 mrugnięcia po 0,1 s, sylwetka `UiUtil.silhouette`), bez wstrząsu; `TRIAL_RESULT_INFO_SURVIVED`.
- **wynik – zginął, krew pełna**: `TRIAL_RESULT_DIED` (ALARM), rozbryzg 28 kwadratów 3 px BLOOD, ofiara znika, wstrząs 2 px (bez przy `reduce_motion`), Waga `sprite_used`; w Piwnicy plama na `Decals` (jak Wyrok).
- **wynik – zginął, krew ograniczona**: ofiara gaśnie w sylwetkę VOID (wyciemnienie), Waga czysta (`sprite_idle`), brak cząsteczek i plam. `Settings.changed` przełącza na żywo.
- **zamknięcie przy końcu życia/resecie**: `trial_closed` z systemu chowa ekran.

## Zrzuty
`tests/scenes/m3_trial_shot.tscn` (przed rzutem, HELP×2 + HINDER×1), `m3_died_shot`, `m3_survived_shot`, `m3_died_limited_shot` (skrypt `m3_shot.gd`).

## API
- OUTCOMES „nawrócenie 0 / n”: `ConversionSystem.required_steps_for(victim)` (Q-022 zamknięte).

## Grafika
Kółko i tabliczki rysowane w kodzie (kolory Pal). Brak: duży sprite ofiary/Wagi do ekranu 08 (dziś `board/` ×4/×5), animacja przechyłu Wagi (Animator, M9).

## M7: panel ZAKŁAD (PLACE A BET, D-072)
Plik `scripts/ui/trial_bet_panel.gd` (`TrialBetPanel`), dodawany w kodzie do `Root/Side` na (10, 156), 158 px – pod cytatem demona, nad „SZANSE ZAWSZE JAWNE” (układ sceny bez zmian).
| Element | Dane | Akcja |
| --- | --- | --- |
| ZAKŁAD | Caption SAND | – |
| PRZEŻYJE / ZGINIE – 2 kafelki `BetOption` TILE 77×40 | `ResolveSystem.trial_bet_odds(nest, side)` → kurs „×2,37” (Silkscreen 16) + szansa; wybrany: ramka SAND, kurs BONE | wybór strony |
| STAWKA – 0:10 + MAX | `StakeStepper` (`GambleMath`) | – |
| WYGRANA ×m +X S / PRZEGRANA -stawka (ALARM) | `GambleMath.sand_delta` | – |
| Blokada | `trial_bet_block_reason` → `tr("GAMBLE_BLOCK_*")` (np. PAKT PRZESĄDZIŁ WYNIK) | – |
| POSTAW 0:10 (przycisk kosztu BLOOD) / WYCOFAJ ZAKŁAD (ASH) | – | `place_trial_bet(nest, side, stake)` / `cancel_trial_bet()` |
Po zakładzie: kafelki i stawka zamrożone (wybrany kafelek z ramką FLESH-DARK), napis „SZANSA ZAMROŻONA: POMÓŻ I POGRĄŻ ZABLOKOWANE”, HELP/HINDER wyszarzone (blokuje system), podpowiedź `TRIAL_BET_LOCKS_HELP`. Kurs odświeża się na `trial_changed` (HELP/HINDER/SIN MATCH zmieniają końcową szansę). Rzut: wynik zakładu dopiero po 0,5 s napięcia razem z wynikiem Próby (`hold()` / `reveal()`): „ZAKŁAD WYGRANY +41,1 S” (BONE) albo „ZAKŁAD PRZEGRANY -30 S” (ALARM) + „ROZLICZENIE PRZY ZAMKNIĘCIU”. Próba Spowiednika: po zakładzie piasek staje (`&"gamble"`), pigułka wraca z „PIASEK LECI” do „CZAS STOI”. Zrzuty: `m7_trial_bet*`, regresja `m3_trial`.
