# Archiwum Grzechów v3 – kolory (`trap_v3_sin_archive`, rój 25.12.2026)

Bryła, kadr, klatki i ruch z `../anim_trap_sin_archive/`; zmienione tylko materiały (tabela `RAMP` w `pack.py`).
`./run.sh <katalog roboczy>` → `assets/sprites/v3/roj/trap_v3_sin_archive.png`, `_idle.png` (6 kl.), `_work.png` (8 kl.).
240×240, komórka 2 px, 10 kl./s, **`hit_frame` = 5** (od 0).

- mosiądz (zębatka, pierścień i piasta koła, okucia ksiąg, ramki i gałki szuflad) → cyna `tin`: `ash-light` + `bone`;
- drewno szuflad bez złotej domieszki, grzbiety `book_g` → szara skóra, iskry `gold` → `bone-shade`;
- proporzec w bordo (`scab-dark`–`scab`); żywa czerwień: lampa, pieczęć, palenisko, błysk, zakładki kart. Prądu (niebieskiego) brak.

`pack.py` sam sprawdza brak złota i zgodność maski alfa z pierwszą wersją.
