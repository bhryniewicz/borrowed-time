---
name: mapa-czasu-14-12
description: 14.12 mapa czasu życia (main 32064bb) – zegary, martwe sekundy, sonda available_actions bez zmian w repo
metadata:
  type: project
---

14.12.2026, main @32064bb (po sprzątaniu docs): mapa czasu życia na pytanie autora „czy czas to tylko cykl fal”. [sim] 24 życia (bloody/soulful/balanced/novice × nowe 4 seedy 101–104 + konto-srednie 2 seedy 201–202).

Punkty odniesienia: życie med 480 s (nowe), 701 s (średnie); 46% sekund z decyzją czasową, z czego 42 pp to place_victim; inne decyzje czasowe 4% sekund; martwe sekundy 47% (bloody 68%, rośnie po 6. min do 70–90%); Daniny 61% niezapłacone (kara med 40 s); kill cap ścina 58% zabójstw; Lata 9–12/życie przy progu 100 (Kajdany 20 – 2/24 życia); 4 zegary 300 s strzelają razem w 5:00 (oferta, Drobny Druk 5:30, Lada, wycena ×1,25).

**Why:** baza do dyskusji o „czasie, który robi coś więcej”.
**How to apply:** technika sondy: `probe_session.gd` w scratchpadzie `extends "res://scripts/sim/sim_session.gd"` nadpisuje `_play_lives` i próbkuje `GameAPI.available_actions()` co 1 s przed botem; uruchamiana własnym `probe_runner.gd` (env PROBE_SESSION/PROBE_OUT) – zero zmian w repo, dziennik identyczny jak bez sondy. Pamiętaj: inne sesje mogą puszczać swoje probe_runner (analityk_rytm) – licz tylko swoje procesy.
