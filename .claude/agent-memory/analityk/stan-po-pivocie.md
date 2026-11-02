---
name: stan-po-pivocie
description: Stan silnika Analityka – ostatnia regresja (M1, 2026-10-31), punkty odniesienia, otwarte prośby (Q-034), pułapki sim_run (przycinanie statów, nazwy wyników)
metadata:
  type: project
---

Kanon `docs/DECYZJE.md`; stary koncept (Ruletka, zakłady, `balance_sim.py`) w archiwum – nie porównywać.

- **Ostatnia regresja: 2026-10-31 (M1), `m0-pusty` + `m1-klepsydra` PRZECHODZĄ**, 0 alarmów. Punkty odniesienia w `sim/stan_silnika.json` → `baseline`.
- M1: bot losowy bez akcji debug żyje dokładnie `start_sand` (180 s); sweep start_sand liniowy. Życie 1 = 180 s = dolna krawędź D7 `life_1_s` – sprawdzić w M2, czy bot strategii wchodzi w środek.
- **Pułapka:** nadpisanie poza `min`/`max` statu z `data/stats.json` jest po cichu przycinane (start_sand 60–600, rate 0,5–2,0) – sprawdzaj `start_sand_s` / wartości z `life_started`, zanim uznasz sweep za płaski. Q-034a prosi o pole `clamped` w summary.
- Q-034b: `demon_speech` po śmierci wysyłany drugi raz na starcie następnego życia – licząc dymki, deduplikuj.
- `sim_run.py` nie kasuje wyników: kolejny przebieg tego dnia → `<data>-<n>-<nazwa>`; `--nadpisz` świadomie. Scenariusz ma `kontrole` (zakres → alarm), `liniowosc`, `warianty`, `pozwol_debug`, `cele: [life_length_s]` (D7, tylko uwaga).
- Od M2: kontrola „seed bez pól `seed` = identyczny dziennik” ma być alarmem (dziś uwaga; w M1 różnice daje tylko RNG bota). Pierwszy pozytywny test `--override-def` (kat/id.pole) – gdy powstaną definicje `.tres`.
- Własność: D50 – boty strategii `scripts/sim/bots/bot_*.gd` moje od M2; runner, `bot_base.gd`, `bot_random.gd` Mechanika.

**Why:** kamień nie jest zamknięty bez regresji Analityka; silnik rośnie z każdym kamieniem.
**How to apply:** na start `python3 tools/sim/sim_run.py --stan`; po M2 – boty krwawy/duszny/losowy, metryki łupu, `regresja/m2_posadzka.yaml`, `sand_net_rate_60s` na stresie same Wyroki (limit +15 s/min), seed-alarm.
