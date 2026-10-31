---
name: stan-po-pivocie
description: Stan silnika Analityka – ostatnia regresja (M0, 2026-10-31), punkty odniesienia, otwarte prośby (Q-019), własność botów rozstrzygnięta D50
metadata:
  type: project
---

Kanon `docs/DECYZJE.md`; stary koncept (Ruletka, zakłady, `balance_sim.py`) w archiwum – nie porównywać.

- **Ostatnia regresja: 2026-10-31, `m0-pusty` PRZECHODZI** (3 seedy × losowy × 1 życie, każdy 2× na determinizm; 0 alarmów).
- Punkty odniesienia M0: `life_length_ticks` med 80 [40–100] (bot losowy kończy życie akcją debug `end_life`), `events_total` 4–5, 0,36 s/sesję; 20 min gry bot bezczynny = 0,24 s.
- Odcisk gry: `python3 tools/sim/sim_run.py --stan [--zapisz]` (hashe `data/` bez `assets.json`, akcje/zdarzenia parsowane z `API.md` §2/§3).
- Runner liczy ścieżki względne od `PWD` env – `sim_run.py` podaje bezwzględne.
- W M0 seed nie zmienia przebiegu gry (dziennik bez pól `seed` identyczny dla bota bezczynnego) – od M2 to ma być alarm, nie uwaga.
- Otwarte: **Q-019** do Mechanika – (a) CLI dla `DB.override_def` (blokuje sweepy Maszyn/schematów od M2/M5), (b) bot losowy nie może kończyć życia `end_life` od M1.
- Własność: D50 – boty strategii `scripts/sim/bots/bot_*.gd` moje od M2; runner, `bot_base.gd`, `bot_random.gd` Mechanika.

**Why:** kamień nie jest zamknięty bez regresji Analityka; silnik rośnie z każdym kamieniem.
**How to apply:** po M1 – sprawdź `--stan`, Q-019 (b), dodaj `life_length_s` vs D7, `regresja/m1_klepsydra.yaml`, przestaw kontrolę „seed bez `seed`” na alarm od M2.
