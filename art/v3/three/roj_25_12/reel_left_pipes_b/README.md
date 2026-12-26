# reel_left_pipes_b – żeliwna skrzynia rozdzielcza po lewej stronie zwykłego automatu

**W grze** (wybór autora 26.12.2026, wariant B): `scripts/ui/j4/reel_left_pipes.gd`, wpisy `reel_left_pipes_b*` w `data/assets.json`.

Komórka 384×230 w skali 1:1 od punktu (6, 460) panelu 519×1080 (ekran x = panel x + 1401). Warstwa: nad ramą, pod bębnami, licznikiem, walutami i wajchą.

- `scene.js` – bryły three.js (numer części, głębokość, normalna); `render.mjs`, `index.html` – Chromium/Playwright.
- `pack.py` – tony, faktura i osadzenie w murze wg `automat_lewa/ANALIZA.md` (komórka 2,4 px, rampa 9 tonów panelu).
- `podglad.py`, `pomiar.py` – podgląd i pomiary. `THREE_DIR=…/node_modules/three sh run.sh` robi całość.
  Wymaga `skora.py`, `test_zgodnosci.py` i plików panelu ze scratchpadu `automat_lewa/`.

| Plik w `assets/sprites/v3/roj/` | Klatki | Ruch |
| --- | --- | --- |
| `reel_left_pipes_b.png` | 1 | spoczynek |
| `reel_left_pipes_b_spin.png` | 6, pętla | pokrętło 15°/kl., płyn i bąble, sapnięcie pary z króćca |
| `reel_left_pipes_b_win.png` | 6, raz | dźwignia spustu 0-1-2-2-1-0, poziom płynu w górę, mocniejsza para |

Klatka 0 obu taśm = plik statyczny piksel w piksel. Podgląd: 8 kl./s. `hit_frame` wygranej: 2 (dźwignia w skrajnym położeniu).
Cień i zacieki na murze to nieprzezroczyste piksele w kolorach dzisiejszej ramy: po zmianie grafiki ramy przeliczyć `pack.py`.
