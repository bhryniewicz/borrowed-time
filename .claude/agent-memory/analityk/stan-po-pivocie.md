---
name: stan-po-pivocie
description: Stan silnika Analityka – regresja M8 (2026-11-06, m0–m8, punkt m8-koperty), wnioski Kopert, P-055–P-057, pułapki sim_run i długich przebiegów
metadata:
  type: project
---

Kanon `docs/DECYZJE.md`; stary koncept (Ruletka, zakłady, `balance_sim.py`) w archiwum – nie porównywać.

- **Ostatnia regresja: 2026-11-07, M8 końcowa** (D83: Czerwona 0:05, Q-164 zrobione): m0–m8 zielone, 0 odrzuceń u wszystkich botów, punkt `m8-koperty-final` (D7 krwawy 710, proba 799, pol-na-pol 725, duszny 555, automation 564, hazardzista 405). Próg życia 1 w m8: 130–360.
- Wnioski M8 (A/B seedy 11–16, D7): Koperty skracają życie (−4…−9%, hazardzista −38%), Szara jedyna na plusie (+7% krwawy), Czerwona −18% (P-055: piasek 5 s → −7%), Popielata −9%, Czarna −53% (tańsza gorsza, zła karta nie jest dźwignią – P-056, ponowny pomiar po M9), D110 – REROLL po odsłonięciu zostaje (P-057). Kampania 15 żyć: krzywa D7 dalej ~50% celu → Q-165 (decyzja Reżysera, rekomendacja: strojenie po M9).
- Otwarte: P-045 (Lata krwawy, M9), P-047 B (Sito, M9), P-042, Q-133 (M9 duszny), Q-134, Q-165 (krzywa D7 po M9), Czerwona `bad_chance` 0,1 (po M9, P-055 dał tylko −18 → −7,3%), ponowny pomiar Czarnej/Popielatej w M9 (P-056 A).
- Fakt nieoczywisty: **szum seedów w życiu D7 ±30%** (chaos – jedna dodatkowa karta zmienia przebieg); A/B na 4 seedach nie rozróżnia efektów < 10%. Pary A/B: `wiersze:` w scenariuszu → wynik.json (narzędzie scratch `pair.py` liczy Δ per seed).
- „Życie D7” = konto-srednie + `hourglass.start_sand` 400.
- Pułapki: ten sam seed = te same rzuty u każdego bota i wariantu; bot id w runnerze po angielsku (`--bot=gambler`); **maszyna usypia przy długich czekaniach – przebiegi tylko w tle (nohup + caffeinate -i, łańcuch .sh z plikiem `.done`)**, czekać pętlą `until grep` ≤ 10 min na wywołanie; regresja m8 224 przebiegi ≈ 20–27 min; m7 potrafi trwać ~21 h zegara, gdy maszyna śpi (CPU ~0,5 min/proces) – nie powtarzać, czekać; stres 20:00 z Kopertami za 0 – godziny (używać max_ticks 6000); backticki w niecytowanym heredoc znikają (cytuj `<<'EOF'`); `stan_silnika.json` przez `sim_run.py --stan --zapisz` + ręczne pola, indent 2.
- **Do końca MVP tylko podsumowania** (D76); diagnozy – godot ręcznie z `--log-events` do scratchpada.
- STAN.md: agenci nie dopisują (Q-010) – linię podaję Reżyserowi w raporcie.

**Why:** kamień nie jest zamknięty bez regresji Analityka; silnik rośnie z każdym kamieniem.
**How to apply:** na start `python3 tools/sim/sim_run.py --stan`; zmiana → regresja m0–m8 w tle (2 łańcuchy) i rozwój silnika (M9: Lata, Próg, Kajdany, bot chciwy; ponowny pomiar Czarnej/Popielatej i krzywej D7).
