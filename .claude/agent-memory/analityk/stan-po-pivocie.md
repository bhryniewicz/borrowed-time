---
name: stan-po-pivocie
description: Stan silnika Analityka – regresja M5 po D83 (2026-11-04, m0–m5 zielone, P-036 kryterium i Q-113 otwarte), „życie D7”, polityki botów M5, pułapki sim_run
metadata:
  type: project
---

Kanon `docs/DECYZJE.md`; stary koncept (Ruletka, zakłady, `balance_sim.py`) w archiwum – nie porównywać.

- **Ostatnia regresja: 2026-11-04, M5 po D83** (P-032/034/035/036 + Q-114 wdrożone, f62d022 + niezacommitowany M5): m0–m5 zielone, punkt `m5-po-d83` w `stan_silnika.json`; progi życia wróciły sprzed M5 (m2/m3 krwawy 185–260, m4 ≥ 150, m5 konto nowe 170–300). P-032 na kodzie = emulacja co do setnej; Słój ×0,90; Seria Klatka 0,72.
- Otwarte: P-036 – Warsztat na kodzie 18–25,5 s (< 0:30 D14b) → decyzja o kryterium (opcja B ≥ 0:15) albo pomiar po M6–M8; Q-113 (krzywa życia poniżej D7).
- Pułapka: inne sesje (UI Grafika, testy GUT) zmieniają `data/` w trakcie długich przebiegów → alarm „PLIKI data/ ZMIENIŁY SIĘ” = środowisko, powtórzyć; uśpienie Maca zamraża procesy (etime ≫ CPU time) – długie łańcuchy puszczać z `caffeinate -i`.
- **Wniosek M5:** w M5 waluta nie zamienia się w czas (Upust % i Okup cap) → każdy tier II/III skraca życie (tier II −2…−17%, tier III −33…−37%). Obniżka cen w piasku tylko powiększa stratę. Wąskie gardło tier II = piasek przy krótkich życiach, nie cel ani Złom. Ceny Stołu mierzyć ponownie po M6–M8 (ujścia walut) i po strojeniu krzywej D7.
- „Życie D7” = konto-srednie + `hourglass.start_sand` 400 (stat max 600 – wyżej przycina!) → 10–13 min; do pomiarów cen, dopóki krzywa życia jest poniżej D7.
- Silnik M5: profile `sim/boty/*.json` mają `schematics` + `economy` (rezerwa 30 s, `scrapyard_at_victims` 10). Dodatki w `bot_strategy.gd`: `buy_reserve_sand_s`, `buy_from_s`, `max_tier`, `schematics_patch`/`economy_patch` (parametr bota – sweep jednego klucza dla wszystkich botów), naprawiona pętla make_room↔odbudowa. Boty nie wołają `choose_perk_option` (Remembered Drawing = Próba). Torn Corner działa od 2. życia (last_life_top_family).
- sim_run: `meta: {profil: [nowe, konto-srednie]}` = oś `meta=<x>`; agregaty mają `mean` (udział żyć dla metryk 0/1); tabela helper w scratchpadzie nie przetrwa – `wynik.json → agregaty[grupa][metryka].{median,mean,iqr}`.
- **Pułapki 2026-11-04:** (1) nazwy plików meta/dzienników z długich list perków > 255 znaków → kod 3 runnera albo kolizja plików (wszystkie warianty = ten sam profil!) – naprawione hashem w `sim_run.py`; (2) `--nadpisz` przy tej samej nazwie OK; (3) DEFAULT_SCHEMATICS Mechanika kupuje bez rezerwy piasku (2 schematy tier II naraz).
- Wcześniej: M4 (P-029–P-031 → D78–D80), M3 (P-025–P-027). Edytować `bot_strategy.gd` punktowo i po zmianie `harness.py gd testy` (pułapka z M4).
- **Do końca MVP tylko podsumowania** (D76): `sim_run.py` kasuje dzienniki; analiza krzywych → `--zachowaj-dzienniki`.
- Pułapki stare: ten sam seed życia = te same rzuty Próby u każdego bota; zaokrąglenie do 5 kwantuje mnożniki; nadpisania poza min/max → `summary.clamped`.
- Otwarte na później: M6 – Chapel Key po karze Dłoni (D79), ścieżka duszna (D80), Ocaleni; M7 – fala 3 + okno 8 → snowball; M8 – ceny Stołu po ujściach walut, Cheaper Ink (≡ 1,00 w M5); M9 – wzór Blizn z Latami, tier III w długich życiach.

**Why:** kamień nie jest zamknięty bez regresji Analityka; silnik rośnie z każdym kamieniem.
**How to apply:** na start `python3 tools/sim/sim_run.py --stan`; przy M6 sprawdzić, czy waluta ma ujście w czas (tier II przestaje być pułapką).
