# WYŁADOWANIE TŁUMU – efekt umiejętności Kondensatora Strachu (25.12.2026)

`THREE_DIR=<…>/node_modules/three sh run.sh <katalog roboczy>`: `scene.js` (three.js, przebiegi id + światło, ×6) → `pack.py`
(komórki, rampy stali i `volt`, kontur, ×2 Nearest) → `assets/sprites/v3/roj/ability_fear_condenser_*.png`, podgląd, `fx_fragment.json`.
Bez złota: stal i niebieski prąd.

| Taśma | Klatka | Kl. · fps | `hit_frame` | Kotwica | Warstwa |
| --- | --- | --- | --- | --- | --- |
| `cast` – cewka wysuwa się z belki, uzwojenia i boczne cewki się zapalają, toroid strzela, cewka gaśnie i chowa się | 224×200 | 10 · 12 | 3 (0,25 s) | 112, 144 (środek pułapki) | `mid` (nad pułapką, za stworami) |
| `arc` – łuk między dwoma stworami, PĘTLA; co 2 klatki nowy przebieg | 140×64 | 8 · 16 | 0 | 0, 32 (lewy środek, `ctx.span`) | `over` |
| `hit` – prąd oplata ciało, kolce i iskry | 128×144 | 8 · 14 | 1 | 64, 72 (pierś) | `over` |

Siatka: sąsiednie stwory łączy jeden `arc` pierś–pierś (odstęp 140 px = bez rozciągania); dalsze pary – dwa `arc` przez wierzchołek
nad głowami (tak w podglądzie), nie jeden długi (rozciąga piksele). Każdemu łukowi inne `speed`/`flip`, żeby nie migały równo. Czas siatki ok. 0,4 s.
