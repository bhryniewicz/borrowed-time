# ability_sacred_light – umiejętność OŚLEPIENIE (three.js → taśmy PNG)

| Taśma | Klatka | Klatki · kl./s | Kotwica | `hit_frame` | Gdzie |
| --- | --- | --- | --- | --- | --- |
| `ability_sacred_light_cast.png` | 192×160 | 10 · 14 | 96, 80 (wylot lampy) | 5 | `over`, w `muzzle`; przysłona zamyka się (0–4), błysk (5) |
| `ability_sacred_light_rays.png` | 480×256, `scale` 3 | 8 · 14 | 240, 128 (środek) | 1 | `under`, w `feet` pułapki, od klatki 5 `cast` |
| `ability_sacred_light_hit.png` | 64×96 | 9 · 12 | 32, 60 (czubek głowy) | 1 | `over`, w `head` stwora; błysk na pysku (0–2), oko zamyka się i jest przekreślane (3–7) |

Żadna nie jest pętlą. Ściemnienie i błysk całej sali robi kod gry. Klocek 2×2 px, zero złota, zero prądu.

```
THREE_DIR=<…>/node_modules/three node render.mjs <surowe>
python3 pack.py <surowe> <katalog podglądu>
```
