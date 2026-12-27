# boss_bar – pasek życia bossa (27.12.2026, ROBOCZE)

Kamienna belka w żelaznych okuciach: rynna na krew, pod nią wąska rynienka bieżącego odcinka, z lewej medalion z głową
bossa (bez napisu). Żelazo, kontur i tony z przepisu `../roj_25_12/route_nodes_c/` (`pack.py` jest stamtąd importowany).

- `scene.js` – bryły three.js (1 jednostka = 1 px w grze, ×8): `frame`, `medal_mini`, `medal_main`.
- `pack.py` – malowanie tonami z tokenów, głowy z `bosscard_*_boss.png`, krew i smuga w rynnie; wynik `assets/ui/phase/boss_bar_*.png` (×2).
- `sh run.sh <katalog roboczy>` z `THREE_DIR` = pakiet three; usuwa surowe rendery.

Podziałkę, liczby i dolną rynienkę rysuje `scripts/ui/phase_boss_bar.gd`; `IN` w `pack.py` = `IN` w skrypcie.
