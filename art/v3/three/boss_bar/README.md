# boss_bar – pasek życia bossa (27.12.2026, ROBOCZE)

Kamienna belka w żelaznych okuciach: rynna na krew, z prawej okucie, z lewej medalion z głową
bossa (bez napisu). Żelazo, kontur i tony z przepisu `../roj_25_12/route_nodes_c/` (`pack.py` jest stamtąd importowany).

- `scene.js` – bryły three.js (1 jednostka = 1 px w grze, ×8): `frame`, `medal` (jedna oprawa).
- `pack.py` – malowanie tonami z tokenów, krew i smuga w rynnie; wynik `assets/ui/phase/boss_bar_*.png` (×2).
- `medals.py` – medaliony wszystkich bossów: głowa z ilustracji (`HEADS`) w tej samej oprawie; `boss_bar_medal_<id>.png`.
- `sh run.sh <katalog roboczy>` z `THREE_DIR` = pakiet three; usuwa surowe rendery.

Podziałkę i liczby rysuje `scripts/ui/phase_boss_bar.gd`; `IN` w `pack.py` = `IN` w skrypcie.
