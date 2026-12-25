# trap_v2_relic_mill – Młyn Relikwii v2 pod 120 px (rój 25.12.2026)

`THREE_DIR=<pakiet three> ./run.sh <katalog roboczy>` (`KEEP_RAW=1` zostawia surowe rendery). Klatka 240×240, komórka 2 px = 1 px w grze przy 120×120; dół bryły y = 232 jak w v1.

- `trap_v2_relic_mill.png` = klatka 0 obu taśm; `_idle.png` 6 kl. (6–8 kl./s); `_work.png` 8 kl. (10 kl./s), **`hit_frame` = 5** (od 0): uniesiony kamień siada.
- Obroty bez cofania: żarno 6 klamer po 15° na klatkę (1/4 podziałki), koło 10 zębów / 5 szprych po 9° (1/4 zęba); pętla domyka się symetrią, więc nie ma skoku.
- `pack.py` drukuje test bezruchu (poza częściami ruchomymi z konturem, żarem i strugą – ma być 0) i zgodność `work[0] == idle[0]`.
- Pył i iskry żyją w klatkach 1–7, klatka 0 jest czysta.
