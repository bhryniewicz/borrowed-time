# Recenzja – seria „feedback 14.11” (D240–D246)

Data: 2026-11-14 · gałąź `z-feedback-14-11` · commit ee0937c (merge main 078f9f2)

**Werdykt: OK** (bez blokerów).

- D240–D246 wdrożone zgodnie z kanonem (6 etapów Niepokoju, `announce_s` 30 + `J4TributeBadge`, `no_free_machine`, `requires_all` + rury jednokierunkowe).
- Numeracja D spójna po przenumerowaniu (D239 = pasek cyklu z main, nasze D240–D246 w §2.36).
- Merge z main (D237–D239) bez naruszeń zgodności.
- 8 wymagań symulacji OK (strumień `chute` w `STREAM_NAMES`, rzut tylko przy `wave_extra_pct > 0`).
- Paleta `Pal.*`, `tr()`, tryb krwi i „Ogranicz ruch” w nowym UI – OK.
- Harness: dane / grafika / gd / sym OK; GUT 984/984 (818 s – harness `testy` przekracza limit 600 s).

Drobiazgi (poprawione przez Reżysera): KONCEPT „Lada (czas stoi)” → „czas leci – D237”; brakujący `tests/unit/test_time_always_flows.gd.uid`. Komentarz `counter_screen.gd` i `cellar.md` – już zgodne z D237/D239 po merge'u.

Otwarte: limit czasu harnessu `testy` (decyzja autora – `tools/harness/`).
