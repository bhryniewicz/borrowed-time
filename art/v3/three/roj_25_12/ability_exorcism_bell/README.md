# GŁUCHY DZWON – efekt umiejętności Dzwonnicy Egzorcyzmów (25.12.2026)

`scene.js` (three.js, profil dzwonu z `../trap_v3_exorcism_bell/`) → `render.mjs` (przebiegi id + światło, ×6) → `pack.py` (komórki, rampy stali, kontur, ×2 Nearest).
Bez złota: stal/szarości, czerwony tylko znak na dzwonie.

| Taśma (`assets/sprites/v3/roj/ability_exorcism_bell_*.png`) | Klatka | Kl. · fps | `hit_frame` | Kotwica | Warstwa, skala |
| --- | --- | --- | --- | --- | --- |
| `cast` – dzwon wyrasta z pułapki, bije raz, zamiera (kl. 5–7), rozsypuje się | 192×176 | 10 · 12 | 4 | 96, 88 (środek pułapki, ok. 6 px wyżej) | nad pułapką, ×1 |
| `wave` – kręgi dźwięku po posadzce | 480×240 | 8 · 12 | 1 | 240, 120 (środek; 20 px pod środkiem pułapki) | pod pułapką, ×2 (na całą salę ×3) |
| `hit` – łuki ściskają głowę stwora i pękają | 112×96 | 8 · 14 | 2 | 56, 48 (głowa) | nad stworem, ×1 |

Żadna taśma nie jest pętlą. `wave` startuje w klatce 4 `cast` (0,33 s), `hit` tak, by jego klatka 2 wypadła, gdy czoło fali dochodzi do stwora.

```
THREE_DIR=<…>/node_modules/three node render.mjs <surowe>
python3 pack.py <surowe> <katalog podglądu> mob_brute_idle.png
```
