---
name: stan-po-pivocie
description: Stan silnika Analityka – regresja M6 (2026-11-04, m0–m6 zielone, punkt m6-ocaleni), wnioski M6 (pomocnicy skracają życie, Chór bez wpływu), polityki helpers botów, pułapki sim_run
metadata:
  type: project
---

Kanon `docs/DECYZJE.md`; stary koncept (Ruletka, zakłady, `balance_sim.py`) w archiwum – nie porównywać.

- **Ostatnia regresja: 2026-11-04, M6** (b5bbfb0 + niezacommitowany M6, gałąź m06-ocaleni): m0–m6 zielone, punkt `m6-ocaleni` w `stan_silnika.json`. m2/m3 grają z `parametry_bota: {economy: {}, helpers: {}}` – domyślna polityka (rekrutacja Kata −0:15) dawała fałszywy ALARM krwawego 155–177 s.
- Otwarte propozycje (D83 – Reżyser): P-038 Chapel Key bez limitu (×1,42–1,65 konto średnie), P-039 ścieżka duszna – D80 do M9, P-040 trial_points zostaje 10, P-041 pomocnik skraca życie (pomiar `nowicjusz` M12), poparcie P-037 A. Q-129 (BotBase.helper_step czyta Run wprost), Q-130. Starsze: P-036/D88 Warsztat ≥ 0:15, Q-113 krzywa życia < D7, Q-118 e (ceny Stołu po M8).
- **Wnioski M6:** decyzja Chór/Alembik/auto nie zmienia życia (±1%) – Dusze bez ujścia w czas poza Okupem (C6 min=max, nie da się nadpisać); pomocnik skraca życie (Kat −1…−6%, Spowiednik −12…−21%) – bierze ofiary wg swoich Wag i zabiera je lepszym Maszynom; dźwignie utrzymanie 3→1 i fetch 2→1 nie pomagają. Pomocnik opłaca się tylko przy „nieobecnym graczu” (`attention_s` 10: +12%). Dłoń z Kaplicy przy późnym oddaniu nic nie kosztuje.
- Silnik M6: `bot_automation.gd` + `automation.json`; w `bot_strategy.gd`: `helpers.assign: best` + `assign_families`, `helpers.leave` (none/fetch/all), `attention_s`, `helpers_patch`. Polityki w `sim/boty/*.json` → `helpers`. Proba = pusta polityka (auto-trasa).
- „Życie D7” = konto-srednie + `hourglass.start_sand` 400 (stat max 600 – wyżej przycina!) → 10–13 min; do pomiarów, dopóki krzywa życia < D7.
- Pułapki: inne sesje zmieniają `data/` w trakcie → alarm „PLIKI data/ ZMIENIŁY SIĘ” = środowisko, powtórzyć; uśpienie/obciążenie Maca wydłuża przebiegi ×5 (m6-perki 2385 s) – zawsze `caffeinate -i`, długie w tle; nazwy meta z długich list perków – hash w `sim_run.py`; `kontrole` z `wymagana: false` i tak alarmują poza zakresem (false tylko dla None) – progi balansu, które mają tylko ostrzegać, dawać jako pule z filtrem `bot`; pula bez danych dla bota = ALARM „za mało danych” (filtrować boty).
- Pułapki stare: ten sam seed = te same rzuty u każdego bota (A/B na tych samych seedach nie są niezależne); zaokrąglenie do 5 kwantuje mnożniki; nadpisania poza min/max → `summary.clamped`; po edycji `bot_strategy.gd` – `harness.py gd` i `harness.py testy` (osobno).
- **Do końca MVP tylko podsumowania** (D76): `sim_run.py` kasuje dzienniki; analiza krzywych → `--zachowaj-dzienniki`; pojedyncze diagnozy – godot ręcznie z `--log-events` do scratchpada.
- Otwarte na później: M7 – Trofea (powieś/spal), Kat +10 pkt Trofeum, +1 Blizna z Onyksu/Opalu (D6b), fala 3 + okno 8; M8 – ceny Stołu, Cheaper Ink, Warsztat (Q-118 e); M9 – wzór Blizn z Latami, P-039 ponownie; M12 – P-041 botem `nowicjusz`.

**Why:** kamień nie jest zamknięty bez regresji Analityka; silnik rośnie z każdym kamieniem.
**How to apply:** na start `python3 tools/sim/sim_run.py --stan`; zmiana → regresja m0–m6 (ok. 20 min w tle) i rozwój silnika dla nowego kamienia.
