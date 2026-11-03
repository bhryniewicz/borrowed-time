---
name: stan-po-pivocie
description: Stan silnika Analityka – regresja M4 (2026-11-03, m0–m4 zielone, P-029–P-031 otwarte), punkty odniesienia, polityki economy botów, polityka wyników, pułapki sim_run
metadata:
  type: project
---

Kanon `docs/DECYZJE.md`; stary koncept (Ruletka, zakłady, `balance_sim.py`) w archiwum – nie porównywać.

- **Ostatnia regresja: 2026-11-03, M4** (f4e6793 + niezacommitowany M4): m0–m4 zielone, punkt `baseline.m4-lada` / `m4-d7`. m2/m3 mają `parametry_bota: {economy: {}}` (bez Lady). Otwarte u autora: P-029 (krok Upustu 0,05 → 0,20), P-030 (Kaplica/Chapel Key skok ×1,8–2,9; Z5 kanon), P-031 (Dusze bez czasu poza Okupem – zasada). Q-090 (Mechanik: override `sacrifices.json`), Q-091 (Kustosz: próg M4 §11 „krwawy ≥ 4 min” vs D7).
- M4 wnioski: Upust ogranicza tylko `discount_step_pp` (min 25 = realna cena); perki łupu ≈ 0, bo Upust nasycony; Złom/Gniazda/Warsztat bez sensu w tier I – mierzyć w M5 (D14b, scrap_wait, Złom 3/6/10); kryształy tier I tylko w buildzie debug – do D7 `floor.debug_crystal_tier1=false`.
- Silnik M4: polityki `economy` w profilach / `bot.economy` / `parametry_bota`; moje dodatki w `bot_strategy.gd`: `debug_keys` (wymaga `pozwol_debug`), `sacrifice`; bot `ostrozny` = `bot_cautious.gd`; `_etykieta` w `warianty`; `sand_net_rate_60s_flow` (bez paczek Upustu/Kaplicy). Polityki pomiarowe: domyslna / czas / chciwy / spam.
- **Pułapka 2026-11-03:** edycja `bot_strategy.gd` przez wycinek „do końca pliku” skasowała `_place_one`/`_build` → harness `testy` czerwony u Reżysera. Edytować punktowo, po zmianie botów od razu `harness.py gd testy`.
- Poprzednia: 2026-11-02, M3 końcowa (34ac347 + niezacommitowany M3 + D66 + P-025 2 Blizny/min, P-026 Turned Glass w limicie, P-027 Ripe Sinners ×1,15, Q-077/Q-078 naprawione): m0–m3 zielone. Punkt: `stan_silnika.json` → `baseline.m3-final`.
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
