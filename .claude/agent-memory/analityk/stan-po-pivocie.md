---
name: stan-po-pivocie
description: Stan silnika Analityka – końcowa regresja M7 na danych D83 (2026-11-05, m0–m7 zielone, punkt m7-trofea-final), P-051/P-052 wdrożone, pułapki sim_run
metadata:
  type: project
---

Kanon `docs/DECYZJE.md`; stary koncept (Ruletka, zakłady, `balance_sim.py`) w archiwum – nie porównywać.

- **Ostatnia regresja: 2026-11-05, M7 końcowa** (D83: P-051 A Kwarc w C3, P-052 B Piec 10 s / Zegar 15 s; 3ab6383 + niezacommitowany M7, gałąź m07-trofea-rzadcy): m0–m7 zielone bez izolacji (`sim/wyniki/2026-11-05-*`, `2026-11-04-6-m5-schematy`, `2026-11-04-7-m7-trofea`, `2026-11-05-m7-final-tlum`). Punkt `m7-trofea-final` w `stan_silnika.json`. Progi m7 bez zmian: życie 1 150–330, D7 480–900, `PIEC PONAD LIMIT C3` capped_share ≥ 0,3 (proba min 0,52 przy 10 s).
- Izolacja Pieca w m2–m6 zdjęta (od P-050). Nowy scenariusz `m7/m7_final_tlum` (Tłum 4, seedy 1–16) – resztka do 20:00 zamknięta (0/32).
- Fakt nieoczywisty: Trofeum rodzi się z zabójstwa, które już zajęło ≥ 1 s limitu C3 → przy burn ≥ 14 s każde spalenie ucięte; przy 10 s krwawy/automation dalej 0% pełnych (limit zapychają zabójstwa). Kwarc i Piec dzielą limit → koszt dusznego łącznie (−4…−7% D7) > suma A/B osobno.
- **Otwarte:** P-045 (Lata krwawy ~9/min, M9), P-047 B (Sito, M9), P-042, Q-131, Q-133, Q-134, Q-141. Obserwacja: życie 1 proba 281 > 240, automation 176 < 180.
- „Życie D7” = konto-srednie + `hourglass.start_sand` 400.
- Pułapki: **ten sam seed = te same rzuty u każdego bota i wariantu** – pule po botach to jedna próba; bot id w runnerze po angielsku (`--bot=bloody`); `timeout` nie istnieje na macOS; xargs psuje JSON w BT_BOT_PARAMS; zmiany w `bot_strategy.gd`/profilach w trakcie biegu wpływają na kolejne procesy; brak `--nadpisz` → wyniki `<data>-<n>-<nazwa>` (data ze startu – przez północ zostaje stara); zawsze `caffeinate -i`; 2 łańcuchy × `--jobs 7`: cała regresja m0–m7 ≈ 45 min (m7 192 przebiegi ≈ 20 min, m6 ≈ 14, m3 ≈ 8); `sim_run` wypisuje dopiero na końcu – czekać pętlą `until grep` (foreground ≤ 10 min na wywołanie); `stan_silnika.json` zapisywać z indent 2.
- **Do końca MVP tylko podsumowania** (D76): `sim_run.py` kasuje dzienniki; diagnozy – godot ręcznie z `--log-events` do scratchpada.
- STAN.md: agenci nie dopisują (Q-010) – linię podaję Reżyserowi w raporcie.

**Why:** kamień nie jest zamknięty bez regresji Analityka; silnik rośnie z każdym kamieniem.
**How to apply:** na start `python3 tools/sim/sim_run.py --stan`; zmiana → regresja m0–m7 w tle (2 łańcuchy) i rozwój silnika (M8: Koperty, bot hazardzista).
