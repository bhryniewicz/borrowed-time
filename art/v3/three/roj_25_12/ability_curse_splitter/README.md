# ability_curse_splitter – PIECZĘĆ ZWIERCIADLANA (umiejętność Rozdzielacza Klątw)

`bash run.sh` (ok. 1 min) → `assets/sprites/v3/roj/ability_curse_splitter_{cast,mirror,ray,shatter}.png` + podgląd i `fx_fragment.json` w katalogu roboczym.
`scene.js` – bryły three.js (przebiegi id i światło), `pack.py` – kratka 2 px, tony z tokenów, kontur `void-deep`.

| Taśma | Klatka | Klatki, tempo | hit_frame | Kotwica | Warstwa |
| --- | --- | --- | --- | --- | --- |
| `cast` | 160×144 | 9, 14 kl./s, bez pętli | 4 (lustro całe, błysk, 0,29 s); kl. 8 = `mirror` 0 | [80, 72] środek lustra | `mid` |
| `mirror` | 96×120 | 12, 10 kl./s, pętla (pełny obrót) | 0 (lico) | [48, 60] środek lustra | `mid` |
| `ray` | 96×32 | 6, 18 kl./s, bez pętli | 2 (grot u celu, 0,11 s) | [0, 16] lewy środek (`ctx.span`) | `over` |
| `shatter` | 160×184 | 11, 14 kl./s, bez pętli | 1 (pęka, 0,07 s) | [80, 68] środek lustra | `over` |

Środek lustra: 6 px pod górną krawędzią prostokąta pułapki. `ray` nie częściej niż co ok. 0,35 s (`zone_hit` przychodzi gęsto).
„Ogranicz ruch”: cast 8, mirror 0, ray 2, shatter 2.
