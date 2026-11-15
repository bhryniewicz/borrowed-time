# Recenzja – seria „waluty 15.11” (D255–D258)

Data: 2026-11-15 · gałąź `z-waluty-15-11` · commit e932907

**Werdykt: OK** (bez blokerów).

- D255 drzewko Maszyny za Krew/Dusze, dopłata piasku NOTABLE 15 s / KEYSTONE 45 s – zgodne; tryby `formula`/`node` jako A/B.
- D256 T1–T7 – wszystkie wlewy przez `Hourglass.add_sand` poza capem zabójstw, z twardym limitem na życie (suma 15:20), bez podwójnego liczenia; dług Daniny sumuje odchylenia (Kredyt + Długa Noc = ×2,0).
- D257 `hook_rc_3` bez `kill_bonus_cap_s_per_min`, w zamian `wave_lead_contrite` – efektywny cap 15 s/min.
- Kontrakty (stats, effects_catalog implemented + testy, API.md §4.14, assets.json, strings.csv) – OK; brak liczb balansu w kodzie; `Pal.*`, `tr()`, tryb krwi – OK; nowe klucze botów domyślnie wyłączone.
- GUT 1050/1050 (571 s).

Poprawione przez Reżysera: adnotacja D257 w `mechaniki/03` (D145); zmienna `tr` → `trib` w `bot_base.gd::_overpay_of`.
Otwarte: docelowe ikony perka T7 i karty Długa Noc (dziś aliasy placeholderów); liczniki ładunków Hymnu/Popiołu w UI (później, ekrany Chóru i Hakowni).
