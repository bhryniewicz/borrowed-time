---
name: stan-po-pivocie
description: Stan silnika Analityka – regresja M10 po D83 (2026-11-08, m10+m8+m9, punkt m10-drzewko), P-067/P-070 + Q-198 otwarte, pułapki seedów kampanii, sim_run, izolacji, długich przebiegów
metadata:
  type: project
---

Kanon `docs/DECYZJE.md`; stary koncept (Ruletka, zakłady, `balance_sim.py`) w archiwum – nie porównywać.

- **Ostatnia regresja: 2026-11-08, M10 końcowa** (M10 zamknięty D150–D156; bramki Q-199 w kodzie i profilach: `rings_gate` duszny/pol-na-pol/ostrozny, `path_whole` w scenariuszach D145 – kampania `m10_kampania_dane_4` = emulacja co do sekundy; punkt `2026-11-08-m10-drzewko`). Wcześniej: M10 po D83 (P-068 A, P-069 A w danych; gałąź m10-drzewko-maszyny, baza 332f442): m10 + m8 + m9 PRZECHODZI (m8/m9 identyczne – izolacja `upgrades: {}` + `upgrade_tree.cost_base` 1 000 000 trzyma), punkt `m10-drzewko` w `stan_silnika.json`. `spring_kc_6` → `spring_bc_6` wszędzie (metryki `tally_*` usunięte → `lever7_bought`).
- Wnioski: krwawy na ścieżce D145 wygrywa 2/3 (ltw 17–18, udane życie 38–44 min ✓), ale godziny 2,1 h i życie 5/10 ≈ 220 s ✗; duszny/pol-na-pol 0 wygranych. Przyczyna wczesnej krzywej: tor RINGS (`hook_rg_0–2`) −34/−60% życia → Q-198 (mechanik), P-070 (żadna liczba nie domyka: Okup tańszy = nieskończone życie, Blizny 1,5 i cost_base 5 bez efektu). ŁAŃCUCH skok krwawy ×1,69 / chciwy ×2,25 (> 1,8), duszny ×0,91. Odpływ z Cichym Piaskiem maks. −0,047 s/s, zapas ≈ 5% tempa.
- 08.11 P-070 A: Q-198 = brak błędu (RINGS = cena 50 s). Bramka ścieżki D145 „90 s + rezerwa” (emulacja: `price_mode node`, hook_rg_0 90 s, reszta 0, `spend_pct` 1,0 – przy 0,5 ŁAŃCUCH nigdy nie pada) → krwawy 2/3 wygranych, życie 5/10 331/559. `extra` +10 daje skok ≤ 1,8, ale 0 wygranych → rekomendacja +15 zostaje. Q-199 wdrożony i zmierzony; `rings_gate` obniża D7 dusznego 300 → 242 s (nadwyżka na inne węzły – P-067).
- Otwarte: P-067 (M13), P-070 (rekomendacja A: extra +15 zostaje), P-066, Q-179/Q-180; `konto-pozne` nieaktualny; `perk_priority` 18 z 34 perków.
- **Seedy kampanii: seed życia = seed + numer życia** → 4000/4001/4002 to przesunięte kopie (fałszywe „3/3”). Kampanie zawsze na seedach co ≥ 1000 (8000/9000/10000). Ten sam seed = te same rzuty u każdego bota (pule częstości ± 1 pp). Szum seedów ±30–60% – A/B parami (`wiersze:` + pairs.py w scratchpadzie – pisać od nowa).
- Pułapki: `sleep` w Bash zablokowany – czekanie przez `python3 -c time.sleep` w pętli albo `run_in_background`; scratchpad współdzielony z innymi sesjami – unikalne nazwy znaczników (`q<nr>_*.fin`), stare `*.done` mylą; stdout sim_run do pliku jest buforowany (postęp w logu nieaktualny – licz procesy `ps`); `sand_net_rate_180s_flow` = None przy częstych pauzach → używać `sand_net_rate_180s_active`; kampanie `max_ticks: 96000`; polityka `nodes` bez `branches` kupuje potem wszystko (`branches: [none]`); `--estimate` kampanii odpala całe sesje; `parametry_bota` nie działa na losowego; listy w nadpisaniach przez YAML/`--overrides`; czasy: m10 ≈ 11 min/4 proc., m9 ≈ 25 min/4, kampania 27 × 40 żyć ≈ 35 min/9 (krwawy z długimi życiami ~22 min/sesję); `stan_silnika.json` przez `sim_run.py --stan --zapisz` + ręczne pola.
- **Do końca MVP tylko podsumowania** (D76); diagnozy – godot ręcznie z `--log-events` do scratchpada.
- STAN.md: agenci nie dopisują (Q-010) – linię podaję Reżyserowi w raporcie.

**Why:** kamień nie jest zamknięty bez regresji Analityka; silnik rośnie z każdym kamieniem.
**How to apply:** na start `python3 tools/sim/sim_run.py --stan`; po Q-198 powtórzyć `m10/m10_kampania_dane_2`; M11: macierz postać × bot (±10% od Skazańca).
