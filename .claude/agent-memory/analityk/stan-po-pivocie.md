---
name: stan-po-pivocie
description: Stan silnika Analityka – ostatnia regresja (M2, 2026-11-02), punkty odniesienia, otwarte wątki (P-021, Q-050), pułapki sim_run (pule, wspólne rzuty Próby, przycinanie)
metadata:
  type: project
---

Kanon `docs/DECYZJE.md`; stary koncept (Ruletka, zakłady, `balance_sim.py`) w archiwum – nie porównywać.

- **Ostatnia regresja: 2026-11-02 (M2), `m0-pusty` + `m1-klepsydra` + `m2-posadzka` PRZECHODZĄ**, 0 alarmów. Punkty odniesienia: `sim/stan_silnika.json` → `baseline` (m2-*).
- M2 punkty: krwawy 189,5 s / 87% Krwi; duszny 161,5 s / 84% Dusz; losowy ~85 s. Krew nie kupuje czasu do M4 → życie ≈ 180 s ± zabójstwa; duszny < 180 s (D7) do Okupu.
- Otwarte: **P-021** fala 15 → 12 s (czeka na test #1); **Q-050** Próba EV = Krew + Dusze (bot proba 1,78× łupu; ×1,5 = min statu → 1,56×) i Passa martwa przy 2/15 s – powtórzyć `m2/m2_rodziny`, `m2/m2_passa` po M4 (ceny walut) i M7 (Tłum).
- Boty strategii: `scripts/sim/bots/bot_strategy.gd` + cienkie podklasy (D50, moje); parametry `sim/boty/<profil>.json`; sweep parametrów bota przez klucze `bot.<param>` w scenariuszu (env `BT_BOT_PARAMS`). Odstąpiłem od tras z M2 §11 (dawały krwawemu 38% Krwi).
- **Pułapki:** ten sam seed życia = te same rzuty Próby u każdego bota (strumień `trials`) → pule częstości tylko per bot, nie łączone. Regresja z 5 seedami za mało na pule udziału waluty (Niewinny 120 Krwi) – używam 10. Nadpisania poza min/max statu → teraz alarm z `summary.clamped`. `resolve.trial_mult` min 1,5.
- Harness `gd` sprawdza też moje boty (linia ≤ 120 znaków) – po edycji `.gd` uruchom `python3 tools/harness/check_gd.py scripts/sim/bots/*.gd`.

**Why:** kamień nie jest zamknięty bez regresji Analityka; silnik rośnie z każdym kamieniem.
**How to apply:** na start `python3 tools/sim/sim_run.py --stan`; po M3 – kampania 3 życia, profil meta z pliku, `scars_per_life`, strojenie wzoru Blizn (D6).
