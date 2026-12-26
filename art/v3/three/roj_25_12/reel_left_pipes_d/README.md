# reel_left_pipes_d – rura W MURZE po lewej stronie zwykłego automatu (25.12.2026, próba)
Nakładka 519×1080 na panel (ekran x = panel x + 1401), nad ramą, pod bębnami i wajchą. Alfa 0/255, wyświetlać 1:1.
- `scene.js` – mur jako płyta z wykutymi otworami zasłania rurę (z-bufor), ościeże i gruz to osobne bryły; warstwy: `stone`, `pipe`, `grate`, `arm0–5`.
- `pack.py` – komórka 2,4 px, tony ramy; `skora.py` – kopia narzędzia z analizy + `thin` (kontur 1 px dla prętów), drugi px konturu `#141317`, słabsze ziarno; `test_zgodnosci.py` – kopia testu.
- Kamień, cień i zacieki pobierają ton z ramy `side-panel-*-wall`: po zmianie grafiki ramy trzeba przeliczyć nakładkę.
- `run.sh <kat. roboczy>` (w katalogu wyżej musi leżeć `panel_bazowy.png` i `panel_rama_bez_wajchy_i_symboli.png`), `THREE_DIR` = moduł three.
Bieg: pion x 22 (wyrwa y 56–110, krata 238–282, wyrwa 312–403) → trójnik (22, 527) → pod kamieniem do węzła w filarze (79, 451–564: wziernik, pokrętło) → pion (wyrwa 735–787) → kolano (882–953) → krata w cokole (78, 928).
Taśmy po 6 klatek 519×1080, klatka 0 = obraz statyczny (też dla „Ogranicz ruch”): `_spin` (pętla, ok. 8 fps: pokrętło 15°/klatkę, bąble, para, kropla), `_win` (jednorazowo, 10–12 fps: impuls jasności z dołu do góry, pełny wziernik, para z 3 wyrw; szczyt w klatce 3).
