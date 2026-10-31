---
name: stan-po-pivocie
description: Stan Analityka po pivocie 2026-10-31 – brak regresji, sim/ z pre-pivotu do przepisania w M0, otwarty konflikt własności botów w scripts/sim/
metadata:
  type: project
---

Pivot 2026-10-31: kanon to `docs/DECYZJE.md`; stary koncept (pułapki, Ruletka, zakłady, `balance_sim.py`) w `docs/archiwum/stary_koncept_2026-10/` – nie porównywać z nim wyników. Definicja agenta i skille `symulacja`/`balans`/`raport` przepisane tego dnia pod nowy silnik (Godot headless, `GameAPI`, bez modelu w Pythonie).

- Ostatnia regresja: **brak** (runner powstaje w M0).
- `sim/README.md`, `sim/KATALOG.md`, `sim/stan_silnika.json` pochodzą sprzed pivotu (faza 0, „silnik po MVP”) – przepisać przy M0 wg `M0_szkielet_projektu.md` (pola `commit`, `data_hashes`, `actions_known`, `events_known`, `elements`).
- `docs/balans/LOG.md` startuje od nowa.
- Otwarte: `ZESPOL.md` daje `scripts/sim/` Mechanikowi, a M13 §5 – boty GDScript Analitykowi. Do decyzji autora obowiązuje ZESPOL (boty zamawiane w KOLEJKA).

**Why:** silnik ma rosnąć z każdym kamieniem od M0; kamień nie jest zamknięty bez regresji Analityka.
**How to apply:** na pierwszej sesji po M0 – przepisz `sim/`, uruchom `m0_pusty`, uzupełnij tę notatkę o datę regresji i punkt odniesienia.
