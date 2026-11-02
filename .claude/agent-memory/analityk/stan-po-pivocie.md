---
name: stan-po-pivocie
description: Stan silnika Analityka – końcowa regresja M3 (2026-11-02, P-025–P-027 wdrożone), punkty odniesienia, P-028 otwarte, polityka wyników, pułapki sim_run (pule, wspólne rzuty Próby, zaokrąglenie do 5, drzewo robocze w ruchu, hooki)
metadata:
  type: project
---

Kanon `docs/DECYZJE.md`; stary koncept (Ruletka, zakłady, `balance_sim.py`) w archiwum – nie porównywać.

- **Ostatnia regresja: 2026-11-02, M3 końcowa** (34ac347 + niezacommitowany M3 + D66 + P-025 2 Blizny/min, P-026 Turned Glass w limicie, P-027 Ripe Sinners ×1,15, Q-077/Q-078 naprawione): m0–m3 zielone. Punkt: `stan_silnika.json` → `baseline.m3-final`.
- M3 po wdrożeniu: perki po 10 życiach min 7; stres TG+OD+Flesh 0/240 okien ≥ 0 (bez limitu 52/240); Turned Glass już tylko ×1,03–1,17 życia (obserwować po M4); valuation 1,15 → łup ×1,05–1,08. P-028 (cel „drzewo po 17 życiach”) nadal u autora.
- W M3 7 perków bez wpływu (brak ujść walut/Złomu do M4/M5, boty budują 1 Maszynę); Pact of Hours ujemny przy 1–2 Maszynach – sprawdzić po M5.
- Otwarte na później: M4 – ceny walut → powtórzyć Próbę, perki łupu; M5 – `scrap_start` 0/3/6, Pact of Hours; M6 – Ocaleni poza Chórem; M7 – fala 3 + okno 8 → snowball; M9 – wzór Blizn z Latami.
- **Pułapki:** ten sam seed życia = te same rzuty Próby u każdego bota → pule per bot. Zaokrąglenie do 5 kwantuje mnożniki (×1,1 ≈ 0). Nadpisania poza min/max → `summary.clamped`. Q-077/Q-078 naprawione (hooki z listy per zdarzenie; `--override-def=perks/<id>.effects.<i>.value`, `victims.valuation_mult`). Kontrola tylko na jednej osi iloczynu → `wariant_zawiera`. `sand_net_rate_60s` poprawione (od `life_started`, bez ratunków Borrowed Minute).
- Inni agenci zmieniają `data/` w trakcie przebiegów. M3 był niezacommitowany, więc worktree nie wchodził w grę → kopia drzewa `rsync --exclude .git --exclude sim/wyniki` do scratchpada (z `.godot`), przebiegi tam, wyniki kopiować z powrotem (commit w wyniku pusty – dopisać ręcznie). Po commicie kamienia – `git worktree add --detach`.
- Silnik M3: `perki: [[…]]` w YAML = warianty `perks_owned` na tych samych seedach (meta w `<wynik>/meta/`); `grupuj_po_zyciu: true` = agregaty per numer życia; kontrola `zycie:`; analiza krzywych skryptem z `dane.csv`/`sesje.csv` (tylko z `--zachowaj-dzienniki`).
- **Do końca MVP tylko podsumowania** (autor 2026-11-02): `sim_run.py` kasuje `zdarzenia/`, `meta/`, `dane.csv`, `sesje.csv` po metrykach; zostają `podsumowanie.md`, `wynik.json` (+`wall_s_sesja`), `scenariusz.yaml`. Analiza krzywych z CSV/JSONL → `--zachowaj-dzienniki`, potem skasować. Sprzątnięte 3,6 GB → 12 MB. Konflikt do poprawy przez Reżysera: `agents/analityk.md` (l. 105, 117) i `skills/raport` (l. 14) nadal wymieniają `dane.csv`/`zdarzenia/`.
- Boty strategii: `scripts/sim/bots/bot_strategy.gd` + podklasy; parametry `sim/boty/<profil>.json` (od M3 `perk_priority`); sweep `bot.<param>` (env `BT_BOT_PARAMS`). Harness `gd` sprawdza też moje boty (linia ≤ 120).

**Why:** kamień nie jest zamknięty bez regresji Analityka; silnik rośnie z każdym kamieniem.
**How to apply:** na start `python3 tools/sim/sim_run.py --stan`; po M4 – boty kupują na Ladzie, powtórzyć A/B perków łupu i krzywą życia D7; po decyzji P-025 – regresja `m3_blizny` na nowej bazie.
