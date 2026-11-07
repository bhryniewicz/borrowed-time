---
name: stan-po-pivocie
description: Stan silnika Analityka – regresja M9 końcowa po D83 (2026-11-07, m0–m9, punkt m9-lata), P-064/P-065/Q-185 otwarte, pułapki sim_run, izolacji i długich przebiegów
metadata:
  type: project
---

Kanon `docs/DECYZJE.md`; stary koncept (Ruletka, zakłady, `balance_sim.py`) w archiwum – nie porównywać.

- **Ostatnia regresja: 2026-11-07, M9 końcowa po D83** (P-058 A, P-059 A, P-060 A, P-062 A, P-063 B wdrożone): m0–m9 zielone, punkt `m9-lata` (D7 krwawy 789, proba 911, pol-na-pol 787, duszny 629, automation 639, hazardzista 499, chciwy 872 s); m7 pula Naznaczonych 3–6% (1% + 0,25 pp). Otwarte po D83: P-064 (raty 3 – duszny +0,70), P-065 (Bunt ×3), Q-185 (Okup nie odświeża się po Zimnym Chórze). P-063 B: pomiar kampanią po M10 (C3 30, Okup 30%). m2–m8 grają z izolacją `parametry_bota: {…, years: {}}` + `nadpisania_stale: {circles.1.threshold: 100000}` – mediany = punkt M8 co do sekundy; bez izolacji Ostatnia Szansa +60 s (wyniki `…-m9-bez-izolacji`).
- Wnioski M9: P-058 (Naznaczeni H: 1/1/2 raty/Klepsydra 0, 1% + 0,25 pp → krwawy 0,94 roku/min, podział 38/33/22/8), P-059 (Kajdany: ogólne bolą, stylowe martwe, automation-owe odwrotnie – pomocnicy obniżają życie), P-060 (Czerwona bad 0,1 ✓), P-061 (Czarna dalej −45%), P-062 (duszny 0,36 krwawego – Naznaczony w Pokucie), **P-063: udane życie 40–50 min nieosiągalne** (odpływ netto ≥ 0,6 s/s przez limit C3 + Okup 15% → życie 6–13 min; 0/36 kampanii z wygraną bez Naznaczonych) – Q-181 do autora, blokuje strojenie D115.
- Otwarte: Q-179 (bot chciwy, polityka Lat – Mechanik), Q-180 (`final_shackles` min 1, `ransom_cap` min 0,15), Q-134 (M12), P-053, profil `konto-pozne` (M3, 26 perków) jest nieaktualny – życie 4–8 min, krótsze niż „życie D7”; przebudować z końca kampanii przed M13.
- Fakt nieoczywisty: **szum seedów w życiu D7 ±30%**; A/B tylko parami seedów (`wiersze:` → narzędzie scratch `pairs.py` liczy medianę Δ per seed). Ten sam seed = te same rzuty u każdego bota i wariantu.
- Koszt Kajdan bez kodu: Próg 1000, `stage_pcts` [0,004, …0,97+] (etap 1 przy 4 latach), karta X `shackles/X.tag: economy`, pozostałe 3 ogólne → `kill`; bot z domyślnym `prefer_tags` bierze X (`m9/m9_kajdany_koszt`).
- Pułapki: `zycie:` w kontrolach = numer życia z `Run.life_index` (konto nowe 1, konto-srednie 11, konto-pozne 26), nie numer w sesji; lata ×3 nie wystarcza do Sceny na koncie późnym – ×12 + start 600; `parametry_bota` nie działa na bota losowego; bot id w runnerze po angielsku; przebiegi tylko w tle (nohup + caffeinate -i, łańcuch .sh z plikiem `.done`, czekanie `until` ≤ 10 min) – nie edytować działającego .sh; regresja m0–m9 ≈ 35 min przy 10 procesach (cache_reads), kampania 18 × 40 żyć ≈ 10 min; backticki w niecytowanym heredoc znikają; `stan_silnika.json` przez `sim_run.py --stan --zapisz` + ręczne pola.
- **Do końca MVP tylko podsumowania** (D76); diagnozy – godot ręcznie z `--log-events` do scratchpada.
- STAN.md: agenci nie dopisują (Q-010) – linię podaję Reżyserowi w raporcie.

**Why:** kamień nie jest zamknięty bez regresji Analityka; silnik rośnie z każdym kamieniem.
**How to apply:** na start `python3 tools/sim/sim_run.py --stan`; zmiana → regresja m0–m9 w tle i rozwój silnika (M10: drzewko Maszyny, ceny `10 × 1,6^k`); po decyzji Q-181/P-058 – kampania od nowa.
